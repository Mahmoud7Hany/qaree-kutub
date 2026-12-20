// إصلاح الكتب النصية المخزّنة قبل إصلاح الاستيراد: كان سطر عنوان الفصل
// بيتكتب مرتين في أول كل فصل. بنصلّحه وقت الفتح بدل ما نطلب من المستخدم
// يحذف الكتاب ويرفعه تاني. الدالة نقية عشان تتختبر.
import 'models.dart';

/// نتيجة الإصلاح: النص والفصول بعد شيل سطر العنوان المكرر.
class RepairedText {
  final String text;
  final List<Chapter> chapters;
  final int removedLines;
  const RepairedText(this.text, this.chapters, this.removedLines);
  bool get changed => removedLines > 0;
}

/// يشيل سطر العنوان المكرر لما أول سطرين في الفصل يبقوا نفس عنوان الفصل.
RepairedText dedupeChapterHeadings(String text, List<Chapter> chapters) {
  if (text.isEmpty || chapters.isEmpty) {
    return RepairedText(text, chapters, 0);
  }
  final ascending = [...chapters]..sort((a, b) => a.charOffset.compareTo(b.charOffset));
  var out = text;
  var removed = 0;
  // كل سطر بنشيله بيقصّر النص، فالمواضع اللي بعده بتنزل بمقداره.
  var shift = 0;
  final fixed = <Chapter>[];
  for (final c in ascending) {
    final title = c.title.trim();
    final off = c.charOffset - shift;
    if (title.isNotEmpty && off >= 0 && off < out.length) {
      final dup = '$title\n$title';
      if (out.startsWith(dup, off)) {
        out = out.replaceRange(off, off + title.length + 1, '');
        shift += title.length + 1;
        removed++;
      }
    }
    fixed.add(Chapter(
      title: c.title,
      startPage: c.startPage,
      charOffset: off,
    ));
  }
  return RepairedText(out, fixed, removed);
}
