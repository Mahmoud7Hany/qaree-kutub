// مخزن التطبيق — Hive محلي 100% (على الويب يستخدم IndexedDB).
// صناديق: books (خرائط الكتب) / pdfs (بايتات PDF) / bookmarks / settings / stats / thumbs
// لا سيرفر ولا حساب ولا Firebase.
//
// ٠) pdfBytesOf بيقبل List<int> كمان مش Uint8List بس — كان بيخلّي إعادة
//    فتح كتاب PDF من المكتبة على الويب يطلع «تعذّر فتح ملف PDF».
// تعديل (١٩ ديسمبر ٢٠٢٦):
// ١) عدد الصفحات في saveProgress مش بيتمسح برقم قديم (كان بيرجّع الكتب
//    النصية لـ «صفحة ١ من ١» ويضيّع مكان القراءة).
// ٢) «الشاشة تفضل صاحية» بقت مقفولة افتراضياً لحد ما المستخدم يفعّلها.
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'arabic.dart';
import 'models.dart';
import 'sample_text.dart';

class AppStore extends ChangeNotifier {
  static const version = 'v1.0.0';

  late Box _books;
  late Box _pdfs;
  late Box _bookmarks;
  late Box _settings;
  late Box _stats;
  late Box _thumbs;
  // سجل تقدّم القراءة لوحده: بيسمح بكتابة الصفحة/الموضع بس مع كل تقليب
  // بدل ما نكتب سجل الكتاب كامل (وفيه نص الكتاب كله) في كل مرة.
  late Box _progress;
  bool _ready = false;

  /// أقصى حجم مقبول لملف النسخة الاحتياطية. لازم يبقى أكبر من أي نسخة
  /// التطبيق نفسه بيعملها: PDF بحجم ١٦ ميجا بيتحوّل base64 لحوالي ٢٢
  /// ميجا، فالحد ٢٠ ميجا كان بيرفض نسخة التطبيق نفسها.
  static const int maxBackupBytes = 64 * 1024 * 1024;
  bool get ready => _ready;

  Future<void> init() async {
    await Hive.initFlutter();
    await _openBoxes();
  }

  /// تهيئة للاختبارات فقط — Hive على مجلد مؤقت بلا path_provider.
  Future<void> initForTest(String path) async {
    Hive.init(path);
    await _openBoxes();
  }

  Future<void> _openBoxes() async {
    _books = await Hive.openBox('books');
    _pdfs = await Hive.openBox('pdfs');
    _bookmarks = await Hive.openBox('bookmarks');
    _settings = await Hive.openBox('settings');
    _stats = await Hive.openBox('stats');
    _thumbs = await Hive.openBox('thumbs');
    _progress = await Hive.openBox('progress');
    _ready = true;
    notifyListeners();
  }

  // ---------------- الإعدادات ----------------
  T _get<T>(String key, T fallback) {
    final v = _settings.get(key);
    return v is T ? v : fallback;
  }

  void _set(String key, Object value) {
    _settings.put(key, value);
    notifyListeners();
  }

  String get themeKey => _get<String>('theme', 'day');
  set themeKey(String v) => _set('theme', v);

  /// سطوع الشاشة 0.4..1.0 — -1 يعني تلقائي حسب وقت اليوم
  double get brightness => _get<double>('brightness', -1);
  set brightness(double v) => _set('brightness', v);

  /// السطوع اللي التطبيق يطبّقه فعلًا.
  /// ‎-1 معناها «زي سطوع النظام» — يعني منلمسش سطوع النظام خالص. قبل كده
  /// كانت بترجع ١٫٠ (سطوع كامل) فكان التطبيق بيرفع سطوع التليفون لأقصى
  /// حاجة أول ما يفتح أي كتاب.
  double effectiveBrightness() {
    final b = brightness;
    return b >= 0 ? b : -1;
  }

  double get fontScale => _get<double>('fontScale', 1.0);
  set fontScale(double v) => _set('fontScale', v.clamp(0.8, 1.6));

  double get baseFontSize => 18 * fontScale;

  int get flipSpeedMs => _get<int>('flipSpeedMs', 450);
  set flipSpeedMs(int v) => _set('flipSpeedMs', v);

  bool get flipAnimationOff => flipSpeedMs <= 0;

  /// اتجاه التقليب: من اليمين (افتراضي — زي الكتاب العربي: سحب من
  /// اليمين للشمال = الصفحة التالية) أو من الشمال.
  String get flipDirection => _get<String>('flipDirection', 'rtl');
  set flipDirection(String v) => _set('flipDirection', v);
  bool get flipFromRight => flipDirection != 'ltr';

  String get direction => _get<String>('direction', 'rtl');
  set direction(String v) => _set('direction', v);
  bool get isRtl => direction == 'rtl';

  // ---------------- قفل التطبيق ----------------
  // رقم سري محفوظ كبصمة مع ملح (مش الرقم نفسه). ده قفل ضد الاطّلاع
  // السريع مش تشفير — البيانات نفسها مش مشفّرة.
  bool get lockEnabled => _get<bool>('lockEnabled', false);
  String get _lockHash => _get<String>('lockHash', '');
  String get _lockSalt => _get<String>('lockSalt', '');

  static String _pinHash(String pin, String salt) {
    var h = 0x811c9dc5;
    final src = '$salt|$pin|$salt';
    for (var round = 0; round < 500; round++) {
      for (final c in src.codeUnits) {
        h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
      }
      h = (h ^ round) & 0xFFFFFFFF;
    }
    return h.toRadixString(16);
  }

  /// تفعيل القفل برقم (٤ أرقام على الأقل).
  Future<bool> setLockPin(String pin) async {
    final p = pin.trim();
    if (p.length < 4) return false;
    final salt = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    await _settings.put('lockSalt', salt);
    await _settings.put('lockHash', _pinHash(p, salt));
    await _settings.put('lockEnabled', true);
    notifyListeners();
    return true;
  }

  bool checkLockPin(String pin) {
    if (!lockEnabled || _lockHash.isEmpty) return false;
    return _pinHash(pin.trim(), _lockSalt) == _lockHash;
  }

  Future<void> disableLock() async {
    await _settings.put('lockEnabled', false);
    await _settings.put('lockHash', '');
    notifyListeners();
  }

  String get fitMode => _get<String>('fitMode', 'width');
  set fitMode(String v) => _set('fitMode', v);

  bool get focusMode => _get<bool>('focusMode', false);
  set focusMode(bool v) => _set('focusMode', v);

  // افتراضي: مقفولة — المستخدم هو اللي يفعّلها من «شكل الصفحة».
  bool get wakeLock => _get<bool>('wakeLock', false);
  set wakeLock(bool v) => _set('wakeLock', v);

  String get sortMode => _get<String>('sortMode', 'recent');
  set sortMode(String v) => _set('sortMode', v);

  int get dailyGoalMinutes => _get<int>('dailyGoalMinutes', 30);
  set dailyGoalMinutes(int v) => _set('dailyGoalMinutes', v.clamp(5, 240));

  // ---------------- الكتب ----------------
  /// سجل الكتاب مع دمج تقدّم القراءة المحفوظ في صندوق progress.
  Map<String, dynamic> _mergedMap(String id, Map raw) {
    final map = Map<String, dynamic>.from(raw);
    final p = _progress.get(id);
    if (p is Map) {
      for (final k in const [
        'currentPage',
        'scrollFraction',
        'charOffset',
        'lastOpenedAt',
      ]) {
        if (p.containsKey(k)) map[k] = p[k];
      }
    }
    return map;
  }

  /// للاختبارات: سجل الكتاب الخام زي ما هو مخزّن (من غير دمج التقدّم).
  @visibleForTesting
  Map<String, dynamic>? rawBookMap(String id) {
    final m = _books.get(id);
    return m == null ? null : Map<String, dynamic>.from(m as Map);
  }

  List<Book> get books {
    final list = _books.values
        .map((e) => Book.fromMap(_mergedMap(
            (e as Map)['id'] as String? ?? '', e)))
        .toList();
    if (sortMode == 'alpha') {
      list.sort((a, b) => a.title.compareTo(b.title));
    } else if (sortMode == 'newest') {
      // الأحدث إضافةً للمكتبة (تاريخ الإنشاء) مش آخر قراءة.
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } else {
      list.sort((a, b) => b.lastOpenedAt.compareTo(a.lastOpenedAt));
    }
    return list;
  }

  Book? get lastBook {
    final list = books;
    if (list.isEmpty) return null;
    final withProgress =
        list.where((b) => b.lastOpenedAt > 0).toList(growable: false);
    return withProgress.isEmpty ? list.first : withProgress.first;
  }

  Book? bookById(String id) {
    final m = _books.get(id);
    if (m == null) return null;
    return Book.fromMap(_mergedMap(id, m as Map));
  }

  String? textOf(String bookId) {
    final m = _books.get(bookId);
    if (m == null) return null;
    return Book.textOf(Map<String, dynamic>.from(m as Map));
  }

  Uint8List? pdfBytesOf(String bookId) {
    final v = _pdfs.get(bookId);
    Uint8List? src;
    if (v is Uint8List) {
      src = v;
    } else if (v is List<int>) {
      // على الويب القيمة بترجع أحيانًا List<int> مش Uint8List.
      src = Uint8List.fromList(v);
    } else if (v is List) {
      src = Uint8List.fromList(v.cast<int>());
    }
    if (src == null || src.isEmpty) return null;
    // لازم نسخة جديدة كل مرة: pdf.js بياخد الـArrayBuffer لنفسه (transfer)
    // فبيفصل البافر الأصلي، ولو رجّعنا نفس البافر تاني يبقى detached
    // وطولها صفر — وده كان سبب «تعذّر فتح ملف PDF» عند إعادة فتح الكتاب.
    return Uint8List.fromList(src);
  }

  /// بايتات PDF من غير نسخة — للمقارنة بس. النسخ الكامل بيتم في
  /// [pdfBytesOf] عند الاستخدام لأن pdf.js بيفصل البافر.
  Uint8List? _rawPdfBytes(String bookId) {
    final v = _pdfs.get(bookId);
    if (v is Uint8List) return v;
    if (v is List<int>) return Uint8List.fromList(v);
    if (v is List) return Uint8List.fromList(v.cast<int>());
    return null;
  }

  Uint8List? thumbOf(String bookId) {
    final v = _thumbs.get(bookId);
    return v is Uint8List ? v : null;
  }

  void saveThumb(String bookId, Uint8List bytes) => _thumbs.put(bookId, bytes);

  String _newId() =>
      '${DateTime.now().millisecondsSinceEpoch}${Random().nextInt(9999)}';

  /// بيبحث عن كتاب بنفس المحتوى بالظبط (مش بنفس العنوان).
  /// المقارنة على المحتوى نفسه: الطول الأول كفلتر سريع، وبعده تطابق كامل
  /// بايت-بايت / حرف-حرف — أدق من بصمة، وبيلقط كمان الكتب القديمة اللي
  /// اتضافت قبل الإصلاح (مفيش بصمة متسجلة لها).
  Book? findBookWithSameContent({String? text, Uint8List? bytes}) {
    for (final b in books) {
      if (bytes != null && b.kind == 'pdf') {
        // بصمة محفوظة مع الكتاب: مفيش نسخ ولا مقارنة بايت-بايت لكل الكتب.
        final raw = _books.get(b.id);
        final storedHash =
            raw is Map ? (raw['contentHash'] as String?) : null;
        final h = contentHashOf(bytes);
        if (storedHash != null) {
          if (storedHash == h) return b;
          continue;
        }
        // كتب قديمة من غير بصمة: مقارنة مباشرة بدون نسخ البايتات.
        final other = _rawPdfBytes(b.id);
        if (other != null &&
            other.length == bytes.length &&
            _sameBytes(other, bytes)) {
          return b;
        }
      } else if (text != null && b.kind != 'pdf') {
        final other = textOf(b.id);
        if (other != null && other.length == text.length && other == text) {
          return b;
        }
      }
    }
    return null;
  }

  /// بصمة سريعة للمحتوى (FNV-1a ٣٢ بت — نفس النتيجة على الويب وأندرويد).
  /// بتتخزن مع الكتاب عشان مقارنة «نفس الملف» ماتحتاجش قراءة ومقارنة
  /// بايتات كل كتب المكتبة مع كل إضافة.
  /// تطبيع عنوان الكتاب: بيشيل المسافات الزايدة في الأول والآخر وبين
  /// الكلمات (مسافة واحدة بين كل كلمتين)، ومايقطعش العنوان. كان العنوان
  /// اللي فيه مسافات بيتخزن/يتعرض ناقص لو فيه مسافات متكررة.
  static String normalizeTitle(String raw, {String fallback = 'كتاب'}) {
    final t = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t.isEmpty ? fallback : t;
  }

  static String contentHashOf(List<int> bytes) {
    var h = 0x811c9dc5;
    for (final b in bytes) {
      h = ((h ^ (b & 0xFF)) * 0x01000193) & 0xFFFFFFFF;
    }
    return h.toRadixString(16);
  }

  static bool _sameBytes(Uint8List a, Uint8List b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Future<Book> addPdfBook({
    required String title,
    required Uint8List bytes,
    required int totalPages,
    String author = 'ملف PDF',
  }) async {
    // نفس الملف موجود؟ منضيفش نسخة تانية — نرجّع الموجود بموضعه وعلاماته.
    final same = findBookWithSameContent(bytes: bytes);
    if (same != null) return same;
    final now = DateTime.now().millisecondsSinceEpoch;
    final book = Book(
      id: _newId(),
      title: normalizeTitle(title, fallback: 'كتاب PDF'),
      author: author,
      kind: 'pdf',
      totalPages: totalPages,
      lastOpenedAt: now,
      createdAt: now,
      colorSeed: Random().nextInt(1 << 30),
    );
    await _pdfs.put(book.id, bytes);
    final map = book.toMap()..['contentHash'] = contentHashOf(bytes);
    await _books.put(book.id, map);
    notifyListeners();
    return book;
  }

  Future<Book> addTextBook({
    required String title,
    required String text,
    String author = 'كتاب نصي',
    String? existingBookId,
    String? chapterTitle,
    List<Chapter>? chapters,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (existingBookId != null) {
      // إضافة كفصل جديد لكتاب موجود
      final old = bookById(existingBookId);
      if (old != null && old.kind == 'text') {
        final oldText = textOf(old.id) ?? '';
        // عنوان الفصل ممكن يكون فاضي (المستخدم سابه فاضي) — لو دخلناه
        // زي ما هو بيتحول لـ«null» جوه نص الكتاب.
        final chapterLabel =
            (chapterTitle ?? '').trim().isEmpty ? 'فصل جديد' : chapterTitle!.trim();
        final merged = oldText.isEmpty
            ? text
            : '$oldText\n\n$chapterLabel\n$text';
        final map = Map<String, dynamic>.from(_books.get(old.id) as Map);
        map['text'] = merged;
        final chapters = List<Chapter>.from(old.chapters)
          ..add(Chapter(
              title: chapterLabel,
              startPage: 1,
              charOffset: oldText.length));
        map['chapters'] =
            chapters.map((c) => c.toMap()).toList(growable: false);
        map['totalPages'] = 1; // تُحسَب عند أول فتح بعد إعادة التقسيم
        await _books.put(old.id, map);
        notifyListeners();
        return bookById(old.id)!;
      }
    }
    // نفس النص موجود؟ منضيفش نسخة تانية — نرجّع الموجود بموضعه وعلاماته.
    final same = findBookWithSameContent(text: text);
    if (same != null) return same;
    final book = Book(
      id: _newId(),
      title: normalizeTitle(title, fallback: 'كتاب نصي'),
      author: author,
      kind: 'text',
      totalPages: 1, // تُحسَب عند أول فتح بعد التقسيم
      lastOpenedAt: now,
      createdAt: now,
      colorSeed: Random().nextInt(1 << 30),
    );
    final map = book.toMap()..['text'] = text;
    // فصول جاهزة (من EPUB مثلًا): بتتحفظ مع الكتاب بدل ما تتعرّف من النص.
    if (chapters != null && chapters.isNotEmpty) {
      map['chapters'] = chapters.map((c) => c.toMap()).toList(growable: false);
    }
    await _books.put(book.id, map);
    notifyListeners();
    return book;
  }

  /// كتاب نصي تجريبي طويل — زر «جرّب بكتاب نص تجريبي».
  Future<Book> addSampleBook() async {
    final book = await addTextBook(
      title: 'رحلة في عالم القراءة',
      text: sampleLongText,
      author: 'كتاب تجريبي',
    );
    return book;
  }

  /// تغيير اسم الكتاب — العنوان بس، من غير أي مساس بالنص أو الصفحات
  /// أو العلامات. الاسم الفاضي بيرجع false من غير ما يغيّر حاجة.
  /// استبدال نص كتاب وفصوله (بيستخدمه إصلاح التكرار وقت الفتح).
  Future<void> replaceText(
      String bookId, String text, List<Chapter> chapters) async {
    final m = _books.get(bookId);
    if (m == null) return;
    final map = Map<String, dynamic>.from(m as Map);
    map['text'] = text;
    map['chapters'] = chapters.map((c) => c.toMap()).toList(growable: false);
    map['totalPages'] = 1; // تُحسَب من جديد بعد الفتح
    await _books.put(bookId, map);
    notifyListeners();
  }

  Future<bool> renameBook(String id, String newTitle) async {
    final title = newTitle.trim();
    if (title.isEmpty) return false;
    final m = _books.get(id);
    if (m == null) return false;
    final map = Map<String, dynamic>.from(m as Map);
    if (map['title'] == title) return true;
    map['title'] = title;
    await _books.put(id, map);
    notifyListeners();
    return true;
  }

  Future<void> deleteBook(String id) async {
    await _books.delete(id);
    await _progress.delete(id);
    await _pdfs.delete(id);
    await _thumbs.delete(id);
    final keys = _bookmarks.keys
        .where((k) => (_bookmarks.get(k) as Map)['bookId'] == id)
        .toList();
    for (final k in keys) {
      await _bookmarks.delete(k);
    }
    notifyListeners();
  }

  /// حفظ مكان القراءة فوراً: صفحة + موضع تمرير + موضع حرف (للنص).
  Future<void> saveProgress(
    String bookId, {
    required int page,
    double scrollFraction = 0,
    int charOffset = 0,
    int? totalPages,
    String? layoutSig,
    // الإشعار لكل الواجهة مش لازم مع كل تقليب — القارئ بيحدّث نفسه،
    // وإشعار عام معناه إعادة بناء التطبيق كله مع كل صفحة.
    bool notify = true,
  }) async {
    final m = _books.get(bookId);
    if (m == null) return;
    // ٠ موضع صالح (بداية الكتاب). الشرط القديم كان بيخلي القارئ يفتح
    // على موضع أقدم متسجل لو خرج من صفحة ١.
    await _progress.put(bookId, <String, dynamic>{
      'currentPage': page,
      'scrollFraction': scrollFraction.clamp(0.0, 1.0),
      'charOffset': charOffset,
      'lastOpenedAt': DateTime.now().millisecondsSinceEpoch,
    });
    // عدد الصفحات ما ينزلش لصفر/واحد بسبب قيمة قديمة جاية من واجهة لسه
    // ما اكملتش التقسيم: بنكتبه في سجل الكتاب بس لو رقم صالح واتغير
    // فعلًا — مش مع كل تقليب.
    if (totalPages != null && totalPages > 0) {
      final cur = (m as Map)['totalPages'];
      if (cur != totalPages) {
        final map = Map<String, dynamic>.from(m);
        map['totalPages'] = totalPages;
        await _books.put(bookId, map);
      }
    }
    // نسبة التقدم نفسها بتتحفظ كمان: كارت المكتبة بيعرضها على أي مقاس
    // شاشة حتى لو التقسيم الحالي مختلف (كان بيقول «افتح الكتاب»).
    final tot = totalPages ?? ((m as Map)['totalPages'] as int? ?? 0);
    if (tot > 0) {
      final ratio =
          ((page + scrollFraction.clamp(0.0, 1.0)) / tot).clamp(0.0, 1.0);
      final curR = ((m as Map)['progressRatio'] as num?)?.toDouble() ?? -1;
      if ((curR - ratio).abs() > 0.0005) {
        final map = Map<String, dynamic>.from(m);
        map['progressRatio'] = ratio;
        await _books.put(bookId, map);
      }
    }
    // بصمة المقاس بتتكتب مع التقدم عشان كارت المكتبة يعرف الأرقام
    // دي اتحسبت على أي مقاس.
    if (layoutSig != null && layoutSig.isNotEmpty) {
      final cur = (m as Map)['layoutSig'];
      if (cur != layoutSig) {
        final map = Map<String, dynamic>.from(m);
        map['layoutSig'] = layoutSig;
        await _books.put(bookId, map);
      }
    }
    if (notify) notifyListeners();
  }

  /// تحديث عدد صفحات الكتاب بعد التقسيم/الرندر + تحديث الفصول.
  Future<void> updateTotalPages(String bookId, int totalPages,
      List<Chapter> chapters, {String? layoutSig}) async {
    final m = _books.get(bookId);
    if (m == null) return;
    final map = Map<String, dynamic>.from(m as Map);
    map['totalPages'] = totalPages;
    map['chapters'] = chapters.map((c) => c.toMap()).toList();
    if (layoutSig != null && layoutSig.isNotEmpty) {
      map['layoutSig'] = layoutSig;
    }
    await _books.put(bookId, map);
    notifyListeners();
  }

  // ---------------- العلامات ----------------
  List<BookmarkItem> bookmarksOf(String bookId) {
    final list = _bookmarks.values
        .map((e) => BookmarkItem.fromMap(Map<String, dynamic>.from(e as Map)))
        .where((b) => b.bookId == bookId)
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<BookmarkItem> bookmarksOnPage(String bookId, int page) =>
      bookmarksOf(bookId).where((b) => b.page == page).toList();

  Future<BookmarkItem> addBookmark({
    required String bookId,
    required int page,
    double yFraction = 0,
    int charOffset = 0,
    String quote = '',
    String note = '',
    String chapter = '',
  }) async {
    final item = BookmarkItem(
      id: _newId(),
      bookId: bookId,
      page: page,
      yFraction: yFraction,
      charOffset: charOffset,
      quote: quote,
      note: note,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      chapter: chapter,
    );
    await _bookmarks.put(item.id, item.toMap());
    notifyListeners();
    return item;
  }

  Future<void> updateBookmarkNote(String id, String note) async {
    final m = _bookmarks.get(id);
    if (m == null) return;
    final map = Map<String, dynamic>.from(m as Map);
    map['note'] = note;
    await _bookmarks.put(id, map);
    notifyListeners();
  }

  Future<void> deleteBookmark(String id) async {
    await _bookmarks.delete(id);
    notifyListeners();
  }

  // ---------------- الإحصائيات ----------------
  Map<String, dynamic> _days() {
    final v = _stats.get('days');
    if (v is Map) return Map<String, dynamic>.from(v);
    return {};
  }

  void recordReading({required int seconds, int pagesTurned = 0}) {
    if (seconds <= 0 && pagesTurned <= 0) return;
    final days = _days();
    final key = dayKey(DateTime.now());
    final d = Map<String, dynamic>.from(days[key] as Map? ?? {});
    d['minutes'] = ((d['minutes'] ?? 0) as num).toDouble() + seconds / 60.0;
    d['pages'] = ((d['pages'] ?? 0) as int) + pagesTurned;
    days[key] = d;
    _stats.put('days', days);
    notifyListeners();
  }

  double todayMinutes() {
    final d = _days()[dayKey(DateTime.now())];
    if (d is Map) return ((d['minutes'] ?? 0) as num).toDouble();
    return 0;
  }

  int todayPages() {
    final d = _days()[dayKey(DateTime.now())];
    if (d is Map) return (d['pages'] ?? 0) as int;
    return 0;
  }

  /// سلسلة الأيام المتتالية (حتى اليوم أو أمس).
  int streakDays() {
    final days = _days();
    var streak = 0;
    var cursor = DateTime.now();
    // لو اليوم لسه بلا قراءة، ابدأ من أمس
    if (((days[dayKey(cursor)] as Map?)?['minutes'] ?? 0) == 0) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (true) {
      final d = days[dayKey(cursor)];
      final minutes = d is Map ? ((d['minutes'] ?? 0) as num).toDouble() : 0.0;
      if (minutes > 0) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
      if (streak > 365) break;
    }
    return streak;
  }

  // ---------------- الصيانة ----------------
  /// مسح كل البيانات — للاختبارات فقط.
  /// الـ flush قبل المسح مهم: كتابات سابقة معلّقة (من زون اختبار وهمي)
  /// لازم تتثبت الأول، وإلا سلسلة كتابة Hive بتفضل مستنية.
  Future<void> clearAll() async {
    for (final b in [
      _books,
      _pdfs,
      _bookmarks,
      _settings,
      _stats,
      _thumbs,
      _progress
    ]) {
      await b.flush();
      await b.clear();
    }
    notifyListeners();
  }

  // ---------------- النسخ الاحتياطي ----------------
  String exportJson() {
    final data = {
      'app': 'qaree-kutub',
      'version': version,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': Map<String, dynamic>.from(
          _settings.toMap().map((k, v) => MapEntry(k.toString(), v))),
      'books': _books.values
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      'bookmarks': _bookmarks.values
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      'stats': Map<String, dynamic>.from(
          _stats.toMap().map((k, v) => MapEntry(k.toString(), v))),
      // موضع القراءة لكل كتاب (الصفحة/النسبة/موضع الحرف) — كان ناقص
      // فالنسخة الاحتياطية بتضيّع التقدّم رغم إن الواجهة بتوعد بيه.
      'progress': _progress.toMap().map((k, v) => MapEntry(
          k.toString(), Map<String, dynamic>.from(v as Map))),
      // بايتات PDF مشفّرة base64 (قد تكون كبيرة)
      'pdfs': _pdfs.toMap().map((k, v) =>
          MapEntry(k.toString(), base64Encode(v as Uint8List))),
    };
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  /// استيراد نسخة احتياطية.
  /// التحقق كله بيحصل الأول قبل أي كتابة: النسخة اللي أنواعها غلط كانت
  /// بتكتب نص البيانات وبعدها ترمي TypeError، فتسيب المكتبة نص مكسور.
  Future<(int books, int bookmarks)> importJson(String jsonText) async {
    if (jsonText.length > maxBackupBytes) {
      throw const BackupFormatException(
          'النسخة أكبر من الحد المسموح (٢٠ ميجا) — قسّمها أو استورد كتب أقل.');
    }
    dynamic decoded;
    try {
      decoded = jsonDecode(jsonText);
    } catch (_) {
      throw const BackupFormatException(
          'الملف مش JSON صالح — مش نسخة احتياطية من التطبيق.');
    }
    if (decoded is! Map) {
      throw const BackupFormatException(
          'الملف مش نسخة احتياطية — لازم يكون كائن JSON فيه settings وbooks.');
    }
    final data = Map<String, dynamic>.from(decoded);

    // المفاتيح الأساسية: أي كائن JSON صالح لكن مش نسخة احتياطية (زي {} أو
    // {"name":"x"}) كان بيتقبل ويقول «تم الاستيراد: ٠ كتب و٠ علامات».
    const coreKeys = [
      'app',
      'version',
      'books',
      'bookmarks',
      'settings',
      'stats',
      'pdfs',
    ];
    if (!coreKeys.any(data.containsKey)) {
      throw const BackupFormatException(
          'الملف مش نسخة احتياطية من التطبيق — مافيهوش أي مفتاح من مفاتيح النسخة.');
    }
    final appTag = data['app'];
    if (appTag != null && appTag != 'qaree-kutub') {
      throw const BackupFormatException(
          'النسخة دي مش من تطبيق قارئ الكتب.');
    }
    if (data['books'] is! List) {
      throw const BackupFormatException(
          'النسخة مافيهاش قائمة كتب — مش نسخة احتياطية صالحة.');
    }
    if (data['bookmarks'] is! List) {
      throw const BackupFormatException(
          'النسخة مافيهاش قائمة علامات — مش نسخة احتياطية صالحة.');
    }
    if (data['settings'] is! Map) {
      throw const BackupFormatException(
          'النسخة مافيهاش إعدادات — مش نسخة احتياطية صالحة.');
    }

    final settingsRaw = data['settings'];
    if (settingsRaw != null && settingsRaw is! Map) {
      throw const BackupFormatException('الإعدادات في النسخة مش بالشكل المتوقع.');
    }
    final statsRaw = data['stats'];
    if (statsRaw != null && statsRaw is! Map) {
      throw const BackupFormatException('الإحصائيات في النسخة مش بالشكل المتوقع.');
    }

    final books = <Map<String, dynamic>>[];
    final booksRaw = data['books'];
    if (booksRaw != null) {
      if (booksRaw is! List) {
        throw const BackupFormatException('قائمة الكتب في النسخة مش قائمة.');
      }
      for (final b in booksRaw) {
        if (b is! Map) {
          throw const BackupFormatException('فيه عنصر في قائمة الكتب مش كتاب.');
        }
        final m = Map<String, dynamic>.from(b);
        if (m['id'] == null || m['title'] is! String || m['kind'] is! String) {
          throw const BackupFormatException(
              'فيه كتاب في النسخة ناقص بياناته (id أو العنوان أو النوع).');
        }
        books.add(m);
      }
    }

    final marks = <Map<String, dynamic>>[];
    final marksRaw = data['bookmarks'];
    if (marksRaw != null) {
      if (marksRaw is! List) {
        throw const BackupFormatException('قائمة العلامات في النسخة مش قائمة.');
      }
      for (final b in marksRaw) {
        if (b is! Map) {
          throw const BackupFormatException('فيه عنصر في العلامات مش علامة.');
        }
        final m = Map<String, dynamic>.from(b);
        if (m['id'] == null || m['bookId'] == null) {
          throw const BackupFormatException(
              'فيه علامة في النسخة ناقصة بياناتها (id أو الكتاب).');
        }
        marks.add(m);
      }
    }

    // تقدّم القراءة: معرّف كتاب → {currentPage, scrollFraction, charOffset,
    // lastOpenedAt}. التحقق قبل أي كتابة زي باقي الأقسام.
    final progress = <String, Map<String, dynamic>>{};
    final progressRaw = data['progress'];
    if (progressRaw != null) {
      if (progressRaw is! Map) {
        throw const BackupFormatException(
            'مواضع القراءة في النسخة مش بالشكل المتوقع.');
      }
      for (final e in progressRaw.entries) {
        final v = e.value;
        if (v is! Map) {
          throw const BackupFormatException(
              'فيه موضع قراءة في النسخة مش بالشكل المتوقع.');
        }
        final m = Map<String, dynamic>.from(v);
        if (m['currentPage'] is! int || (m['currentPage'] as int) < 1) {
          throw const BackupFormatException(
              'فيه موضع قراءة في النسخة ناقص رقم الصفحة.');
        }
        final frac = m['scrollFraction'];
        if (frac != null && frac is! num) {
          throw const BackupFormatException(
              'فيه موضع قراءة في النسخة بنسبة تمرير غير صالحة.');
        }
        progress[e.key.toString()] = m;
      }
    }

    final pdfs = <String, Uint8List>{};
    final pdfsRaw = data['pdfs'];
    if (pdfsRaw != null) {
      if (pdfsRaw is! Map) {
        throw const BackupFormatException('ملفات PDF في النسخة مش بالشكل المتوقع.');
      }
      for (final e in pdfsRaw.entries) {
        final v = e.value;
        if (v is! String) {
          throw const BackupFormatException('فيه ملف PDF في النسخة مش نص base64.');
        }
        try {
          pdfs[e.key.toString()] = base64Decode(v);
        } catch (_) {
          throw const BackupFormatException('فيه ملف PDF في النسخة تالف (base64 غلط).');
        }
      }
    }

    // كل حاجة سليمة — نكتب دلوقتي.
    if (settingsRaw is Map) {
      for (final e in settingsRaw.entries) {
        await _settings.put(e.key.toString(), e.value);
      }
    }
    // دمج مش استبدال: الكتاب الموجود عندنا بالفعل بيتساب زي ما هو (موضعه
    // ومقاس صفحاته محسوبين)، والجديد بس هو اللي بيتضاف. قبل كده الاستيراد
    // كان بيكتب نسخة قديمة فوق الحالية، فتضيع المواضع وعدد الصفحات وتبقى
    // الكروت «—».
    var added = 0;
    for (final m in books) {
      final id = m['id'].toString();
      if (_books.containsKey(id)) continue;
      await _books.put(id, m);
      added++;
    }
    for (final m in marks) {
      await _bookmarks.put(m['id'].toString(), m);
    }
    for (final e in pdfs.entries) {
      // ملفات PDF موجودة بالفعل مابنستبدلهاش بنسخة أقدم.
      if (_pdfs.containsKey(e.key)) continue;
      await _pdfs.put(e.key, e.value);
    }
    for (final e in progress.entries) {
      // موضع القراءة بيتكتب بس لو النسخة أحدث من اللي عندنا (أو مفيش موضع
      // محفوظ) — الاستيراد مايمسحش مواضع قراءة أحدث.
      final cur = _progress.get(e.key);
      final curAt = cur is Map ? (cur['lastOpenedAt'] as int? ?? 0) : 0;
      final newAt = e.value['lastOpenedAt'] as int? ?? 0;
      if (cur == null || newAt >= curAt) {
        await _progress.put(e.key, e.value);
      }
    }
    if (statsRaw is Map) {
      for (final e in statsRaw.entries) {
        await _stats.put(e.key.toString(), e.value);
      }
    }
    notifyListeners();
    return (added, marks.length);
  }

}

/// نسخة احتياطية غير صالحة — الرسالة بتوصل للمستخدم زي ما هي.
class BackupFormatException implements Exception {
  final String message;
  const BackupFormatException(this.message);
  @override
  String toString() => message;
}
