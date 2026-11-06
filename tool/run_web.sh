#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
dart tool/sync_app_name.dart
"$ROOT/tool/configure_web.sh"

RUN_ARGS=(run -d chrome)
if [[ -n "${FIREBASE_APP_CHECK_WEB_KEY:-}" ]]; then
  RUN_ARGS+=(--dart-define="FIREBASE_APP_CHECK_WEB_KEY=${FIREBASE_APP_CHECK_WEB_KEY}")
fi

flutter "${RUN_ARGS[@]}"
