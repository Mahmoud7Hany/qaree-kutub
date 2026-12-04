// واجهة طبقة نص PDF — النسخة الحقيقية على الويب فقط (pdf.js)،
// وعلى غير الويب ترجّع null فتبقى الصفحة صورة كما هي.
export 'pdf_text_stub.dart' if (dart.library.js_interop) 'pdf_text_web.dart';
