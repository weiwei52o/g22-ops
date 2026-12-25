# G22-382 只读快照：三页哈希 / ACL / state / 服务 / 三端 HEAD（不写生产）
$ErrorActionPreference = 'Stop'
$ev = '<DEPLOY-ROOT>\G22-382B\EVIDENCE'
$null = New-Item -ItemType Directory -Path $ev -Force
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('G22-382 生产中三页与安全资产只读快照  ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$gm = '<SERVER-ROOT>\wwwroot\web\gm'
foreach ($f in @('default.aspx', 'dl.aspx', 'dlzip.aspx')) {
  $p = Join-Path $gm $f; $it = Get-Item -LiteralPath $p
  $rows.Add(('  {0}  {1} B  {2}  mtime={3}' -f $f, $it.Length, (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash, $it.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))
}
$isAdmin = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$rows.Add('  IsAdmin=' + $isAdmin)
$rows.Add('  W3SVC=' + (Get-Service W3SVC).Status + '  WAS=' + (Get-Service WAS).Status + '  w3wp=' + ((Get-Process w3wp -ErrorAction SilentlyContinue | ForEach-Object { $_.Id }) -join ','))
$rows.Add('  --- appcmd 站点/应用池（只读）')
$appcmd = Join-Path $env:SystemRoot 'System32\inetsrv\appcmd.exe'
if (Test-Path $appcmd) {
  $rows.Add('  site:   ' + (& $appcmd list site 'mabinogi-web' 2>&1))
  $rows.Add('  app:    ' + (& $appcmd list app 'mabinogi-web/' 2>&1))
  $rows.Add('  siteLevel applicationDefaults.applicationPool = "' + (& $appcmd list site 'mabinogi-web' /text:applicationDefaults.applicationPool 2>&1) + '"（IIS 无此节点，恒为空——即 379 原断言缺陷根因）')
} else { $rows.Add('  appcmd 不存在') }
$rows.Add('  --- 页面 ACL（只读）')
foreach ($x in @($gm, (Join-Path $gm 'default.aspx'))) { $rows.Add('  [' + $x + ']'); (& icacls $x 2>&1) | ForEach-Object { $rows.Add('    ' + $_) } }
$rows -join "`r`n" | Set-Content -LiteralPath (Join-Path $ev '04-prod-snapshot.txt') -Encoding utf8
