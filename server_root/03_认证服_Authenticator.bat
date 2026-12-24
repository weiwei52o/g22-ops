@echo off
title G22 - 03 Authenticator (15001)
cd /d D:\G22_CENTER\01_Server\Production\Authenticator
netstat -ano | findstr ":15001" | findstr "LISTENING" >nul
if not errorlevel 1 ( echo [SKIP] 15001 already listening & exit /b )
echo Starting Authenticator ...
start /b /affinity 1 /wait "Authenticator" "Authenticator_Console.exe"
echo Authenticator exited.