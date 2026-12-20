// ويدجتات مشتركة: غلاف مولّد + شريط تقدم + أزرار.
//
// تعديل (١٩ ديسمبر ٢٠٢٦): الغلاف الصغير (٦٢–٧٤ بكسل) بقى يعرض الحرف الأول
// ونوع الكتاب بس، بدل عنوان متقطع زي «كتاب نص عرب…» — العنوان كامل جانب
// الغلاف في نفس الكارت.

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../arabic.dart';
import '../models.dart';
import '../theme.dart';

/// غلاف مولّد للكتاب: تدرّج أخضر/ذهبي حسب البذرة + عنوان + شريط ذهبي سفلي.
class BookCover extends StatelessWidget {
  final Book book;
  final double width;
  final double height;
  final Uint8List? thumb; // صورة أول صفحة PDF إن وُجدت

  const BookCover({
    super.key,
    required this.book,
    required this.width,
    required this.height,
    this.thumb,
  });

  static const _gradients = [
    [Color(0xFF2C6157), Color(0xFF14312A)],
    [Color(0xFF3A5A78), Color(0xFF1D2F42)],
    [Color(0xFF7A5A2E), Color(0xFF3D2C15)],
    [Color(0xFF5B3A5E), Color(0xFF2C1A2E)],
    [Color(0xFF8A3B2E), Color(0xFF401B14)],
  ];

  @override
  Widget build(BuildContext context) {
    final g = _gradients[book.colorSeed % _gradients.length];
    // عنوان كله مسافات كان بيرمي RangeError هنا (trim بيبقى فاضي).
    final t = book.title.trim();
    final initial = t.isEmpty ? '؟' : t[0];
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          colors: g,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (thumb != null)
            Positioned.fill(
              child: Image.memory(thumb!, fit: BoxFit.cover),
            ),
          if (thumb != null)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withOpacity(0.15),
                      Colors.transparent,
                      Colors.black.withOpacity(0.45),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          Positioned(
            right: 10,
            top: 10,
            child: Container(
              width: 4,
              height: height * 0.55,
              decoration: BoxDecoration(
                color: const Color(0xFFD8A75E),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          // محتوى الغلاف بـ Stack (لا Flex) حتى لا يفيض في الكروت الصغيرة
          Positioned(
            top: 8,
            right: 22,
            left: 10,
            child: Text(
              initial,
              style: TextStyle(
                fontFamily: 'NotoKufiArabic',
                fontSize: height * 0.17,
                fontWeight: FontWeight.bold,
                color: Colors.white.withOpacity(0.95),
                height: 1.1,
              ),
            ),
          ),
          Positioned(
            bottom: 12,
            right: 22,
            left: 10,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (width >= 100) ...[
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'NotoKufiArabic',
                      fontSize: height >= 100 ? 13 : 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  book.kind == 'pdf' ? 'ملف PDF' : 'كتاب نصي',
                  style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    fontSize: 10,
                    color: Colors.white.withOpacity(0.75),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: 5,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFF0CE8E), Color(0xFFBE8A3E)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// شريط تقدم ذهبي/أخضر.
class ProgressBar extends StatelessWidget {
  final double fraction;
  final double height;
  final Color? trackColor;
  final Color? fillColor;

  const ProgressBar({
    super.key,
    required this.fraction,
    this.height = 8,
    this.trackColor,
    this.fillColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = QareeColors.of(AppTheme.day);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: Container(
        height: height,
        color: trackColor ?? colors.line,
        child: FractionallySizedBox(
          alignment: Alignment.centerRight,
          widthFactor: fraction.clamp(0.0, 1.0),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  fillColor ?? const Color(0xFF1F4B43),
                  fillColor ?? const Color(0xFF2C6157),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// سطر معلومات صغير: «صفحة ٤٧ من ١١٢ · فاضل ٦٥ صفحة · ٤٢٪».
///
/// الترتيب واحد في كل مكان، والفاصل «·» بيتحط بين الأجزاء الموجودة بس —
/// قبل كده كانت النسبة بتتحط في سطر لوحدها فكان بيطلع فاصل معلّق في الأول،
/// ولما عدد الصفحات مش معروف ما بنكتبش «فاضل» خالص.
String bookStatusLine(Book b, {String? percent}) {
  final parts = <String>[];
  if (b.totalPages > 1) {
    parts.add('صفحة ${arDigits(b.currentPage)} من ${arDigits(b.totalPages)}');
    if (b.remainingPages > 0) {
      parts.add('فاضل ${arDigits(b.remainingPages)} صفحة');
    }
  }
  if (percent != null && percent.isNotEmpty) parts.add(percent);
  return parts.isEmpty ? '—' : parts.join(' · ');
}


/// نص للعرض فقط — مش بيدخل في الـhit-test.
///
/// سبب الوجود: `RenderParagraph.hitTestChildren` بيرمي
/// `ArgumentError: Invalid argument: <double>` على نصوص معينة (جوّه
/// Flutter 3.24.5) فالضغطة اللي بتقع على النص بتضيع. النص عمره ما محتاج
/// يستقبل ضغطات بنفسه — الحاوية (زر/كارت/صف) هي اللي بتستقبلها — فبنلفّه
/// بـIgnorePointer وخلاص.
class PlainText extends StatelessWidget {
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final bool softWrap;
  final TextOverflow? overflow;

  const PlainText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.softWrap = true,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Text(
          data,
          style: style,
          textAlign: textAlign,
          maxLines: maxLines,
          softWrap: softWrap,
          overflow: overflow,
        ),
      );
}
