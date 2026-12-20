// اختبار تصدير العلامات والملاحظات كنص.
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/export_notes.dart';
import 'package:qaree_kutub/models.dart';

BookmarkItem mk(int page, {String quote = '', String note = '', int at = 0,
        String chapter = ''}) =>
    BookmarkItem(
      id: 'm$page$at',
      bookId: 'b',
      page: page,
      quote: quote,
      note: note,
      createdAt: at,
      chapter: chapter,
    );

void main() {
  test('التصدير فيه العنوان والاقتباس والملاحظة ومرتب بالصفحات', () {
    final text = buildNotesText(
      bookTitle: 'الأيام',
      author: 'طه حسين',
      marks: [
        mk(9, quote: 'الصفحة التاسعة', at: 1000),
        mk(3, quote: 'الصفحة الثالثة', note: 'ملاحظة مهمة', at: 2000,
            chapter: 'الفصل الأول'),
      ],
      exportedAt: DateTime(2026, 12, 20),
    );
    expect(text.contains('علامات وملاحظات: الأيام'), true);
    expect(text.contains('طه حسين'), true);
    expect(text.contains('عدد العلامات: ٢'), true);
    // الترتيب: صفحة ٣ قبل ٩
    expect(text.indexOf('الصفحة الثالثة') < text.indexOf('الصفحة التاسعة'), true);
    expect(text.contains('«الصفحة الثالثة»'), true);
    expect(text.contains('ملاحظة: ملاحظة مهمة'), true);
    expect(text.contains('الفصل الأول'), true);
    expect(text.contains('٢٠٢٦/١٢/٢٠'), true);
  });

  test('كتاب بلا علامات', () {
    final text = buildNotesText(bookTitle: 'كتاب', marks: const []);
    expect(text.contains('مفيش علامات'), true);
  });

  test('مفيش سطر مؤلف لما الاسم مجرد اسم تلقائي من الاستيراد', () {
    for (final a in ['ملف PDF', 'كتاب نصي', 'كتاب EPUB', 'كتاب تجريبي']) {
      final text = buildNotesText(
        bookTitle: 'كتاب',
        author: a,
        marks: [mk(1, quote: 'اقتباس')],
        exportedAt: DateTime(2026, 12, 20),
      );
      expect(text.contains('المؤلف:'), false, reason: 'ظهر مؤلف تلقائي: $a');
    }
    // مؤلف حقيقي بيتكتب عادي.
    final real = buildNotesText(
      bookTitle: 'كتاب',
      author: 'طه حسين',
      marks: [mk(1)],
      exportedAt: DateTime(2026, 12, 20),
    );
    expect(real.contains('المؤلف: طه حسين'), true);
  });
}
