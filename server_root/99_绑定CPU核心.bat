@echo off
chcp 936 >nul
title G22 - 99 °ó¶¨CPUºËÐÄ
cd /d D:\g22\_newshop\server
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\g22\_newshop\server\_bind_affinity.ps1"
echo.