@echo off
title G22 - 04 Auction (11700) - WILL POP 811 DIALOGS
cd /d D:\G22_CENTER\01_Server\Production\AuctionServer
netstat -ano | findstr ":11700" | findstr "LISTENING" >nul
if not errorlevel 1 ( echo [SKIP] 11700 already listening & exit /b )
echo Starting Auction. Expect "unknown feature type : 811" dialogs - click OK, the process continues.
start "G22-Auction" /AFFINITY 1 /WAIT "Auction.exe" setting:"file://data/features.xml=Regular, China"
echo Auction exited.