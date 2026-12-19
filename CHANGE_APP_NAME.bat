@echo off
setlocal DisableDelayedExpansion
cd /d "%~dp0"
echo ----------------------------------------------
echo CHANGE APP DISPLAY NAME (no Python required)
echo ----------------------------------------------
set /p "NEW_APP_NAME=Enter the new app name: "
if not defined NEW_APP_NAME (
  echo Name cannot be empty.
  pause
  exit /b 1
)
call "%~dp0SYNC_APP_NAME.bat" "%NEW_APP_NAME%"
exit /b %errorlevel%
