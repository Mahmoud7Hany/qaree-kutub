// اختبار حساب الصفحة من هندسة الكروت (وضع التمرير المتصل).
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/scroll_math.dart';

void main() {
  test('الصفحة اللي فوق من أعلى الكروت', () {
    const tops = [0.0, 600.0, 1200.0, 1800.0];
    expect(pageIndexAtOffset(tops, 0), 1);
    expect(pageIndexAtOffset(tops, 12), 1);
    expect(pageIndexAtOffset(tops, 610), 2);
    expect(pageIndexAtOffset(tops, 1250), 3);
    expect(pageIndexAtOffset(tops, 5000), 4);
  });

  test('قبل أول كارت (مساحة فوق) بترجع أول صفحة', () {
    const tops = [12.0, 600.0];
    expect(pageIndexAtOffset(tops, 0), 1);
    expect(pageIndexAtOffset(tops, 0, fallback: 7), 7);
  });

  test('قائمة فاضية بترجع الاحتياطي', () {
    expect(pageIndexAtOffset(const [], 0, fallback: 3), 3);
  });
}
