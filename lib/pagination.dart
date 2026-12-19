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
  TextScaler textScaler = TextScaler.noScaling,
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
  // ارتفاع السطر لازم يتحسب بالحجم الفعلي بعد تكبير خط النظام، وإلا
  // التقسيم بيتجاهل التكبير والنص بيتقص في آخر الصفحة.
  final lineHeight = textScaler.scale(fontSize) * 1.9;
  final maxLines = (height / lineHeight).floor().clamp(1, 10000);

  bool fits(int start, int len) {
    final tp = TextPainter(
      text: TextSpan(text: clean.substring(start, start + len), style: style),
      textDirection: textDirection,
      maxLines: maxLines,
      textScaler: textScaler,
    );
    tp.layout(maxWidth: width);
    final ok = !tp.didExceedMaxLines && tp.height <= height + 1;
    // تحرير الـTextPainter فورًا — من غير كده كل قياس بيسيب موارد
    // والذاكرة بتتراكم مع كل تقسيم.
    tp.dispose();
    return ok;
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
    // البحث كان ثنائي على كل الباقي من النص، فكل صفحة كانت بتقيس
    // مئات المرات على نص طويل — النتيجة تربيعية (٢٣٤٠٠ حرف = ١٢٦١ مللي).
    // دلوقتي: تقدير أولي لعدد حروف الصفحة، وبعدها نمو أسّي لحد ما يزيد
    // عن اللي بيسع، وبعدها بحث ثنائي في نافذة صغيرة حواليه — النتيجة
    // خطية تقريبًا.
    final guess = (maxLines * 60).clamp(1, remaining);
    var lo = 1;
    var hi = guess;
    if (fits(start, guess)) {
      lo = guess;
      hi = guess;
      // كبّر بالأسّية لحد ما الصفحة تبقى أكبر من اللي بيسع
      while (hi < remaining) {
        final next = (hi * 2).clamp(1, remaining);
        if (next <= hi) break;
        if (fits(start, next)) {
          lo = next;
          hi = next;
        } else {
          hi = next;
          break;
        }
      }
      if (lo >= remaining) hi = remaining;
    } else {
      hi = guess;
    }
    if (lo > hi) lo = 1;
    var best = lo;
    while (lo <= hi) {
      final mid = (lo + hi) ~/ 2;
      if (fits(start, mid)) {
        best = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    if (best < 1) best = 1;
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
  TextScaler textScaler = TextScaler.noScaling,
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
    textScaler: textScaler,
  );
  tp.layout(maxWidth: width);
  final metrics = tp.computeLineMetrics();
  // الـTextPainter لازم يتحرر — كان بيسيب موارد مع كل تقدير.
  if (metrics.isEmpty) {
    tp.dispose();
    return 1;
  }
  final lineHeight = metrics.first.height;
  final linesPerPage = (height / lineHeight).floor().clamp(1, 10000);
  final charsPerLine = sample.length / metrics.length;
  tp.dispose();
  final charsPerPage = charsPerLine * linesPerPage;
  if (charsPerPage <= 0) return 1;
  return (text.length / charsPerPage).ceil().clamp(1, 100000);
}

/// هل النص عربي؟ — لتحديد اتجاه صفحة الكتاب النصي.
TextDirection directionOf(String text) =>
    isMostlyArabic(text) ? TextDirection.rtl : TextDirection.ltr;
