#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

"$ROOT/tool/configure_web.sh"

dart tool/sync_app_name.dart
flutter pub get

BUILD_ARGS=(build web --release)
if [[ -n "${FIREBASE_APP_CHECK_WEB_KEY:-}" ]]; then
  BUILD_ARGS+=(--dart-define="FIREBASE_APP_CHECK_WEB_KEY=${FIREBASE_APP_CHECK_WEB_KEY}")
fi

flutter "${BUILD_ARGS[@]}"
echo "Web build created at: $ROOT/build/web"
echo "The generated build contains the browser Maps key by design. Deploy only to authorized HTTPS origins."
