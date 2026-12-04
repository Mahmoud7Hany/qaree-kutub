// أدوات مشتركة لاختبارات الويدجت.
// ملاحظة: كل اختبار ويدجت في ملف مستقل — Hive على ملفات حقيقية لا يتوافق
// مع زون الاختبار الوهمي (FakeAsync) عند مشاركة الصناديق بين اختبارات
// في نفس الملف: كتابة معلقة من اختبار سابق تسد سلسلة ReadWriteSync
// فيخنق clear/close في الاختبار التالي. ملف مستقل = بروسيس مستقلة
// وصناديق نظيفة، فلا حاجة لمسح بين الاختبارات.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/store.dart';

/// إنشاء مخزن اختبار على مجلد مؤقت.
Future<(Directory, AppStore)> initWidgetStore() async {
  final tmp = await Directory.systemTemp.createTemp('qaree_widget_');
  final store = AppStore();
  await store.initForTest(tmp.path);
  return (tmp, store);
}

/// انتظار حقيقي (خارج الزون الوهمي) حتى تكمل كتابات Hive المعلقة.
Future<void> waitReal(WidgetTester tester, [int ms = 800]) async {
  await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
  await tester.pump();
  await tester.pump();
}

/// تصريف كتابات Hive المعلقة: كل كتابة تحتاج دورة
/// (وقت حقيقي + pump) لتتقدم خطوة في سلسلة ReadWriteSync.
Future<void> drain(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
  }
}

/// الرجوع من شاشة القارئ لشاشة المكتبة.
Future<void> goBack(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.arrow_forward));
  await tester.pump();
  await tester.pump();
}
