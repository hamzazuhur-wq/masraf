# Masraf release & temp-host upload

Masraf = the Flutter app inside `baytna`: `C:/Users/hamza/AppData/devtools/baytna/`.

## APK artifacts (latest first)
- `build/app/outputs/flutter-apk/app-release.apk` — universal release, ~63MB (build 2026-09-11).
- `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` — 64-bit only, ~22MB (better for a modern phone).
- `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk` — old/32-bit, ~20MB.
- `build/app/outputs/flutter-apk/app-x86_64-release.apk` — emulator, ~23MB.
- `build/app/outputs/flutter-apk/app-debug.apk` — ~166MB debug, rarely worth sharing.

## Build
Use the project's helper: `tool/build_masraf_release.sh` (see also `MASRAF_BUGS.md`, `MASRAF_CONFIG.md`, `docs/masraf-ui-motion-plan.md`).

## Temp upload hosts (free, 100MB+)
- `file.io` — one-time download link, size limit ~2GB, expires after first download.
- `tmpfiles.org` — temp hosting, several GB allowed, files auto-deleted after ~60min.
- `gofile.io` — bigger storage, streaming, free tier ~no login needed.

Upload via `curl -F "file=@<apk>" ...` from the shell — faster and more reliable than the UI; then send Hamza the resulting download link on Telegram.
