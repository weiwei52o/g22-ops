@echo off
chcp 936 >nul
title G22 - 99 °ó¶¨CPUºËÐÄ
cd /d D:\G22_CENTER\01_Server\Production
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\G22_CENTER\01_Server\Production\_bind_affinity.ps1"
echo.