// تصدير العلامات والملاحظات كملف نصي عربي مفهوم — دالة نقية عشان تتختبر.
import 'arabic.dart';
import 'models.dart';

String _date(int epochMs) {
  final d = DateTime.fromMillisecondsSinceEpoch(epochMs);
  final y = arDigits('${d.year}');
  final m = arDigits(d.month.toString().padLeft(2, '0'));
  final day = arDigits(d.day.toString().padLeft(2, '0'));
  return '$y/$m/$day';
}

/// نص التصدير: عنوان الكتاب، وكل علامة بترتيب الصفحات، مع الاقتباس
/// والملاحظة والتاريخ والفصل.
String buildNotesText({
  required String bookTitle,
  String author = '',
  required List<BookmarkItem> marks,
  DateTime? exportedAt,
}) {
  final now = exportedAt ?? DateTime.now();
  final sorted = [...marks]
    ..sort((a, b) => a.page != b.page
        ? a.page.compareTo(b.page)
        : a.createdAt.compareTo(b.createdAt));
  final b = StringBuffer();
  b.writeln('علامات وملاحظات: $bookTitle');
  if (author.trim().isNotEmpty) b.writeln('المؤلف: $author');
  b.writeln('عدد العلامات: ${arDigits(sorted.length)}');
  b.writeln('تاريخ التصدير: ${_date(now.millisecondsSinceEpoch)}');
  b.writeln('──────────────');
  b.writeln();
  if (sorted.isEmpty) {
    b.writeln('مفيش علامات أو ملاحظات في الكتاب ده.');
    return b.toString();
  }
  for (var i = 0; i < sorted.length; i++) {
    final m = sorted[i];
    final head = StringBuffer('[${arDigits(i + 1)}] صفحة ${arDigits(m.page)}');
    if (m.chapter.trim().isNotEmpty) head.write(' · ${m.chapter}');
    b.writeln(head);
    if (m.quote.trim().isNotEmpty) {
      b.writeln('الاقتباس: «${m.quote.trim()}»');
    }
    if (m.note.trim().isNotEmpty) {
      b.writeln('ملاحظة: ${m.note.trim()}');
    }
    b.writeln('التاريخ: ${_date(m.createdAt)}');
    b.writeln();
  }
  return b.toString();
}
