// اختبار معادلة العدّاد الموحّدة: عدد الصفحات والمتبقي.
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/reading_progress.dart';

void main() {
  test('التقسيم الحالي بيغلب العدد المحفوظ القديم', () {
    // كتاب اتقسم قبل كده بخط أكبر (٢٥) وبعدين اتقسم ٢٤.
    expect(effectiveTotalPages(savedTotal: 25, paginationCount: 24), 24);
    // قبل ما التقسيم يخلص بنستخدم المحفوظ.
    expect(effectiveTotalPages(savedTotal: 25, paginationCount: 0), 25);
    // مفيش أي عدد صالح.
    expect(effectiveTotalPages(savedTotal: 0, paginationCount: 0), 1);
  });

  test('آخر صفحة = فاضل ٠', () {
    expect(remainingPagesOf(total: 24, currentPage: 24), 0);
    expect(remainingPagesOf(total: 24, currentPage: 1), 23);
    expect(remainingPagesOf(total: 24, currentPage: 25), 0); // مقصوصة
    expect(remainingPagesOf(total: 24, currentPage: 0), 24);
    expect(remainingPagesOf(total: 0, currentPage: 0), 1);
  });

  test('كارت المكتبة والقارئ نفس الرقم', () {
    for (var total = 1; total <= 40; total++) {
      for (var page = 1; page <= total; page++) {
        final remaining = remainingPagesOf(total: total, currentPage: page);
        expect(remaining, total - page);
        if (page == total) expect(remaining, 0);
      }
    }
  });
}
