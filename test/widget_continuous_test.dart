// اختبار وضع «تمرير متصل»: الموضع بيتحفظ، والتبديل بين الوضعين مايضيّعوش،
// والتحديد/النسخ شغال في الوضع المتصل.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/main.dart';
import 'package:qaree_kutub/store.dart';

import 'widget_helpers.dart';

void main() {
  late final Directory tmp;
  late final AppStore store;

  setUpAll(() async {
    (tmp, store) = await initWidgetStore();
  });

  tearDownAll(() async {
    try {
      await tmp.delete(recursive: true);
    } catch (_) {}
  });

  testWidgets('التبديل لتمرير متصل بيحافظ على الصفحة والتحديد شغال',
      (tester) async {
    final book = (await tester.runAsync(() async {
      return store.addTextBook(
        title: 'كتاب التمرير',
        text: 'القراءة رحلة داخل العقل، كل صفحة فيها فكرة جديدة. ' * 400,
      );
    }))!;
    await tester.runAsync(
        () => store.saveProgress(book.id, page: 5, charOffset: 0));
    await tester.pumpWidget(MyApp(store: store));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('افتح على صفحة ٥'));
    await waitReal(tester);
    expect(find.textContaining('صفحة ٥ من'), findsWidgets);

    // نبدّل لتمرير متصل زي ما المستخدم بيعمل من شيت «شكل الصفحة».
    await tester.runAsync(() async => store.fitMode = 'scroll');
    await waitReal(tester, 1200);
    await waitReal(tester, 1200);

    // الموضع اتحفظ: نفس رقم الصفحة قبل وبعد التبديل.
    expect(find.textContaining('صفحة ٥ من'), findsWidgets);
    expect(tester.takeException(), isNull);

    // ضغط مطوّل على النص في الوضع المتصل بيفتح بار «حفظ/تعليق/نسخ/رجوع».
    await tester.longPressAt(const Offset(180, 300));
    await tester.pump();
    await tester.pump();
    expect(find.text('نسخ'), findsOneWidget);
    expect(find.text('تعليق'), findsOneWidget);

    // رجوع لوضع الصفحات مايرميش استثناء والرقم يفضل زي ما هو.
    await tester.runAsync(() async => store.fitMode = 'page');
    await waitReal(tester, 1200);
    expect(tester.takeException(), isNull);
    expect(find.textContaining('صفحة ٥ من'), findsWidgets);
    await drain(tester);
  });
}
