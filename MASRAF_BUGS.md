# Masraf — Bugs & Fixes

هذا الملف سجل دائم للمشاكل التي ظهرت أثناء نقل Masraf من Baytna إلى Supabase الجديد.

## 1. Flutter لم يكن معروفاً في بيئة البناء
- الخطأ: `flutter: command not found`
- السبب: مسار Flutter لم يكن موجوداً في PATH داخل جلسة البناء.
- الحل: استخدام المسار الكامل أو إضافته مؤقتاً:
  `C:/Users/hamza/AppData/devtools/flutter/bin`

## 2. JAVA_HOME غير صالح
- الخطأ: `JAVA_HOME is set to an invalid directory`
- السبب: مسار JDK القديم غير موجود.
- الحل المستخدم:
  `C:/Program Files/Android/Android Studio/jbr`

## 3. جلسة تسجيل الدخول لا تظهر فوراً بعد فتح التطبيق
- السبب: الاعتماد على Stream قبل اكتمال تحميل الجلسة المحفوظة.
- الحل: فحص `auth.currentSession` المحفوظ أولاً في `auth_providers.dart`، ثم متابعة Stream.
- ملاحظة: لا نغيّر Google OAuth أو Email OTP أو Deep Links عند معالجة هذه المشكلة.

## 4. مساحة العمل لا تظهر بعد تسجيل الدخول
- السبب: `list_my_workspaces()` تعتمد على `workspace_members`، بينما مالك المساحة لم يكن يملك صف عضوية.
- الحل: Trigger `on_workspace_created` يضيف المالك تلقائياً إلى `workspace_members` بدور `owner`.

## 5. خطأ RPC في schema cache
- الخطأ: `Could not find the function public.create_workspace(p_name) in the schema cache`
- السبب: PostgREST لم يحدّث schema cache بعد إنشاء الدالة.
- الحل:
  `NOTIFY pgrst, 'reload schema';`

## 6. Migration حاولت إنشاء Trigger قبل جدول transactions
- الخطأ: `relation "public.transactions" does not exist`
- السبب: ترتيب SQL خاطئ؛ تم إنشاء Trigger قبل إنشاء الجداول المطلوبة.
- الحل: الترتيب الإلزامي:
  extensions → types → workspaces → workspace_members → categories → transactions → notifications → functions → policies → triggers → storage → NOTIFY.

## 7. كلمات SQL التصقت ببعضها
- أمثلة الأخطاء:
  - `RETURNS triggerLANGUAGE`
  - `THENRAISE EXCEPTION`
  - `trg_tx_notifyAFTER INSERT`
- الحل: فصل الكلمات دائماً بمسافة أو سطر جديد، وعدم تقسيم Function أو Policy أو Trigger في منتصفها.

## 8. Dollar-quoted function انقطعت أثناء النسخ
- الخطأ: `unterminated dollar-quoted string`
- السبب: تم نسخ جزء من Function فقط، أو انقطع النص عند `$$`، أو بدأ التنفيذ من منتصف statement.
- الحل: تشغيل كل Function كاملة من `CREATE OR REPLACE FUNCTION` حتى `$$;` وعدم بدء Query من `ON` أو أي سطر تابع لـ SELECT/JOIN.

## 9. خطأ عند بدء Query من ON
- الخطأ: `syntax error at or near "ON"`
- السبب: بداية النسخة كانت:
  `ON c.workspace_id = NEW.id ...`
  وهذا جزء تابع لـ `JOIN` وليس statement مستقلاً.
- الحل: إعادة نسخ Function كاملة من أولها.

## 10. رفع APK إلى خدمات مشاركة الملفات
- المشكلة: بعض الخدمات أعادت HTML بدل APK، أو `Content-Length: 0`.
- القاعدة: لا نرسل أي رابط قبل فحص:
  - `Content-Type` مناسب أو ملف APK فعلي.
  - الحجم قريب من الحجم المحلي.
  - أول bytes هي `PK`.
  - SHA-256 مطابق للنسخة المحلية.
- Catbox أعاد رابطاً بحجم صفر أثناء آخر محاولة؛ لذلك لا يُعتمد الرابط.

## 11. تحقق APK Masraf الحالي
- البناء: Release APK نجح.
- الحجم المحلي: `65,111,463 bytes`
- SHA-256:
  `cf31f65019a3a57c754f518825541fed7a5c81b45ac1b275271bb0bbd644c72a`
- تم التأكد أن APK يحتوي رابط Supabase الجديد.

## قواعد ثابتة قبل أي نسخة APK
1. لا نستخدم رابط Supabase القديم.
2. لا نغيّر Google OAuth أو Email OTP أو Deep Links بلا طلب صريح.
3. نبني دائماً باستخدام `--dart-define`.
4. نتحقق من APK بعد البناء وقبل الرفع.
5. لا نرسل رابط مشاركة غير متحقق منه.
6. إذا فشل البناء، لا ندّعي نجاحه.
7. إذا فشل الرفع، نذكر الفشل ونرسل الملف المحلي مباشرة أو نستخدم خدمة بديلة بعد التحقق.

## 12. مشكلة تسجيل الدخول بعد حذف التطبيق

### السبب الذي ظهر معنا فعلياً
- المشكلة لم تكن حذف الحساب أو حذف بيانات Supabase.
- بعض نسخ APK الجديدة بُنيت بدون `SUPABASE_URL` أو بدون `SUPABASE_PUBLISHABLE_KEY`، أو بُنيت بإعدادات المشروع القديم.
- عندها التطبيق لا يستطيع الاتصال بمشروع Masraf، فيظهر العطل وكأنه مشكلة تسجيل دخول أو كأن التحديث كسر Auth.
- أحياناً كان حذف التطبيق يزيد الالتباس لأنه يمسح الجلسة المحلية أيضاً، لكن السبب الأساسي لبقاء المشكلة بعد التحديث كان إعدادات Build الناقصة أو الخاطئة.

### ما الذي يحدث عند حذف التطبيق؟
- Android يحذف بيانات التطبيق المحلية، ومنها جلسة Supabase المحفوظة وبيانات التخزين المحلي.
- حذف التطبيق لا يحذف مستخدم Supabase ولا بيانات قاعدة البيانات البعيدة.
- بعد إعادة التثبيت يجب تسجيل الدخول من جديد لأن الجلسة المحلية حُذفت.
- إذا كان APK الجديد يحتوي إعدادات Supabase الصحيحة، يعمل تسجيل الدخول من جديد بشكل طبيعي.
- إذا كان التطبيق يعرض شاشة الدخول مؤقتاً عند فتحه بعد تحديث أو إعادة تشغيل، فالسبب كان قراءة Auth stream قبل اكتمال استعادة `currentSession`.

### الحل في الكود
- استخدام `auth.currentSession` المحفوظ أولاً قبل تقرير عرض شاشة Login.
- إبقاء Google OAuth وEmail OTP وDeep Link كما هي:
  - `io.baytna.app://login-callback/`
- عدم تغيير Auth عند تعديل Workspace أو Database.

### الفرق بين Update وUninstall
- التحديث فوق النسخة الموجودة يحافظ عادةً على بيانات التطبيق المحلية والجلسة، إذا بقيت `applicationId` والتوقيع نفسهما.
- حذف التطبيق ثم تثبيته من جديد يمسح الجلسة المحلية؛ لذلك لا نستخدم الحذف عند اختبار استمرار تسجيل الدخول.
- عند تجربة APK جديد: نثبت فوق النسخة القديمة أولاً، ثم نختبر الجلسة. لا نحذف النسخة القديمة قبل هذا الاختبار.

### أسباب تجعل النسخة الجديدة تبدو وكأنها كسرت الدخول
1. بناء APK بدون `SUPABASE_URL` أو `SUPABASE_PUBLISHABLE_KEY`.
2. استخدام رابط Supabase القديم بدل مشروع Masraf الجديد.
3. تغيير `applicationId` أو توقيع APK.
4. تغيير Google callback أو App Deep Link.
5. عرض Login قبل انتهاء استعادة `currentSession`.
6. حذف التطبيق، مما يمسح الجلسة المحلية، ثم اعتبار طلب تسجيل الدخول من جديد عطلاً.

### فحص إلزامي لكل APK
- التأكد من وجود رابط Supabase الجديد داخل APK.
- استخدام `--dart-define` في كل Release build.
- اختبار التثبيت فوق النسخة القديمة قبل الحذف.
- فتح التطبيق بعد إغلاقه وإعادة فتحه للتأكد من بقاء الجلسة.
- اختبار Google OAuth وEmail OTP فقط بعد التأكد من إعدادات البناء.
- لا نرسل APK على أنه يحافظ على تسجيل الدخول بعد الحذف؛ الحذف يمسح الجلسة المحلية بطبيعته.

