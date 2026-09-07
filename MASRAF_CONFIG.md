# Masraf — Required Configuration

## Project
- App/project name: Masraf
- Local project path: `C:\Users\hamza\AppData\devtools\baytna`
- Supabase project URL:
  `https://ufnquuuurwjyiacripoe.supabase.co`

## Supabase application configuration
- URL compile-time variable: `SUPABASE_URL`
- Publishable key compile-time variable: `SUPABASE_PUBLISHABLE_KEY`
- The publishable key is intentionally not duplicated in this documentation file. Keep it in a private local secret store or pass it through the build command.

## Required APK build command
Run from the project directory with Android Studio JBR selected as Java:

```text
flutter build apk --release --dart-define=SUPABASE_URL=https://ufnquuuurwjyiacripoe.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=<PUBLISHABLE_KEY>
```

Known local tool paths:
- Flutter: `C:\Users\hamza\AppData\devtools\flutter\bin`
- Java: `C:\Program Files\Android\Android Studio\jbr`

## Authentication — do not change without explicit approval
- Google OAuth callback:
  `https://ufnquuuurwjyiacripoe.supabase.co/auth/v1/callback`
- App redirect/deep link:
  `io.baytna.app://login-callback/`
- Widget deep link:
  `io.baytna.app://add-tx`
- Auth methods: Google OAuth and Email OTP.
- Session restoration must use the saved Supabase `currentSession` before showing the login screen.

## Database objects required by the app
- Tables: `workspaces`, `workspace_members`, `categories`, `transactions`, `notifications`
- RPCs: `create_workspace(p_name)`, `list_my_workspaces()`, `join_via_invite(p_code)`
- Helper: `is_member(ws)`
- Trigger functions: `on_workspace_created()`, `check_budget_and_notify()`
- Storage bucket: `receipts` (private)

## SQL dependency order
1. Extension `pgcrypto`
2. Enum types
3. Tables in this order: `workspaces` → `workspace_members` → `categories` → `transactions` → `notifications`
4. Indexes
5. Functions/RPCs
6. RLS enablement and policies
7. Trigger functions and triggers
8. Storage bucket and policies
9. `NOTIFY pgrst, 'reload schema';`

## Authentication and session rules

- Supabase Auth stores the active session locally on the device.
- Uninstalling the Android app deletes the local session; this is expected and requires login again.
- Updating over the existing installation should preserve local session data when `applicationId` and signing remain unchanged.
- Never change these during normal builds:
  - Google OAuth callback: `https://ufnquuuurwjyiacripoe.supabase.co/auth/v1/callback`
  - App redirect: `io.baytna.app://login-callback/`
  - Widget deep link: `io.baytna.app://add-tx`
- Build every release with `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` dart-defines.
- Test update-over-existing-installation before uninstalling anything.

- Use the fixed build script: `tool/build_masraf_release.sh`.
- The script injects both dart-defines, uses Android Studio JBR, builds release APK, checks that the APK exists, checks its size, verifies the Masraf Supabase URL inside the APK, and prints SHA-256.
- Do not build a release APK with plain `flutter build apk --release`; that can produce a binary missing the required project configuration.

## Release checklist
- [ ] Confirm URL is `ufnquuuurwjyiacripoe.supabase.co`.
- [ ] Pass `SUPABASE_PUBLISHABLE_KEY` through a private build variable.
- [ ] Run `flutter analyze`.
- [ ] Build release APK.
- [ ] Check APK exists and is a real Android package.
- [ ] Record byte size and SHA-256.
- [ ] Confirm APK contains the new Supabase URL.
- [ ] Upload only to a service that returns the actual APK.
- [ ] Download the uploaded file and compare size/hash or at minimum verify `PK` and non-HTML content.
- [ ] Never send a link whose response is HTML or `Content-Length: 0`.

## Secrets policy
Do not store Google Client Secret, passwords, OTP codes, service-role keys, or private access tokens in this repository. The Supabase publishable key is supplied at build time from a private local source.
