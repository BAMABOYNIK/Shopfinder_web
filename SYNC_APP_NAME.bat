@echo off
setlocal DisableDelayedExpansion
cd /d "%~dp0"
where dart >nul 2>&1
if errorlevel 1 (
  echo Cannot find Dart. Dart is included in Flutter.
  echo Add your Flutter SDK's bin folder to PATH, then try again.
  pause
  exit /b 1
)
if "%~1"=="" (
  dart tool\sync_app_name.dart
) else (
  dart tool\sync_app_name.dart --name "%~1"
)
if errorlevel 1 (
  echo Failed to synchronize the app name. See the error above.
  pause
  exit /b 1
)
echo.
echo Completed. Rebuild the website and redeploy Firebase services if used.
pause
exit /b 0
