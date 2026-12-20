// اختبارات المخزن: كتب نصية، حفظ مكان دقيق، علامات وفلاتر، إحصائيات، نسخ احتياطي.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:qaree_kutub/models.dart';
import 'package:qaree_kutub/store.dart';

void main() {
  late AppStore store;
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('qaree-test-');
    store = AppStore();
    await store.initForTest(tmp.path);
  });

  tearDown(() async {
    await Hive.close();
    await tmp.delete(recursive: true);
  });

  test('إضافة كتاب نصي وحفظ مكان دقيق واسترجاعه', () async {
    final book = await store.addTextBook(
      title: 'كتاب الاختبار',
      text: 'نص طويل للاختبار. ' * 100,
    );
    expect(store.books.length, 1);
    await store.saveProgress(
      book.id,
      page: 5,
      scrollFraction: 0.5,
      charOffset: 1234,
      totalPages: 12,
    );
    final again = store.bookById(book.id)!;
    expect(again.currentPage, 5);
    expect(again.scrollFraction, 0.5);
    expect(again.charOffset, 1234);
    expect(again.progress, greaterThan(0));
  });

  test('علامات: إضافة وفلترة وحذف وتعديل ملاحظة', () async {
    final book = await store.addTextBook(
      title: 'كتاب العلامات',
      text: 'نص. ' * 50,
    );
    await store.addBookmark(
      bookId: book.id,
      page: 2,
      quote: 'جملة أولى مهمة',
      note: '',
    );
    await store.addBookmark(
      bookId: book.id,
      page: 3,
      quote: 'جملة ثانية',
      note: 'ملاحظة للمراجعة',
    );
    final all = store.bookmarksOf(book.id);
    expect(all.length, 2);
    expect(all.where((b) => b.hasNote).length, 1);
    expect(store.bookmarksOnPage(book.id, 2).length, 1);
    final withNote = all.firstWhere((b) => b.hasNote);
    await store.updateBookmarkNote(withNote.id, 'ملاحظة معدلة');
    expect(store.bookmarksOf(book.id)
        .firstWhere((b) => b.id == withNote.id)
        .note, 'ملاحظة معدلة');
    await store.deleteBookmark(all.first.id);
    expect(store.bookmarksOf(book.id).length, 1);
  });

  test('إحصائيات: دقائق اليوم وسلسلة الأيام', () async {
    store.recordReading(seconds: 1800, pagesTurned: 12);
    expect(store.todayMinutes(), closeTo(30, 0.01));
    expect(store.todayPages(), 12);
    expect(store.streakDays(), 1);
  });

  test('نسخ احتياطي: تصدير ثم استيراد في مخزن جديد', () async {
    final book = await store.addTextBook(
      title: 'كتاب النسخة',
      text: 'نص النسخة. ' * 20,
    );
    await store.addBookmark(
      bookId: book.id,
      page: 1,
      quote: 'جملة محفوظة',
      note: 'ملاحظة',
    );
    final json = store.exportJson();
    expect(json, contains('كتاب النسخة'));

    final tmp2 = await Directory.systemTemp.createTemp('qaree-test-2-');
    final store2 = AppStore();
    await store2.initForTest(tmp2.path);
    final (books, marks) = await store2.importJson(json);
    expect(books, 1);
    expect(marks, 1);
    expect(store2.books.first.title, 'كتاب النسخة');
    expect(store2.bookmarksOf(book.id).first.quote, 'جملة محفوظة');
    await Hive.close();
    await tmp2.delete(recursive: true);
  });

  test('إضافة فصل جديد لكتاب موجود', () async {
    final book = await store.addTextBook(
      title: 'كتاب الفصول',
      text: 'الفصل الأول. ' * 20,
    );
    final updated = await store.addTextBook(
      title: 'ignored',
      text: 'نص الفصل الثاني. ' * 20,
      existingBookId: book.id,
      chapterTitle: 'الفصل الثاني',
    );
    expect(updated.id, book.id);
    expect(updated.chapters.length, 1);
    expect(updated.chapters.first.title, 'الفصل الثاني');
    expect((store.textOf(book.id) ?? '').contains('نص الفصل الثاني'), true);
  });

  test('إضافة فصل بعنوان فاضي مش بتحقن كلمة null في النص', () async {
    final book = await store.addTextBook(
      title: 'كتاب الفصول',
      text: 'نص الفصل الأول. ' * 20,
    );
    final updated = await store.addTextBook(
      title: 'ignored',
      text: 'نص الفصل التاني. ' * 20,
      existingBookId: book.id,
      chapterTitle: '   ',
    );
    final text = store.textOf(updated.id) ?? '';
    expect(text.contains('null'), false,
        reason: 'عنوان الفصل الفاضي بيتحول لـnull جوه النص');
    expect(text.contains('نص الفصل التاني'), true);
    expect(updated.chapters.last.title, 'فصل جديد');
  });

  test('استيراد نسخة احتياطية بأنواع غلط بيرفض من غير ما يكتب حاجة', () async {
    // نسخة فيها كتب بأشكال مش كتب — قبل الإصلاح كانت بتكتب نص البيانات
    // بعدها ترمي TypeError وتسيب المكتبة مكسورة.
    const bad = '{"settings":{},"books":["مش كتاب",123],"bookmarks":[]}';
    await expectLater(
      () => store.importJson(bad),
      throwsA(isA<BackupFormatException>()),
    );
    expect(store.books.length, 0, reason: 'مفيش كتاب اتكتب من نسخة غلط');
    // ونفس الحكاية مع JSON مش مفهوم أصلًا.
    await expectLater(
      () => store.importJson('مش JSON'),
      throwsA(isA<BackupFormatException>()),
    );
    expect(store.books.length, 0);
  });

  test('استيراد نسخة سليمة بيستورد الكتب والعلامات', () async {
    final book = await store.addTextBook(
      title: 'كتاب للنسخ',
      text: 'نص. ' * 50,
    );
    await store.addBookmark(bookId: book.id, page: 1, yFraction: 0.2);
    final json = store.exportJson();
    // مخزن جديد بيستورد نفس النسخة.
    final tmp2 = await Directory.systemTemp.createTemp('qaree-test2-');
    await Hive.close();
    final store2 = AppStore();
    await store2.initForTest(tmp2.path);
    final (books, marks) = await store2.importJson(json);
    expect(books, 1);
    expect(marks, 1);
    expect(store2.books.length, 1);
    await Hive.close();
    await tmp2.delete(recursive: true);
  });

  test('حفظ التقدّم بيكتب سجل صغير بس — مش سجل الكتاب كامل', () async {
    final book = await store.addTextBook(
        title: 'كتاب', text: 'نص الكتاب كامل ' * 200);
    final before = store.rawBookMap(book.id)!;
    await store.saveProgress(book.id, page: 5, totalPages: 20);
    // سجل الكتاب الخام مااتغيّرش في رقم الصفحة — يعني الحفظ مش بيعيد
    // كتابة سجل الكتاب كامل (اللي فيه النص كله) مع كل تقليب.
    final after = store.rawBookMap(book.id)!;
    expect(after['currentPage'], before['currentPage']);
    expect(after['lastOpenedAt'], before['lastOpenedAt']);
    // لكن القارئ بيشوف الصفحة الجديدة (دمج سجل التقدّم).
    expect(store.bookById(book.id)!.currentPage, 5);
    expect(store.textOf(book.id), 'نص الكتاب كامل ' * 200);
  });

  test('نسخة احتياطية أكبر من الحد بترفض برسالة واضحة', () async {
    final big = 'x' * (AppStore.maxBackupBytes + 1);
    Object? err;
    try {
      await store.importJson(big);
    } catch (e) {
      err = e;
    }
    expect(err, isA<BackupFormatException>());
    expect(err.toString().contains('٢٠ ميجا'), true);
    expect(store.books.length, 0);
  });

  test('إضافة نفس PDF مرتين مابتضيفش نسخة تانية', () async {
    final bytes = Uint8List.fromList(List<int>.generate(4096, (i) => i % 251));
    final a = await store.addPdfBook(
        title: 'ملف', bytes: bytes, totalPages: 3);
    final b = await store.addPdfBook(
        title: 'ملف تاني', bytes: bytes, totalPages: 3);
    expect(b.id, a.id);
    expect(store.books.length, 1);
  });

  test('كائن JSON صالح لكن مش نسخة احتياطية بيترفض', () async {
    final bad = <String>[
      '{}',
      '{"name":"x","items":[1,2,3]}',
      '{"books":[]}',
      '{"books":[],"bookmarks":[]}',
      '{"app":"تطبيق تاني","books":[],"bookmarks":[],"settings":{}}',
      '{"app":"qaree-kutub","books":"مش قائمة","bookmarks":[],"settings":{}}',
    ];
    for (final j in bad) {
      Object? err;
      try {
        await store.importJson(j);
      } catch (e) {
        err = e;
      }
      expect(err, isA<BackupFormatException>(), reason: j);
    }
    expect(store.books.length, 0);
  });

  test('السطوع: تلقائي يعني منلمسش سطوع النظام، والقيمة بتتطبق لما تتحط', () async {
    // الافتراضي: مفيش قيمة → -1 (زي سطوع النظام) مش ١٫٠.
    expect(store.brightness, -1);
    expect(store.effectiveBrightness(), -1);
    store.brightness = 0.6;
    expect(store.effectiveBrightness(), 0.6);
    store.brightness = -1;
    expect(store.effectiveBrightness(), -1);
  });

  test('اتجاه التقليب: من اليمين افتراضيًا وبيتحفظ', () async {
    expect(store.flipDirection, 'rtl');
    expect(store.flipFromRight, true);
    store.flipDirection = 'ltr';
    expect(store.flipFromRight, false);
    expect(store.flipDirection, 'ltr');
  });

  test('تغيير اسم الكتاب بيحفظ الاسم وبيسيب النص والعلامات', () async {
    final b = await store.addTextBook(title: 'قديم', text: 'نص الكتاب ' * 50);
    expect(await store.renameBook(b.id, '  جديد  '), true);
    expect(store.bookById(b.id)!.title, 'جديد');
    expect(store.textOf(b.id), 'نص الكتاب ' * 50);
    // اسم فاضي مابيغيّرش حاجة
    expect(await store.renameBook(b.id, '   '), false);
    expect(store.bookById(b.id)!.title, 'جديد');
    expect(await store.renameBook('مش-موجود', 'x'), false);
  });

  test('ترتيب المكتبة: آخر قراءة / الاسم / الأحدث', () async {
    final a = await store.addTextBook(title: 'ب', text: 'أ' * 30);
    await Future<void>.delayed(const Duration(milliseconds: 8));
    final b = await store.addTextBook(title: 'أ', text: 'ب' * 30);
    await store.saveProgress(a.id, page: 1);
    store.sortMode = 'recent';
    expect(store.books.first.id, a.id);
    store.sortMode = 'alpha';
    expect(store.books.first.title, 'أ');
    store.sortMode = 'newest';
    expect(store.books.first.id, b.id);
  });

  test('إضافة كتاب نصي بفصول جاهزة (EPUB) بتحفظ الفصول', () async {
    final b = await store.addTextBook(
      title: 'كتاب فصول',
      text: 'الفصل الأول\nنص\n\nالفصل الثاني\nنص تاني',
      author: 'مؤلف',
      chapters: const [
        Chapter(title: 'الفصل الأول', startPage: 1, charOffset: 0),
        Chapter(title: 'الفصل الثاني', startPage: 1, charOffset: 13),
      ],
    );
    final saved = store.bookById(b.id)!;
    expect(saved.chapters.length, 2);
    expect(saved.chapters[1].title, 'الفصل الثاني');
    expect(saved.chapters[1].charOffset, 13);
    expect(saved.author, 'مؤلف');
  });

  test('النسخة الاحتياطية بتحافظ على موضع القراءة', () async {
    final b = await store.addTextBook(title: 'كتاب التقدم', text: 'نص ' * 400);
    await store.saveProgress(b.id, page: 7, scrollFraction: 0.4, charOffset: 42);
    final json = store.exportJson();
    expect(json.contains('progress'), true);

    final tmp2 = await Directory.systemTemp.createTemp('qaree-test2-');
    final store2 = AppStore();
    await store2.initForTest(tmp2.path);
    await store2.importJson(json);
    final restored = store2.bookById(b.id)!;
    expect(restored.currentPage, 7);
    expect(restored.scrollFraction, 0.4);
    expect(restored.charOffset, 42);
    await Hive.close();
    await tmp2.delete(recursive: true);
    // نعيد فتح المخزن الأصلي للاختبارات اللي بعده
    store = AppStore();
    await store.initForTest(tmp.path);
  });

  test('نسخة فيها PDF كبير التطبيق نفسه يقبلها', () async {
    // ١٦ ميجا PDF → base64 حوالي ٢٢ ميجا: أكبر من الحد القديم (٢٠).
    final bytes = Uint8List(16 * 1024 * 1024);
    final b = await store.addPdfBook(
        title: 'كتاب كبير', bytes: bytes, totalPages: 2);
    await store.saveProgress(b.id, page: 1);
    final json = store.exportJson();
    expect(json.length < AppStore.maxBackupBytes, true);
    final tmp2 = await Directory.systemTemp.createTemp('qaree-test3-');
    final store2 = AppStore();
    await store2.initForTest(tmp2.path);
    final res = await store2.importJson(json);
    expect(res.$1, 1);
    expect(store2.pdfBytesOf(b.id)!.length, bytes.length);
    await Hive.close();
    await tmp2.delete(recursive: true);
    store = AppStore();
    await store.initForTest(tmp.path);
  });

  test('إعادة الضبط: clearAll بيمسح الكتب والعلامات والإعدادات والمواضع', () async {
    final b = await store.addTextBook(
        title: 'كتاب للضبط', text: 'نص للاختبار. ' * 50);
    await store.addBookmark(bookId: b.id, page: 2, note: 'ملاحظة');
    await store.saveProgress(b.id, page: 3, charOffset: 10, totalPages: 5);
    store.themeKey = 'night';
    expect(store.books.isNotEmpty, isTrue);
    expect(store.bookmarksOf(b.id).isNotEmpty, isTrue);

    await store.clearAll();

    expect(store.books, isEmpty);
    expect(store.bookmarksOf(b.id), isEmpty);
    expect(store.bookById(b.id), isNull);
    expect(store.themeKey, isNot('night'));
  });
}
