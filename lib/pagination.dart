// تقسيم نص طويل إلى صفحات على مقاس الشاشة.
// يقيس النص فعلياً بـ TextPainter (بحث ثنائي عن أكبر عدد حروف يلائم الصفحة)
// فيعيد التقسيم عند تغيّر حجم الخط أو مقاس الشاشة.
library;

import 'package:flutter/material.dart';

import 'arabic.dart';

/// نتيجة التقسيم: قائمة الصفحات + بداية كل صفحة داخل النص الكامل.
class Pagination {
  final List<String> pages;
  final List<int> pageStartOffsets; // موضع بداية كل صفحة في النص الأصلي

  const Pagination(this.pages, this.pageStartOffsets);

  int get count => pages.length;

  /// رقم الصفحة (0-based) التي تحتوي موضع الحرف [offset].
  int pageOfOffset(int offset) {
    var page = 0;
    for (var i = 0; i < pageStartOffsets.length; i++) {
      if (pageStartOffsets[i] <= offset) {
        page = i;
      } else {
        break;
      }
    }
    return page;
  }
}

/// يقسّم [text] إلى صفحات تناسب صندوقاً عرضه [width] وارتفاعه [height].
/// [fontSize] حجم خط النص الأساسي، و[textDirection] اتجاه النص.
Pagination paginateText(
  String text, {
  required double width,
  required double height,
  required double fontSize,
  TextDirection textDirection = TextDirection.rtl,
  String fontFamily = 'NotoNaskhArabic',
}) {
  final clean = text.replaceAll('\r\n', '\n');
  if (clean.trim().isEmpty) {
    return const Pagination([''], [0]);
  }
  final style = TextStyle(
    fontSize: fontSize,
    height: 1.9,
    fontFamily: fontFamily,
    color: Colors.black,
  );
  final lineHeight = fontSize * 1.9;
  final maxLines = (height / lineHeight).floor().clamp(1, 10000);

  bool fits(int start, int len) {
    final tp = TextPainter(
      text: TextSpan(text: clean.substring(start, start + len), style: style),
      textDirection: textDirection,
      maxLines: maxLines,
    );
    tp.layout(maxWidth: width);
    return !tp.didExceedMaxLines && tp.height <= height + 1;
  }

  final pages = <String>[];
  final offsets = <int>[];
  var start = 0;
  while (start < clean.length) {
    // تخطَّ الفراغات في بداية الصفحة
    while (start < clean.length && clean[start].trim().isEmpty) {
      start++;
    }
    if (start >= clean.length) break;
    offsets.add(start);
    final remaining = clean.length - start;
    // بحث ثنائي: أكبر طول يلائم الصفحة
    var lo = 1;
    var hi = remaining;
    var best = 1;
    while (lo <= hi) {
      final mid = (lo + hi) ~/ 2;
      if (fits(start, mid)) {
        best = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    var end = start + best;
    // قصّ عند حدود كلمة إن أمكن (لا نقصّ منتصف كلمة)
    if (end < clean.length) {
      var cut = end;
      while (cut > start + 1 && clean[cut - 1].trim().isNotEmpty) {
        cut--;
      }
      if (cut > start + 20) end = cut;
    }
    pages.add(clean.substring(start, end).trim());
    start = end;
  }
  if (pages.isEmpty) {
    pages.add('');
    offsets.add(0);
  }
  return Pagination(pages, offsets);
}

/// تقدير سريع لعدد الصفحات قبل التقسيم الكامل (لسطر «هيتقسّم على N صفحة»).
/// يُعايَر بقياس فعلي لعيّنة من النص بـ TextPainter (يتكيف مع الخط والمقاس).
int estimatePages(
  String text, {
  required double width,
  required double height,
  required double fontSize,
}) {
  if (text.trim().isEmpty) return 0;
  final style = TextStyle(
    fontSize: fontSize,
    height: 1.9,
    fontFamily: 'NotoNaskhArabic',
  );
  final sample = text.length > 800 ? text.substring(0, 800) : text;
  final tp = TextPainter(
    text: TextSpan(text: sample, style: style),
    textDirection: directionOf(text),
    maxLines: 100000,
  );
  tp.layout(maxWidth: width);
  final metrics = tp.computeLineMetrics();
  if (metrics.isEmpty) return 1;
  final lineHeight = metrics.first.height;
  final linesPerPage = (height / lineHeight).floor().clamp(1, 10000);
  final charsPerLine = sample.length / metrics.length;
  final charsPerPage = charsPerLine * linesPerPage;
  if (charsPerPage <= 0) return 1;
  return (text.length / charsPerPage).ceil().clamp(1, 100000);
}

/// هل النص عربي؟ — لتحديد اتجاه صفحة الكتاب النصي.
TextDirection directionOf(String text) =>
    isMostlyArabic(text) ? TextDirection.rtl : TextDirection.ltr;
