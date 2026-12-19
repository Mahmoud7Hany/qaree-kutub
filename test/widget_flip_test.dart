// اختبار اتجاه التقليب: من اليمين افتراضيًا (زي الكتاب العربي) وبينعكس
// من الإعداد، وبيأثر على مناطق الضغط على طرفي الصفحة.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/screens/reader_screen.dart';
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

  testWidgets('اتجاه التقليب من اليمين افتراضيًا وبينعكس من الإعداد',
      (tester) async {
    final book = (await tester.runAsync(() async {
      return store.addTextBook(
        title: 'كتاب الاتجاه',
        text: 'صفحة بعد صفحة، والقراءة من اليمين للشمال. ' * 400,
      );
    }))!;
    await tester.pumpWidget(MaterialApp(
      home: ReaderScreen(store: store, bookId: book.id),
    ));
    await waitReal(tester, 1200);

    // الافتراضي: من اليمين. PageView عادي (reverse=false) والسحب لليسار
    // بيفتح الصفحة التالية — وطرف الشمال بيعمل نفس الحاجة.
    expect(store.flipDirection, 'rtl');
    var pv = tester.widget<PageView>(find.byType(PageView));
    expect(pv.reverse, true);
    expect(find.textContaining('صفحة ١ من'), findsWidgets);

    await tester.tapAt(const Offset(12, 300)); // طرف الشمال
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    await waitReal(tester, 700);
    expect(find.textContaining('صفحة ٢ من'), findsWidgets);

    await tester.tapAt(const Offset(788, 300)); // طرف اليمين
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    await waitReal(tester, 700);
    expect(find.textContaining('صفحة ١ من'), findsWidgets);

    // «من الشمال»: الاتجاه ينعكس فورًا.
    await tester.runAsync(() async => store.flipDirection = 'ltr');
    await waitReal(tester, 600);
    pv = tester.widget<PageView>(find.byType(PageView));
    expect(pv.reverse, false);
    await tester.tapAt(const Offset(788, 300)); // طرف اليمين = التالي
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    await waitReal(tester, 700);
    expect(find.textContaining('صفحة ٢ من'), findsWidgets);
    await drain(tester);
  });
}
