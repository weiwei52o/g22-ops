try{
"ADMIN=$(whoami)" | Set-Content 'D:\G22_PROJECT_MEMORY\_logs\elev_test.txt' -Encoding utf8
Import-Module WebAdministration
(Get-Website -Name 'web').PhysicalPath | Add-Content 'D:\G22_PROJECT_MEMORY\_logs\elev_test.txt' -Encoding utf8
}catch{ "ERR: $_" | Add-Content 'D:\G22_PROJECT_MEMORY\_logs\elev_test.txt' -Encoding utf8 }
