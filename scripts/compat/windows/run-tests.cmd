@echo off
setlocal
cd /d "%~dp0"
"%~dp0tarscpp\runner.exe" %*
set "rc=%ERRORLEVEL%"
echo Exit code: %rc%
if /i not "%~1"=="--ci" pause
exit /b %rc%
