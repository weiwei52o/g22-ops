$ErrorActionPreference='Continue'
$log='D:\G22_PROJECT_MEMORY\_logs\iis_switch_to_g22.txt'
"" | Set-Content -LiteralPath $log -Encoding utf8
function L($m){ ((Get-Date -Format 'HH:mm:ss') + '  ' + $m) | Add-Content -LiteralPath $log -Encoding utf8 }
Import-Module WebAdministration
L ("before: mabinogi-web=" + (Get-Website -Name 'mabinogi-web').State + "  web=" + (Get-Website -Name 'web').State)
try{
  Stop-Website -Name 'mabinogi-web'
  L ("mabinogi-web now=" + (Get-Website -Name 'mabinogi-web').State)
}catch{ L ("stop g20 err: " + $_.Exception.Message) }
try{ Restart-WebAppPool -Name 'G22Web' }catch{ L ("pool err: " + $_.Exception.Message) }
try{
  Start-Website -Name 'web'
  L ("web now=" + (Get-Website -Name 'web').State)
}catch{ L ("start g22 err: " + $_.Exception.Message) }
Start-Sleep 4
try{
  $r=Invoke-WebRequest -Uri 'http://127.0.0.1:18085/Launcher/version.txt' -TimeoutSec 8 -UseBasicParsing
  L ("http version.txt=[" + ($r.Content -replace '\s','') + "]")
}catch{ L ("http ver err: " + $_.Exception.Message) }
try{
  $r2=Invoke-WebRequest -Uri 'http://127.0.0.1:18085/Launcher/files.txt' -TimeoutSec 10 -UseBasicParsing
  $head=($r2.Content -split "`n")[0..3] -join ' | '
  L ("http files.txt len=" + $r2.RawContentLength + "  head=" + $head)
}catch{ L ("http files err: " + $_.Exception.Message) }
try{
  $r3=Invoke-WebRequest -Uri 'http://127.0.0.1:18085/updates/ijlxx.ini' -TimeoutSec 10 -UseBasicParsing
  L ("http updates/ijlxx.ini len=" + $r3.RawContentLength)
}catch{ L ("http updates err: " + $_.Exception.Message) }
L 'done'
