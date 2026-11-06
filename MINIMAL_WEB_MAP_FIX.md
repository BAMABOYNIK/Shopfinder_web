# Web Maps environment configuration

This package uses the intended environment-variable configuration path:

`WEB_MAPS_API_KEY` -> `tool/configure_web.*` -> generated
`web/shopfinder_config.js` -> `web/index.html` -> Google Maps JavaScript API.

- Removed the previously bundled hardcoded Maps configuration.
- Restored `/web/shopfinder_config.js` in `.gitignore`.
- The build/run helpers generate config from the current environment before Flutter runs.
- Missing, empty or malformed Maps keys fail configuration; no Firebase-key fallback is used.
- `WEB_PUSH_VAPID_KEY` remains optional.
- Bash helpers are executable; both configuration generators validate URL-safe key values.

## Run or build

Linux/macOS:

```bash
export WEB_MAPS_API_KEY='YOUR_DEDICATED_WEB_MAPS_KEY'
./tool/run_web.sh
# Or create a release build:
./tool/build_web.sh
```

Windows PowerShell:

```powershell
$env:WEB_MAPS_API_KEY="YOUR_DEDICATED_WEB_MAPS_KEY"
.\tool\run_web.ps1
# Or create a release build:
.\tool\build_web.ps1
```

Use `WEB_DEPLOYMENT.md` for setup/deployment details. A plain `flutter run` or
`flutter build web` does not read shell environment variables into HTML; use the
helpers or run `tool/configure_web.*` first. Regenerate after changing the key.
The generated file is intentionally absent from this source ZIP.

If your existing repository already tracks the old config, run once:

```bash
git rm --cached --ignore-unmatch web/shopfinder_config.js
```

The location permission/startup flow and Firebase client configuration are unchanged.
