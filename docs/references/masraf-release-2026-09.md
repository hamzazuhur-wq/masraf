# Masraf release reference

## Stable project facts

- Flutter Android project: `C:/Users/hamza/AppData/devtools/baytna`
- Supabase URL is injected with `SUPABASE_URL`; publishable key is injected with `SUPABASE_PUBLISHABLE_KEY`.
- Login callback: `io.baytna.app://login-callback/`
- Widget deep link: `io.baytna.app://add-tx`
- Build script: `tool/build_masraf_release.sh`
- Release output: `build/app/outputs/flutter-apk/app-release.apk`

## Verified release procedure

1. Review `MASRAF_CONFIG.md` and `lib/core/supabase_config.dart`; do not print the key.
2. Run `flutter analyze lib` separately from the full project check so old test failures cannot hide build results.
3. Run `bash tool/build_masraf_release.sh`.
4. Confirm the script reports the APK path, byte size, hash, and intended Supabase URL inside the APK.
5. Upload the exact APK, download the response, and verify the downloaded byte size and first two bytes (`PK`).
6. Only then send the URL.

## Runtime acceptance still required

Static/build verification cannot prove:

- Widget opens Add Transaction directly on cold and warm start.
- Android share opens Add Transaction with the attachment prefilled.
- Existing login/session survives update-over-install.
- Private receipt files open through a fresh signed URL.

Those require an Android device test. Keep the report explicit rather than claiming 100% completion from compilation alone.
