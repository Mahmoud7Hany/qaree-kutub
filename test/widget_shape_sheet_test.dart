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

  testWidgets('شيت شكل الصفحة يظهر إعدادات الخط والسطوع', (tester) async {
    await tester.runAsync(() => store.addTextBook(
          title: 'كتاب الشيت',
          text: 'نص للشيت. ' * 300,
        ));
    await tester.pumpWidget(MyApp(store: store));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('افتح على صفحة ١'));
    await waitReal(tester);
    await tester.tap(find.byTooltip('شكل الصفحة'));
    await tester.pump();
    await tester.pump();

    expect(find.text('شكل الصفحة'), findsWidgets);
    expect(find.text('حجم الخط'), findsOneWidget);
    expect(find.text('سطوع الشاشة'), findsOneWidget);
    expect(find.text('وضع التركيز'), findsOneWidget);
    expect(find.text('الشاشة تفضل صاحية'), findsOneWidget);

    await tester.tapAt(const Offset(200, 100));
    await tester.pump();
    await tester.pump();
    await goBack(tester);
    await drain(tester);
  });
}
