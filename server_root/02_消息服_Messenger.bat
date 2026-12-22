@echo off
title G22 - 02 Messenger (8002)
cd /d D:\g22\_newshop\server\MessengerServer
netstat -ano | findstr ":8002" | findstr "LISTENING" >nul
if not errorlevel 1 ( echo [SKIP] 8002 already listening & exit /b )
echo Starting MabiMessengerServer ...
start /b /affinity 1 /wait "MabiMessengerServer" "MabiMessengerServer.exe"
echo Messenger exited.