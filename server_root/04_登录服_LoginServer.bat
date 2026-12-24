@echo off
title G22 - 04 LoginServer (21000)
cd /d D:\G22_CENTER\01_Server\Production\LoginServer64
netstat -ano | findstr ":21000" | findstr "LISTENING" >nul
if not errorlevel 1 ( echo [SKIP] 21000 already listening & exit /b )
echo Starting LoginServer2 ...
start /b /affinity 1 /wait "LoginServer2" "LoginServer2.exe" setting:"file://data/features.xml=Regular, China" sublocale:ServerGroup09
echo LoginServer exited.