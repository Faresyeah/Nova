# Nova Cinema — Android أصلي

هذا تطبيق Flutter أصلي، وليس WebView. يبقى موقع Flask وواجهاته كما هي في جذر المشروع. يحتوي هذا المجلد على Android scaffold وGradle Wrapper لتكون بيئة البناء كاملة، مع PiP أصلي وأيقونة المشروع.

## قبل الاستخدام

يحتاج الهاتف إلى عنوان HTTPS عام يمكنه الوصول إلى خادم Flask المنشور. لا يوجد في ملفات الموقع نطاق إنتاج ثابت، لذا اضبط GitHub Repository Variable باسم `NOVA_API_BASE_URL` على عنوان كامل مثل:

```text
https://YOUR-VERCEL-DOMAIN.vercel.app/api/index
```

في GitHub: **Settings → Secrets and variables → Actions → Variables → New repository variable**. يمكن أيضاً ضبط العنوان من **الإعدادات → مصدر البيانات** داخل التطبيق. لا تضع مفاتيح خاصة أو كلمات مرور في هذا المتغير. إذا لم يُضبط العنوان، سيُبنى التطبيق لكن يجب إدخال عنوان الخدمة من الإعدادات قبل تحميل الكتالوج.

## البناء المحلي

المتطلبات: Flutter 3.50.3، Java 17، Android SDK. من جذر المستودع:

```bash
cd android_app
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
dart run flutter_launcher_icons
python3 tool/configure_android.py
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64 --dart-define=NOVA_API_BASE_URL=https://YOUR-DOMAIN.vercel.app/api/index
```

ينتج ملفان: `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk` لأجهزة ARM 32-bit و`app-arm64-v8a-release.apk` لأجهزة ARM 64-bit. GitHub Actions ينفذ التحليل والاختبارات والبناء ويرفع الملفين كـ workflow artifacts.

## ما يعمل في هذا الإصدار

- Splash باسم NOVA CINEMA، ثم اختيار لغة أول مرة (العربية/English/Français) وجولة تعريف قصيرة مع تخطٍ.
- واجهة Flutter داكنة أصلية: الرئيسية والهيرو والبحث والتصفح والتفاصيل والمواسم والحلقات وقائمتي.
- مشغل Android عبر `video_player` (ExoPlayer)، حفظ موضع المشاهدة محلياً، الاستئناف من الرئيسية، والتحريك ±10 ثوانٍ.
- PiP أصلي على Android 8.0+، بتهيئة Android Manifest و`MainActivity.kt` من `tool/configure_android.py`.
- إعدادات عنوان API واللغة والألوان ومعلومات التطبيق ورابط Instagram `https://instagram.com/sxnaxke`، مع اسم `By FaresCodeX`.

الاستئناف والمفضلة محفوظان على الجهاز فقط؛ لا توجد مزامنة بين الأجهزة. يجب أن يدعم مصدر الفيديو المشغل الأصلي وأن يظل رابط المصدر متاحاً. ملفات التنزيلات والغرف والإشعارات ليست مفعلة في هذا الإصدار.

## التوقيع والنشر

المخرجات من GitHub Actions معدّة للاختبار/التثبيت المباشر وموقعة بمفتاح debug الافتراضي للمشروع. ليست جاهزة للنشر في Google Play حتى تضبط keystore وتوقيع release خاصاً بك. لم يُختبر APK على جهاز ARM حقيقي هنا.
