@echo off
title G22 - 08d NpcClient CH03
cd /d D:\G22_CENTER\01_Server\Production\NpcClient_ch3
echo Starting NpcClient CH03 (needs 21000 + 11022 up) ...
start "G22-NPC-CH3" /LOW /AFFINITY 1 ClientD.exe code:1215 logip:127.0.0.1 logport:21000 setting:"file://data/features.xml=Regular, China" render:no
echo NpcClient CH03 launched.
timeout 3 >nul
