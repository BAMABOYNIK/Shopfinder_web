$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location $Root

& (Join-Path $Root "tool/configure_web.ps1")

& dart tool/sync_app_name.dart
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

flutter pub get
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$argsList = @("build", "web", "--release")
if ($env:FIREBASE_APP_CHECK_WEB_KEY) {
  $argsList += "--dart-define=FIREBASE_APP_CHECK_WEB_KEY=$($env:FIREBASE_APP_CHECK_WEB_KEY)"
}

& flutter @argsList
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Web build created at: $Root/build/web"
Write-Host "The generated build contains the browser Maps key by design. Deploy only to authorized HTTPS origins."
