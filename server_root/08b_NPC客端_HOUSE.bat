@echo off
title G22 - 08b NpcClient HOUSE
cd /d D:\G22_CENTER\01_Server\Production\NpcClient_house
echo Starting NpcClient HOUSE (needs 21000 + 11033 up) ...
start "G22-NPC-HOUSE" /LOW /AFFINITY 4 ClientD.exe code:1215 logip:127.0.0.1 logport:21000 setting:"file://data/features.xml=Regular, China" render:no
echo NpcClient HOUSE launched.
timeout 3 >nul