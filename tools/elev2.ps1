"OK $(Get-Date -Format HH:mm:ss)" | Set-Content 'D:\G22_PROJECT_MEMORY\_logs\elev2.txt' -Encoding utf8
Import-Module WebAdministration
$s=Get-Website -Name 'web'
"PATH=$($s.PhysicalPath) STATE=$($s.State) POOL=$($s.ApplicationPool)" | Add-Content 'D:\G22_PROJECT_MEMORY\_logs\elev2.txt' -Encoding utf8
