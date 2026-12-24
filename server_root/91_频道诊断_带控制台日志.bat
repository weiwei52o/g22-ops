@echo off
cd /d "%~dp0"
start "G22-CH01-DIAG" /AFFINITY 18 /wait cmd /c "%~dp093_diag_inner.bat"
echo.
echo ==== ¿ØÖÆÌ¨Êä³ö ====
type "D:\G22_CENTER\01_Server\Production\_logs\ch1_console.log"
echo.