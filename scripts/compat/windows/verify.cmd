@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -NonInteractive -File "%~dp0verify.ps1" > "%~dp0result.log" 2>&1
set "rc=%ERRORLEVEL%"
type "%~dp0result.log"
echo Exit code: %rc%
if /i not "%~1"=="--ci" pause
exit /b %rc%
