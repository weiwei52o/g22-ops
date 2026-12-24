@echo off
title G22 - 07 HOUSE (11031/11033)
cd /d D:\G22_CENTER\01_Server\Production\GameServer64_house
netstat -ano | findstr ":11031" | findstr "LISTENING" >nul
if not errorlevel 1 ( echo [SKIP] 11031 already listening - HOUSE is up & exit /b )
echo Starting HOUSE. Self-check takes 3-8 min, do NOT kill it.
start "G22-HOUSE" /AFFINITY 20 "GameServer(x64).exe" setting:"file://data/features.xml=Regular, China"
echo HOUSE launched in its own window.
timeout 3 >nul