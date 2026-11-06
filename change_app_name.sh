#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ $# -gt 1 ]]; then
  echo 'Usage: ./change_app_name.sh ["New App Name"]' >&2
  exit 1
elif [[ $# -eq 1 ]]; then
  dart tool/sync_app_name.dart --name "$1"
else
  dart tool/sync_app_name.dart
fi
