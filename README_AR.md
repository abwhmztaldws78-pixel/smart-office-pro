# SMART OFFICE PRO

## التشغيل
```
flutter create . --platforms=windows,android
flutter pub get
flutter run -d windows   # أو جهاز Android
flutter build windows --release
flutter build apk --release
flutter build appbundle --release
```
المثبت: Inno Setup / MSIX بعد بناء Windows. لا يمكن توليد EXE/APK موقّع داخل هذه المحادثة لعدم وجود Flutter SDK و Android SDK و Windows toolchain هنا.

## البناء التلقائي على GitHub (Android APK)
يحتوي المشروع على ملف `.github/workflows/build-apk.yml` الذي يقوم تلقائياً بـ:
- تثبيت التبعيات (`flutter pub get`)
- فحص الكود (`flutter analyze --no-fatal-infos`)
- تشغيل الاختبارات (`flutter test`)
- بناء نسخة Android APK قابلة للتثبيت (`flutter build apk --release`)
- رفع الملف إلى **Actions Artifacts** ونشره في **GitHub Releases**

## الإصلاحات التي تمت
- ترقية `file_picker` من `^8.1.2` إلى `^13.6.3` لحل خطأ `CheckAarMetadata` (`compileSdk` android-34 مقابل android-36).
- إصلاح محرك الصيغ الرياضية `lib/core/formula_engine.dart` لدعم عوامل المقارنة (`>`, `<`, `>=`, `<=`, `=`, `==`, `<>`, `!=`)، والمسافات، وحالة الأحرف، وأسّ `math.pow`، والنطاقات الفارغة.
- إضافة ملفات منصتي `android` و `windows` وضبط اسم التطبيق إلى `SMART OFFICE PRO`.
- إصلاح `analysis_options.yaml` و `test/widget_test.dart` وتوسيع اختبارات `test/formula_engine_test.dart`.

