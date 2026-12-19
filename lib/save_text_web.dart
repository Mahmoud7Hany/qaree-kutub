import 'dart:js_interop';

@JS('__qareeDownloadText')
external bool _download(JSString name, JSString text);

/// تنزيل ملف نصي على الويب (بدل حوار الحفظ).
bool downloadTextFile(String name, String text) =>
    _download(name.toJS, text.toJS);
