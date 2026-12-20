// القارئ — قلب التطبيق.
// صفحات نصية مقسّمة (تقليب 3D بـ PageView + transform) أو PDF مرندر كصور (pdfx).
// حفظ فوري للمكان (صفحة + موضع تمرير + موضع حرف)، استئناف دقيق،
// علامات على جمل بضغط مطوّل، قفز سلس للعلامة مع وميض، وضع تركيز، سطوع، إبقاء الشاشة صاحية.
//
// تعديل (١٩ ديسمبر ٢٠٢٦) — إصلاحات مراجعة أول مستخدم:
// • عدد الصفحات بيتحفظ صح للكتب النصية (مكان القراءة ما بقاش يرجع لأول صفحة).
// • صفحة الاستئناف ما بقتش تظليل كامل يشبه تحديد النص.
// • صور صفحات الـPDF: تحميل مضمون مع إعادة محاولة ورسالة لو فشلت (مفيش صفحة رمادي فاضية).
// • تحديد الـPDF بقى بالكلمة من غير SelectionArea بتاع المتصفح (مفيش بلوك ٥ سطور ولا نص مقلوب).
// • وضع التركيز: أي ضغطة ترجّع الأشرطة، وأطراف الصفحة بتقلّب في كل الأحوال.
// • تكبير الـPDF بيرص على أول السطر (يمين في العربي) فمفيش حرف بيتقص.
// • ضغطة وضع التركيز بترجّع/تخفي الأشرطة مرة واحدة، والأشرطة بتتشال بـOffstage فالشاشة مش بتبقى رمادي.
// • إعادة فتح كتاب PDF من المكتبة بتشتغل (pdf.js بيفصل البافر فبنديله نسخة كل مرة).
// • صفحة الـPDF بتتوسّط رأسيًا وبتاخد نسبة طولها الحقيقي، وبتتعتّم في الوضع الليلي.
// • «علّم هنا» و«العلامات والملاحظات» بقى شكلهم وأسمهم مختلفين، وزر الرجوع له اسم.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfx/pdfx.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../scroll_math.dart';
import '../search_index.dart';

import '../arabic.dart';
import '../models.dart';
import '../pagination.dart';
import '../reading_progress.dart';
import '../text_repair.dart';
import '../store.dart';
import '../theme.dart';
import 'bookmarks_screen.dart';
import 'page_sheet.dart';
import '../pdf_text.dart';

class ReaderScreen extends StatefulWidget {
  final AppStore store;
  final String bookId;
  final BookmarkItem? jumpToBookmark;

  const ReaderScreen({
    super.key,
    required this.store,
    required this.bookId,
    this.jumpToBookmark,
  });

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

/// تعتيم صفحة الـPDF في الوضع الليلي. ٠٫٧٥ بيسيب الورقة رمادي فاتح
/// (تباين النص مع الورقة فوق ٧:١) بدل ما تفضل بيضة ساطعة.
const double _kPdfNightOpacity = 0.75;

class _ReaderScreenState extends State<ReaderScreen> {
  AppStore get store => widget.store;

  Book? _book;
  String _text = '';
  Pagination? _pagination;
  Size? _pageSize; // مقاس صندوق الصفحة النصية (لإعادة التقسيم)
  double _lastFontScale = 1;
  double _lastTextScale = 1;

  PdfDocument? _pdfDoc;
  // طبقة نص PDF (ويب): مفتاح مستند pdf.js + نص كل صفحة عند الطلب.
  String? _pdfTextKey;
  final Map<int, PdfTextPage?> _pdfTextPages = {};
  // نص التحديد في PDF عبر ValueNotifier حتى لا نعيد بناء شجرة النص
  // (إعادة البناء كانت تلغي التحديد فور بدايته).
  final ValueNotifier<String> _pdfSel = ValueNotifier<String>('');
  final Map<int, double> _pdfTextScale = {};
  // ضغطة طويلة على صفحة PDF فيها نص: نلتقطها بـ Listener لأن
  // SelectionArea بياخد إيماءة الضغط الطويل ولا يرجّع تحديد.
  DateTime _pdfLpStart = DateTime.now();
  Offset _pdfLpPos = Offset.zero;
  int _pdfSelPage = 0;
  // تحديد PDF على مستوى الكلمة: العنصر (السطر) المحدد + كلماته + النطاق.
  PdfLine? _pdfSelItem;
  List<PdfWord> _pdfWords = const <PdfWord>[];
  int _pdfWordStart = -1;
  int _pdfWordEnd = -1;
  Offset _pdfDragPos = Offset.zero;
  final Map<int, Uint8List> _imgCache = {};
  // نِسَب صفحات الـPDF (عرض/طول) — بنستخدمها في توسيط الصفحة.
  final Map<int, double> _pageAspect = {};
  final Set<int> _rendering = {};
  final Set<int> _imgFailed = {};
  // سطور وكلمات كل صفحة PDF (تجميع حروف pdf.js)
  final Map<int, List<PdfLine>> _pdfLines = {};
  bool _pdfError = false;
  // ضغطة سريعة على صفحة PDF (لإظهار الأشرطة في وضع التركيز)
  DateTime _pdfTapStart = DateTime.now();
  Offset _pdfTapPos = Offset.zero;
  // تقليب PDF بالسحب: بنقرا أحداث المؤشر الخام بـListener (مش GestureDetector)
  // عشان الإيماءة ماتتاكلش في الـgesture arena — جرّبنا GestureDetector
  // وonHorizontalDragEnd وكان مابيتنفّذش خالص.
  final Set<int> _pdfPointers = <int>{};
  double _pdfDragDx = 0;
  DateTime _pdfDragAt = DateTime.now();
  bool _pdfPinch = false;

  late final PageController _pageCtrl;
  final ScrollController _scrollCtrl = ScrollController();
  int _page = 1; // 1-based
  // وضع «تمرير متصل»: بنسترجع موضع التمرير مرة واحدة بعد أول رسم،
  // ومبنحفظش أي حاجة قبل ما المستخدم يمرر بنفسه — قبل كده أول إشعار
  // تمرير كان بيرجّع الصفحة لـ١ ويكتب فوق المكان المحفوظ.
  bool _scrollRestored = false;
  bool _userScrolled = false;
  // أثناء استرجاع الموضع مبنسمعش إشعارات التمرير: القفزة البرمجية كانت
  // بتتقرأ كتمرير مستخدم وتكتب فوق المكان المحفوظ وترجّعه لصفحة ١.
  bool _restoring = false;
  // مفاتيح كروت الصفحات في الوضع المتصل — منها بنعرف الصفحة اللي على
  // أعلى الشاشة بهندسة حقيقية مش بنسبة من maxScrollExtent.
  final Map<int, GlobalKey> _pageKeys = {};
  // وضع العرض الحالي: لو اتغيّر (صفحات ↔ تمرير متصل) بنعيد الاسترجاع
  // عشان الموضع يفضل هو هو.
  String? _lastFitMode;
  // كنترولر تكبير لكل صفحة PDF — واحد لكل صفحة ونعمله dispose.
  final Map<int, TransformationController> _zoomCtrls = {};
  // كاش TextPainter لكل صفحة: قبل كده كان بيتعمل painter جديد كل بناء
  // ومن غير dispose (تسريب ذاكرة أصلية مع كل فريم في التمرير المتصل).
  final Map<String, TextPainter> _painterCache = {};
  final List<TextPainter> _painterRetired = [];

  /// عدد الصفحات اللي بيتعرض في الواجهة. التقسيم الحالي هو الحقيقة لما
  /// يكون جاهز: قبل كده كنا بناخد الأكبر بينه وبين المحفوظ، فلو الكتاب
  /// اتقسم قبل كده بخط أكبر (٢٥ صفحة) وبعدين اتقسم ٢٤، الرقم القديم كان
  /// بيفضل غالب والصفحة الأخيرة تقول «فاضل ١» وهي آخر صفحة فعلاً.
  /// المحفوظ بيُستخدم بس قبل ما التقسيم يخلص (أول فريم).
  int get _totalPages {
    // في الـPDF المستند المفتوح هو مصدر الحقيقة الوحيد للعدد: الهيدر
    // والمتبقي والنسبة وقائمة الصفحات كلهم بيقروا من الرقم ده، عشان
    // مايبقاش فيه رقمين مختلفين على نفس الشاشة.
    if (_book?.kind == 'pdf') {
      return pdfTotalPages(
        docPages: _pdfDoc?.pagesCount,
        savedTotal: _book?.totalPages ?? 1,
      );
    }
    return effectiveTotalPages(
      savedTotal: _book?.totalPages ?? 1,
      paginationCount: _pagination?.count ?? 0,
    );
  }
  double _scrollFrac = 0;
  // بصمة المقاس الحالي — بتتحدث مع تغيّر الشاشة وبتتقرأ في dispose كمان
  // (وقتها مفيش MediaQuery).
  String _layoutSig = '';

  // موضع آخر ضغط على النص بإحداثيات الشاشة — بار التحديد بتاعنا بيتثبت عليه.
  Offset? _pressGlobal;
  // بداية التحديد جوه صفحة النص (مش أول تطابق للنص في الصفحة).
  int _pendingSelectionStart = -1;
  bool _selMenuVisible = false;
  final GlobalKey _readerRootKey = GlobalKey();
  bool _chromeVisible = true;
  // لحظة فتح الكتاب: أول ٧٠٠ مللي ثانية أي ضغطة على الصفحة مابتخفيش
  // الأشرطة. كانت الضغطة اللي بتفتح الكتاب (أو ضغطة سريعة بعدها) بتوصل
  // للصفحة الجديدة في وضع التركيز فتخفي الأشرطة أول فريم.
  final DateTime _openedAt = DateTime.now();
  bool get _openGrace =>
      DateTime.now().difference(_openedAt).inMilliseconds < 700;
  String? _flashBookmarkId;
  int? _resumedPage;
  bool _brightnessOverlay = false; // true = نستخدم طبقة تعتيم بدل API النظام

  Timer? _sessionTimer;
  int _sessionSeconds = 0;
  int _pagesTurned = 0;
  bool _disposed = false;
  // آخر تحديد نصي (من SelectableText) — يُستخدم في بار «علّم / ملاحظة / نسخ»
  String _pendingSelection = '';
  int _pendingSelectionPage = 0;
  // تحديد النص بتاع التطبيق (مش تحديد المتصفح): عشان مفيش قائمة ولا عدسة
  // من Chrome فوق بارنا، والمقابض تفضل على الكلمة نفسها.
  int _selPage = -1;
  int _selStart = -1;
  int _selEnd = -1;
  String _selText = '';
  Offset _dragPos = Offset.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // المقاس بيتغير لما النافذة تتكبر/تتصغر، والبصمة لازم تتبعه عشان
    // كارت المكتبة يعرف الأرقام دي على أي مقاس.
    _layoutSig = layoutSigOf(MediaQuery.sizeOf(context), store.fontScale);
  }

  @override
  void initState() {
    super.initState();
    _book = store.bookById(widget.bookId);
    _page = _book?.currentPage ?? 1;
    if (_page < 1) _page = 1; // مفيش صفحة صفر
    _scrollFrac = _book?.scrollFraction ?? 0;
    _resumedPage = _page;
    // وضع التركيز إعداد للقراءة، مش حالة ابتدائية: الكتاب لازم يفتح
    // بأشرطته وزرار الرجوع، والمستخدم هو اللي يخفيها بضغطة.
    _chromeVisible = true;
    _pageCtrl = PageController(initialPage: _page - 1);
    _lastFontScale = store.fontScale;
    _initDoc();
    _sessionTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _sessionSeconds += 30;
      _flushSession();
    });
    if (store.wakeLock) {
      WakelockPlus.enable().catchError((_) {});
    }
    _applyBrightness();
    // قفز لعلامة من شاشة العلامات
    final jump = widget.jumpToBookmark;
    if (jump != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_disposed) return;
        _jumpToBookmark(jump);
      });
    }
  }

  Future<void> _initDoc() async {
    final book = _book;
    if (book == null) return;
    if (book.kind == 'pdf') {
      final bytes = store.pdfBytesOf(book.id);
      if (bytes == null) {
        setState(() => _pdfError = true);
        return;
      }
      try {
        // نسخة مستقلة لكل مستهلك: pdf.js بيفصل البافر اللي بياخده.
        final doc = await PdfDocument.openData(Uint8List.fromList(bytes));
        if (_disposed) return;
        setState(() => _pdfDoc = doc);
        // نفس الملف يُفتح في pdf.js مرة واحدة لاستخراج نص الصفحات.
        openPdfText(Uint8List.fromList(bytes)).then((k) {
          if (!_disposed && k != null) setState(() => _pdfTextKey = k);
        });
        if (doc.pagesCount != book.totalPages) {
          await store.updateTotalPages(book.id, doc.pagesCount, book.chapters,
              layoutSig: _layoutSig);
          _book = store.bookById(book.id);
        }
        // مصغّرة الغلاف (أول صفحة) إن لم تكن محفوظة
        if (store.thumbOf(book.id) == null) {
          _renderThumb(doc);
        }
      } catch (_) {
        if (!_disposed) setState(() => _pdfError = true);
      }
    } else {
      _text = store.textOf(book.id) ?? '';
      // كتاب اتستورد قبل إصلاح EPUB ممكن يكون فيه سطر عنوان الفصل مرتين.
      // بنصلّحه مرة واحدة وقت الفتح ونحفظه، بدل ما نطلب من المستخدم
      // يحذف الكتاب ويرفعه تاني.
      final rep = dedupeChapterHeadings(_text, book.chapters);
      if (rep.changed) {
        _text = rep.text;
        await store.replaceText(book.id, rep.text, rep.chapters);
        _book = store.bookById(book.id);
      }
    }
  }

  Future<void> _renderThumb(PdfDocument doc) async {
    try {
      final page = await doc.getPage(1);
      final img = await page.render(
        width: 220,
        height: 220 * page.height / page.width,
        format: PdfPageImageFormat.jpeg,
        quality: 70,
      );
      await page.close();
      if (img != null && !_disposed) {
        store.saveThumb(_book!.id, img.bytes);
      }
    } catch (_) {}
  }

  Future<void> _applyBrightness() async {
    final v = store.effectiveBrightness();
    // ‎-1 = «زي سطوع النظام»: منلمسش سطوع النظام خالص (قبل كده كنا
    // بنرفعه ل١٠٠٪ أول ما يفتح الكتاب).
    if (v < 0) {
      if (!kIsWeb) {
        try {
          await ScreenBrightness().resetApplicationScreenBrightness();
        } catch (_) {}
      }
      if (!_disposed) setState(() => _brightnessOverlay = false);
      return;
    }
    if (kIsWeb) {
      setState(() => _brightnessOverlay = true);
      return;
    }
    try {
      await ScreenBrightness().setApplicationScreenBrightness(v);
      if (!_disposed) setState(() => _brightnessOverlay = false);
    } catch (_) {
      if (!_disposed) setState(() => _brightnessOverlay = true);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _sessionTimer?.cancel();
    _flushSession();
    _saveProgressNow();
    _pageCtrl.dispose();
    _scrollCtrl.dispose();
    for (final c in _zoomCtrls.values) {
      c.dispose();
    }
    _zoomCtrls.clear();
    for (final p in _painterCache.values) {
      p.dispose();
    }
    _painterCache.clear();
    for (final p in _painterRetired) {
      p.dispose();
    }
    _painterRetired.clear();
    _pdfDoc?.close();
    WakelockPlus.disable().catchError((_) {});
    if (!kIsWeb) {
      ScreenBrightness()
          .resetApplicationScreenBrightness()
          .catchError((_) {});
    }
    super.dispose();
  }

  void _flushSession() {
    if (_sessionSeconds > 0 || _pagesTurned > 0) {
      store.recordReading(
          seconds: _sessionSeconds, pagesTurned: _pagesTurned);
      _sessionSeconds = 0;
      _pagesTurned = 0;
    }
  }

  void _saveProgressNow({bool notify = true}) {
    final book = _book;
    if (book == null) return;
    final charOffset = _pagination != null && _page - 1 < _pagination!.pageStartOffsets.length
        ? _pagination!.pageStartOffsets[_page - 1]
        : book.charOffset;
    // عدد الصفحات الحقيقي من التقسيم الحالي — book.totalPages ممكن يكون
    // لسه القيمة القديمة (١) فكان بيتمسح بيه العدد الصحيح بعد الحفظ.
    final total = book.kind == 'pdf'
        ? pdfTotalPages(docPages: _pdfDoc?.pagesCount, savedTotal: book.totalPages)
        : ((_pagination?.count ?? 0) > 0
            ? _pagination!.count
            : _book!.totalPages);
    store.saveProgress(
      book.id,
      page: _page < 1 ? 1 : _page,
      scrollFraction: _scrollFrac,
      charOffset: charOffset,
      totalPages: total,
      // بصمة المقاس اللي اتقسم عليها — كارت المكتبة بيقارنها بمقاسه
      // الحالي ويعرض «—» بدل رقم من تقسيم تاني.
      layoutSig: _layoutSig,
      notify: notify,
    );
  }

  void _onPageChanged(int index) {
    final newPage = index + 1;
    if (newPage != _page) _pagesTurned++;
    _page = newPage;
    _scrollFrac = 0;
    _resumedPage = null;
    _selMenuVisible = false;
    _selPage = -1;
    _selStart = -1;
    _selEnd = -1;
    _saveProgressNow();
    if (mounted) setState(() {});
  }

  Future<void> _goToPage(int page) async {
    final total = _totalPages;
    final target = page.clamp(1, total);
    if (store.flipAnimationOff) {
      _pageCtrl.jumpToPage(target - 1);
    } else {
      await _pageCtrl.animateToPage(
        target - 1,
        duration: Duration(milliseconds: store.flipSpeedMs),
        curve: Curves.easeInOut,
      );
    }
  }

  void _nextPage() => _goToPage(_page + 1);
  void _prevPage() => _goToPage(_page - 1);

  /// القفز لعلامة: انتقال سلس + وميض مؤقت على الجملة.
  Future<void> _jumpToBookmark(BookmarkItem mark) async {
    await _goToPage(mark.page);
    if (_disposed) return;
    setState(() {
      _flashBookmarkId = mark.id;
      _scrollFrac = mark.yFraction;
    });
    await Future.delayed(const Duration(seconds: 2));
    if (!_disposed && mounted) setState(() => _flashBookmarkId = null);
  }

  Future<void> _addBookmarkHere({
    String quote = '',
    String note = '',
    int? charOffset,
  }) async {
    final book = _book;
    if (book == null) return;
    final chapter = book.chapterOfPage ?? '';
    await store.addBookmark(
      bookId: book.id,
      page: _page,
      yFraction: _scrollFrac,
      charOffset: charOffset ??
          (_pagination != null &&
                  _page - 1 < _pagination!.pageStartOffsets.length
              ? _pagination!.pageStartOffsets[_page - 1]
              : 0),
      quote: quote,
      note: note,
      chapter: chapter,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تمت إضافة العلامة — شوفها من «العلامات والملاحظات»',
            style: TextStyle(fontFamily: 'NotoKufiArabic')),
        duration: Duration(seconds: 2),
      ),
    );
  }

  /// كارت الملاحظة: الجملة المقتبسة + مربع كتابة + «علّم بس» / «احفظ العلامة والملاحظة».
  Future<void> _openNoteCard({
    required String quote,
    required int page,
    double yFraction = 0,
    int charOffset = 0,
  }) async {
    final colors = QareeColors.of(AppThemeLabel.fromKey(store.themeKey));
    final ctrl = TextEditingController();
    final result = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'علامة على الجملة',
              style: TextStyle(
                fontFamily: 'NotoKufiArabic',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colors.text,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colors.highlightGold,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                quote.isEmpty ? 'صفحة ${arDigits(page)}' : quote,
                style: TextStyle(
                  fontFamily: 'NotoNaskhArabic',
                  fontSize: 16,
                  height: 1.8,
                  color: colors.paperText,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'اكتب ملاحظتك (اختياري)…',
                hintStyle: const TextStyle(fontFamily: 'NotoKufiArabic'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                filled: true,
                fillColor: colors.paper,
              ),
              style: TextStyle(
                  fontFamily: 'NotoKufiArabic', color: colors.text),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(''),
                    child: const Text('علّم بس'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () =>
                        Navigator.of(ctx).pop(ctrl.text.trim()),
                    child: const Text('احفظ العلامة والملاحظة'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    if (result != null) {
      final book = _book;
      if (book == null) return;
      await store.addBookmark(
        bookId: book.id,
        page: page,
        yFraction: yFraction,
        charOffset: charOffset,
        quote: quote,
        note: result,
        chapter: book.chapterOfPage ?? '',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم حفظ العلامة',
              style: TextStyle(fontFamily: 'NotoKufiArabic')),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  void _openShapeSheet() {
    // ملاحظة: لون خلفية الـ modal route بيتثبت وقت الفتح، فلو خُزن هنا
    // السمة مش هتتحدث والشيت مفتوح. عشان كده الخلفية شفافة واللون
    // الحي مرسوم جوه الـ builder (بيتعاد بناؤه مع كل تغيير في المتجر).
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (_, ctrl) => Container(
          decoration: BoxDecoration(
            color: QareeColors.of(AppThemeLabel.fromKey(store.themeKey)).card,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: SingleChildScrollView(
            controller: ctrl,
            child: PageShapeSheet(
              store: store,
              isPdf: _book?.kind == 'pdf',
              onFontChanged: () {
                _applyBrightness();
                setState(() {});
              },
            ),
          ),
        ),
      ),
    ).then((_) => _applyBrightness());
  }

  @override
  Widget build(BuildContext context) {
    final colors = QareeColors.of(AppThemeLabel.fromKey(store.themeKey));
    final book = _book;
    if (book == null) {
      return Scaffold(
        backgroundColor: colors.background,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    // رقم واحد لكل الشاشة: الهيدر والنسبة والمتبقي كلهم من نفس الصفحة.
    final total = _totalPages;
    final pageNo = _page.clamp(1, total);
    final progress = pageNo / total;
    // تبديل الوضع (صفحات ↔ تمرير متصل) لازم يحافظ على مكان القراءة:
    // بنصفّر علم الاسترجاع فيعيد الاسترجاع من رقم الصفحة الحالي.
    if (_lastFitMode != store.fitMode) {
      _lastFitMode = store.fitMode;
      _scrollRestored = false;
      _userScrolled = false;
      _restoring = false;
      _pageKeys.clear();
      if (store.fitMode != 'scroll') {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_pageCtrl.hasClients) return;
          final target = _page - 1 < 0 ? 0 : _page - 1;
          if ((_pageCtrl.page ?? 0).round() != target) {
            _pageCtrl.jumpToPage(target);
          }
        });
      }
    }
    final isScrollMode = store.fitMode == 'scroll';
    final brightness = store.effectiveBrightness();

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: colors.background,
          body: Stack(
            key: _readerRootKey,
            children: [
              // الأشرطة بتتشال بـOffstage مش بـif: لو عدد أبناء الـColumn
              // اتغير، الـExpanded بيتعاد بناؤه من أول وجديد وبيبقى فيه
              // PageView جديد ماسك نفس الكنترولر جنب القديم، وساعتها
              // _pageCtrl.position بيرمي «Bad state: Too many elements»
              // والشاشة كلها بتبقى رمادي (عيب وضع التركيز).
              // على الشاشات الواسعة بنحصر عرض الكتاب في عمود مقروء
              // ومتوسّط، بدل ما الصفحة تتفرش على ١٥٠٠ بكسل.
              Center(
                child: ConstrainedBox(
                  // الصفحة في PDF محتاجة عرض أكبر على الديسكتوب عشان
                  // تستغل المساحة المتاحة (كانت ~٣٩٠ بكسل في نص الشاشة).
                  // حد واحد للنص والـPDF: الكتب النصية كانت أضيق من
                  // صفحة الـPDF على الديسكتوب (~٨٣٠ مقابل ٩٠٠).
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                children: [
                  Offstage(
                    offstage: !_chromeVisible,
                    child: _topBar(colors, book, pageNo, total),
                  ),
                  Expanded(
                    child: isScrollMode
                        ? _buildContinuous(colors, book)
                        : _buildPaged(colors, book),
                  ),
                  Offstage(
                    offstage: !_chromeVisible,
                    child: _bottomBar(colors, book, pageNo, total, progress),
                  ),
                ],
                  ),
                ),
              ),
              // طبقة تعتيم للسطوع (ويب أو عند فشل API النظام)
              if (_brightnessOverlay && brightness >= 0 && brightness < 1)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      color: Colors.black
                          .withOpacity((1 - brightness) * 0.45),
                    ),
                  ),
                ),
              // مناطق الضغط على طرفي الشاشة للتقليب (في وضع الصفحات)
              // أطراف التقليب شغالة دايماً في وضع الصفحات — قبل كده كانت
              // بتختفي مع الأشرطة في وضع التركيز، فالصفحة تتقفل وما تتقلبش.
              if (!isScrollMode) ..._edgeTapZones(),
              // بار التحديد بتاع التطبيق: حفظ / تعليق / نسخ / رجوع
              if (_selMenuVisible && _pendingSelection.trim().isNotEmpty)
                _selectionMenu(colors),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _edgeTapZones() {
    // الكتاب العربي: الصفحة التالية من ناحية الشمال (بتقلب من اليمين).
    final nextOnLeft = store.flipFromRight;
    return [
      Positioned(
        top: 120,
        bottom: 120,
        left: 0,
        width: 44,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: nextOnLeft ? _nextPage : _prevPage,
        ),
      ),
      Positioned(
        top: 120,
        bottom: 120,
        right: 0,
        width: 44,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: nextOnLeft ? _prevPage : _nextPage,
        ),
      ),
    ];
  }

  Widget _topBar(QareeColors colors, Book book, int pageNoArg, int totalArg) {
    // الهيدر والفوتر بياخدوا نفس اللقطة من build() (pageNo/total) بدل ما
    // يقروا الحالة كل واحد لوحده — ده اللي كان بيخلي الهيدر «١٠ من ٢٥»
    // والفوتر «فاضل ١٠» في نفس الصفحة.
    final total = totalArg < 1 ? 1 : totalArg;
    final pageNo = pageNoArg.clamp(1, total);
    // علامة الصفحة لازم تبان في الهيدر: أيقونة مليانة لو الصفحة دي معلّمة.
    final hasMark = store.bookmarksOnPage(book.id, pageNo).isNotEmpty;
    return SafeArea(
      bottom: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: colors.background,
          border: Border(bottom: BorderSide(color: colors.line)),
        ),
        child: Row(
          children: [
            // سهم الرجوع: أول عنصر ومقاسه ثابت — مينفعش يتزحم أو يتقص
            // مهما طول عنوان الكتاب. ده ضمان إن الكتاب ما يفتحش أبداً من
            // غير سهم رجوع.
            IconButton(
              icon: const Icon(Icons.arrow_forward),
              tooltip: 'رجوع',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 40, height: 40),
              onPressed: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // العنوان في سطر واحد بـ…ellipsis — قبل كده كان ممكن
                    // يتزاحم مع عدّاد الصفحات في سطرين متداخلين.
                    Text(
                      // عنوان لاتيني جوه واجهة عربية: عزل ثنائي الاتجاه
                      // (LRI…PDI) عشان مايتقلبش ترتيبه مع الأرقام حواليه.
                      '\u2068${book.title}\u2069',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'NotoKufiArabic',
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: colors.text,
                      ),
                    ),
                    Text(
                      'صفحة ${arDigits(pageNo)} من ${arDigits(total)}',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'NotoKufiArabic',
                        fontSize: 11,
                        color: colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: const Text('Aa',
                  style: TextStyle(
                      fontFamily: 'NotoKufiArabic',
                      fontWeight: FontWeight.bold,
                      fontSize: 17)),
              tooltip: 'شكل الصفحة',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 44, height: 40),
              onPressed: _openShapeSheet,
            ),
            // فراغ واضح بين «Aa» وزر العلامة: كانوا لازقين والضغط بينهم
            // كان بيوقع على العلامة بدل شيت شكل الصفحة.
            const SizedBox(width: 8),
            // زر «علّم الصفحة» بقى شكله مختلف عن زر قائمة العلامات — كانوا
            // أيقونتين متشابهين جنب بعض، والضغط على واحدة كان بيبان كأن
            // التاني هو اللي اشتغل.
            IconButton(
              icon: Icon(hasMark ? Icons.bookmark : Icons.bookmark_add,
                  color: hasMark ? colors.gold : null),
              tooltip: hasMark ? 'الصفحة معلّمة' : 'علّم الصفحة',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 44, height: 40),
              onPressed: () => _addBookmarkHere(),
            ),
            const SizedBox(width: 8),
            PopupMenuButton<String>(
              icon: const Icon(Icons.list_alt_rounded),
              tooltip: 'أدوات الكتاب',
              padding: EdgeInsets.zero,
              iconSize: 20,
              // لون القائمة من بالِت السمة — كانت أبيض ثابت في الوضع الليلي.
              color: colors.card,
              // ممنوع constraints هنا: القائمة بتاخد عرض الزرار (٣٨ بكسل)
              // فتطلع عمود ضيق نصه مقصوص و«فهرس الفصول» مش بيتضغط.
              
              onSelected: (v) {
                if (v == 'marks') {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => BookmarksScreen(store: store, book: book),
                  ));
                } else if (v == 'search') {
                  _openSearch(colors, book);
                } else if (v == 'chapters') {
                  _openChapters(colors, book);
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'search',
                  child: Text('بحث في الكتاب',
                      style: TextStyle(
                          fontFamily: 'NotoKufiArabic', color: colors.text)),
                ),
                PopupMenuItem(
                  value: 'chapters',
                  child: Text('فهرس الفصول',
                      style: TextStyle(
                          fontFamily: 'NotoKufiArabic', color: colors.text)),
                ),
                PopupMenuItem(
                  value: 'marks',
                  child: Text('العلامات والملاحظات',
                      style: TextStyle(
                          fontFamily: 'NotoKufiArabic', color: colors.text)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// فهرس الفصول: قائمة فصول الكتاب، والضغط بينقلك لصفحة الفصل.
  ///
  /// كان `ListView` جوّه `showModalBottomSheet` من غير ارتفاع محدد، فالشيت
  /// بياخد ارتفاع لا نهائي ويترمي استثناء ويفضل مقفول من غير أي قائمة.
  Future<void> _openChapters(QareeColors colors, Book book) async {
    // نستخدم الفصول المحسوبة حالياً (بأرقام صفحاتها الحقيقية) لو موجودة.
    final live = _pagination;
    // رقم صفحة الفصل: من التقسيم الحالي لو جاهز، وإلا من المحفوظ — وفي
    // الحالتين ممنوع يقل عن ١. (pageOfOffset بترجع -1 لو الموضع وقع قبل
    // أول صفحة، والفصول المخزّنة قبل الإصلاح كان فيها ٠.)
    int pageOf(Chapter c) {
      final p = live != null
          ? live.pageOfOffset(c.charOffset) + 1
          : c.startPage;
      return p < 1 ? 1 : p;
    }

    final chapters = book.chapters
        .map((c) => Chapter(
              title: c.title,
              startPage: pageOf(c),
              charOffset: c.charOffset,
            ))
        .toList();

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.card,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: chapters.isEmpty
            ? Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.menu_book_outlined, color: colors.muted),
                    const SizedBox(height: 8),
                    Text(
                      'مفيش فصول متعرّفة في الكتاب ده.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontFamily: 'NotoKufiArabic', color: colors.text),
                    ),
                  ],
                ),
              )
            : ConstrainedBox(
                // ارتفاع محدود للقائمة — من غيره الشيت بيفضل فاضي.
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.6,
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: chapters.length,
                  itemBuilder: (c, i) {
                    final ch = chapters[i];
                    return ListTile(
                      leading: Icon(Icons.menu_book_outlined,
                          color: colors.primary),
                      title: Text(
                        // أرقام الفصول تظهر عربية-هندية زي باقي التطبيق.
                        arDigits(ch.title),
                        style: TextStyle(
                            fontFamily: 'NotoKufiArabic', color: colors.text),
                      ),
                      subtitle: Text(
                        'صفحة ${arDigits(ch.startPage)}',
                        style: TextStyle(
                            fontFamily: 'NotoKufiArabic',
                            fontSize: 12,
                            color: colors.muted),
                      ),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _goToPage(ch.startPage);
                      },
                    );
                  },
                ),
              ),
      ),
    );
  }

  Future<void> _openSearch(QareeColors colors, Book book) async {
    final ctrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.card,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx2, setSheet) {
          final q = ctrl.text.trim();
          final rows = <Widget>[];
          if (q.isNotEmpty) {
            if (book.kind == 'pdf') {
              if (_pdfTextKey == null) {
                rows.add(Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'البحث في PDF محتاج طبقة نص مستخرَجة، ودي متاحة على نسخة الويب بس حاليًا.',
                    style: TextStyle(
                        fontFamily: 'NotoKufiArabic', color: colors.muted),
                  ),
                ));
              } else {
                final norm = q;
                var found = 0;
                for (final e in _pdfTextPages.entries) {
                  final page = e.value;
                  if (page == null) continue;
                  final txt = page.items.map((i) => i.text).join(' ');
                  if (searchInText(txt, norm).isEmpty) continue;
                  found++;
                  rows.add(ListTile(
                    leading: Icon(Icons.picture_as_pdf_outlined,
                        color: colors.primary),
                    title: Text('صفحة ${arDigits(e.key)}',
                        style: TextStyle(
                            fontFamily: 'NotoKufiArabic', color: colors.text)),
                    subtitle: Text(txt.length > 90 ? '${txt.substring(0, 90)}…' : txt,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontFamily: 'NotoKufiArabic',
                            fontSize: 12,
                            color: colors.muted)),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _goToPage(e.key);
                    },
                  ));
                  if (found >= 40) break;
                }
                if (found == 0) {
                  rows.add(Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text('مفيش نتائج لـ«$q».',
                        style: TextStyle(
                            fontFamily: 'NotoKufiArabic',
                            color: colors.muted)),
                  ));
                }
              }
            } else {
              final hits = searchInText(_text, q, maxHits: 40);
              if (hits.isEmpty) {
                rows.add(Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text('مفيش نتائج لـ«$q».',
                      style: TextStyle(
                          fontFamily: 'NotoKufiArabic', color: colors.muted)),
                ));
              }
              for (final h in hits) {
                final page = (_pagination?.pageOfOffset(h.offset) ?? 0) + 1;
                rows.add(ListTile(
                  leading: Icon(Icons.search, color: colors.primary),
                  title: Text(
                    h.snippet,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontFamily: 'NotoNaskhArabic',
                        fontSize: 15,
                        color: colors.text),
                  ),
                  subtitle: Text('صفحة ${arDigits(page)}',
                      style: TextStyle(
                          fontFamily: 'NotoKufiArabic',
                          fontSize: 12,
                          color: colors.muted)),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _goToPage(page);
                  },
                ));
              }
            }
          }
          return Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.7,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: TextField(
                      controller: ctrl,
                      autofocus: true,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(fontFamily: 'NotoKufiArabic'),
                      decoration: const InputDecoration(
                        hintText: 'دوّر على كلمة في الكتاب',
                        hintStyle: TextStyle(fontFamily: 'NotoKufiArabic'),
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (_) => setSheet(() {}),
                    ),
                  ),
                  Expanded(
                    child: rows.isEmpty
                        ? Center(
                            child: Text(
                              'اكتب كلمة وهتلاقي مكانها في الكتاب.',
                              style: TextStyle(
                                  fontFamily: 'NotoKufiArabic',
                                  color: colors.muted),
                            ),
                          )
                        : ListView(children: rows),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    ctrl.dispose();
  }

  Widget _bottomBar(QareeColors colors, Book book, int pageNoArg, int totalArg,
      double progressArg) {
    // نفس لقطة الهيدر بالحرف — مصدر واحد للصفحة والنسبة والمتبقي.
    final total = totalArg < 1 ? 1 : totalArg;
    final pageNo = pageNoArg.clamp(1, total);
    final progress = progressArg;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        decoration: BoxDecoration(
          color: colors.card,
          border: Border(top: BorderSide(color: colors.line)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  // المتبقي يُحسب لحظياً من الصفحة الحالية (_page) وليس
                  // من book.remainingPages (قيمة الموديل المجمدة وقت الفتح).
                  '${arPercent(progress)} · فاضل ${arDigits(remainingPagesOf(total: total, currentPage: pageNo))} صفحة',
                  style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    fontWeight: FontWeight.bold,
                    color: colors.primary,
                    fontSize: 13,
                  ),
                ),
                Text(
                  'اسحب لتقلب الصفحة',
                  style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    color: colors.muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Text(arDigits(1),
                    style: TextStyle(
                        fontFamily: 'NotoKufiArabic', color: colors.muted)),
                Expanded(
                  child: Slider(
                    // القيمة مقيّدة بعدد الصفحات المعروف حالياً — قبل اكتمال
                    // التقسيم قد يكون totalPages=1 بينما _page أكبر
                    value: pageNo.toDouble().clamp(1.0, total.toDouble()),
                    min: 1,
                    max: total.toDouble(),
                    divisions: total > 1 ? total - 1 : null,
                    activeColor: colors.primary,
                    onChanged: (v) =>
                        setState(() => _page = v.round()),
                    onChangeEnd: (v) => _goToPage(v.round()),
                  ),
                ),
                Text(arDigits(total),
                    style: TextStyle(
                        fontFamily: 'NotoKufiArabic', color: colors.muted)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ================= صفحات النص =================

  Widget _buildPaged(QareeColors colors, Book book) {
    if (book.kind == 'pdf') return _buildPdfPaged(colors, book);
    return _buildTextPaged(colors, book);
  }

  Widget _buildContinuous(QareeColors colors, Book book) {
    if (book.kind == 'pdf') return _buildPdfContinuous(colors, book);
    return _buildTextContinuous(colors, book);
  }

  void _ensurePagination(Size size) {
    final w = size.width - 48; // هوامش الورقة
    final h = size.height - 96; // رقم الصفحة + شارة «وقفت هنا»
    // شريط عنوان المتصفح بيختفي ويظهر مع اللمس فيتغيّر الارتفاع ~60px.
    // إعادة التقسيم على كل تغيّر زي ده كانت بتزحزح بداية الصفحة تحت القارئ،
    // فبنتجاهل التغيّرات الصغيرة في الارتفاع (والعرض ثابت) ونحتفظ بالتقسيم.
    final sameWidth =
        _pageSize != null && (_pageSize!.width - size.width).abs() < 1;
    final smallHeight =
        _pageSize != null && (size.height - _pageSize!.height).abs() < 120;
    final scaler = MediaQuery.textScalerOf(context);
    if (_pagination != null &&
        sameWidth &&
        smallHeight &&
        _lastFontScale == store.fontScale &&
        _lastTextScale == scaler.scale(1)) {
      return;
    }
    final isRtl = directionOf(_text) == TextDirection.rtl;
    final pag = paginateText(
      _text,
      width: w,
      height: h,
      fontSize: store.baseFontSize,
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      // نفس تكبير خط النظام اللي بيتحسب بيه الرسم — من غيره النص بيتقص.
      textScaler: scaler,
    );
    _lastTextScale = scaler.scale(1);
    // الهيدر بيتبني قبل التقسيم في أول فريم، فكان بيفضل «صفحة ١ من ١».
    if (pag.count != _totalPages) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_disposed) setState(() {});
      });
    }
    // بداية الصفحة اللي القارئ واقف عليها فعلاً، مش الموضع المحفوظ (ممكن
    // يكون أقدم). من غيره، لما شريط عنوان المتصفح يختفي مع اللمس ويتغيّر
    // الارتفاع، إعادة التقسيم كانت بتزحزح بداية الصفحة تحت القارئ.
    final hadPagination = _pagination != null;
    // بداية الصفحة الحالية لو التقسيم القديم موجود — بندوّر على أقرب
    // صفحة لو الرقم طلع بره المدى (تغيير حجم الخط بيغيّر عدد الصفحات).
    final oldOffsets = hadPagination ? _pagination!.pageStartOffsets : const <int>[];
    final oldIdx = oldOffsets.isEmpty
        ? 0
        : (_page - 1).clamp(0, oldOffsets.length - 1);
    final oldChar = oldOffsets.isNotEmpty
        ? oldOffsets[oldIdx]
        : (_book?.charOffset ?? 0);
    _pagination = pag;
    _pageSize = size;
    _lastFontScale = store.fontScale;
    // صفحة محفوظة أكبر من عدد الصفحات الحالي (خط أكبر/شاشة أصغر) ترجع لآخر صفحة.
    if (_page > pag.count) _page = pag.count;
    // تحديث عدد الصفحات والفصول (عناوين «الفصل ...» في بداية سطور)
    final chapters = <Chapter>[];
    final existing = _book?.chapters ?? const <Chapter>[];
    if (existing.isNotEmpty) {
      // فصول جاهزة (EPUB مثلًا): بنحدّث رقم الصفحة من موضع الحرف بس،
      // بدل ما نمسحها ونستنتج فصول من النص.
      for (final c in existing) {
        chapters.add(Chapter(
          title: c.title,
          // pageOfOffset بترجع -1 لو الموضع وقع قبل أول صفحة — أي فصل
          // لازم يبقى له رقم صفحة ١ على الأقل، مفيش «صفحة ٠».
          startPage: (pag.pageOfOffset(c.charOffset) + 1).clamp(1, pag.count),
          charOffset: c.charOffset,
        ));
      }
    } else {
      final lines = _text.split('\n');
      var offset = 0;
      for (final line in lines) {
        final t = line.trim();
        if (t.startsWith('الفصل') || t.startsWith('الفصل ')) {
          chapters.add(Chapter(
            title: t,
            startPage: (pag.pageOfOffset(offset) + 1).clamp(1, pag.count),
            charOffset: offset,
          ));
        }
        offset += line.length + 1;
      }
    }
    if (pag.count != _book?.totalPages) {
      // خارج الـ build — وإلا يرمي «setState during build».
      // بنستنى الكتابة تخلص قبل ما نقرأ العدد الجديد، وإلا _book يفضل قديم
      // ورقم الصفحة والنسبة والمتبقي يتقروا من مصدرين مختلفين في نفس الفريم.
      final id = _book!.id;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (_disposed) return;
        await store.updateTotalPages(id, pag.count, chapters,
            layoutSig: _layoutSig);
        if (_disposed || !mounted) return;
        setState(() => _book = store.bookById(id));
      });
    }
    // بعد إعادة التقسيم (تغيّر حجم الخط) نرجع لنفس موضع الحرف
    if (hadPagination || oldChar > 0) {
      final newPage = pag.pageOfOffset(oldChar) + 1;
      if (newPage != _page) {
        _page = newPage;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_disposed || !mounted) return;
          // إعادة بناء بعد ما _page اتحددت: من غيرها الشريط اللي اتبني
          // في الفريم اللي فات بيفضل شايل الرقم القديم.
          setState(() {});
          if (_pageCtrl.hasClients) {
            _pageCtrl.jumpToPage(_page - 1);
          }
        });
      }
    }
  }

  Widget _flipWrapper({
    required int index,
    required Widget child,
  }) {
    if (store.flipAnimationOff) return child;
    return AnimatedBuilder(
      animation: _pageCtrl,
      builder: (context, _) {
        double delta = 0;
        if (_pageCtrl.hasClients &&
            _pageCtrl.positions.length == 1 &&
            _pageCtrl.position.hasContentDimensions) {
          delta = (_pageCtrl.page ?? 0) - index;
        } else {
          delta = (_page - 1) - index.toDouble();
        }
        final d = delta.clamp(-1.0, 1.0);
        // الصفحة الساكنة من غير أي Transform خالص: أي مصفوفة في الشجرة
        // (ولو perspective ثابتة) بتخلي تحديد النص ومقابضه يقعوا في مكان تاني.
        if (d.abs() < 0.002) return child;
        final angle = d * (store.flipFromRight ? -0.55 : 0.55);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(angle)
            ..scale(1 - d.abs() * 0.04),
          child: child,
        );
      },
    );
  }

  Widget _buildTextPaged(QareeColors colors, Book book) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        _ensurePagination(size);
        final pag = _pagination!;
        return Stack(
          children: [
            PageView.builder(
              controller: _pageCtrl,
              reverse: store.flipFromRight,
              onPageChanged: _onPageChanged,
              itemCount: pag.count,
              itemBuilder: (context, index) => _flipWrapper(
                index: index,
                child: _textPage(colors, book, pag, index),
              ),
            ),
            // طرف الصفحة بيتقلب تحت — تلميح بصري أسفل الورقة
            Positioned(
              left: 0,
              right: 0,
              bottom: 6,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: 120,
                    height: 4,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          colors.gold.withOpacity(0.0),
                          colors.gold.withOpacity(0.6),
                          colors.gold.withOpacity(0.0),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _textPage(
      QareeColors colors, Book book, Pagination pag, int index,
      {bool fill = true, EdgeInsets? margin}) {
    final pageText = pag.pages[index];
    final pageNo = index + 1;
    final isResumePage = _resumedPage == pageNo;
    final marks = store.bookmarksOnPage(book.id, pageNo);
    // Listener مش بيشارك في الـ gesture arena، فمش بياخد الضغط من SelectableText.
    return Listener(
      onPointerDown: (e) {
        // بنسجّل موضع الإصبع بس. الإلغاء مش هنا: الضغط اللي بادئ سحب
        // المقبض لازم يوصل للمقبض، مش يلغي التحديد قبل ما السحب يبدأ.
        // البار مش بيتبع الإصبع وهو مفتوح: سحب المقبض مش معناه نغيّر مكانه.
        if (_selPage < 0) _pressGlobal = e.position;
      },
      child: GestureDetector(
      onTap: _onChromeTap,
      child: Container(
        margin: margin ?? const EdgeInsets.fromLTRB(16, 12, 16, 20),
        decoration: BoxDecoration(
          color: colors.paper,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // علامة الصفحة: شريط ذهبي رفيع أعلى الصفحة. الشريط الزخرفي القديم
            // (أيقونة bookmark كبيرة) اتشال لأنه كان بيركب على أول سطر من النص
            // وبيبوّظ العنوان في الصفحة.
            // علامة صفحة بدون جملة: شريط أعلى الصفحة — نفس فكرة مسار الـ PDF.
            // من غيره الضغط على «علّم هنا» كان بيدي توست ثانية وبعدها مفيش أثر.
            for (final m in marks.where((m) => m.quote.isEmpty))
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Container(
                    height: _flashBookmarkId == m.id ? 9 : 5,
                    color: _flashBookmarkId == m.id
                        ? const Color(0xCCFFD54F)
                        : colors.gold,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
              child: Column(
                children: [
                  // في وضع الصفحات بناخد ارتفاع الصفحة كله (Expanded)، وفي
                  // التمرير المتصل مفيش ارتفاع محدود فبناخد ارتفاع النص نفسه
                  // — نفس محتوى الصفحة بالظبط، فالتحديد والتعليم والملاحظة
                  // والنسخ شغالين في الوضعين.
                  Flexible(
                    flex: fill ? 1 : 0,
                    fit: fill ? FlexFit.tight : FlexFit.loose,
                    // تحديد الجملة بضغط مطوّل على طبقة بتاعتنا: المتصفح مالوش
                    // تحديد هنا خالص، فمفيش قائمته ولا عدسته، والسحب أفقي
                    // بيروح لتقليب الصفحة حتى لو فيه تحديد شغّال.
                    child: LayoutBuilder(
                      builder: (context, textBox) {
                        // النص اللي بيترسم هو نفسه اللي بيتحسب عليه موضع
                        // الإصبع: بنرسم بنفس الـTextPainter بدل Text.rich،
                        // لأن Text.rich كان بيورّث letterSpacing من
                        // DefaultTextStyle (٠٫٢٥ في Material 3) فالسطور
                        // تطلع بعرض مختلف عن الـpainter، والتحديد كان
                        // بينزل سطر تحت كل ما تنزل في الصفحة.
                        final painter = _pagePainter(
                          context,
                          pageText,
                          index,
                          marks,
                          colors,
                          textBox.maxWidth,
                          isResumePage: isResumePage,
                        );
                        final hasSel =
                            _selPage == index && _selEnd > _selStart;
                        final sel = hasSel
                            ? TextSelection(
                                baseOffset: _selStart,
                                extentOffset: _selEnd)
                            : null;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onLongPressStart: (d) => _startSelection(
                              index, pageText, painter, d.localPosition),
                          onTap: _onTextAreaTap,
                          child: SizedBox(
                            height: painter.height,
                            child: Stack(
                            children: [
                              if (sel != null)
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: CustomPaint(
                                      painter: _SelectionPainter(
                                        painter,
                                        sel,
                                        colors.primary.withOpacity(0.18),
                                      ),
                                    ),
                                  ),
                                ),
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: CustomPaint(
                                    painter: _TextPainterPainter(painter),
                                  ),
                                ),
                              ),
                              if (sel != null)
                                ..._selectionHandles(painter, sel, colors),
                            ],
                          ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (isResumePage)
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: colors.highlightGold,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.bookmark,
                              size: 14, color: colors.gold),
                          const SizedBox(width: 4),
                          const Text(
                            'وقفت هنا',
                            style: TextStyle(
                              fontFamily: 'NotoKufiArabic',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    arDigits(pageNo),
                    style: TextStyle(
                      fontFamily: 'NotoKufiArabic',
                      color: colors.muted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  /// ستايل نص الصفحة — مصدر واحد للنص اللي بيترسم وللـ TextPainter اللي
  /// بيحدد الكلمة تحت الإصبع ويحسب مكان المقابض.
  TextStyle _pageTextStyle(QareeColors colors) => TextStyle(
        fontFamily: 'NotoNaskhArabic',
        fontSize: store.baseFontSize,
        height: 1.9,
        color: colors.paperText,
      );

  /// باني واحد للنص: نفس الـTextPainter بيترسم بيه وبيتحسب عليه موضع
  /// الإصبع، فمستحيل يختلفوا عن بعض.
  TextPainter _pagePainter(
    BuildContext context,
    String pageText,
    int pageIndex,
    List<BookmarkItem> marks,
    QareeColors colors,
    double maxWidth, {
    bool isResumePage = false,
  }) {
    // مفتاح الكاش: كل حاجة بتأثر على شكل النص وقياساته.
    final key = '$pageIndex|${maxWidth.round()}|${store.themeKey}|'
        '${store.baseFontSize}|${marks.length}|$isResumePage';
    final hit = _painterCache[key];
    if (hit != null) return hit;
    final tp = TextPainter(
      text: TextSpan(
        style: _pageTextStyle(colors),
        children: _spansForPage(
          pageText,
          pageIndex,
          marks,
          colors,
          isResumePage: isResumePage,
        ),
      ),
      textDirection: directionOf(_text),
      textAlign: TextAlign.start,
      maxLines: null,
      textScaler: MediaQuery.textScalerOf(context),
      locale: const Locale('ar'),
    )..layout(maxWidth: maxWidth);
    // نسخة قديمة لنفس الصفحة (تغيّر مقاس/ثيم/حجم خط): بنشيلها من الكاش
    // وبنأجّل dispose بتاعها لبعد الفريم — الشجرة لسه ممكن تكون بتستخدمها
    // في الفريم الحالي.
    final stale = _painterCache.keys
        .where((k) => k.startsWith('$pageIndex|'))
        .toList(growable: false);
    for (final k in stale) {
      final old = _painterCache.remove(k);
      if (old != null) _painterRetired.add(old);
    }
    // سقف للكاش: الكتب الطويلة ما تكلّفش ذاكرة بلا حدود.
    while (_painterCache.length > 24) {
      final first = _painterCache.keys.first;
      final old = _painterCache.remove(first);
      if (old != null) _painterRetired.add(old);
    }
    _painterCache[key] = tp;
    if (_painterRetired.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final old in _painterRetired) {
          old.dispose();
        }
        _painterRetired.clear();
      });
    }
    return tp;
  }

  /// ضغط مطوّل: نحدد الجملة اللي تحت الإصبع.
  void _startSelection(
      int pageIndex, String pageText, TextPainter painter, Offset local) {
    // الضغط في المساحة الفاضية تحت النص كان بيتحوّل لسطر بعيد عن الإصبع؛
    // بنحصر الإحداثي في حدود النص قبل ما نسأل الـpainter.
    final clamped =
        Offset(local.dx, local.dy.clamp(0.0, painter.height));
    final off = painter.getPositionForOffset(clamped).offset;
    // البداية كلمة واحدة تحت الإصبع — التوسيع والتضييق بمقابض التحديد.
    final b = wordBounds(pageText, off);
    final s = b.start.clamp(0, pageText.length);
    final e = b.end.clamp(0, pageText.length);
    if (e <= s) return;
    setState(() {
      _selPage = pageIndex;
      _selText = pageText;
      _selStart = s;
      _selEnd = e;
      _pendingSelection = pageText.substring(s, e).trim();
      _pendingSelectionStart = s;
      _pendingSelectionPage = pageIndex;
      _selMenuVisible = _pendingSelection.isNotEmpty;
    });
  }

  void _onTextAreaTap() {
    if (_selPage >= 0 || _selStart >= 0) {
      _clearSelection();
      return;
    }
    if (_openGrace) return;
    if (store.focusMode) setState(() => _chromeVisible = !_chromeVisible);
  }

  /// ضغطة على حافة الصفحة في وضع التركيز ترجّع الأشرطة.
  void _onChromeTap() {
    if (store.focusMode && !_chromeVisible) {
      setState(() => _chromeVisible = true);
    }
  }

  void _clearSelection() {
    if (_selPage < 0 && _selStart < 0 && !_selMenuVisible) return;
    setState(() {
      _selPage = -1;
      _selStart = -1;
      _selEnd = -1;
      _pendingSelection = '';
      _pendingSelectionStart = -1;
      _selMenuVisible = false;
    });
  }

  /// مقبضا التحديد: على بداية الجملة ونهايتها بالظبط، وبيتسحبوا لتوسيعها.
  List<Widget> _selectionHandles(
      TextPainter painter, TextSelection sel, QareeColors colors) {
    final boxes = painter.getBoxesForSelection(sel);
    if (boxes.isEmpty) return const <Widget>[];
    // في العربي بداية الجملة على يمين السطر ونهايتها على شماله، فالمقبض
    // لازم يتقلب مع اتجاه النص وإلا يقع على الطرف الغلط.
    final rtl = directionOf(_text) == TextDirection.rtl;
    final startPt = Offset(
        rtl ? boxes.first.right : boxes.first.left, boxes.first.bottom);
    final endPt =
        Offset(rtl ? boxes.last.left : boxes.last.right, boxes.last.bottom);
    Widget handle(Offset p, bool isStart) {
      return Positioned(
        left: p.dx - 11,
        top: p.dy - 6,
        // Listener مش GestureDetector: المقبض بياخد أحداث المؤشر الخام من
        // غير ما يدخل صراع الإيماءات مع تقليب الصفحة.
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) {
            _dragPos = p;
          },
          onPointerMove: (e) {
            _dragPos = _dragPos + e.delta;
            final off = painter.getPositionForOffset(_dragPos).offset;
            setState(() {
              if (isStart) {
                _selStart = off.clamp(0, _selEnd - 1);
              } else {
                _selEnd = off.clamp(_selStart + 1, _selText.length);
              }
              _pendingSelection =
                  _selText.substring(_selStart, _selEnd).trim();
              _pendingSelectionStart = _selStart;
            });
          },
          child: Container(
            width: 22,
            height: 26,
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(11),
                bottom: Radius.circular(5),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.22),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: const Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: 6),
                child: SizedBox(
                  width: 9,
                  height: 2,
                  child: ColoredBox(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return [handle(startPt, true), handle(endPt, false)];
  }

  /// يبني مقاطع النص مع تظليل العلامات (ذهبي عادي / أخضر بملاحظة / وميض القفز).
  List<InlineSpan> _spansForPage(
    String pageText,
    int pageIndex,
    List<BookmarkItem> marks,
    QareeColors colors, {
    bool isResumePage = false,
  }) {
    final baseStyle = _pageTextStyle(colors);
    final ranges = <({int start, int end, Color color})>[];
    for (final m in marks) {
      if (m.quote.isEmpty) continue;
      final idx = pageText.indexOf(m.quote);
      if (idx < 0) continue;
      final flash = _flashBookmarkId == m.id;
      ranges.add((
        start: idx,
        end: idx + m.quote.length,
        color: flash
            ? const Color(0xCCFFD54F)
            : (m.hasNote ? colors.highlightGreen : colors.highlightGold),
      ));
    }
    // ملاحظة: شالينا تظليل «وقفت هنا» على أول سطر/فقرة. كان بيطلع كأن
    // النص كله متحدد (بلوك غامق) وأول ما المستخدم يفتح كتاب نصي يفتكره
    // تحديد مش قادر يشيله. بدله شارة «وقفت هنا» اللي تحت الصفحة.
    ranges.sort((a, b) => a.start.compareTo(b.start));
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final r in ranges) {
      if (r.start < cursor) continue;
      if (r.start > cursor) {
        spans.add(TextSpan(
            text: pageText.substring(cursor, r.start), style: baseStyle));
      }
      spans.add(TextSpan(
        text: pageText.substring(r.start, r.end),
        style: baseStyle.copyWith(backgroundColor: r.color),
      ));
      cursor = r.end;
    }
    if (cursor < pageText.length) {
      spans.add(TextSpan(
          text: pageText.substring(cursor), style: baseStyle));
    }
    if (spans.isEmpty) spans.add(TextSpan(text: pageText, style: baseStyle));
    return spans;
  }

  void _handleTextSelection(
    String pageText,
    int pageIndex,
    String selected, {
    required String action,
  }) {
    if (selected.trim().isEmpty) return;
    // الموضع اللي اتحدد فعلاً. indexOf كان بيرجع أول تطابق للنص في الصفحة،
    // فكانت العلامة تتحفظ في مكان تاني غير اللي اتحدد.
    var anchor = _pendingSelectionStart;
    if (anchor < 0 || anchor >= pageText.length) {
      final idx = pageText.indexOf(selected);
      anchor = idx >= 0 ? idx : 0;
    }
    // اللي اتحدد بالظبط هو اللي بيتحفظ (مش الجملة كلها)، عشان المستخدم
    // يتحكم: كلمة واحدة أو أكتر حسب ما يوسّع بالمقابض.
    final quote = selected.trim();
    if (quote.isEmpty) return;
    final pageStart = _pagination!.pageStartOffsets[pageIndex];
    final charOffset = pageStart + anchor;
    if (action == 'mark') {
      _addBookmarkHere(quote: quote, charOffset: charOffset);
    } else {
      _openNoteCard(
        quote: quote,
        page: pageIndex + 1,
        charOffset: charOffset,
      );
    }
  }

  /// الصفحة اللي على أعلى الشاشة فعلًا (1-based) من هندسة كروت الصفحات
  /// المرسومة. أدق من offset/maxScrollExtent في قائمة Lazy، وبيتحفظ
  /// الرقم ده هو نفسه اللي بيتعرض في الهيدر.
  int _topVisiblePage(int total) {
    if (!_scrollCtrl.hasClients || total < 1) return _page;
    final scrollBox = _scrollCtrl.position.context.storageContext
        .findRenderObject() as RenderBox?;
    final topY =
        scrollBox == null ? 0.0 : scrollBox.localToGlobal(Offset.zero).dy;
    final indexes = _pageKeys.keys.toList()..sort();
    final tops = <double>[];
    final live = <int>[];
    for (final i in indexes) {
      final ctx = _pageKeys[i]!.currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      live.add(i);
      tops.add(box.localToGlobal(Offset.zero).dy - topY);
    }
    if (live.isEmpty) return _page.clamp(1, total);
    final idx = pageIndexAtOffset(tops, 0, fallback: live.first + 1);
    return (live[idx - 1] + 1).clamp(1, total);
  }

  /// استرجاع موضع القراءة في الوضع المتصل من رقم الصفحة نفسه (مش من
  /// نسبة تقريبية)، مع تصحيح بعد أول فريم من هندسة الكروت الحقيقية.
  void _scheduleScrollRestore(int total) {
    if (_scrollRestored) return;
    _scrollRestored = true;
    _restoring = true;
    _userScrolled = false;
    final target = _page.clamp(1, total);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollCtrl.hasClients) {
        _restoring = false;
        return;
      }
      final max = _scrollCtrl.position.maxScrollExtent;
      if (max > 0 && total > 1) {
        final f = (target - 1) / (total - 1);
        _scrollCtrl.jumpTo((max * f).clamp(0.0, max));
      }
      _scrollFrac = total > 1 ? (target - 1) / (total - 1) : 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          _restoring = false;
          return;
        }
        final seen = _topVisiblePage(total);
        if (seen != target && _scrollCtrl.hasClients && total > 1) {
          final avg = _scrollCtrl.position.maxScrollExtent / (total - 1);
          final next = (_scrollCtrl.offset + (target - seen) * avg)
              .clamp(0.0, _scrollCtrl.position.maxScrollExtent);
          _scrollCtrl.jumpTo(next);
        }
        _restoring = false;
      });
    });
  }

  /// إشعارات التمرير في الوضع المتصل: مفيش حفظ قبل تمرير حقيقي، والرقم
  /// والنسبة بيتحسبوا من الصفحة اللي فوق فعلًا.
  bool _onScrollNotification(ScrollNotification n, int total) {
    if (_restoring) return false;
    if (n is ScrollUpdateNotification) _userScrolled = true;
    if (n is ScrollEndNotification && _scrollCtrl.hasClients && _userScrolled) {
      final real = _topVisiblePage(total);
      if (real != _page) {
        _page = real;
        _pagesTurned++;
      }
      _scrollFrac = total > 1 ? (_page - 1) / (total - 1) : 0;
      _saveProgressNow(notify: false);
      if (mounted) setState(() {});
    }
    return false;
  }

  Widget _buildTextContinuous(QareeColors colors, Book book) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        _ensurePagination(size);
        final pag = _pagination!;
        final total = pag.count < 1 ? 1 : pag.count;
        if (!_scrollRestored) _scheduleScrollRestore(total);
        return NotificationListener<ScrollNotification>(
          onNotification: (n) => _onScrollNotification(n, total),
          child: ListView.builder(
            controller: _scrollCtrl,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            itemCount: total,
            itemBuilder: (context, index) => KeyedSubtree(
              key: _pageKeys.putIfAbsent(index, () => GlobalKey()),
              // نفس كارت صفحة وضع الصفحات بالظبط: التحديد والتعليم
              // والملاحظة والنسخ شغالين هنا كمان.
              child: _textPage(colors, book, pag, index,
                  fill: false, margin: const EdgeInsets.only(bottom: 16)),
            ),
          ),
        );
      },
    );
  }

  Future<Uint8List?> _pageImage(int page, {bool retry = false}) async {
    if (retry) _imgFailed.remove(page);
    if (_imgCache.containsKey(page)) return _imgCache[page];
    if (_rendering.contains(page) || _pdfDoc == null) return null;
    _rendering.add(page);
    try {
      final p = await _pdfDoc!.getPage(page);
      if (p.width > 0 && p.height > 0) {
        _pageAspect[page] = p.width / p.height;
      }
      const w = 1080.0;
      final img = await p.render(
        width: w,
        height: w * p.height / p.width,
        format: PdfPageImageFormat.jpeg,
        quality: 85,
        backgroundColor: '#FFFFFF',
      );
      await p.close();
      final bytes = img?.bytes;
      if (bytes != null && bytes.isNotEmpty) {
        // احتفظ بثلاث صفحات حول الحالية فقط
        _imgCache.removeWhere((k, _) => (k - _page).abs() > 3);
        _imgCache[page] = bytes;
        _imgFailed.remove(page);
        if (!_disposed && mounted) setState(() {});
        return bytes;
      }
      _imgFailed.add(page);
      if (!_disposed && mounted) setState(() {});
    } catch (_) {
      _imgFailed.add(page);
      if (!_disposed && mounted) setState(() {});
    } finally {
      _rendering.remove(page);
    }
    return null;
  }

  /// صفحة PDF فشل رندرها: رسالة واضحة + إعادة محاولة (بدل مستطيل فاضي).
  Widget _pdfPageFailed(QareeColors colors, int pageNo) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.image_not_supported_outlined,
              size: 40, color: colors.muted),
          const SizedBox(height: 8),
          Text(
            'تعذّر عرض صفحة ${arDigits(pageNo)}',
            style: TextStyle(fontFamily: 'NotoKufiArabic', color: colors.text),
          ),
          TextButton(
            onPressed: () => _pageImage(pageNo, retry: true),
            child: const Text('إعادة المحاولة',
                style: TextStyle(fontFamily: 'NotoKufiArabic')),
          ),
        ],
      ),
    );
  }

  /// فشل فتح ملف PDF: رسالة + إعادة محاولة (بدل سبينر أبدي).
  Widget _pdfOpenFailed(QareeColors colors) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.picture_as_pdf_outlined, size: 44, color: colors.muted),
          const SizedBox(height: 10),
          Text(
            'تعذّر فتح ملف PDF',
            style:
                TextStyle(fontFamily: 'NotoKufiArabic', color: colors.text),
          ),
          const SizedBox(height: 4),
          Text(
            'الملف ممكن يكون تالف أو ناقص.',
            style:
                TextStyle(fontFamily: 'NotoKufiArabic', color: colors.muted),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _retryOpenPdf,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('إعادة المحاولة',
                style: TextStyle(fontFamily: 'NotoKufiArabic')),
          ),
        ],
      ),
    );
  }

  void _retryOpenPdf() {
    setState(() {
      _pdfError = false;
      _pdfDoc = null;
      _imgCache.clear();
      _imgFailed.clear();
      _pageAspect.clear();
    });
    _initDoc();
  }

  Widget _buildPdfPaged(QareeColors colors, Book book) {
    if (_pdfError) {
      return _pdfOpenFailed(colors);
    }
    if (_pdfDoc == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final zoom = store.fontScale; // حجم الخط = تكبير للـ PDF
    return PageView.builder(
      controller: _pageCtrl,
      reverse: store.flipFromRight,
      onPageChanged: _onPageChanged,
      // التقليب بالسحب بقى مسؤولية الـListener جوه الصفحة (أحداث المؤشر
      // الخام). لو الـPageView فضل بيسحب كمان، السحبة الواحدة كانت
      // بتتقلب صفحتين (الـPageView + الـListener). البرمجة (animateToPage)
      // شغالة عادي مع NeverScrollable.
      physics: const NeverScrollableScrollPhysics(),
      // نفس مصدر الحقيقة: عدد صفحات المستند المفتوح، مش الرقم المحفوظ.
      itemCount: pdfTotalPages(
          docPages: _pdfDoc?.pagesCount, savedTotal: book.totalPages),
      itemBuilder: (context, index) => _flipWrapper(
        index: index,
        child: _pdfPageView(colors, book, index + 1, zoom),
      ),
    );
  }

  Widget _pdfPageView(
      QareeColors colors, Book book, int pageNo, double zoom) {
    final cached = _imgCache[pageNo];
    if (cached == null) {
      _pageImage(pageNo);
    }
    final marks = store.bookmarksOnPage(book.id, pageNo);
    final isResumePage = _resumedPage == pageNo;
    // لو الصفحة عندها نص مستخرَج، الضغطة الطويلة تروح للتحديد مش لشيت الصفحة.
    final hasTextLayer = _pdfTextPages[pageNo]?.items.isNotEmpty ?? false;
    // التكبير الابتدائي للـ PDF من سلايدر حجم الخط
    // الصفحة لازم تبان كاملة من غير قص: التكبير الابتدائي (اللي كان
    // جاي من سلايدر حجم الخط) كان بيكبّر الصورة جوه الصندوق فآخر الصفحة
    // بيتقص من تحت. بقى التكبير الابتدائي ١، والتكبير بإصبعين زي ما هو.
    final zoomCtrl =
        _zoomCtrls.putIfAbsent(pageNo, () => TransformationController());
    return Builder(
      // ملاحظة: الضغطة العادية مش هنا — الـListener تحت بياخدها، ولو
      // سيبنا onTap هنا كمان الضغطة كانت بتتقلب مرتين فمفيش حاجة بتتغير.
      builder: (pageCtx) => GestureDetector(
      onLongPressStart: (d) {
        // على صفحة فيها نص: الضغطة الطويلة تختار السطر اللي تحت الإصبع
        // (التحديد بالسحب بالفأرة بيشتغل كمان، وده للموبايل).
        if (hasTextLayer) return; // التحديد بيتم جوه طبقة النص
        final box = pageCtx.findRenderObject() as RenderBox?;
        final h = box?.size.height ?? 600;
        final yFrac =
            h > 0 ? (d.localPosition.dy / h).clamp(0.0, 1.0) : 0.5;
        _showPdfLongPressBar(pageNo, yFrac);
      },
      child: Listener(
      // Listener بياخد الضغطة الخام قبل InteractiveViewer، فوضع التركيز
      // بيرجع أشرطته بأي ضغطة قصيرة على الصفحة.
      onPointerDown: (e) {
        _pdfTapStart = DateTime.now();
        _pdfTapPos = e.position;
        _pdfPointers.add(e.pointer);
        if (_pdfPointers.length > 1) {
          _pdfPinch = true; // إصبعين = تكبير، مش تقليب
        } else {
          _pdfPinch = false;
          _pdfDragDx = 0;
          _pdfDragAt = DateTime.now();
        }
      },
      onPointerMove: (e) {
        if (_pdfPointers.length == 1 && !_pdfPinch) {
          _pdfDragDx += e.delta.dx;
        }
      },
      onPointerUp: (e) {
        _pdfPointers.remove(e.pointer);
        final dx = _pdfDragDx;
        final ms = DateTime.now().difference(_pdfDragAt).inMilliseconds;
        final singleTap = dx.abs() <= 12;
        _pdfDragDx = 0;
        if (_pdfPointers.isEmpty && !_pdfPinch && !_openGrace) {
          // سحبة أفقية واضحة = صفحة واحدة في اتجاه التقليب.
          // نافذة الزمن اتوسّعت: السحب بالفأرة على الديسكتوب بياخد
          // وقت أطول من اللمس (كل حركة مؤشر round trip)، فكان بيترفض
          // والزمن عدّى ٧٠٠ms والصفحة ما بتتقلبش. السحبة الطويلة
          // (أكتر من ١٤٠ بكسل) بتتقبل حتى لو خدت وقت.
          final strongDrag = dx.abs() > 140;
          if (dx.abs() > 40 && (ms < 900 || strongDrag)) {
            if (dx < 0) {
              store.flipFromRight ? _nextPage() : _prevPage();
            } else {
              store.flipFromRight ? _prevPage() : _nextPage();
            }
            return;
          }
        }
        if (_openGrace) return;
        if (store.focusMode &&
            DateTime.now().difference(_pdfTapStart).inMilliseconds < 400 &&
            (e.position - _pdfTapPos).distance < 12) {
          setState(() => _chromeVisible = !_chromeVisible);
        }
      },
      child: Container(
        // نفس هوامش صفحة الـPDF عشان العرض النهائي يبقى واحد.
        margin: const EdgeInsets.fromLTRB(8, 8, 8, 12),
        decoration: BoxDecoration(
          color: colors.paper,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              // شريط ٥٦ بكسل تحت الصورة لما تكون صفحة «وقفت هنا»: الشارة
              // ورقم الصفحة يقعدوا فيه بدل ما يتراكبوا على النص.
              bottom: isResumePage ? 56 : 0,
              child: cached == null
                  ? (_imgFailed.contains(pageNo)
                      ? _pdfPageFailed(colors, pageNo)
                      : const Center(child: CircularProgressIndicator()))
                  : LayoutBuilder(builder: (pbCtx, pbCons) {
                      final asp0 = _pageAspect[pageNo] ?? 0.75;
                      final asp = asp0 <= 0 ? 0.75 : asp0;
                      // fit-width فعلي: الصفحة بتاخد العرض المتاح (بحد
                      // أقصى ٩٠٠ بكسل) والارتفاع بنسبة أبعادها. لو طالت
                      // عن الشاشة بنسحب رأسيًا جوه الصفحة بدل ما نصغّرها
                      // لنص العرض وتفضل فراغ على الجنبين.
                      final pw = pbCons.maxWidth > 900 ? 900.0 : pbCons.maxWidth;
                      final ph = pw / asp;
                      final wide = ph > pbCons.maxHeight + 1;
                      final viewer = InteractiveViewer(
                      // السحب لازم يوصل للـPageView عشان الصفحة تتقلب؛
                      // الـInteractiveViewer كان بياكله فالسحب ماكانش بيقلّب
                      // في الـPDF. التكبير بإصبعين شغال زي ما هو.
                      panEnabled: false,
                      transformationController: zoomCtrl,
                      // الرص على اليمين في العربي: لما التكبير يعدي عرض
                      // الشاشة، أول السطر (يمين) يفضل ظاهر مش يتقص.
                      alignment: store.isRtl
                          ? Alignment.topRight
                          : Alignment.topLeft,
                      minScale: 0.5,
                      maxScale: 4,
                      // البان بإصبع واحد شغال زي ما هو — التحديد
                      // بيبدأ بضغطة طويلة مش بسحب عادي.

                      // الصفحة بتتوسّط رأسيًا وبتاخد نسبة طولها الحقيقية،
                      // فمفيش فراغ كبير تحتها. طبقة النص جوه نفس الصندوق
                      // فالتحديد بيفضل في مكانه.
                      child: Center(
                        child: SizedBox(
                          width: wide ? pw : null,
                          height: wide ? ph : null,
                          child: AspectRatio(
                          aspectRatio: asp,
                          child: Stack(
                        children: [
                          // في الوضع الليلي بنعتّم الصفحة (شفافية فوق خلفية
                          // غامقة) عشان الورقة البيضة ما تبقاش ساطعة —
                          // النسبة متظبطة بحيث النص يفضل مقروء.
                          if (store.themeKey == 'night')
                            Opacity(
                              opacity: _kPdfNightOpacity,
                              child: Image.memory(
                                cached,
                                fit: store.fitMode == 'page'
                                    ? BoxFit.contain
                                    : BoxFit.fitWidth,
                                width: double.infinity,
                              ),
                            )
                          else
                            Image.memory(
                              cached,
                              fit: store.fitMode == 'page'
                                  ? BoxFit.contain
                                  : BoxFit.fitWidth,
                              width: double.infinity,
                            ),
                          // تحديد الكلمات من إحداثيات pdf.js فوق الصورة.
                          Positioned.fill(child: _pdfTextLayer(pageNo)),
                        ],
                          ),
                        ),
                        ),
                      ),
                      );
                      return wide
                          ? SingleChildScrollView(child: viewer)
                          : viewer;
                    }),
            ),
            // تظليل العلامات على نفس مواضعها (يُعاد رسمه بعد كل رندر)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              bottom: isResumePage ? 56 : 0,
              child: LayoutBuilder(
                builder: (context, c) => Stack(
                  children: marks.map((m) {
                    final flash = _flashBookmarkId == m.id;
                    return Positioned(
                      left: 8,
                      right: 8,
                      top: (m.yFraction * c.maxHeight)
                          .clamp(0.0, c.maxHeight - 26),
                      height: 26,
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            color: flash
                                ? const Color(0xCCFFD54F)
                                : (m.hasNote
                                    ? colors.highlightGreen
                                    : colors.highlightGold),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            if (isResumePage)
              Positioned(
                bottom: 30,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: colors.highlightGold,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'وقفت هنا',
                      style: TextStyle(
                        fontFamily: 'NotoKufiArabic',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              bottom: 34,
              left: 0,
              right: 0,
              child: Center(
                child: ValueListenableBuilder<String>(
                  valueListenable: _pdfSel,
                  builder: (_, v, __) => (v.isEmpty || _pdfSelPage != pageNo)
                      ? const SizedBox.shrink()
                      : _pdfSelBar(colors, pageNo),
                ),
              ),
            ),
            Positioned(
              bottom: 8,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  arDigits(pageNo),
                  style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    color: colors.muted,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
      ),
    );
  }

  /// بار التحديد بتاع التطبيق: حفظ / تعليق / نسخ / رجوع.
  /// بيتثبت على موضع الإصبع نفسه، مش على هندسة بار فلاتر الافتراضي.
  Widget _selectionMenu(QareeColors colors) {
    final box = _readerRootKey.currentContext?.findRenderObject() as RenderBox?;
    final size = box?.size ?? MediaQuery.of(context).size;
    final anchor = (box != null && _pressGlobal != null)
        ? box.globalToLocal(_pressGlobal!)
        : null;
    const menuW = 304.0;
    const menuH = 54.0;
    final cx = anchor?.dx ?? size.width / 2;
    final cy = anchor?.dy ?? size.height / 2;
    final maxLeft = (size.width - menuW - 8).clamp(8.0, 100000.0).toDouble();
    final maxTop = (size.height - menuH - 8).clamp(8.0, 100000.0).toDouble();
    final left = (cx - menuW / 2).clamp(8.0, maxLeft).toDouble();
    var top = cy - menuH - 18;
    if (top < 8) top = cy + 26;
    top = top.clamp(8.0, maxTop).toDouble();

    void hide() {
      if (!mounted) return;
      _clearSelection();
    }

    String selPageText() {
      final p = _pagination;
      if (p == null ||
          _pendingSelectionPage < 0 ||
          _pendingSelectionPage >= p.pages.length) {
        return '';
      }
      return p.pages[_pendingSelectionPage];
    }

    Widget action(String label, IconData icon, VoidCallback onTap,
        {bool primary = false}) {
      final c = primary ? colors.primary : colors.text;
      return Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20, color: c),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: c,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // البار لوحده، من غير طبقة بتغطي الشاشة: الطبقة كانت بتقفل السحب
    // فالصفحة مش بتتقلب والبار مفتوح. الإغلاق بقى من لمسة على النص أو
    // من تقليب الصفحة نفسه.
    return Positioned(
      left: left,
      top: top,
      width: menuW,
      child: Material(
              elevation: 10,
              color: colors.card,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: menuH,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.line),
                ),
                child: Row(
                  children: [
                    // بناخد النص والصفحة قبل hide(): hide بيمسح التحديد،
                    // وكان بيوصل فاضي فيتجاهل الحفظ من غير ما يقول حاجة.
                    action('حفظ', Icons.bookmark_add_outlined, () {
                      final t = selPageText();
                      final pg = _pendingSelectionPage;
                      final sel = _pendingSelection;
                      hide();
                      _handleTextSelection(t, pg, sel, action: 'mark');
                    }, primary: true),
                    action('تعليق', Icons.edit_note, () {
                      final t = selPageText();
                      final pg = _pendingSelectionPage;
                      final sel = _pendingSelection;
                      hide();
                      _handleTextSelection(t, pg, sel, action: 'note');
                    }),
                    action('نسخ', Icons.copy_rounded, () {
                      final t = _pendingSelection;
                      hide();
                      Clipboard.setData(ClipboardData(text: t));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تم النسخ',
                              style: TextStyle(
                                  fontFamily: 'NotoKufiArabic')),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    }),
                    action('رجوع', Icons.close, hide),
                  ],
                ),
              ),
            ),
    );
  }

  /// طبقة نص PDF: مفيش نص شفاف مرسوم فوق الصورة ولا SelectionArea بتاع
  /// المتصفح. التحديد بقى هندسي من إحداثيات الكلمات اللي pdf.js بيرجّعها،
  /// فالكلمة تتحدد كاملة بترتيبها المنطقي — مش حرف واحد ولا بلوك ٥ سطور.
  Widget _pdfTextLayer(int pageNo) {
    final key = _pdfTextKey;
    if (key == null) return const SizedBox.shrink();
    if (!_pdfTextPages.containsKey(pageNo)) {
      _pdfTextPages[pageNo] = null;
      pdfTextPage(key, pageNo).then((p) {
        if (!_disposed) setState(() => _pdfTextPages[pageNo] = p);
      });
      return const SizedBox.shrink();
    }
    final info = _pdfTextPages[pageNo];
    if (info == null || info.items.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (ctx, c) {
        final scale = c.maxWidth / info.width;
        // المقياس الرأسي من ارتفاع الصندوق نفسه: الصورة المرسومة ممكن
        // تكون نسبة أبعادها مختلفة شوية عن مقاس الصفحة المعلن، ولو
        // استخدمنا مقياس العرض في الرأسي التظليل ينزل تحت السطر.
        var sy = scale;
        if (c.maxHeight.isFinite && c.maxHeight > 0) {
          sy = c.maxHeight / info.height;
        }
        _pdfTextScale[pageNo] = scale;
        final colors = QareeColors.of(AppThemeLabel.fromKey(store.themeKey));
        final lines = _linesOf(pageNo, info);
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) {
            _pdfLpStart = DateTime.now();
            _pdfLpPos = e.localPosition;
          },
          onPointerUp: (e) {
            final held = DateTime.now().difference(_pdfLpStart);
            if (held.inMilliseconds > 450 &&
                (e.localPosition - _pdfLpPos).distance < 14) {
              _selectPdfWordAt(pageNo, _pdfLpPos, scale, sy, info, lines);
            }
          },
          child: Stack(
            children: _pdfSelOverlay(pageNo, info, scale, sy, colors),
          ),
        );
      },
    );
  }

  /// تجميع حروف pdf.js في سطور، والسطر في كلمات — مرة واحدة لكل صفحة.
  /// بعض ملفات الـPDF بتطلع كل حرف عنصر لوحده، فالتجميع هنا هو اللي
  /// بيرجّع «الكلمة» و«السطر» معنى.
  List<PdfLine> _linesOf(int pageNo, PdfTextPage info) {
    final cached = _pdfLines[pageNo];
    if (cached != null) return cached;
    // بنسيب عناصر المسافات كمان: في ملفات كتير المسافة عنصر لوحده،
    // وهي أوضح حد بين كلمتين. (قبل كده كنا بنشيلها فالكلمات كانت تتلزق.)
    final items = info.items.where((e) => e.text.isNotEmpty).toList();
    if (items.isEmpty) {
      _pdfLines[pageNo] = const <PdfLine>[];
      return const <PdfLine>[];
    }
    final sorted = List<PdfTextItem>.from(items)
      ..sort((a, b) => b.y.compareTo(a.y));
    final groups = <List<PdfTextItem>>[];
    for (final it in sorted) {
      final tol = (it.h > 0 ? it.h : 10) * 0.6;
      List<PdfTextItem>? target;
      for (final g in groups) {
        if ((g.first.y - it.y).abs() <= tol) {
          target = g;
          break;
        }
      }
      if (target == null) {
        groups.add(<PdfTextItem>[it]);
      } else {
        target.add(it);
      }
    }
    final out = <PdfLine>[];
    for (final g in groups) {
      g.sort((a, b) => a.x.compareTo(b.x));
      final h = g.map((e) => e.h).reduce((a, b) => a > b ? a : b);
      final rtl = g.where((e) => e.rtl).length * 2 >= g.length;
      // الترتيب المنطقي: العربي من اليمين للشمال.
      final logical = rtl ? g.reversed.toList() : g;
      final words = <PdfWord>[];
      var cur = <PdfTextItem>[];
      void flush() {
        if (cur.isEmpty) return;
        var x0 = cur.first.x;
        var x1 = cur.first.x + cur.first.w;
        for (final e in cur) {
          if (e.x < x0) x0 = e.x;
          if (e.x + e.w > x1) x1 = e.x + e.w;
        }
        words.add(PdfWord(cur.map((e) => e.text).join(), x0, x1));
        cur = <PdfTextItem>[];
      }

      for (final it in logical) {
        if (it.text.trim().isEmpty) {
          // عنصر مسافة = نهاية كلمة
          flush();
          continue;
        }
        if (cur.isNotEmpty) {
          final prev = cur.last;
          final gap = rtl
              ? prev.x - (it.x + it.w)
              : it.x - (prev.x + prev.w);
          // فجوة واضحة = مسافة بين كلمتين
          if (gap > h * 0.22) flush();
        }
        cur.add(it);
      }
      flush();
      var lx0 = g.first.x;
      var lx1 = g.first.x + g.first.w;
      for (final e in g) {
        if (e.x < lx0) lx0 = e.x;
        if (e.x + e.w > lx1) lx1 = e.x + e.w;
      }
      out.add(PdfLine(
        text: logical.map((e) => e.text).join(),
        x: lx0,
        y: g.first.y,
        w: lx1 - lx0,
        h: h,
        rtl: rtl,
        words: words,
      ));
    }
    _pdfLines[pageNo] = out;
    return out;
  }

  int _wordIndexIn(List<PdfWord> words, double pageX) {
    if (words.isEmpty) return -1;
    var best = 0;
    var bestD = double.infinity;
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      if (pageX >= w.x0 && pageX <= w.x1) return i;
      final d = pageX < w.x0 ? w.x0 - pageX : pageX - w.x1;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    return best;
  }

  String _pdfSelText() {
    if (_pdfWords.isEmpty) return '';
    final s0 = _pdfWordStart.clamp(0, _pdfWords.length - 1);
    final e0 = _pdfWordEnd.clamp(s0, _pdfWords.length - 1);
    return _pdfWords.sublist(s0, e0 + 1).map((w) => w.text).join(' ');
  }

  void _clearPdfSel() {
    _pdfSel.value = '';
    _pdfSelItem = null;
    _pdfWords = const <PdfWord>[];
    _pdfWordStart = -1;
    _pdfWordEnd = -1;
  }

  /// الضغطة المطوّلة على PDF: تبدأ بالكلمة اللي تحت الإصبع (مش السطر كله).
  void _selectPdfWordAt(int pageNo, Offset p, double scale, double sy,
      PdfTextPage info, List<PdfLine> lines) {
    if (scale <= 0 || sy <= 0 || lines.isEmpty) return;
    final pageX = p.dx / scale;
    final pageY = info.height - p.dy / sy;
    PdfLine? best;
    var bestScore = double.infinity;
    for (final ln in lines) {
      final cy = ln.y - ln.h / 2; // منتصف السطر
      final dy = (pageY - cy).abs();
      if (dy > ln.h * 2.4) continue;
      final dx = pageX < ln.x
          ? ln.x - pageX
          : (pageX > ln.x + ln.w ? pageX - ln.x - ln.w : 0.0);
      final score = dy + dx * 0.3;
      if (score < bestScore) {
        best = ln;
        bestScore = score;
      }
    }
    if (best == null) return;
    final words = best.words;
    if (words.isEmpty) {
      // سطر مفيهوش كلمات (رموز بس): نرجع للسطر كامل
      final line = best;
      setState(() {
        _pdfSelPage = pageNo;
        _pdfSelItem = null;
        _pdfWords = const <PdfWord>[];
        _pdfWordStart = -1;
        _pdfWordEnd = -1;
        _pdfSel.value = line.text.trim();
      });
      return;
    }
    final idx = _wordIndexIn(words, pageX);
    if (idx < 0) return;
    setState(() {
      _pdfSelPage = pageNo;
      _pdfSelItem = best;
      _pdfWords = words;
      _pdfWordStart = idx;
      _pdfWordEnd = idx;
      _pdfSel.value = words[idx].text;
    });
  }

  /// مستطيل التحديد + مقابض التوسيع على كلمات PDF المحددة.
  List<Widget> _pdfSelOverlay(int pageNo, PdfTextPage info, double scale,
      double sy, QareeColors colors) {
    final ln = _pdfSelItem;
    if (ln == null || _pdfSelPage != pageNo || _pdfWords.isEmpty) {
      return const <Widget>[];
    }
    final s0 = _pdfWordStart.clamp(0, _pdfWords.length - 1);
    final e0 = _pdfWordEnd.clamp(s0, _pdfWords.length - 1);
    final x0 = _pdfWords[s0].x0 < _pdfWords[e0].x0
        ? _pdfWords[s0].x0
        : _pdfWords[e0].x0;
    final x1 = _pdfWords[s0].x1 > _pdfWords[e0].x1
        ? _pdfWords[s0].x1
        : _pdfWords[e0].x1;
    final top = (info.height - ln.y - ln.h) * sy;
    final h = ln.h * sy * 1.5;

    Widget handle(double x, bool isStart) => Positioned(
          left: x * scale - 11,
          top: top + h - 8,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _pdfDragPos = Offset(x * scale, top),
            onPointerMove: (e) {
              _pdfDragPos += e.delta;
              final idx = _wordIndexIn(_pdfWords, _pdfDragPos.dx / scale);
              if (idx < 0) return;
              setState(() {
                if (isStart) {
                  _pdfWordStart = idx.clamp(0, _pdfWordEnd);
                } else {
                  _pdfWordEnd =
                      idx.clamp(_pdfWordStart, _pdfWords.length - 1);
                }
                _pdfSel.value = _pdfSelText();
              });
            },
            child: Container(
              width: 22,
              height: 26,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(11),
                  bottom: Radius.circular(5),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.22),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: const Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: SizedBox(
                      width: 9, height: 2, child: ColoredBox(color: Colors.white)),
                ),
              ),
            ),
          ),
        );

    return [
      Positioned(
        left: x0 * scale,
        top: top,
        width: (x1 - x0) * scale,
        height: h,
        child: IgnorePointer(
          child: ColoredBox(color: colors.primary.withOpacity(0.22)),
        ),
      ),
      handle(ln.rtl ? x1 : x0, true),
      handle(ln.rtl ? x0 : x1, false),
    ];
  }

  Widget _pdfSelBar(QareeColors colors, int pageNo) {
    Widget b(String label, VoidCallback onTap) => TextButton(
          onPressed: onTap,
          child: Text(label,
              style: const TextStyle(fontFamily: 'NotoKufiArabic')),
        );
    return Material(
      elevation: 6,
      color: colors.card,
      borderRadius: BorderRadius.circular(24),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        b('حفظ', () {
          final t = _pdfSel.value;
          _clearPdfSel();
          _addBookmarkHere(quote: t);
        }),
        b('تعليق', () {
          final t = _pdfSel.value;
          _clearPdfSel();
          _openNoteCard(quote: t, page: pageNo);
        }),
        b('نسخ', () {
          Clipboard.setData(ClipboardData(text: _pdfSel.value));
          _clearPdfSel();
        }),
        b('رجوع', _clearPdfSel),
      ]),
    );
  }

  void _showPdfLongPressBar(int pageNo, double yFrac) {
    final colors = QareeColors.of(AppThemeLabel.fromKey(store.themeKey));
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'صفحة ${arDigits(pageNo)}',
              style: TextStyle(
                fontFamily: 'NotoKufiArabic',
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: colors.text,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _addBookmarkHere();
                    },
                    child: const Text('علّم'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _openNoteCard(
                        quote: '',
                        page: pageNo,
                        yFraction: yFrac,
                      );
                    },
                    child: const Text('ملاحظة'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      Clipboard.setData(ClipboardData(
                          text: 'صفحة ${arDigits(pageNo)}'));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تم النسخ',
                              style: TextStyle(
                                  fontFamily: 'NotoKufiArabic')),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                    child: const Text('نسخ'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPdfContinuous(QareeColors colors, Book book) {
    if (_pdfError) {
      // ملف PDF تالف: رسالة واضحة وزرار إعادة محاولة بدل سبينر أبدي.
      return _pdfOpenFailed(colors);
    }
    if (_pdfDoc == null) {
      return const Center(child: CircularProgressIndicator());
    }
    // عدد صفحات المستند مش الرقم المحفوظ — وإلا آخر صفحات الـPDF ما كانتش
    // بتتعرض أصلاً (itemCount كان بيقف عند الرقم القديم).
    final total = pdfTotalPages(
        docPages: _pdfDoc?.pagesCount, savedTotal: book.totalPages);
    return LayoutBuilder(
      builder: (context, cons) {
        // في الوضع المتصل مفيش PageView بيحدّد ارتفاع الصفحة، وكل محتوى
        // كارت الـPDF جوه Stack بـPositioned.fill — فالارتفاع كان بيطلع
        // صفر والمحتوى يبان فاضي (وكان مفيش مؤشر تحميل ظاهر خالص).
        final cardW = cons.maxWidth - 64; // padding القائمة + margin الكارت
        if (!_scrollRestored) _scheduleScrollRestore(total);
        return NotificationListener<ScrollNotification>(
          onNotification: (n) => _onScrollNotification(n, total),
          child: ListView.builder(
            controller: _scrollCtrl,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            itemCount: total,
            itemBuilder: (context, index) {
              final aspect = _pageAspect[index + 1] ?? 0.75;
              return KeyedSubtree(
                key: _pageKeys.putIfAbsent(index, () => GlobalKey()),
                child: SizedBox(
                  // +٥٦ لما تكون صفحة «وقفت هنا» عشان الصورة تفضل بحجمها
                  // الكامل والشارة تقعد في شريط تحتها.
                  height: cardW / aspect +
                      32 +
                      (_resumedPage == index + 1 ? 56 : 0),
                  child: _pdfPageView(colors, book, index + 1, store.fontScale),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// بيرسم نص الصفحة من نفس الـTextPainter اللي بيتحسب عليه موضع الإصبع.
class _TextPainterPainter extends CustomPainter {
  _TextPainterPainter(this.painter);
  final TextPainter painter;

  @override
  void paint(Canvas canvas, Size size) => painter.paint(canvas, Offset.zero);

  @override
  bool shouldRepaint(_TextPainterPainter old) => old.painter != painter;
}

/// بيرسم خلفية التحديد فوق الكلمات المحددة بالظبط (مش مربع عام على الصفحة).
class _SelectionPainter extends CustomPainter {
  _SelectionPainter(this.painter, this.selection, this.color);
  final TextPainter painter;
  final TextSelection selection;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (final b in painter.getBoxesForSelection(selection)) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(b.left, b.top, b.right, b.bottom),
          const Radius.circular(3),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SelectionPainter old) =>
      old.selection != selection ||
      old.painter != painter ||
      old.color != color;
}

/// كلمة واحدة داخل سطر PDF مع حدودها في إحداثيات الصفحة.
class PdfWord {
  PdfWord(this.text, this.x0, this.x1);
  final String text;
  final double x0, x1;
}

/// سطر PDF بعد تجميع حروف pdf.js: نصه وحدوده وكلماته بترتيبها المنطقي.
/// (y = خط الأساس، بنفس إحداثيات الصفحة اللي pdf.js بيرجّعها.)
class PdfLine {
  PdfLine({
    required this.text,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.rtl,
    required this.words,
  });

  final String text;
  final double x, y, w, h;
  final bool rtl;
  final List<PdfWord> words;
}
