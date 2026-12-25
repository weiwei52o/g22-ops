$ErrorActionPreference = 'Stop'
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('G22-381 生产零写入核对（只读）  时间=' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$rows.Add('IsAdmin=' + (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
$gm = '<SERVER-ROOT>\wwwroot\web\gm'
foreach ($f in @('default.aspx','dl.aspx','dlzip.aspx')) {
  $p = Join-Path $gm $f
  $it = Get-Item -LiteralPath $p
  $rows.Add(('  {0}  {1} B  {2}  mtime={3}' -f $f, $it.Length, (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash, $it.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))
}
$st = '<JUNCTION-SERVER>\server_gmsecret\_gmfail\state.tsv'
$it2 = Get-Item -LiteralPath $st
$rows.Add('  state.tsv  ' + $it2.Length + ' B  mtime=' + $it2.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') + '  sha256=' + (Get-FileHash -LiteralPath $st -Algorithm SHA256).Hash)
$log = '<JUNCTION-SERVER>\server_gmsecret\_gm_auth.log'
$li = Get-Item -LiteralPath $log
$rows.Add('  _gm_auth.log  ' + $li.Length + ' B  行数=' + ([IO.File]::ReadAllLines($log)).Count + '  mtime=' + $li.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('  _gmfail ACL:')
(& icacls (Join-Path $gm '..\..\..\..\..\..\..\g22\_newshop\server\server_gmsecret\_gmfail') 2>&1) | ForEach-Object { $rows.Add('    ' + $_) }
$rows.Add('  W3SVC=' + (Get-Service W3SVC).Status + '  WAS=' + (Get-Service WAS).Status)
$rows.Add('  w3wp=' + ((Get-Process w3wp -ErrorAction SilentlyContinue | ForEach-Object { $_.Id }) -join ','))
$rows -join "`r`n" | Set-Content -LiteralPath '<DEPLOY-ROOT>\G22-381R\EVIDENCE\04-production-untouched.txt' -Encoding utf8
