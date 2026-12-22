@echo off
chcp 936 >nul
title G22 - CH01 progress monitor
echo Opening progress window...
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\g22\_tools\watch_ch01.ps1"