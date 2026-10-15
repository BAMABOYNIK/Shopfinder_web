@echo off
setlocal
cd /d "%~dp0"
where firebase >nul 2>nul
if errorlevel 1 (
  echo Firebase CLI was not found. Installing it now...
  call npm install -g firebase-tools
  if errorlevel 1 goto :error
)
call firebase login
if errorlevel 1 goto :error
call firebase deploy --only hosting:shopfinder
if errorlevel 1 goto :error
echo.
echo ShopFinder legal pages deployed: https://shopfinder.web.app
pause
exit /b 0
:error
echo.
echo Deployment did not finish. Review the message above.
pause
exit /b 1
