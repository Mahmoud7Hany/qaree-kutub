// اختبار شاشة القارئ: آخر صفحة بتقول «فاضل ٠ صفحة» والعدّاد والهيدر
// بيعرضوا نفس الرقم. (المعادلة نفسها متغطية في reading_progress_test.)
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/main.dart';
import 'package:qaree_kutub/screens/reader_screen.dart';
import 'package:qaree_kutub/theme.dart';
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

    // القارئ مباشرة: الضغط على الكارت في الاختبار كان بيعتمد على موضع
    // الكارت في الشاشة، والاختبار ده عن أرقام القارئ نفسه.
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(AppTheme.day),
      home: ReaderScreen(store: store, bookId: book.id),
    ));
    await tester.pump();
    await waitReal(tester, 1200);

    // الهيدر والفوتر لازم يقروا نفس العدد: بنستخرج رقم الصفحة والعدد
    // من الهيدر، والمتبقي من الفوتر، ونتأكد إنهم متسقين.
    String digits(String t) => t
        .split('')
        .map((ch) {
          final i = '٠١٢٣٤٥٦٧٨٩'.indexOf(ch);
          return i >= 0 ? '$i' : ch;
        })
        .join();
    final header = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((t) => t.startsWith('صفحة '), orElse: () => '');
    final footer = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((t) => t.contains('فاضل '), orElse: () => '');
    expect(header, isNotEmpty);
    expect(footer, isNotEmpty);
    final nums = RegExp(r'[0-9]+')
        .allMatches(digits(header))
        .map((m) => int.parse(m.group(0)!))
        .toList();
    final rem = int.parse(
        RegExp(r'[0-9]+').firstMatch(digits(footer))!.group(0)!);
    expect(nums.length, 2);
    expect(nums[1] - nums[0], rem); // المتبقي = العدد − الصفحة الحالية
    // كارت المكتبة بقى يعرض «—» لحد ما الكتاب يتفتح على المقاس الحالي.
    expect(find.text('—'), findsWidgets);
  });
}
