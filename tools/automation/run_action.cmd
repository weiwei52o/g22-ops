@echo off
setlocal
set "ACTION=%~1"
set "SKILL=C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1"
set "LOG=D:\G22_CENTER\03_Project_Memory\_logs\scheduler.log"
set "PS="
if exist "C:\Program Files\PowerShell\7\pwsh.exe" set "PS=C:\Program Files\PowerShell\7\pwsh.exe"
if not defined PS for /d %%D in ("C:\Users\youyou\AppData\Local\Doubao\User Data\sandbox_runtime\bases\*") do if not defined PS if exist "%%D\pwsh\pwsh.exe" set "PS=%%D\pwsh\pwsh.exe"
if not defined PS for /f "delims=" %%P in ('where pwsh 2^>nul') do if not defined PS set "PS=%%P"
if not defined PS (
  echo %DATE% %TIME% pwsh-not-found action=%ACTION% >> "%LOG%"
  exit /b 1
)
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%SKILL%" %ACTION%
exit /b %ERRORLEVEL%