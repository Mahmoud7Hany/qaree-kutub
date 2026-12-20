// عنوان الكتاب: المسافات الزايدة بتتظبط، والعنوان بيفضل كامل — مفيش قطع.
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/store.dart';

void main() {
  test('عنوان فيه مسافات متكررة بيتخزن كامل بكلمة واحدة بين كل كلمتين', () {
    expect(AppStore.normalizeTitle('  رحلة   في  عالم القراءة  '),
        'رحلة في عالم القراءة');
  });

  test('عنوان عادي مايتغيرش', () {
    expect(AppStore.normalizeTitle('الأيام'), 'الأيام');
  });

  test('عنوان فاضي بيرجع الاسم الاحتياطي', () {
    expect(AppStore.normalizeTitle('   ', fallback: 'كتاب نصي'), 'كتاب نصي');
  });

  test('عنوان طويل بمسافات مايتقطعش', () {
    const t = 'مقدمة في فلسفة التاريخ والحضارة عند ابن خلدون';
    expect(AppStore.normalizeTitle(t), t);
  });
}
