@echo off
title G22 - 05b Shop (Redis 8379 + CashShop 7189)
echo === G22 CashShop Components ===

cd /d D:\G22_CENTER\01_Server\Production\Redis-x64-3.2.100
netstat -ano | findstr ":8379" | findstr "LISTENING" >nul
if not errorlevel 1 ( echo [SKIP] Redis 8379 already listening ) else (
  echo Starting Redis ...
  start /min "G22-Redis" redis-server.exe redis.conf >nul 2>&1
  timeout /t 2 >nul
)

cd /d D:\G22_CENTER\01_Server\Production\publish
netstat -ano | findstr ":7189" | findstr "LISTENING" >nul
if not errorlevel 1 ( echo [SKIP] CashShop 7189 already listening ) else (
  echo Starting CashShop ...
  start /min "G22-CashShop" MabinogiCashShop.exe >nul 2>&1
  timeout /t 3 >nul
)

echo.
echo Shop backend : http://rd.343499.xyz:7189/
echo Player web   : http://rd.343499.xyz:18085/webshop/Login.aspx
echo.
echo Window can be closed. To stop, run 09_StopAll.bat
echo.
echo Press any key to close this window ...
pause >nul