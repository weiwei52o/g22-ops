$ErrorActionPreference='Continue'
$log='D:\G22_PROJECT_MEMORY\_logs\iis5.txt'
"" | Set-Content -LiteralPath $log -Encoding utf8
function L($m){ $m | Add-Content -LiteralPath $log -Encoding utf8 }
Import-Module WebAdministration
$root='D:\g22\_newshop\server\wwwroot\web'
L "--- current apps ---"
foreach($a in (Get-WebApplication -Site 'web')){
  L ("APP " + $a.path + " -> " + $a.physicalPath)
}
foreach($n in 'Register','Guild','GuildList','bin','webshop','webshopVIP','ShopAdvertise'){
  $dir=Join-Path $root $n
  if(-not (Test-Path $dir)){ L "skip $n (no dir)"; continue }
  $exists = Get-WebApplication -Site 'web' -Name $n -ErrorAction SilentlyContinue
  if($exists){
    Set-ItemProperty -Path ("IIS:\Sites\web\" + $n) -Name physicalPath -Value $dir
    L "updated /$n -> $dir"
  } else {
    New-WebApplication -Site 'web' -Name $n -PhysicalPath $dir -ApplicationPool 'G22Web' -Force
    L "created /$n -> $dir"
  }
}
L "--- after ---"
foreach($a in (Get-WebApplication -Site 'web')){
  L ("APP " + $a.path + " -> " + $a.physicalPath)
}
Restart-WebAppPool -Name 'G22Web'
Stop-Website -Name 'web'; Start-Sleep 2; Start-Website -Name 'web'
L ("state=" + (Get-Website -Name 'web').State)
L "done"
