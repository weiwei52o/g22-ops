@echo off
title G22 - 08c NpcClient CH02
cd /d D:\G22_CENTER\01_Server\Production\NpcClient_ch2
echo Starting NpcClient CH02 (needs 21000 + 11022 up) ...
start "G22-NPC-CH2" /LOW /AFFINITY 4 ClientD.exe code:1215 logip:127.0.0.1 logport:21000 setting:"file://data/features.xml=Regular, China" render:no
echo NpcClient CH02 launched.
timeout 3 >nul
