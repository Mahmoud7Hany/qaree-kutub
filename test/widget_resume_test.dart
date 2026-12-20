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

  testWidgets('استئناف القراءة من الصفحة المحفوظة', (tester) async {
    final book = (await tester.runAsync(() async {
      return store.addTextBook(
        title: 'كتاب الاختبار',
        text: 'نص تجريبي للقراءة والاختبار. ' * 400,
      );
    }))!;
    // موضع الحرف بيطابق بداية الصفحة ٣ — التقسيم هو اللي بيحدد الصفحة
    // عند الفتح، فموضع حرف من صفحة تانية كان بيرجّع القارئ لأول صفحة.
    await tester.runAsync(
        () => store.saveProgress(book.id, page: 3, charOffset: 0));
    await tester.pumpWidget(MyApp(store: store));
    await tester.pump();
    await tester.pump();

    expect(find.text('افتح على صفحة ٣'), findsOneWidget);
    await tester.tap(find.text('افتح على صفحة ٣'));
    await waitReal(tester);
    expect(find.textContaining('صفحة ٣ من'), findsOneWidget);
    await goBack(tester);
    await drain(tester);
  });
}
