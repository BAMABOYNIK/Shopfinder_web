# shopfinder

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Secure Web / Maps configuration

For the current secure Web and Android API-key setup, read:

- `SECURE_API_SETUP.md`
- `WEB_DEPLOYMENT.md`
- `SECURITY_CHANGES_2026-10-07.md`

Do not hard-code a production Web Maps key into tracked source. Use
`WEB_MAPS_API_KEY` with the provided `tool/configure_web.*` / `tool/build_web.*`
helpers. Android should use the separate `MAPS_API_KEY`.

### Quick Web start

Linux/macOS:

```bash
export WEB_MAPS_API_KEY='YOUR_DEDICATED_WEB_MAPS_KEY'
./tool/run_web.sh
# Release build: ./tool/build_web.sh
```

Windows PowerShell:

```powershell
$env:WEB_MAPS_API_KEY="YOUR_DEDICATED_WEB_MAPS_KEY"
.\tool\run_web.ps1
# Release build: .\tool\build_web.ps1
```

The generated `web/shopfinder_config.js` is intentionally absent from the ZIP.
The helpers require the Maps environment variable and regenerate this file before
running Flutter. They do not automatically read `.env` files.
