// اختبار شاشة القارئ: آخر صفحة بتقول «فاضل ٠ صفحة» والعدّاد والهيدر
// بيعرضوا نفس الرقم. (المعادلة نفسها متغطية في reading_progress_test.)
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

  testWidgets('آخر صفحة: صفحة ٤ من ٤ وفاضل ٠ صفحة', (tester) async {
    final book = (await tester.runAsync(() async {
      return store.addTextBook(
        title: 'كتاب العدّاد',
        text: 'نص تجريبي طويل للقراءة والاختبار. ' * 300,
      );
    }))!;
    // كتاب في آخر صفحة من ٤ (بدون ما نشغّل التقسيم في الاختبار).
    await tester.runAsync(
        () => store.saveProgress(book.id, page: 4, totalPages: 4));

    await tester.pumpWidget(MyApp(store: store));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.textContaining('كتاب العدّاد').first);
    await waitReal(tester, 800);

    expect(find.textContaining('صفحة ٤ من ٤'), findsOneWidget);
    // واحد في فوتر القارئ وواحد في كارت المكتبة اللي تحت — نفس الرقم.
    expect(find.textContaining('فاضل ٠ صفحة'), findsNWidgets(2));
  });
}
