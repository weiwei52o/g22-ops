# G22-380 读 _gm_auth.log 末尾（管理员会话；只输出结构字段，不含任何口令）
param([int]$Tail = 20, [string]$Tag = 'baseline')
$ErrorActionPreference = 'Stop'
$f = '<JUNCTION-SERVER>\server_gmsecret\_gm_auth.log'
$Out = '<DEPLOY-ROOT>\G22-380\EVIDENCE'
if (-not (Test-Path -LiteralPath $Out)) { New-Item -ItemType Directory -Path $Out -Force | Out-Null }
$L = New-Object System.Collections.Generic.List[string]
$L.Add("G22-380 审计日志读取 tag=$Tag 时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$L.Add("IsAdmin=$([bool](([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)))")
if (-not (Test-Path -LiteralPath $f)) { $L.Add('MISSING: ' + $f) }
else {
  $fi = Get-Item -LiteralPath $f
  $all = [IO.File]::ReadAllLines($f, [Text.Encoding]::UTF8)
  $L.Add(("Length={0} B  mtime={1}  总行数={2}" -f $fi.Length, $fi.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'), $all.Count))
  $L.Add(("SHA256=" + (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash))
  $L.Add('---- 事件类型统计 ----')
  $all | ForEach-Object { $p = $_ -split "`t"; if ($p.Count -ge 1) { ($p[0] -replace ':.*', '') } } | Group-Object | Sort-Object Count -Descending | ForEach-Object { $L.Add(("  {0,-16} {1}" -f $_.Name, $_.Count)) }
  $L.Add("---- 末尾 $Tail 行（原样，字段：时间|事件|来源IP|页面|结果） ----")
  $from = [Math]::Max(0, $all.Count - $Tail)
  for ($i = $from; $i -lt $all.Count; $i++) { $L.Add(("  [{0,4}] {1}" -f ($i + 1), $all[$i])) }
  $L.Add('---- 口令泄露静态检查（日志内不得出现口令/凭据） ----')
  $pw = ''
  $passFile = '<JUNCTION-SERVER>\server_gmsecret\gm.pass'
  if (Test-Path -LiteralPath $passFile) { $pw = ([IO.File]::ReadAllText($passFile)).Trim() }
  if ($pw.Length -gt 0) {
    $hit = 0
    foreach ($ln in $all) { if ($ln.Contains($pw)) { $hit++ } }
    $L.Add("  含口令明文的行数 = $hit（期望 0）")
  } else { $L.Add('  gm.pass 不可读，跳过明文比对') }
  $L.Add("  含 'pass'/'pw=' 字样的行数 = " + (@($all | Where-Object { $_ -match '(?i)pass|pw=' }).Count) + "（期望 0）")
}
$txt = $L -join "`r`n"
[IO.File]::WriteAllText((Join-Path $Out ("07-authlog-$Tag.txt")), $txt, (New-Object Text.UTF8Encoding($false)))
$txt | Out-Host
