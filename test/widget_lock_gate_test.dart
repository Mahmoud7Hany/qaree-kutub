// اختبار بوّابة القفل: القفل لازم يظهر قبل أي شاشة تانية كل ما التطبيق
// يفتح، والرقم لازم يكون محفوظ فعلاً (مش في الذاكرة بس) عشان يشتغل بعد
// إعادة التشغيل.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:qaree_kutub/main.dart';
import 'package:qaree_kutub/store.dart';

import 'widget_helpers.dart';

void main() {
  late final Directory tmp;

  setUpAll(() async {
    (tmp, _) = await initWidgetStore();
  });

  tearDownAll(() async {
    try {
      await Hive.close();
    } catch (_) {}
    try {
      await tmp.delete(recursive: true);
    } catch (_) {}
  });

  test('الرقم بيتحفظ على القرص: مخزن جديد بيلاقي القفل مفعّل', () async {
    final s1 = AppStore();
    await s1.initForTest(tmp.path);
    expect(await s1.setLockPin('1234'), true);
    expect(s1.lockEnabled, true);
    // إغلاق كل الصناديق = إعادة تشغيل التطبيق.
    await Hive.close();
    final s2 = AppStore();
    await s2.initForTest(tmp.path);
    expect(s2.lockEnabled, true);
    expect(s2.checkLockPin('1234'), true);
    expect(s2.checkLockPin('9999'), false);
    expect(await s2.setLockPin('12'), false); // أقل من ٤ خانات
    await Hive.close();
  });

  testWidgets('القفل بيظهر قبل المكتبة، والرقم الصح بيفتح', (tester) async {
    final store = AppStore();
    await tester.runAsync(() => store.initForTest(tmp.path));
    // القفل لسه مفعّل من الاختبار اللي قبله = بعد إعادة تشغيل.
    expect(store.lockEnabled, true);

    var unlocked = false;
    await tester.pumpWidget(QareeGate(
      store: store,
      unlocked: false,
      onUnlocked: () => unlocked = true,
    ));
    await tester.pump();

    expect(find.text('قارئ كتب مقفول'), findsOneWidget);
    expect(find.text('نسيت الرقم؟'), findsOneWidget);
    expect(find.text('مكتبتي'), findsNothing);

    for (final d in ['١', '٢', '٣', '٤']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await tester.pump();
    expect(unlocked, true);
    await drain(tester);
  });
}
