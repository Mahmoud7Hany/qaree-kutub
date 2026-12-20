// اختبار عدد صفحات الـPDF: المستند المفتوح هو مصدر الحقيقة الوحيد.
//
// قبل الإصلاح كان الرقم المحفوظ في الكتاب (٣١٠) هو اللي بيبني العدّاد
// والمتبقي وقائمة الصفحات، بينما الهيدر بياخد ٣٦٠ من المستند — فالسطر
// بيقول «صفحة ١ من ٣٦٠» وتحته «فاضل ٣٠٩ صفحة»، وآخر ٥٠ صفحة ما كانتش
// بتتعرض خالص.
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/reading_progress.dart';

void main() {
  test('عدد المستند يغلب الرقم المحفوظ المخالف', () {
    expect(pdfTotalPages(docPages: 360, savedTotal: 310), 360);
    expect(remainingPagesOf(total: 360, currentPage: 1), 359);
  });

  test('قبل فتح المستند بنستخدم المحفوظ', () {
    expect(pdfTotalPages(docPages: null, savedTotal: 310), 310);
  });

  test('مستند بعدد صفر أو محفوظ صفر مايكسرش الشاشة', () {
    expect(pdfTotalPages(docPages: 0, savedTotal: 310), 310);
    expect(pdfTotalPages(docPages: null, savedTotal: 0), 1);
  });

  test('آخر صفحة متبقي صفر مش سالب', () {
    expect(remainingPagesOf(total: 360, currentPage: 360), 0);
    expect(remainingPagesOf(total: 360, currentPage: 400), 0);
  });
}
