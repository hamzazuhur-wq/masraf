# P6 — Offline / Charts / Polish — Plan

> Planning only — no code. Based on `.agent/STATE.md` (P5 COMPLETE 2026-08-31), `.agent/checkpoints/P5-notifications-share.md`, `BEYTNA_MEMORY.md` (25/25, drift not wired, charts placeholder), verified `flutter analyze: No issues`. Extension beyond WORKFLOW P0–P5 — genuinely required for v1 polish.

## Objective
إقفال الـ polish المتبقي لـ v1: تخزين محلي حقيقي للأوفلاين (Drift) + رسوم مونوكروم (fl_chart) + حذف مساحة — بدون كسر RLS أو المونوكروم أو الـ RTL.

## Scope
**In P6:**
- Drift offline cache wiring (read-through + write-queue, last-write-wins)
- fl_chart: donut تصنيفات + bars أسبوعي/شهري في Analytics + Report
- Delete workspace (owner only) + invite deep-link polish

**Explicitly NOT in P6:**
- Viewer role / phone OTP / web / OCR / AI / subscriptions — out of scope v1
- Rework كامل للـ design system — المونوكروم ثابت

## Dependencies
```
P6.1 Drift Offline (independent, FIRST) ─┐
                                         ├─► P6.3 Polish & Validation (needs both)
P6.2 Charts fl_chart (independent) ──────┘
```
- Drift depends on existing `workspace_id` scoping + `transactions` schema
- Charts depends on existing SUM logic (operations_providers / report_providers) — يعيد استخدام نفس الـ queries
- Delete workspace depends on `workspace_providers` + Supabase cascade

## Relevant Existing Files
- `lib/data/local/` — فارغ، drift 2.26 + sqlite3_flutter_libs موجودة
- `lib/state/providers/*` — كلها Supabase مباشر الآن (operations 1,445b, report 4,880b) — تحتاج cache layer
- `lib/features/analytics/analytics_screen.dart` (22,728b) — progress bars حالياً، fl_chart 0.70 مثبت بس غير مستخدم
- `lib/features/reports/report_screen.dart` — SUM TRY/USD + top 5 — يحتاج donut/bar
- `lib/state/providers/workspace_providers.dart` (1,287b) + `settings_providers` — لا يوجد deleteWorkspace
- `pubspec.yaml` — drift, fl_chart, path_provider موجودة

---

## Tasks (execution order)

### P6.1 — Drift Offline Cache (FIRST)
**Objective:** قراءة بدون نت + كتابة مع queue + مزامنة عند الرجوع.

**Scope:**
- DB `lib/data/local/app_db.dart` (drift): tables `workspaces, members, categories, transactions, notifications` mirror مع `workspace_id` + `synced/isDirty`
- DAOs + `lib/data/local/sync_service.dart` (last-write-wins)
- Providers يقرأ من Drift أولاً، يزامن Supabase في background، يكتب لـ Drift + queue

**Steps:**
1. Scaffold `app_db.dart` + `drift_dev` build
2. Implement DAOs per table
3. Sync service: pull on app start + push dirty on reconnect
4. Patch providers: `operationsProvider` / `homeSummaryProvider` / `notificationsProvider` → read Drift with Supabase refresh
5. Queue `insertTransaction` offline → Drift dirty + retry

**Validation:** `dart format` + `flutter analyze` + `flutter test` + manual airplane mode: list still shows, add tx queued, sync after online

**DoD:** بدون نت القوائم تظهر، الإضافة لا تضيع، بعد الرجوع تظهر في Supabase، لا زيادة egress بدون داعي

---

### P6.2 — Charts fl_chart (monochrome)
**Objective:** استبدال progress bars برسوم مونوكروم واضحة.

**Scope:**
- Analytics: donut تصنيفات + bars 7 أيام + bars 12 شهر (monochrome ink tones + blur 18)
- Report: نفس الرسوم مصغرة
- Fallback لـ empty/error

**Steps:**
1. Wrap `fl_chart` PieChart (donut 60%) + BarChart في `GlassCard`
2. Reuse SUM logic من `report_providers` / `operations_providers` — لا queries جديدة
3. RTL labels + Tajawal + monochrome palette (ink 10%–100%)
4. Golden `analytics_chart.png` + `report_chart.png`

**Validation:** `flutter analyze` + `flutter test` (+2 goldens) + visual review blur/radius

**DoD:** 3 رسوم تعمل، مونوكروم فقط، لا ألوان، goldens مستقرة

---

### P6.3 — Delete Workspace + Invite Polish
**Objective:** مالك يحذف مساحة + دعوة برابط.

**Scope:**
- `deleteWorkspaceProvider` (owner gate) → Supabase `delete from workspaces` cascade
- Settings → confirm dialog + `Navigator.maybePop`
- Invite: `share_plus` link `baytna://join/<code>` + handle in `app_router`

**Steps:**
1. Add `deleteWorkspace(workspaceId)` in `workspace_providers` with role check
2. UI in `settings_screen` → danger zone GlassCard
3. Deep-link `go_router` redirect for `/join/:code`

**Validation:** `flutter analyze` + `flutter test` (role gate test) + manual: member لا يرى زر الحذف

**DoD:** owner يحذف، member محجوب، RLS محفوظ

---

## Validation (P6 overall)
- Per task: `dart format` → `flutter analyze` No issues → `flutter test` green (+4–6 tests) → golden update
- RLS: كل query `workspace_id` retained
- Monochrome/RTL/Tajawal/Glass blur 18 preserved

## Definition of Done (P6)
- P6.1: airplane mode يقرأ ويخزن، sync last-write-wins
- P6.2: 3 charts monochrome في analytics/report، goldens مستقرة
- P6.3: delete owner-only + invite link
- All `flutter analyze` / `flutter test` green, no P5 regression, nav 4 tabs preserved
