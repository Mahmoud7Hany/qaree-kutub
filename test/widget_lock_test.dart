// اختبار قفل التطبيق: الرقم الصح بيفتح، والغلط مابيفتحش، والمسار البديل موجود.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/screens/lock_screen.dart';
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

  testWidgets('القفل: الرقم الصح بيفتح والغلط لأ', (tester) async {
    await tester.runAsync(() async {
      await store.setLockPin('1234');
    });
    expect(store.lockEnabled, true);
    expect(store.checkLockPin('1234'), true);
    expect(store.checkLockPin('9999'), false);
    expect(store.checkLockPin('123'), false);

    var unlocked = false;
    await tester.pumpWidget(MaterialApp(
      home: LockScreen(store: store, onUnlocked: () => unlocked = true),
    ));
    await tester.pump();
    expect(find.text('قارئ كتب مقفول'), findsOneWidget);
    expect(find.text('نسيت الرقم؟'), findsOneWidget);

    // رقم غلط: مفيش فتح
    for (final d in ['٩', '٩', '٩', '٩', '٩', '٩']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await tester.pump();
    expect(unlocked, false);
    expect(find.text('الرقم غلط — جرّب تاني'), findsOneWidget);

    // الرقم الصح: بيفتح
    for (final d in ['١', '٢', '٣', '٤']) {
      await tester.tap(find.text(d));
      await tester.pump();
    }
    await tester.pump();
    expect(unlocked, true);
    await drain(tester);
  });

  testWidgets('إيقاف القفل بيرجّع التطبيق مفتوح', (tester) async {
    await tester.runAsync(() async {
      await store.disableLock();
    });
    expect(store.lockEnabled, false);
    expect(store.checkLockPin('1234'), false);
    await drain(tester);
  });
}
