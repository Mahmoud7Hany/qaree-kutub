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

  testWidgets('المكتبة فاضية ثم الكتاب التجريبي يظهر', (tester) async {
    await tester.pumpWidget(MyApp(store: store));
    await tester.pump();

    expect(find.text('مكتبتي'), findsOneWidget);
    expect(find.text('مكتبتك فاضية لسه'), findsOneWidget);
    expect(find.text('جرّب بكتاب نص تجريبي'), findsOneWidget);

    await tester.tap(find.text('جرّب بكتاب نص تجريبي'));
    await waitReal(tester);
    expect(find.text('رحلة في عالم القراءة'), findsWidgets);
    expect(find.text('افتح على صفحة ١'), findsOneWidget);

    await tester.tap(find.text('افتح على صفحة ١'));
    await waitReal(tester);
    expect(find.text('رحلة في عالم القراءة'), findsWidgets);
    await goBack(tester);
    await drain(tester);
  });
}
