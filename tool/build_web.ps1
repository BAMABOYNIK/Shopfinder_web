$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location $Root

if (($env:USE_R2 -eq 'true' -or $env:WEB_APP_CHECK_ON_DEMAND -eq 'true') -and
    [string]::IsNullOrWhiteSpace($env:FIREBASE_APP_CHECK_WEB_KEY)) {
  throw 'Set FIREBASE_APP_CHECK_WEB_KEY to your public Fraud Defense score-based site key before building.'
}

& (Join-Path $Root "tool/configure_web.ps1")

& dart tool/sync_app_name.dart
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

flutter pub get
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$argsList = @("build", "web", "--release")
if ($env:FIREBASE_APP_CHECK_WEB_KEY) {
  $argsList += "--dart-define=FIREBASE_APP_CHECK_WEB_KEY=$($env:FIREBASE_APP_CHECK_WEB_KEY)"
}

foreach ($key in @('USE_R2','GEO_SHOPS','UNREAD_COUNTER','WEB_APP_CHECK_ON_DEMAND')) {
  if ([Environment]::GetEnvironmentVariable($key) -eq 'true') { $argsList += "--dart-define=$key=true" }
}
if ($env:WEB_PUSH_VAPID_KEY) { $argsList += "--dart-define=FIREBASE_WEB_PUSH_VAPID_KEY=$($env:WEB_PUSH_VAPID_KEY)" }
& flutter @argsList
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Web build created at: $Root/build/web"
Write-Host "The generated build contains the browser Maps key by design. Deploy only to authorized HTTPS origins."
