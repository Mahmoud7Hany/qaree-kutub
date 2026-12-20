import 'dart:js_interop';

@JS('__qareeDownloadText')
external bool _download(JSString name, JSString text, JSString mime);

/// تنزيل ملف نصي على الويب (بدل حوار الحفظ).
/// النوع بيتحدد عشان ملف النسخة الاحتياطية ينزل JSON مش نص عادي.
bool downloadTextFile(String name, String text,
        {String mime = 'text/plain;charset=utf-8'}) =>
    _download(name.toJS, text.toJS, mime.toJS);
