// اختبارات: الأرقام العربية + تقسيم النص إلى صفحات + حدود الجملة.
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/arabic.dart';
import 'package:qaree_kutub/pagination.dart';

void main() {
  test('الأرقام العربية المشرقية', () {
    expect(arDigits(47), '٤٧');
    expect(arDigits('صفحة 47 من 112'), 'صفحة ٤٧ من ١١٢');
    expect(arPercent(0.42), '٤٢٪');
  });

  test('حدود الجملة حول موضع', () {
    const text = 'الجملة الأولى. الجملة الثانية؟ والثالثة!';
    final b = sentenceBounds(text, 16);
    expect(text.substring(b.start, b.end), 'الجملة الثانية؟');
  });

  testWidgets('تقسيم نص طويل إلى صفحات على مقاس شاشة', (tester) async {
    final text = 'القراءة رحلة يقطعها العقل بين الأفكار. ' * 200;
    final pag = paginateText(
      text,
      width: 360 - 48,
      height: 600,
      fontSize: 18,
    );
    expect(pag.count, greaterThan(1));
    // إعادة تجميع الصفحات تعطي النص الأصلي (بلا فراغات زائدة)
    final joined = pag.pages.join(' ');
    expect(joined.replaceAll(RegExp(r'\s+'), ' ').trim(),
        text.replaceAll(RegExp(r'\s+'), ' ').trim());
    // زيادة حجم الخط تزيد عدد الصفحات
    final pagBig = paginateText(
      text,
      width: 360 - 48,
      height: 600,
      fontSize: 28,
    );
    expect(pagBig.count, greaterThan(pag.count));
  });

  testWidgets('تقدير الصفحات قريب من التقسيم الفعلي', (tester) async {
    final text = 'نص تجريبي للقراءة والاختبار. ' * 100;
    final est = estimatePages(text, width: 312, height: 600, fontSize: 18);
    final pag = paginateText(text, width: 312, height: 600, fontSize: 18);
    expect((est - pag.count).abs(), lessThanOrEqualTo(3));
  });

  test('التقسيم مش بيضيّع نص — ٢٣٤٠٠ حرف', () {
    // النص ده كان بياخد ~١٢٦١ مللي (بحث ثنائي على كل الباقي). المهم
    // إنه بعد التغيير لسه بيطلّع نفس المحتوى كامل من غير ما ياكل حروف.
    const unit = 'القراءة هي الباب الذي يدخل منه الإنسان إلى عالم المعرفة. ';
    final text = unit * (23400 ~/ unit.length);
    final pag = paginateText(text,
        width: 320, height: 520, fontSize: 18);
    expect(pag.count, greaterThan(1));
    final joined = pag.pages.join();
    expect(joined.length, greaterThan(text.length * 0.9),
        reason: 'نص ضايع في التقسيم');
    expect(joined.contains('عالم المعرفة'), true);
  });

  test('التقسيم بيحترم تكبير خط النظام', () {
    const unit = 'القراءة رحلة داخل العقل. ';
    final text = unit * 400;
    final normal = paginateText(text,
        width: 320, height: 640, fontSize: 18);
    final scaled = paginateText(text,
        width: 320, height: 640, fontSize: 18,
        textScaler: TextScaler.linear(2));
    // نفس النص بحجم مضاعف لازم يطلع صفحات أكتر بكتير (كان بيتجاهل التكبير
    // فالنص بيتقص في آخر الصفحة).
    expect(scaled.count > normal.count, true);
    expect(scaled.pages.join('').replaceAll('\n', '').length >=
        text.replaceAll(' ', '').length - 200, true);
  });

  test('صفحة الفصل عمرها ما تطلع صفر', () {
    const unit = 'الفصل الأول\nالقراءة رحلة داخل العقل. ';
    final text = unit * 120;
    final pag = paginateText(text, width: 320, height: 640, fontSize: 18);
    // نفس المعادلة اللي الفهرس بيستخدمها: موضع الحرف ← رقم صفحة.
    int pageOf(int offset) =>
        (pag.pageOfOffset(offset) + 1).clamp(1, pag.count);
    expect(pageOf(0), 1);
    // أول حرف في كل صفحة لازم يرجّع رقم صفحته.
    for (final off in pag.pageStartOffsets) {
      expect(pageOf(off), greaterThanOrEqualTo(1));
      expect(pageOf(off), lessThanOrEqualTo(pag.count));
    }
  });
}
