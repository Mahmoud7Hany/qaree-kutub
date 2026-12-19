// اختبار البحث داخل الكتاب: تشكيل، همزات، حدود، وتكرار.
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/search_index.dart';

void main() {
  test('بحث بسيط بيرجع الموضع الصح والمقتطف', () {
    const text = 'القراءة رحلة داخل العقل. القراءة تصنع الإنسان.';
    final hits = searchInText(text, 'القراءة');
    expect(hits.length, 2);
    expect(hits.first.offset, 0);
    expect(hits.first.snippet.contains('القراءة'), true);
    expect(hits[1].offset, text.indexOf('القراءة', 1));
  });

  test('بيتجاهل التشكيل وأشكال الألف والياء والتاء المربوطة', () {
    const text = 'كتَابٌ عن القراءةِ في المكتبة';
    expect(searchInText(text, 'كتاب').length, 1);
    expect(searchInText(text, 'قراءة').length, 1);
    expect(searchInText(text, 'المكتبه').length, 1);
    expect(searchInText('إنسان آمن', 'انسان امن').length, 1);
  });

  test('كلمة مش موجودة أو استعلام فاضي', () {
    expect(searchInText('نص قصير', 'مش موجود'), isEmpty);
    expect(searchInText('نص قصير', '   '), isEmpty);
  });

  test('الحد الأقصى للنتائج', () {
    final text = 'كلمة ' * 100;
    expect(searchInText(text, 'كلمة', maxHits: 5).length, 5);
  });
}
