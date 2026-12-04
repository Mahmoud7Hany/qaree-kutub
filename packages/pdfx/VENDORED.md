# pdfx — نسخة Vendored (مضمّنة في الريبو)

المصدر: حزمة `pdfx` إصدار **2.9.2** من pub.dev (MIT — راجع `LICENSE`).
نُسخت هنا (بدون مجلد `example/`) لأن إصدارات pub الرسمية لا تبني
مع Flutter 3.24.5:

- `2.9.2` و`2.10.0`: كود أندرويد `Messages.kt` ينفذ
  `onSurfaceAvailable` / `onSurfaceCleanup` من واجهة
  `TextureRegistry.SurfaceProducer.Callback`، وهما غير موجودين
  في محرك Flutter 3.24–3.28 (فيها `onSurfaceCreated` /
  `onSurfaceDestroyed` فقط) فيفشل تجميع Kotlin.
- `2.11.x`: يشترط Flutter ‏>= 3.29.0 (راجع CHANGELOG، issue#580).

## الترقيع الوحيد

`android/src/main/kotlin/io/scer/pdfx/Messages.kt` (داخل `registerTexture`):

- `onSurfaceAvailable()` ← `onSurfaceCreated()` (نفس الجسم: رسم المستند عند جهوزية السطح)
- `onSurfaceCleanup()` ← `onSurfaceDestroyed()` (نفس الجسم: تجاهل)

باقي الحزمة مطابق لـ 2.9.2 حرفياً، وواجهة Dart لم تتغير.

## متى نلغي الـ Vendoring؟

عند ترقية Flutter إلى ‏>= 3.29: احذف مجلد `packages/pdfx/`، وأعد
`pdfx: ^2.11.1` في `pubspec.yaml`، واحذف هذا الملف.
- ترقيع ثانٍ: web/pdfjs.dart ‏pdfjsGetDocumentFromData ينسخ الـ buffer قبل تمريره لـ pdf.js (وإلا يُفرَّغ الأصل ويفشل الحفظ في Hive).
