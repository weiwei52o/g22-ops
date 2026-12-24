@echo off
chcp 65001 >nul
rem G22 ?????????????????
"C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "D:\g22\_tools\g22_db_backup.ps1" >> "D:\g22\_backup\backup_cron.log" 2>&1
exit /b %ERRORLEVEL%