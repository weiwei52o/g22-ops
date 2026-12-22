@echo off
cd /d "D:\g22\_newshop\server\GameServer64_ch1"
"GameServer(x64).exe" setting:"file://data/features.xml=Regular, China" > "D:\g22\_logs\ch1_console.log" 2>&1
echo [EXIT %ERRORLEVEL%] >> "D:\g22\_logs\ch1_console.log"
