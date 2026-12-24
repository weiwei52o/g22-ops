@echo off
title G22 - 05 Coordinator (11110)
cd /d D:\G22_CENTER\01_Server\Production\Coordinator64
netstat -ano | findstr ":11110" | findstr "LISTENING" >nul
if not errorlevel 1 ( echo [SKIP] 11110 already listening & exit /b )
echo Starting Coordinator ...
start /b /affinity 1 /wait "Coordinator" "Coordinator.exe" setting:"file://data/features.xml=Regular, China"
echo Coordinator exited.