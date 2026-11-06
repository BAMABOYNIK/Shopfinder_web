$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location $Root

& dart tool/sync_app_name.dart
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

& (Join-Path $Root "tool/configure_web.ps1")

$argsList = @("run", "-d", "chrome")
if ($env:FIREBASE_APP_CHECK_WEB_KEY) {
  $argsList += "--dart-define=FIREBASE_APP_CHECK_WEB_KEY=$($env:FIREBASE_APP_CHECK_WEB_KEY)"
}

& flutter @argsList
exit $LASTEXITCODE
