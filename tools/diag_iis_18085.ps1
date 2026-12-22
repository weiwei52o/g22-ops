$ErrorActionPreference='Continue'
$log='D:\G22_PROJECT_MEMORY\_logs\iis_18085_diag.txt'
"" | Set-Content -LiteralPath $log -Encoding utf8
function L($m){ ((Get-Date -Format 'HH:mm:ss') + '  ' + $m) | Add-Content -LiteralPath $log -Encoding utf8 }
Import-Module WebAdministration
L '--- 所有站点 ---'
foreach($s in Get-Website){
  L ("SITE " + $s.Name + " state=" + $s.State + " path=" + $s.PhysicalPath + " pool=" + $s.ApplicationPool)
  foreach($b in $s.Bindings.Collection){ L ("    bind " + $b.protocol + " " + $b.bindingInformation) }
}
L '--- 所有应用 ---'
foreach($a in Get-WebApplication){ L ("APP " + $a.Path + " -> " + $a.PhysicalPath + "  (site " + $a.ItemXPath + ")") }
L '--- 谁占 18085 ---'
$netsh = & netsh http show servicestate 2>&1 | Select-String -Pattern '18085' -Context 2,2
foreach($n in $netsh){ L ("NETSH " + ($n.ToString() -replace "`r`n",' | ')) }
L 'done'
