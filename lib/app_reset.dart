// إعادة ضبط التطبيق: على الويب بنمسح التخزين والكاش والـservice worker من
// الجافاسكريبت، وعلى غير الويب مفيش حاجة تتعمل.
export 'app_reset_stub.dart' if (dart.library.js_interop) 'app_reset_web.dart';
