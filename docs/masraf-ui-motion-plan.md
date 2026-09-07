# Masraf UI Motion Plan

## الحالة
Planning only — لا تعديل على ملفات Flutter قبل موافقة Hamza.

## الهدف
تحسين إحساس الحركة في تطبيق Masraf، بدءاً من شاشة إضافة/تعديل العملية، ثم النوافذ العائمة والانتقال بين الصفحات. الحركة يجب أن تكون راقية، سريعة، واضحة، ومناسبة لتطبيق مالي Android، مع استلهام:

- Apple: هدوء الحركة واستجابتها الفورية.
- Samsung One UI: press feedback واضح وارتباط الحركة باللمس.
- Material 3 / Android: الحركة تشرح سبب الانتقال ولا تكون زينة منفصلة.

## النطاق

### داخل النطاق
1. إدخال الأرقام في `AmountKeypad` و`CalcAnimatedDisplay`.
2. فتح وإغلاق `AddTransactionSheet` من Home وOperations والمشاركة والـWidget.
3. فتح نافذة إضافة مساحة والانضمام لمساحة في `WorkspacesScreen`.
4. انتقالات الصفحات العامة عند الحاجة فقط.
5. توحيد tokens للحركة: curves, durations, offsets.
6. الحفاظ على RTL، الحساب، الحفظ، المرفقات، وتدفق البيانات كما هو.

### خارج النطاق
- لا تغيير في Supabase أو RLS.
- لا تغيير في الحساب أو منطق الإدخال.
- لا تغيير في الألوان أو الهوية البصرية إلا إذا كان ضرورياً لقراءة الحركة.
- لا بناء APK في مرحلة الخطة.
- لا تطبيق حركة واحدة على كل الشاشات.

## الوضع الحالي الذي تمت مراجعته

### شاشة إضافة العملية
`HomeScreen` و`OperationsScreen` يستعملان `showModalBottomSheet` مع:

- `isScrollControlled: true`
- `useSafeArea: true`
- خلفية شفافة
- `barrierColor`
- محتوى `AddTransactionSheet`

### الآلة الحاسبة
`CalcAnimatedDisplay` يستخدم حالياً:

- `AnimatedSwitcher`
- مدة 260ms
- Slide أفقي من `Offset(0.16, 0)`
- Scale من `0.90` إلى `1.0`
- Fade

الأزرار تستخدم حالياً:

- Scale إلى `0.94`
- مدة 140ms
- shadow وglow

### نوافذ المساحات
`WorkspacesScreen` يستخدم `showModalBottomSheet` لإضافة مساحة والانضمام لمساحة، لكن بدون نظام حركة موحد ومخصص.

## القرار التصميمي

### Motion tokens المقترحة

```dart
const masrafMotionFast = Duration(milliseconds: 90);
const masrafMotionInput = Duration(milliseconds: 170);
const masrafMotionSheetIn = Duration(milliseconds: 300);
const masrafMotionSheetOut = Duration(milliseconds: 220);
const masrafMotionDialog = Duration(milliseconds: 250);
const masrafMotionPage = Duration(milliseconds: 260);

const masrafEase = Cubic(0.22, 0.25, 0.0, 1.0); // One UI-like settle
const masrafEaseOut = Curves.easeOutCubic;
const masrafEaseIn = Curves.easeInCubic;
```

القيم قابلة للتعديل بعد اختبار الجهاز، لكن لا نخلط curves عشوائياً داخل كل widget.

# التنفيذ المقترح حسب المراحل

## المرحلة 1 — رقم الآلة الحاسبة

### السلوك المطلوب
WHEN يضغط المستخدم رقماً مثل `5` SHALL:

1. ينكمش زر الرقم إلى 0.96 بسرعة 60–90ms.
2. يظهر feedback لمس خفيف.
3. تظهر القيمة الجديدة في منطقة المبلغ من الأسفل بمقدار 6–10px.
4. ترتفع الشفافية من 0 إلى 1 خلال 160–180ms.
5. لا تتحرك لوحة الأرقام أو كامل الكرت.
6. لا يظهر Bounce أو دوران أو قفز كبير.

### التعديل المخطط
- إبقاء `AnimatedSwitcher` كآلية التبديل.
- تغيير الانتقال من Slide أفقي + Scale 0.90 إلى:
  - `FadeTransition`.
  - `SlideTransition` عمودي قصير.
  - Scale خفيف جداً من 0.98 إلى 1.0 أو إزالته.
- تخفيض مدة العرض من 260ms إلى 170ms.
- استعمال `ValueKey<String>(text)` كما هو.
- إبقاء مساحة العرض ثابتة لمنع اهتزاز layout.
- دعم اتجاه RTL بصرياً بدون عكس ترتيب الحساب الداخلي.
- في الحذف: Fade/Slide خفيف للخارج بدون تحريك الشاشة كلها.

### فحص المرحلة
- `flutter analyze` للملف `amount_keypad.dart` وللملف الذي يستعمله.
- مراجعة أن الحساب وقيمة `onChanged` لم تتغير.
- لا APK قبل موافقة منفصلة أو طلب صريح.

## المرحلة 2 — فتح AddTransactionSheet

### السلوك المطلوب
WHEN يفتح المستخدم إضافة عملية SHALL:

1. تظهر الورقة من أسفل الشاشة.
2. تتحرك الورقة مع منحنى واحد هادئ.
3. تظهر طبقة الخلفية تدريجياً.
4. تبقى الأزرار فوق bottom navigation وSafe Area.
5. لا يتغير مسار المشاركة أو الـWidget.

### التنفيذ المخطط
- استخدام animation controller أو `sheetAnimationStyle` المتاح حسب نسخة Flutter الحالية، بعد التحقق من API الفعلي.
- توحيد مدة الدخول 300ms والخروج 220ms.
- عدم إضافة transition ثانٍ داخل `AddTransactionSheet` يسبب double animation.
- الإبقاء على `isScrollControlled` و`useSafeArea`.
- اختبار cold start وwarm start للمشاركة والـWidget بعد التعديل.

## المرحلة 3 — Add Workspace وJoin Workspace

### السلوك المطلوب
WHEN يضغط المستخدم إضافة مساحة SHALL:

- تظهر نافذة عائمة خفيفة من موضع action تقريباً.
- Fade للخلفية.
- Scale من 0.96 إلى 1.0.
- مدة 220–260ms.

WHEN يغلقها SHALL:

- تنكمش إلى 0.98 وتختفي خلال 180–220ms.
- لا تفقد قيمة TextField ولا تغيّر منطق الإنشاء.

### التنفيذ المخطط
- أولاً نحدد هل نحتفظ بـBottomSheet أم ننقلها إلى Dialog/Floating Surface.
- القرار الافتراضي: نحتفظ بـBottomSheet إذا كانت الشاشة قصيرة ومناسبة للسحب؛ نستخدم Dialog فقط إذا احتجنا Container Transform حقيقي.
- لا نغير `_create` أو `_join` أو RPCs.

## المرحلة 4 — الانتقال بين الصفحات

### القاعدة
- صفحات متجاورة في نفس hierarchy: Shared Axis أفقي خفيف.
- صفحة مختلفة أو إعدادات: Fade Through.
- لا حركة أفقية عامة لكل شيء، خصوصاً مع RTL.
- انتقالات الـBottom Navigation تبقى خفيفة ولا تعيد بناء الصفحة بشكل مزعج.

### المرشحون للفحص
- Home → Operations.
- Home/Settings → Workspaces.
- أي route فعلي في `app_router.dart`.

## الترتيب والتنفيذ

1. موافقة على هذه الخطة.
2. تنفيذ المرحلة 1 فقط: حركة الرقم والزر.
3. `flutter analyze` وفحص diff.
4. توقف ومراجعة على جهاز/محاكي إن أمكن.
5. بعد الموافقة، تنفيذ المرحلة 2.
6. ثم المرحلة 3.
7. ثم المرحلة 4.
8. في النهاية فحص شامل، وبعد طلب صريح فقط يتم البناء.

## معايير القبول للمرحلة 1

- الضغط على 5 يعطي feedback سريعاً وغير مزعج.
- القيمة 5 تدخل من الأسفل بشكل واضح خلال أقل من 200ms.
- كتابة 500 لا تسبب اهتزازاً أو تغييراً كبيراً في حجم الواجهة.
- الحذف يعمل بحركة معاكسة هادئة.
- لا يتغير الناتج الحسابي أو ترتيب الأزرار.
- RTL ما زال صحيحاً.
- `flutter analyze` لا يعطي error.
