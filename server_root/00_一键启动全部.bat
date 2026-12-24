@echo off
chcp 936 >nul
title G22 - 00 一键启动全部
powershell -NoProfile -ExecutionPolicy Bypass -File "D:\G22_CENTER\01_Server\Production\_start_all.ps1"
echo.
echo 全部完成。本窗口 10 秒后自动关闭，不需要按任意键。
timeout 10 >nul