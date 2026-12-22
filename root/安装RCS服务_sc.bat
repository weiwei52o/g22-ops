@echo off
set LOG=D:\g22\_tools\rcs_sc.log
echo ==== %DATE% %TIME% > %LOG%
sc create RCServer binPath= "D:\g22\_newshop\server\RCSWork(Server)\RCServerService.exe" start= auto DisplayName= "RCS Remote Control Server" >> %LOG% 2>&1
sc create RCClient binPath= "D:\g22\_newshop\server\RCSWork(Client)\RCClientService.exe" start= auto DisplayName= "RCS Remote Control Client" >> %LOG% 2>&1
sc start RCServer >> %LOG% 2>&1
sc start RCClient >> %LOG% 2>&1
sc query RCServer >> %LOG% 2>&1
sc query RCClient >> %LOG% 2>&1
echo DONE >> %LOG%
