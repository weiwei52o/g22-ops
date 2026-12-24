@echo off
title G22 - 08 NpcClient CH01
cd /d D:\G22_CENTER\01_Server\Production\NpcClient_ch1
echo Starting NpcClient CH01 (needs 21000 + 11022 up) ...
start "G22-NPC" /LOW /AFFINITY 2 ClientD.exe code:1215 logip:127.0.0.1 logport:21000 setting:"file://data/features.xml=Regular, China" render:no
echo NpcClient launched.
timeout 3 >nul