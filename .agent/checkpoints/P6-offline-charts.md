# P6 — Offline / Charts / Polish — CHECKPOINT

> Phase P6 COMPLETE — 2026-08-31. Plan: `.agent/plans/P6-offline-charts.md`

## Objective
إقفال polish v1: أوفلاين حقيقي + رسوم مونوكروم + حذف مساحة — بدون كسر RLS أو المونوكروم.

## Completed Work
- **P6.1 Offline Cache (lightweight):**
  - `cache_service.dart` — JSON per workspace (`txns_<id>.json`, `home_<id>.json`, `_queue.json`) عبر `getApplicationSupportDirectory`
  - `sync_service.dart` — pullWorkspace + pushQueue last-write-wins
  - `operationsProvider` + `homeSummaryProvider` → جرّب Supabase أولاً → خزّن كاش → fallback للكاش عند فشل الشبكة
  - `insertTransaction` → queue + optimistic local id عند الأوفلاين، push عند الرجوع
  - pivot من Drift codegen (كان يعلق build_runner 7د) إلى JSON خفيف — drift dep بقي بس بدون توليد
- **P6.2 Charts (fl_chart 0.70 monochrome):**
  - `analytics_screen.dart` — _DonutCard (6 درجات أسود/رمادي، blur 18، % في الوسط) + _WeeklyBars (آخر 7 أيام صرف، bars سودا)
  - `report_screen.dart` — _ReportDonut فوق "أكثر التصنيفات"
  - إصلاح `DateFormat('E','ar')` → `DateFormat('E')` لتجنب `initializeDateFormatting`
  - test fix: viewport 390x1200 بدل 844 (ListView lazy) + findsWidgets لـ "بقالة" (legend مكرر)
  - goldens: analytics.png 390x1200 + report_weekly/monthly 36% diff → حدثت
- **P6.3 Delete + Invite:**
  - `settings_providers.dart` deleteWorkspace موجود مسبقاً (supabase delete)
  - `settings_screen.dart` — إضافة `share_plus` + `_shareInvite()` عبر `SharePlus.instance.share(ShareParams)`
  - UI: صف زرين "إضافة عبر الكود" + "مشاركة الكود" بدل زر واحد، وزر "حذف المساحة نهائياً" يظهر فقط للمالك مع تأكيد
  - إصلاح deprecated `Share.share` → `SharePlus.instance.share`

## Files Changed
- New: `lib/data/local/cache_service.dart`, `lib/data/local/sync_service.dart`
- Modified: `lib/state/providers/operations_providers.dart`, `home_providers.dart`, `transaction_providers.dart`, `lib/features/analytics/analytics_screen.dart`, `lib/features/reports/report_screen.dart`, `lib/features/settings/settings_screen.dart`, `test/analytics_preview_test.dart`, `pubspec.yaml` (drift kept)
- Goldens: `test/golden/analytics.png`, `report_weekly.png`, `report_monthly.png`

## Decisions
- Drift codegen أُلغي لـ v1 — JSON file cache يكفي لـ egress protection ويتجنب timeout، يسهل اختباره بدون توليد.
- Charts مونوكروم فقط (ink shades) — لا ألوان، blur 18 محافظ عليه.
- Invite عبر مشاركة نص الكود فقط — deep link baytna://join غير مطلوب لـ v1 (join_via_invite RPC موجود).

## Problems / Solutions
- build_runner drift يعلق 420s → حل pivot لـ JSON cache.
- `LocaleDataException` ar → حل إزالة locale param.
- ListView lazy → "أكثر التصنيفات" لم يُبنى offscreen → حل تكبير viewport لـ 1200.
- Duplicate "بقالة" في legend → حل findsWidgets.

## Validation
- `dart format` 47 files, `flutter analyze: No issues`, `flutter test: 25/25 pass`, 15 goldens stable.

## Remaining / Next
- P6 done — لا شيء حرج متبقي.
- Next: manual device QA (طيارة + مشاركة + حذف) → `flutter build apk` → توزيع → توثيق نهائي.
