$ErrorActionPreference='Continue'
$log='D:\G22_PROJECT_MEMORY\_logs\iis_fix_webroot.txt'
"" | Set-Content -LiteralPath $log -Encoding utf8
function L($m){ ((Get-Date -Format 'HH:mm:ss') + '  ' + $m) | Add-Content -LiteralPath $log -Encoding utf8 }
L ("start  admin=" + ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
$target='D:\g22\_newshop\server\wwwroot\web'
L ("target exists=" + (Test-Path $target))
try{
  Import-Module WebAdministration -ErrorAction Stop
  L ("old path=" + (Get-Website -Name 'web').PhysicalPath)
  Set-ItemProperty -Path 'IIS:\Sites\web' -Name physicalPath -Value $target
  L ("new path=" + (Get-Website -Name 'web').PhysicalPath)
  try{ Restart-WebAppPool -Name 'G22Web'; L 'apppool restarted' }catch{ L ("apppool err: " + $_.Exception.Message) }
  Stop-Website -Name 'web'; Start-Sleep 2; Start-Website -Name 'web'
  L ("state=" + (Get-Website -Name 'web').State)
}catch{ L ("ERR: " + $_.Exception.Message) }
Start-Sleep 3
try{
  $r=Invoke-WebRequest -Uri 'http://127.0.0.1:18085/Launcher/version.txt' -TimeoutSec 8 -UseBasicParsing
  L ("http version.txt=" + ($r.Content -replace '\s',''))
}catch{ L ("http err: " + $_.Exception.Message) }
L 'done'
