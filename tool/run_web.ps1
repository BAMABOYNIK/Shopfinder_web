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

foreach ($key in @('USE_R2','GEO_SHOPS','UNREAD_COUNTER')) {
  if ([Environment]::GetEnvironmentVariable($key) -eq 'true') { $argsList += "--dart-define=$key=true" }
}
if ($env:WEB_PUSH_VAPID_KEY) { $argsList += "--dart-define=FIREBASE_WEB_PUSH_VAPID_KEY=$($env:WEB_PUSH_VAPID_KEY)" }
& flutter @argsList
exit $LASTEXITCODE
