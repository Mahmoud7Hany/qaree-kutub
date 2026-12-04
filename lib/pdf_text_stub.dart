// بديل غير الويب: لا توجد طبقة نص (الصفحة صورة فقط).
import 'dart:typed_data';

class PdfTextItem {
  final String text;
  final double x, y, w, h;
  final bool rtl;
  const PdfTextItem(this.text, this.x, this.y, this.w, this.h, this.rtl);
}

class PdfTextPage {
  final double width, height;
  final List<PdfTextItem> items;
  const PdfTextPage(this.width, this.height, this.items);
}

Future<String?> openPdfText(Uint8List bytes) async => null;

Future<PdfTextPage?> pdfTextPage(String key, int page) async => null;
