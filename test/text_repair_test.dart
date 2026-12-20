// اختبار إصلاح تكرار عنوان الفصل في كتاب متخزّن (قبل إصلاح الاستيراد).
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/models.dart';
import 'package:qaree_kutub/text_repair.dart';

void main() {
  test('سطر العنوان المكرر بيتشال والمواضع بتتظبط', () {
    final text = 'الفصل 1\nالفصل 1\nأول فصل.\n\n'
        'الفصل 2\nالفصل 2\nتاني فصل.\n';
    final chapters = [
      const Chapter(title: 'الفصل 1', startPage: 1, charOffset: 0),
      Chapter(
          title: 'الفصل 2',
          startPage: 2,
          charOffset: text.indexOf('الفصل 2\nالفصل 2')),
    ];
    final rep = dedupeChapterHeadings(text, chapters);
    expect(rep.changed, true);
    expect(rep.removedLines, 2);
    expect(rep.text.split('الفصل 1').length - 1, 1);
    expect(rep.text.split('الفصل 2').length - 1, 1);
    expect(rep.text.contains('أول فصل.'), true);
    expect(rep.text.contains('تاني فصل.'), true);
    // موضع الفصل التاني لسه بيشاور على عنوانه في النص الجديد.
    final off = rep.chapters.firstWhere((c) => c.title == 'الفصل 2').charOffset;
    expect(rep.text.startsWith('الفصل 2', off), true);
  });

  test('كتاب سليم مابيتغيرش', () {
    const text = 'الفصل 1\nنص.\n\nالفصل 2\nنص تاني.';
    final chapters = [
      const Chapter(title: 'الفصل 1', startPage: 1, charOffset: 0),
      const Chapter(title: 'الفصل 2', startPage: 2, charOffset: 14),
    ];
    final rep = dedupeChapterHeadings(text, chapters);
    expect(rep.changed, false);
    expect(rep.text, text);
  });
}
