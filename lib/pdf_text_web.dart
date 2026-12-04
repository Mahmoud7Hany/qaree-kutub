// طبقة نص PDF على الويب: pdf.js المحلي يستخرج نص الصفحة بإحداثياتها،
// فنرسم فوق الصورة نصاً شفافاً قابلاً للتحديد في نفس مكان الحروف.
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

@JS('__pdfOpen')
external JSPromise<JSString> _jsPdfOpen(JSUint8Array bytes);

@JS('__pdfTextPage')
external JSPromise<JSString> _jsPdfTextPage(JSString key, JSNumber page);

class PdfTextItem {
  final String text;
  final double x, y, w, h; // إحداثيات الصفحة بالنقاط
  final bool rtl;
  const PdfTextItem(this.text, this.x, this.y, this.w, this.h, this.rtl);
}

class PdfTextPage {
  final double width, height;
  final List<PdfTextItem> items;
  const PdfTextPage(this.width, this.height, this.items);
}

/// يفتح المستند داخل pdf.js ويرجّع مفتاحه، أو null لو فشل.
Future<String?> openPdfText(Uint8List bytes) async {
  try {
    final key = (await _jsPdfOpen(bytes.toJS).toDart).toDart;
    return key.isEmpty ? null : key;
  } catch (_) {
    return null;
  }
}

/// نص صفحة واحدة بإحداثياتها، أو null لو تعذّر.
Future<PdfTextPage?> pdfTextPage(String key, int page) async {
  try {
    final raw = (await _jsPdfTextPage(key.toJS, page.toJS).toDart).toDart;
    if (raw.isEmpty) return null;
    final m = jsonDecode(raw) as Map<String, dynamic>;
    final items = <PdfTextItem>[];
    for (final e in (m['items'] as List)) {
      final o = e as Map<String, dynamic>;
      final t = (o['t'] as List).cast<num>();
      items.add(PdfTextItem(
        o['s'] as String,
        t[4].toDouble(),
        t[5].toDouble(),
        (o['w'] as num).toDouble(),
        (o['h'] as num).toDouble(),
        (o['d'] as String) == 'rtl',
      ));
    }
    return PdfTextPage(
        (m['w'] as num).toDouble(), (m['h'] as num).toDouble(), items);
  } catch (_) {
    return null;
  }
}
