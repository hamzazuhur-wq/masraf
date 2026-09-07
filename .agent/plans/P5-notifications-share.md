# P5 — Notifications / Reports + Share Intent — Plan

> Planning only — no code. Based on `.agent/STATE.md` (P4 COMPLETE 2026-08-31), `.agent/checkpoints/P4-settings.md`, `family-budget-app/PLAN_BUILD.md` Slice E/F, `SCREENS.md` §7/10, `DESIGN.md` (Monochrome Spatial Glass), `ADR.md`, `schema.sql` (notifications + triggers + storage), `BEYTNA_MEMORY.md`.
> Verified: `flutter analyze: No issues`, `flutter test: 19/19 pass`.

## Objective
Close the remaining v1 scope: **Notifications + Reports + Share Intent** with minimal integration polish, without reopening completed P0–P4 work. Deliver a usable notifications center, budget-triggered alerts (existing trigger), weekly/monthly SUM reports (scheduled, no AI), and Android Share Intent → prefill add sheet with attachment, all filtered by `workspace_id`, RTL/Tajawal, monochrome Glass.

## Scope
**In P5:**
- Notifications screen (list, date/category filter, mark read, realtime)
- Budget-triggered `over_budget` notifications via existing `trg_tx_notify` / `check_budget_and_notify()` — verify + fix if broken
- Reports: weekly (`report_weekly` every Sunday) + monthly (`report_monthly` 1st of month) via `SUM` — data model + `report_screen` opened from notification + scheduled generation (Supabase pg_cron or Edge Function; manual SQL fallback for v1)
- Android Share Intent (`receive_sharing_intent` 1.9.0 already in pubspec) → `AddTransactionSheet` prefilled (attachment + category فواتير, amount manual, no OCR)
- Required polish: receipt Storage `receipts` wiring (`attachment` was `null`), Realtime/filter polish for notifications

**Explicitly NOT in P5 (deferred):**
- Drift offline cache — dep installed (`drift 2.26`), `lib/data/local/` empty. Purpose is egress protection, but pagination `LIMIT 100/20` already caps usage. Not blocking Notifications/Reports/Share. Keep as `P5-Polish/Future` or separate `P6-Data`.
- Full chart rebuild (donut + weekly bars + yearly) — analytics currently uses progress bars; `fl_chart 0.70` present but Slice C note says charts may delay. Keep progress bars for P5; chart upgrade is nice-to-have.
- Viewer role, phone OTP, web support — out of scope per ADR.

## Dependencies
```
P5.1 Notifications Foundation  ──► P5.2 Reports & Budget Alerts
     │                                    ↑
     │ (independent)                      │ (needs notifications table/screen + trigger)
P5.3 Share Intent + Receipt  ────────────┘ (independent from P5.1, can parallel after P5.1 starts; shares add_tx_sheet + Storage)
    
P5.4 is NOT a separate task — polish is embedded per task (see DoD). No cross-phase dependency on Drift/charts.
```
- Supabase: `notifications` table + RLS + `notif_type` enum + `trg_tx_notify` + `receipts` bucket already in `schema.sql` — must verify deployed.
- Realtime must be enabled on `notifications` + `transactions` (PLAN_BUILD §2.5).
- Android: `receive_sharing_intent` + `image_picker` + `intent-filter` in `android/app/src/main/AndroidManifest.xml` (add if missing).

## Relevant Existing Files
- `lib/data/models/models.dart` — `AppNotification.fromJson` (id, workspace_id, user_id, type, title, body, is_read, created_at) ✓
- `lib/data/remote/supabase_client.dart` — `supabase` + `auth` globals
- `lib/state/providers/*` — pattern: `selectedWorkspaceIdProvider` → filtered `FutureProvider` + `overrideWith` in tests
- `lib/core/router/app_router.dart` — Shell 4 tabs (`/`, `/operations`, `/analytics`, `/settings`) + `/profile`; needs add `/notifications` + `/report/:id` (outside Shell per PLAN_BUILD §3-د)
- `lib/core/widgets/{glass_card, spatial_backdrop, app_top_bar, app_sheet}` — Glass 45%/55%, blur 18/24, Tajawal, RTL
- `lib/features/transactions/add_tx_sheet.dart` — `AddTransactionSheet(workspaceName, categories, onSubmit)` — `attachment` currently `null`, `AmountKeypad` circular + backspace preserved
- `lib/features/notifications/` — empty (target)
- `lib/features/analytics/analytics_screen.dart` — existing filters are local `State` (type/date/category); notifications needs similar but provider-scoped
- `pubspec.yaml` — `supabase_flutter`, `flutter_riverpod 2.6`, `go_router 15`, `receive_sharing_intent 1.9`, `image_picker 1.1`, `fl_chart 0.70` (unused)
- `test/` — goldens via `FontLoader` + timed `pump(Duration)` — new goldens must follow same

---

## Tasks (execution order)

### P5.1 — Notifications Foundation (FIRST)
**Objective:** Working notifications center that lists workspace-scoped notifications, filters, and marks read.

**Scope:**
- Screen `features/notifications/notifications_screen.dart` per `SCREENS.md` §7: header `الإشعارات` + `فلتر ▾` (date/category) + list `gcard` per row (invite/over_budget/report_weekly/report_monthly) + nav bar
- Providers: `state/providers/notification_providers.dart` — `notificationsProvider`, `unreadCountProvider`, `markReadProvider`
- Routing: add `/notifications` (Shell? spec says page, but SCREENS shows accessible via 🔔 top-left from any tab — keep as `GoRoute('/notifications')` outside Shell or as Shell child; decide: outside Shell with back arrow, top bar `AppTopBar`)
- Top bar 🔔: wire existing `AppTopBar` bell icon (currently no route) → `context.push('/notifications')` + badge with unread count

**Dependencies:** none (only needs `AppNotification` model + Supabase). Can start immediately.

**Relevant files:** `models.dart`, `supabase_client.dart`, `workspace_providers.dart`, `app_router.dart`, `app_top_bar.dart`, `glass_card.dart`, `spatial_backdrop.dart`

**Steps:**
1. Verify `schema.sql` deployed: `notifications` table, `notif_type`, RLS policies `notif_select/insert/update/delete`, index `idx_notif_user`
2. Create `notification_providers.dart`:
   - `notificationsProvider = FutureProvider<List<AppNotification>>` → `supabase.from('notifications').select().eq('user_id', uid).eq('workspace_id', selectedWorkspaceId).order('created_at', desc).limit(100)` — enforce `workspace_id` + `user_id` scoping
   - `unreadCountProvider = Provider<int>` derived
   - `markNotificationReadProvider = FutureProvider.family<void, String>` → `update is_read=true`
   - Add Realtime subscription (optional for P5.1, required for P5.2): `supabase.channel('notif:...').onPostgresChanges(event: *, table: notifications)`
3. Build `NotificationsScreen` RTL: `Directionality(rtl) + SpatialBackdrop + SafeArea + AppTopBar(title: الإشعارات)` + `RefreshIndicator` + `ListView` with filter row (`_DateFilter`, `_CategoryFilter` similar to `OperationsScreen` but for notif types) — monochrome Glass only
4. Empty/error/loading states mirror `OperationsScreen`
5. Tap row → if `type` is `report_*` and `related_id` set → `context.push('/report/${id}')` + mark read; else mark read inline
6. Wire `AppTopBar` bell on all 4 main screens (`Home`, `Operations`, `Analytics`, `Settings`) — currently `go_router` shell child → ensure `ref.watch(unreadCountProvider)` shows dot/badge
7. Add router entry + Realtime invalidation

**Validation:**
- `dart format` + `flutter analyze`
- Widget tests (3): preview notifications screen (golden `test/golden/notifications.png`), filter by date/category, mark read toggle — follow `operations_preview_test` pattern: `FontLoader` + `pump(300ms)` + `ProviderScope.overrideWith`
- Manual: insert row via SQL → appears in list for `user_id` only; RLS check: other workspace not visible

**DoD:**
- `flutter analyze` No issues, `flutter test` +3 tests (now 22/22), golden `notifications.png` stable (timed pumps)
- 🔔 routes to screen, badge reflects unread, filter works, tap marks `is_read=true`, `workspace_id` scoping enforced

---

### P5.2 — Reports & Budget Alerts
**Objective:** Budget overrun alerts actually fire + weekly/monthly SUM reports generate and open from notifications.

**Scope:**
- Verify/fix `check_budget_and_notify()` trigger (schema.sql §over_budget) — currently inserts per member but uses `NEW.category_id` lookup that may be fragile; test with `budget 0` guard
- Report data: `SUM(amount)` per workspace per period (no AI, fixed text + numbers) per `SCREENS.md` §10. Two paths: (a) generate `notifications` row type `report_weekly/monthly` with `title/body` containing sums, (b) optional `reports` table if needed — prefer (a) for v1 to avoid new table
- Screen `report_screen.dart` per §10: summary (صرف/دخل/وفرت), comparison vs previous period, top categories — all `SUM` queries, monochrome
- Scheduling: Supabase `pg_cron` or Scheduled Edge Function → `INSERT notifications ... SELECT SUM` (weekly Sunday, monthly 1st). For v1 without cron, provide SQL function `generate_weekly_report(ws uuid)` + manual/docs + app-side fallback button (dev only) — do not block on infra

**Dependencies:** P5.1 (needs notifications table/screen/providers)

**Relevant files:** `schema.sql` (trigger + notifications), `notification_providers.dart` (from P5.1), `operations_providers.dart` (SUM pattern), `analytics_screen.dart` (totals calc reference)

**Steps:**
1. Audit `check_budget_and_notify()`: ensure `NEW.workspace_id` used (current code re-queries `transactions` — may need `NEW.workspace_id` directly), handle `cat_budget NULL/0` early, ensure insert per `workspace_members` respects RLS (policy `notif_insert` requires `public.is_member` + `user_id = auth.uid()` — trigger runs as `SECURITY DEFINER`? Current function is not `SECURITY DEFINER`, may fail RLS — fix to `SECURITY DEFINER` or add `auth` bypass)
2. Test trigger: create category budget 1000, insert expense 1200 → expect `notifications` rows for all members with `type=over_budget` + `body` contains `تجاوزت ميزانية`
3. Create `report_providers.dart` (or extend notification providers): `weeklyReportProvider`, `monthlyReportProvider` — queries `transactions` `SUM` filtered by `workspace_id` + date range (last 7 days vs previous 7, this month vs last month)
4. Build `ReportScreen` (Route `/report/:notificationId` or `/report/:type/:date`): reads notification `related_id` or computes on fly;Directionality rtl + GlassCard summary; no navigation state leak
5. Create SQL functions `generate_weekly_report()` / `generate_monthly_report()` (if pg_cron unavailable, document manual `SELECT generate_...`); wire `report_weekly`/`report_monthly` notification inserts with `body = '📊 تقريرك الأسبوعي: صرف X ₺ ...'`
6. Link: notifications list tap on `report_*` → `context.push('/report/weekly')` + mark read

**Validation:**
- `flutter analyze` + `flutter test` (add 2 tests: trigger inserts over_budget, report SUM calc)
- SQL test: `INSERT transactions ...` → `SELECT * FROM notifications WHERE type='over_budget'` — must appear
- Golden: `test/golden/report.png` (optional — at least `notifications` filtered golden with report row)

**DoD:**
- Overrun creates notification for each member (verified via test + manual SQL)
- Weekly/monthly `SUM` accessible via report screen; notification tap marks read + opens report; no AI text, only fixed Arabic + numbers; RLS preserved

---

### P5.3 — Android Share Intent + Receipt Attachment
**Objective:** Sharing an image/PDF from another app opens Baytna → `AddTransactionSheet` prefilled with attachment and category فواتير.

**Scope:**
- Handler `lib/features/share/share_handler.dart` using `receive_sharing_intent` (already dep) — Android only
- Prefill `AddTransactionSheet`: `attachment` file path/URL + `categoryId` = فواتير (lookup by name), `type=expense` preselected, amount empty (manual)
- Receipt upload: wire `image_picker` + `supabase.storage.from('receipts').upload('${workspace_id}/${uuid}_${name}')` → store returned URL in `transactions.attachment` (was `null`); update `transaction_providers.dart` `onSubmit` to upload before `INSERT`
- Permission/intent-filter: `android/app/src/main/AndroidManifest.xml` `ACTION_SEND` + `MIMETYPE image/*, application/pdf`

**Dependencies:** none on P5.1/P5.2 (can run parallel after P5.1 starts); needs `AddTransactionSheet` + `Category` list + `workspace_id`

**Relevant files:** `add_tx_sheet.dart`, `transaction_providers.dart`, `models.dart Category/Txn`, `supabase_client.dart`, `main.dart` (init handler), `android/app/src/main/AndroidManifest.xml`, `pubspec.yaml`

**Steps:**
1. Create `ShareHandler` singleton: `ReceiveSharingIntent.instance.getMediaStream()` + `getInitialMedia()` → map to `{path, mime}` → `ref.read(pendingShareProvider.notifier).state = PendingShare(path, mime)`
2. In `main.dart` / `app_router.dart` root widget, listen to `pendingShareProvider` → if non-null → `showModalBottomSheet(AddTransactionSheet(prefilledAttachment: path, preselectedCategory: فواتيرCateId))` → clear after submit/cancel
3. Add `PendingShare` provider + `receiptUploadProvider`: `supabase.storage.from('receipts').uploadBinary(...)` with path `receipts/<workspace_id>/<file>` — verify RLS on `storage.objects` already in schema comment
4. Patch `AddTransactionSheet` + `transaction_providers`: `attachment` param (`String? attachmentPath`), `onSubmit` uploads file first → gets public URL → `supabase.from('transactions').insert({... attachment: url})`; keep `null` fallback if no share
5. Update `AndroidManifest.xml` intent-filter; test with `adb share` or manual image share on device/emulator
6. Handle edge: no workspace selected → queue share until workspace chosen; large file → show `CircularProgressIndicator` + error SnackBar; keep `AmountKeypad` + `المبلغ المدخل` intact

**Validation:**
- `flutter analyze` + `flutter test` (2 tests: share intent prefill sets فواتير, receipt upload sets attachment URL)
- Manual Android: share image from Gallery → Baytna opens → sheet shows image preview + فواتير selected → submit → row in Supabase has `attachment` URL → visible in operations list
- Unit: mock `ReceiveSharingIntent` stream → handler emits correct `PendingShare`

**DoD:**
- Share from external app opens sheet with image/PDF preview + فواتير preselected, amount still manual, submit stores `attachment` URL scoped by `workspace_id`; no OCR; intent-filter present; `AmountKeypad` behavior unchanged

---

### Excluded / Deferred from P5 (with rationale)
- **Drift offline cache** — `lib/data/local/` empty, `drift` dep present. Requires DB schema mirror + DAOs + sync policy + conflict handling. Not required for P5 notifications/reports/share; pagination already protects egress. Mark as `Future: P6-Data/Offline` — create `DECISIONS.md` entry if promoted later.
- **Full chart rebuild** (donut + 7-day bars + yearly) — analytics currently progress bars; charts are visual upgrade, not functional blocker for notifications/reports. Keep for polish backlog.
- **Delete workspace / deep-link invite** — noted in `SCREENS.md` 9أ but not core to P5; keep as polish.

---

## Validation (P5 overall)
- Per task: `dart format` → `flutter analyze` No issues → `flutter test` green (target +22–26 tests total) → golden update + visual review (monochrome, blur 18/24, radius 22, Tajawal, RTL)
- Manual RLS check: each Supabase query `.eq('workspace_id', id)` — verify with two workspaces, two users
- Realtime: opening notifications on device B after device A inserts transaction → appears without pull
- Android share: image/PDF share → prefill verified on emulator

## Definition of Done (P5)
- `P5.1` done: `/notifications` reachable via 🔔, list + filters + mark read works, `workspace_id` scoped, goldens stable
- `P5.2` done: over-budget trigger creates per-member notification, weekly/monthly SUM report reachable from notification, no AI, scheduled or documented manual generation
- `P5.3` done: Android share opens sheet with attachment + فواتير, upload to `receipts/<workspace_id>/` works, `transactions.attachment` not null
- All `flutter analyze` / `flutter test` green, no `BEYTNA_MEMORY.md`/`STATE.md` edits beyond checkpoint, no P4 regression, nav 4 tabs + ➕+👤+🔔 positions preserved
