@echo off
cd /d "D:\g22\_newshop\server\RCSWork(Server)"
"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\installutil.exe" /Install "D:\g22\_newshop\server\RCSWork(Server)\RCServerService.exe" > "D:\g22\_tools\rcs_install.log" 2>&1
cd /d "D:\g22\_newshop\server\RCSWork(Client)"
"C:\Windows\Microsoft.NET\Framework64\v4.0.30319\installutil.exe" /Install "D:\g22\_newshop\server\RCSWork(Client)\RCClientService.exe" >> "D:\g22\_tools\rcs_install.log" 2>&1
sc query type= service state= all | findstr /i "RC" >> "D:\g22\_tools\rcs_install.log" 2>&1
echo DONE >> "D:\g22\_tools\rcs_install.log"
