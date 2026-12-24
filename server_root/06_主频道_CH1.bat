@echo off
title G22 - 06 CH01 (21020/11022)
cd /d D:\G22_CENTER\01_Server\Production\GameServer64_ch1
netstat -ano | findstr ":21020" | findstr "LISTENING" >nul
if not errorlevel 1 ( echo [SKIP] 21020 already listening - CH01 is up & exit /b )
echo Starting CH01. Self-check takes 3-8 min, no console output, do NOT kill it.
start "G22-CH01" /AFFINITY 18 "GameServer(x64).exe" setting:"file://data/features.xml=Regular, China"
echo CH01 launched in its own window.
timeout 3 >nul