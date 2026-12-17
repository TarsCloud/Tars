@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -NonInteractive -File "%~dp0run-tests.ps1"
set "rc=%ERRORLEVEL%"
echo Exit code: %rc%
if /i not "%~1"=="--ci" pause
exit /b %rc%
