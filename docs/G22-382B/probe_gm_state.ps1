$ErrorActionPreference = 'Stop'
$rows = New-Object System.Collections.Generic.List[string]
$root = '<JUNCTION-SERVER>\server_gmsecret'
$rows.Add('G22-382 GM 安全模块只读核查  ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$rows.Add('IsAdmin=' + (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
$rows.Add('--- server_gmsecret 目录清单（仅名称/大小/时间，不读内容）')
Get-ChildItem -LiteralPath $root | ForEach-Object { $rows.Add(('  {0}  {1}  type={2}  mtime={3}' -f $_.Name, $(if($_.PSIsContainer){'<dir>'}else{$_.Length.ToString()+' B'}), $(if($_.PSIsContainer){'dir'}else{'file'}), $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))) }
$rows.Add('--- gm.allow.txt（白名单本体，非凭据）')
$allow = Get-Content -LiteralPath (Join-Path $root 'gm.allow.txt') -Encoding UTF8
foreach ($l in $allow) { $rows.Add('  ' + $l) }
$rows.Add('--- _gmfail')
$fdir = Join-Path $root '_gmfail'
if (Test-Path -LiteralPath $fdir) {
  Get-ChildItem -LiteralPath $fdir -Force | ForEach-Object { $rows.Add(('  {0}  {1} B  mtime={2}' -f $_.Name, $_.Length, $_.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))) }
  $st = Join-Path $fdir 'state.tsv'
  if (Test-Path -LiteralPath $st) {
    $rows.Add('  state.tsv SHA256=' + (Get-FileHash -LiteralPath $st -Algorithm SHA256).Hash)
    $body = [IO.File]::ReadAllText($st)
    $rows.Add('  state.tsv 内容行数=' + (($body -split "`n" | Where-Object { $_.Trim().Length -gt 0 }).Count))
    foreach ($ln in ($body -split "`n" | Where-Object { $_.Trim().Length -gt 0 })) { $rows.Add('    ' + $ln.Trim()) }
  } else { $rows.Add('  state.tsv 不存在（空状态＝正常）') }
  $rows.Add('  _gmfail ACL:')
  (& icacls $fdir 2>&1) | ForEach-Object { $rows.Add('    ' + $_) }
} else { $rows.Add('  _gmfail 不存在') }
$rows.Add('--- server_gmsecret ACL（本层）')
(& icacls $root 2>&1) | ForEach-Object { $rows.Add('    ' + $_) }
$rows.Add('--- _gm_auth.log（只统计字段形状，不打印整行）')
$log = Join-Path $root '_gm_auth.log'
$li = Get-Item -LiteralPath $log
$lines = [IO.File]::ReadAllLines($log)
$rows.Add('  bytes=' + $li.Length + '  行数=' + $lines.Count + '  SHA256=' + (Get-FileHash -LiteralPath $log -Algorithm SHA256).Hash + '  mtime=' + $li.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('  各事件计数：')
$lines | ForEach-Object { if ($_ -match '\|\s*([a-z0-9\-]+)\s*\|') { $matches[1] } else { '?' } } | Group-Object | Sort-Object Count -Descending | ForEach-Object { $rows.Add(('    {0} x {1}' -f $_.Name, $_.Count)) }
$rows.Add('  敏感形状扫描（口令/Cookie/Token 关键词命中行数）：')
$pat = 'pw=|pass=|password|gm_csrf|Authorization|Bearer|Cookie|gm_ok|token='
$hit = ($lines | Where-Object { $_ -match $pat }).Count
$rows.Add('    命中=' + $hit)
$rows.Add('  字段结构抽样（仅展示 ip 字段是否归一化，取末 6 行的时间/事件/ip 形状）：')
foreach ($l in ($lines | Select-Object -Last 6)) {
  if ($l -match '^(\S+ \S+) \| (\S+) \| (.*?) \| ip=(.*)$') { $rows.Add('    t=' + $matches[1] + '  tag=' + $matches[2] + '  evt=' + $matches[3] + '  iplen=' + $matches[4].Length + '  ipv6=' + ($matches[4] -match ':')) }
  else { $rows.Add('    <无法解析>') }
}
$rows -join "`r`n" | Set-Content -LiteralPath '<DEPLOY-ROOT>\G22-382B\EVIDENCE\01-gm-secret-state.txt' -Encoding utf8
