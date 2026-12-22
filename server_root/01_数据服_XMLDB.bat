@echo off
title G22 - 01 XMLDB (13001)
cd /d D:\g22\_newshop\server\DB_XMLServer
netstat -ano | findstr ":13001" | findstr "LISTENING" >nul
if not errorlevel 1 ( echo [SKIP] 13001 already listening & exit /b )
echo Starting XMLDB ... (keep this window open)
start /b /affinity 1 /wait "XMLDB" "XMLDB.exe"
echo XMLDB exited.