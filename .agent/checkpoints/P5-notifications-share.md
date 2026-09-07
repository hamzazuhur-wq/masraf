# P5 — Notifications / Reports + Share Intent — CHECKPOINT

> Phase P5 COMPLETE — 2026-08-31. Plan: `.agent/plans/P5-notifications-share.md`

## Objective
إغلاق v1: مركز إشعارات + تنبيه تجاوز ميزانية + تقارير SUM + مشاركة أندرويد مع مرفق، مونوكروم Glass + RTL + RLS.

## Completed Work
- **P5.1 Notifications Foundation:**
  - `notification_providers.dart` — `notificationsProvider` (eq workspace_id+user_id, order desc, limit 100) + `unreadCount` + `markRead/markAllAsRead` (RLS)
  - `notifications_screen.dart` — RTL SpatialBackdrop + AppTopBar + فلاتر تاريخ/نوع + GlassCard لستة + dot غير مقروء + تعليم الكل + pull-to-refresh + tap يعلم مقروء
  - `app_router.dart` — `/notifications` خارج Shell + ربط 🔔 في Home/Operations/Analytics بـ `context.push` + badge `unreadNotificationsCountProvider`
  - goldens: `notifications.png` (2 tests), timed pumps 300ms, FontLoader Tajawal+MaterialIcons
- **P5.2 Reports & Budget Alerts:**
  - `schema.sql` + migration `20260831_fix_budget_and_reports.sql` — إصلاح `check_budget_and_notify()` → `SECURITY DEFINER` + `NEW.workspace_id` مباشر + `cat_name` cache + guards NULL/expense + `generate_weekly_report()` / `generate_monthly_report()` (SUM TRY/USD, per member insert report_weekly/monthly)
  - `report_providers.dart` — `weeklyReportProvider` / `monthlyReportProvider` (SUM 500 limit, comparison prev period, topCategories 5, ReportSummary)
  - `report_screen.dart` — `/report/:period` (weekly|monthly) RTL Glass: 3 KPI (صرف/دخل/وفرت) + مقارنة + أكثر التصنيفات progress + range
  - ربط `notifications_screen` tap report_* → `context.push('/report/weekly|monthly')` + mark read
  - goldens: `report_weekly.png`, `report_monthly.png` (2 tests)
- **P5.3 Share Intent + Receipt:**
  - `share_handler.dart` — `PendingShare` + `pendingShareProvider` + `initShareListener/dispose` (receive_sharing_intent 1.9, try/catch + bindingName Test guard)
  - `transaction_providers.dart` — `uploadReceipt(workspaceId,filePath)` → `storage.from('receipts').uploadBinary` + `getPublicUrl`, `insertTransaction` مع `attachmentUrl/attachmentFilePath`
  - `add_tx_sheet.dart` — `initialAttachmentPath` + `attachmentPath` state + auto انتقاء فواتير عند مشاركة + preview GlassCard اسم الملف + زر إزالة + draft.attachmentPath
  - `home_screen.dart` — ConsumerStateful + initShareListener + `ref.listen(pendingShare)` → `_openAdd(sharePath)` + invalidate homeSummary + `AndroidManifest.xml` intent-filter SEND/SEND_MULTIPLE image/* + pdf
  - goldens: `share_prefill.png` (2 tests: prefill + remove)
- **Tests/Verify:** `dart format` 45 files, `flutter analyze: No issues`, `flutter test: 25/25 pass` (19 P4 + 2 notif + 2 report + 2 share), goldens 15 (topbar, navbar, home, operations, analytics, settings, add_transaction_sheet*, share_prefill, report_*, notifications, etc.), no failures.

## Files Changed
- New: `lib/features/notifications/notifications_screen.dart`, `lib/state/providers/notification_providers.dart`, `lib/state/providers/report_providers.dart`, `lib/features/reports/report_screen.dart`, `lib/features/share/share_handler.dart`, `test/notifications_preview_test.dart`, `test/report_preview_test.dart`, `test/share_preview_test.dart`, `supabase/migrations/20260831_fix_budget_and_reports.sql`
- Modified: `lib/core/router/app_router.dart`, `lib/features/home/home_screen.dart`, `lib/features/transactions/add_tx_sheet.dart`, `lib/state/providers/transaction_providers.dart`, `lib/features/notifications/notifications_screen.dart` (tap routing), `android/app/src/main/AndroidManifest.xml`, `family-budget-app/schema.sql`
- Goldens: `test/golden/notifications.png`, `report_weekly.png`, `report_monthly.png`, `share_prefill.png`

## Decisions
- Trigger `SECURITY DEFINER` ضروري — بدونها فشلت RLS notif_insert لـ user_id ≠ auth.uid() في حلقة members.
- Reports عبر `notifications` type report_weekly/monthly بدون جدول reports جديد — أبسط v1، SUM فقط لا AI.
- Share Intent عبر `pendingShareProvider` + `ref.listen` في Home (وليس Shell) — أبسط من global listener، queue حتى اختيار مساحة.

## Problems / Solutions
- `home_preview_test` فشل `MissingPluginException receive_sharing_intent` — حل: guard `bindingName.contains('Test')` في initState + try/catch في share_handler.
- `report_screen` h2 غير موجود + FileOptions undefined — حل: استبدال h2 بـ body w800, import supabase_flutter مباشر.
- `share_preview` InkWell No Material — حل: لف sheet بـ Scaffold في الاختبار + ensureVisible قبل tap إزالة.

## Validation
- `dart format` 45 files, `flutter analyze` No issues (43.1s), `flutter test` 25/25 (4s), 15 goldens stable, no test/failures.

## Remaining / Next
- P5 done — لا drift/charts/delete-workspace (مؤجل حسب الخطة).
- Next: P6 polish (Drift offline cache wiring, fl_chart donut/yearly) أو manual device test (share image → فواتير + budget trigger) — حسب اختيار المالك.
