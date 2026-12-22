@echo off
chcp 936 >nul
cd /d D:\g22\_newshop\server\GameServer64_ch1
"GameServer(x64).exe" setting:"file://data/features.xml=Regular, China" sublocale:ServerGroup09
pause
