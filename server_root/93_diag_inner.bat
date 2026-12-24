@echo off
cd /d "D:\G22_CENTER\01_Server\Production\GameServer64_ch1"
"GameServer(x64).exe" setting:"file://data/features.xml=Regular, China" > "D:\G22_CENTER\01_Server\Production\_logs\ch1_console.log" 2>&1
echo [EXIT %ERRORLEVEL%] >> "D:\G22_CENTER\01_Server\Production\_logs\ch1_console.log"
