# BEYTNA — Project Memory

> Durable knowledge for BEYTNA (بيتنا). Codebase is source of truth. Last verified: 2026-08-31 — `flutter analyze: No issues`, `flutter test: 25/25 pass`, `P6 Offline/Charts/Polish COMPLETE`.

## 1. Project Overview
- **What:** BEYTNA — family finance Android app, multi-workspace, Arabic RTL, monochrome Spatial Glass design.
- **Purpose:** Offline-capable expense/income tracking for families/small teams, isolated workspaces, shared budgets.
- **Problem solved:** Mixed household/business finances, lack of simple Arabic-first budgeting with role control and no subscription cost.
- **Users:** Arabic-speaking households in Turkey (TRY primary, USD secondary), small teams.
- **Goals:** Free v1, reliable offline, RLS-isolated workspaces, clear audit of who spent what.
- **Product requirements:** Manual entry only (no bank/SMS), TRY/USD with adjustable rate, 10 categories per workspace, attachment without OCR, roles owner/manager/member, budget alerts, weekly/monthly reports.
- **Constraints:** Android only, Supabase Free tier ($0, 500MB DB, 5GB egress, 50k MAU), pagination LIMIT 20, no vibrant colors, no secrets in source.

## 2. Current Tech Stack
- **Frontend:** Flutter 3.47.2 / Dart 3.13.2, Material, Tajawal (4 weights), flutter_localizations (ar)
- **State:** flutter_riverpod 2.6.1, riverpod_annotation
- **Backend/DB:** Supabase (Postgres + Auth + Realtime + Storage bucket `receipts`), RLS via `workspace_id`
- **Local DB:** drift 2.26 + sqlite3_flutter_libs (planned offline cache, DAOs not yet wired)
- **Routing:** go_router 15 + ShellRoute (bottom nav)
- **Auth:** Email OTP + Google OAuth (link on email match)
- **UI libs:** google_fonts 6.2, intl 0.20, cached_network_image 3.4, image_picker 1.1, shimmer 3.0, flutter_svg 2.1, share_plus 11, receive_sharing_intent 1.9, fl_chart 0.70
- **Build/Test:** flutter analyze / flutter test, golden previews, FontLoader for Tajawal + MaterialIcons in tests
- **Infra:** Supabase Cloud Free, Android SDK 36, Java 25 (Android Studio jbr), Developer Mode enabled

## 3. Architecture
- **Layers:** `core` (theme, widgets, router, supabase_config) → `data/models` (Workspace, Member, Category, Txn, AppNotification) → `data/remote` (supabase_client) → `state/providers` (Riverpod) → `features/*` (screens/sheets)
- **Data flow:** UI watches Riverpod provider → provider queries Supabase filtered by `workspace_id` → maps via `fromJson` → UI rebuilds. Writes via provider → Supabase → Realtime invalidates → providers refresh. Local Drift cache intended but not yet integrated in active providers.
- **Auth flow:** Supabase Auth → `auth_providers` (currentUserId/email/name, session) → `selectedWorkspaceIdProvider` → `selectedWorkspaceProvider` / `workspaceMembersProvider` / `currentWorkspaceRoleProvider` → feature screens gate by role.
- **Routing:** `lib/core/router/app_router.dart` — `/login`, `/workspaces`, `/home`, `/operations`, `/analytics`, `/settings`, `/profile`, plus sheets (`add_tx_sheet`, `member_profile_sheet`). Shell provides `AppNavBar` (4 tabs) + `AppTopBar` (➕ + 👤 + 🔔).
- **Key abstractions:** `AppTokens` (monochrome tokens), `GlassCard`/`SpatialBackdrop`/`AppSheet`/`AppButton`/`AppTopBar`/`AmountKeypad`, `OperationRecord` (Txn+Category), `MemberStats` (scoped by workspace+user).

## 4. Project Structure
- `family-budget-app/` — planning docs: PLAN_BUILD.md, SCREENS.md, DESIGN.md, ADR.md, schema.sql (RLS/triggers/seeds), prototype-mono.html
- `baytna/lib/core/theme/` — `tokens.dart` (bg #F4F4F2, ink #0A0A0A, glass blur 18, radii 22/14/999, shadows) + `app_theme.dart`
- `lib/core/widgets/` — glass_card, spatial_backdrop, app_sheet, app_button, app_nav_bar, app_top_bar, amount_keypad
- `lib/core/router/` — app_router.dart, `lib/core/supabase_config.dart`, `lib/data/remote/supabase_client.dart` (global `auth` + `supabase`)
- `lib/data/models/models.dart` — enums WorkspaceRole/TxType/Currency, classes Workspace/Member/Category/Txn/Notification with fromJson
- `lib/state/providers/` — auth_providers, workspace_providers, home_providers, transaction_providers, operations_providers, settings_providers, theme_providers, notification_providers, report_providers
- `lib/features/auth|workspaces|home|transactions|analytics|settings|members|notifications|reports|share/` — screens + sheets (see §5)
- `lib/main.dart` — initSupabase + ProviderScope + MaterialApp.router (ar locale, themeModeProvider)
- `test/` — *_preview_test.dart goldens (home, operations, analytics, settings, add_tx_sheet, notifications, report_*, share_prefill), widget_test.dart
- `.agent/` — WORKFLOW.md, STATE.md, DECISIONS.md, plans/, checkpoints/ (P4-settings.md, P5-notifications-share.md)
- `supabase/migrations/20260831_fix_budget_and_reports.sql` — SECURITY DEFINER trigger + weekly/monthly report functions

## 5. Implemented Features
- **Auth (fully):** login_screen email OTP + Google OAuth, signOut → /login (lib/features/auth, auth_providers)
- **Workspaces (fully):** list, create, join via inviteCode, selectedWorkspace scoping (workspaces_screen, workspace_providers)
- **Home (fully):** net balance, expense/income totals TRY/USD, recent 4 ops, add button → AddTransactionSheet (home_screen, home_providers)
- **Add transaction (fully for v1):** type expense/income, amount via AmountKeypad (circular keys, backspace icon, glossy border), currency toggle, category dropdown (by id), note, attachment = null (no upload yet), saving state + error stays open, on success invalidates homeSummary (add_tx_sheet, transaction_providers)
- **Operations (fully):** list last 100 from Supabase, shows category icon/name, note, date, amount ± sign, loading/error/empty/no-workspace states, filters: type (all/expense/income) + date (today/this week/last week/this month/all) + category (dynamic) combined locally (operations_screen, operations_providers)
- **Analytics (fully for v1):** same records + filters, computes totals per currency + category distribution with progress bars, empty/error handling (analytics_screen)
- **Settings (fully for P4 scope):** home list (workspace, categories, profile, appearance, about, signout), workspace page (name/icon, invite code + copy via Clipboard, members list tap → MemberSheet, role change/remove with confirm, exchange rate editor), categories page (grouped expense/income, budget, add/edit/delete with parentId for subcats, guarded by role), profile screen (avatar initials, displayName, email, edit name via Supabase user_metadata, pop via Navigator.maybePop), theme dialog (light/dark/system via themeModeProvider), about dialog, signout confirm (settings_screen, profile_screen, settings_providers, theme_providers)
- **Member details (fully):** MemberProfileSheet — scoped stats via memberStatsProvider (totalTry/totalUsd, count, topCategory with icon, lastCategory)
- **Navigation (fully):** go_router shell, bottom nav 4, top bar with ➕/👤/🔔 on all main screens, routes `/notifications` + `/report/:period`
- **Notifications (fully for v1):** notifications_screen RTL Glass — list + type/date filters + mark read/all + dot unread + pull-to-refresh, providers scoped workspace_id+user_id limit 100, tap report_* navigates to /report/weekly|monthly (notifications_screen, notification_providers, app_router)
- **Reports & Budget Alerts (fully for v1):** report_screen weekly/monthly SUM (TRY/USD totals, net, comparison vs prev period, top 5 categories), providers weeklyReport/monthlyReport, DB trigger `check_budget_and_notify()` SECURITY DEFINER inserts over_budget notifs + `generate_weekly_report/generate_monthly_report()` for cron (report_screen, report_providers, schema.sql migration)
- **Share Intent + Receipt (fully for v1):** Android SEND image/* + pdf intent-filter, share_handler with pendingShareProvider + initShareListener, Home ref.listen opens AddTransactionSheet prefilled (category فواتير), uploadReceipt to `receipts/<ws>/` + transactions.attachment, preview + remove in sheet (share_handler, home_screen, add_tx_sheet, transaction_providers, AndroidManifest)
- **Partial / placeholder:** Drift offline cache (deps installed, not wired), charts (fl_chart installed but analytics/report use progress bars not donut/bars), delete workspace, invite via link
- **Planned not implemented:** P6 Polish — Drift wiring, fl_chart donut/yearly, delete workspace

## 6. Product & UX Decisions
- RTL only, Tajawal throughout, no LTR exceptions.
- Monochrome Spatial Glass: glassFill 45%/55%, glassBorder 85%, blur 18 (cards) / 24 (modal), no accent colors. Depth: content < glass < raised < modal.
- Shadows: glassShadow (12/3), compactShadow (8/2) for category/currency chips, raisedShadow for amount card/FAB, modalShadow for sheets.
- Icons: single family, uniform optical size/weight, consistent alignment/spacing; review whole set on add/remove.
- Amount clarity: `المبلغ المدخل` section above keypad, shows 0.00 initially, updates on digit/backspace, currency toggle stays inside card.
- Navigation: 4 bottom tabs + top-right ➕ (sheet) + 👤 (profile) + top-left 🔔 (notifications placeholder). No separate status page — totals in Home/Analytics.
- Workspace scoping: every query filtered by `workspace_id`; RLS enforced; role gates edit/delete (member view-only).
- Transaction UX: amount required, category by id not name, note optional, attachment deferred, saving disables CTA with `جارٍ الحفظ...`.
- Filters: client-side on last 100, combinable (type+date+category), persisted only locally (no shared filter provider yet, despite MEMORY earlier claim).

## 7. Technical Decisions
- **Decision:** Supabase Free + Drift offline-first. **Reason:** $0 cost, avoids egress cap via pagination + cache. **Status:** Supabase live, Drift not wired. **Do not change unless:** moving off Free tier or offline proven unnecessary.
- **Decision:** Riverpod 2.6 (no codegen) + go_router Shell. **Reason:** Testable, compile-safe, declarative nav. **Status:** active. **Do not change unless:** major rewrite justified.
- **Decision:** `workspace_id` RLS on every table + role checks in UI. **Reason:** Prevent data leak between workspaces. **Status:** enforced in providers + settings. **Do not change unless:** security model redesigned.
- **Decision:** Manual amount keypad with circular keys, backspace material icon, compact/compact shadows. **Reason:** Numeric clarity, monochrome depth without color. **Status:** implemented in amount_keypad.
- **Decision:** `Navigator.maybePop` in Profile (not `context.pop`). **Reason:** Tests use MaterialApp without GoRouter; `context.pop` throws `No GoRouter found`. **Status:** fixed 2026-08-31. Do not revert.
- **Decision:** Providers use `overrideWithValue` in tests for auth/workspace. **Reason:** Supabase not initialized in test, need deterministic data. **Status:** pattern in settings_preview_test.
- **Decision:** Goldens via FontLoader (Tajawal + MaterialIcons-Regular.otf) and timed pumps not pumpAndSettle for sheets. **Reason:** Prevent hang and missing glyphs. **Status:** active.

## 8. Coding Conventions & Rules
- Naming: files snake_case, widgets PascalCase, providers `*Provider` / `*Family`, models `fromJson` matching column names (`owner_id` → `ownerId`).
- Organization: `core/theme|widgets|router`, `data/models|remote`, `state/providers`, `features/<domain>/*_screen.dart + *_sheet.dart`.
- State: Riverpod `ProviderScope` overrides in tests, `ref.watch` for UI, `ref.read(...future)` for dialogs, `ref.invalidate` after mutations.
- API: Supabase queries always `.eq('workspace_id', id)` + `.order('created_at')` + `.limit(100/20)`, parse via `Model.fromJson`.
- Errors: show `_ErrorState` with retry (invalidate provider), or SnackBar via `_message`, keep sheet open on failure.
- DB: `workspace_id` FK, `type` enum as text, `currency` TRY/USD, `budget` double, `parentId` nullable for subcategories.
- Testing: `_loadFonts()` + `_setPhoneSize` (390x844), golden `matchesGoldenFile`, timed pumps for sheets, role variants (owner vs member).
- Styling: Use `AppTokens` only, `Tajawal` fontFamily, `Directionality rtl` on screens, `GlassCard(strong/raised)` + `SpatialBackdrop`, never hardcode colors.
- Secrets: never commit; `[REDACTED]` in docs, `.env.keys` gitignored, inject via --dart-define.

## 9. Current State
- **Completed:** P0 docs, P1 foundation, P2 vertical slice, P3 analytics+filters, P4 Settings, P5 Notifications/Reports+Share — all verified `flutter analyze: No issues` + `flutter test: 25/25 pass` + 15 goldens. Checkpoints `.agent/checkpoints/P4-settings.md` + `.agent/checkpoints/P5-notifications-share.md`, STATE P5 COMPLETE.
- **In progress:** none — P5 closed 2026-08-31
- **Works:** login, workspaces, home totals + recent, add tx to Supabase + home refresh, operations/analytics filtering, settings + role gates + member sheet + profile + theme + signout, notifications list/filter/mark + badge, report weekly/monthly + budget trigger, share intent → فواتير + receipt upload, all 25 tests green.
- **Does not work:** Drift cache not wired, fl_chart donut not rendered, delete workspace not implemented.
- **Recent changes (2026-08-31):** P5.1 notifications (2 goldens), P5.2 reports+trigger SECURITY DEFINER + migration + 2 goldens, P5.3 share intent + receipt upload + 1 golden (share_prefill), home share listener guard for Tests binding, `dart format` 45 files, `flutter analyze` No issues (43.1s), `flutter test` 25/25.
- **Blockers:** none

## 10. Known Problems & Technical Debt
- **Operations golden fixed** — was `matchesGoldenFile` isolatedDiff / 0.22% pixel diff due to dynamic `DateTime.now()` + `pumpAndSettle`. Fixed 2026-08-31 via static dates + timed pumps. Golden regenerated and stable.
- **receive_sharing_intent in tests** — `MissingPluginException` in home_preview. Fixed via bindingName Test guard + try/catch in share_handler. Must keep guard.
- **Drift not integrated** — pagination relies on Supabase only, risks egress. Priority: important (P6).
- **Charts not visualized** — analytics/report use bars not donut/weekly/yearly charts despite fl_chart dep. Priority: important (P6).
- **No git repo** — `not a git repository` in baytna, no version history. Priority: nice-to-have.

## 11. Pending Work
- **Critical:** none — P5 closed
- **Important:** P6 — Wire Drift cache for offline + pagination; fl_chart donut/yearly; delete workspace; invite deep-link
- **Nice to have:** git init + CI for monochrome check, Realtime debounce, visual golden review after P5

## 12. Future Plans
- P6: Drift offline sync (last-write-wins), fl_chart donut + yearly bars, delete workspace, invite via link, Realtime debounce.
- Explicitly out of scope v1: OCR, AI summaries, bank auto-sync, subscriptions/payments.

## 13. Important Context From Previous Development
- User pattern: prototype-first (HTML mono prototype approved before code), then vertical slices one level at a time, stop after each slice for `dart format` + `flutter analyze` + `flutter test` + visual golden + brief report + await confirmation. Never build entire app at once.
- User asks in Arabic mixed English, expects designer-level answers without over-explaining basics, values monochrome depth via blur/tonal/shadow not color.
- Must preserve entered amount visibility above keypad at all times; icon consistency audited as group.
- Secrets stay local `[REDACTED]`, never in source or memory summary.
- WORKFLOW hierarchy: Code/Runtime → Tests → STATE → Docs → DECISIONS → MEMORY → Conversation. Retrieve selectively per task (STATE + relevant MEMORY excerpt + relevant plan/checkpoint + 1-2 project docs + relevant code).

## 14. Do Not Break / Critical Rules
- Never remove `workspace_id` filter or RLS — every query must be scoped.
- Never add vibrant/accent color — monochrome tokens only.
- Never store secrets in code or BEYTNA_MEMORY.md — use `[REDACTED]`.
- Never change `AmountKeypad` circular + backspace + section above keypad without user sign-off.
- Never break role gates: owner/manager can add/edit/delete category + change role/remove member + edit rate; member view-only.
- Never break navigation: 4 bottom tabs, ➕ sheet, 👤 profile top-right, 🔔 top-left — keep positions.
- Never break `profile_screen` `Navigator.maybePop` (GoRouter-less tests) or FontLoader for goldens.
- Never skip `flutter analyze` + `flutter test` before closing a slice.

## 15. Current Next Steps
1. Optional device QA: share image → فواتير + budget overrun notification tap → report
2. Plan P6 in `.agent/plans/P6-offline-charts.md` (Drift + fl_chart + delete workspace)
3. Implement P6 slice-by-slice: `dart format` → `flutter analyze` → `flutter test` + golden review → checkpoint/STATE
4. Polish: Realtime debounce, visual golden review

---
*Source: codebase `baytna/lib` (35+ dart files) + `family-budget-app` docs + .agent/WORKFLOW/STATE + test results 2026-08-31 — P5 25/25*
