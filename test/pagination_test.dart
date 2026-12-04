// اختبارات: الأرقام العربية + تقسيم النص إلى صفحات + حدود الجملة.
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
}
