// شاشة المكتبة — الشاشة الرئيسية.
// «مكتبتي» + سطر الحالة + بحث/ترتيب + كارت «كمّل من مكانك» + كروت الكتب
// + شريط سفلي ثابت «ضيف PDF» و«كتاب من نص».
library;

import 'package:flutter/material.dart';

import '../arabic.dart';
import '../models.dart';
import '../store.dart';
import '../reading_progress.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'add_book_screen.dart';
import 'bookmarks_screen.dart';
import 'reader_screen.dart';
import 'settings_screen.dart';

class LibraryScreen extends StatefulWidget {
  final AppStore store;
  const LibraryScreen({super.key, required this.store});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  /// هل نسبة الكتاب ومتبقيه اتحسبوا على نفس مقاس الشاشة الحالي؟ لو لأ
  /// (الكتاب اتقسم على موبايل وبنتعرض على ديسكتوب أو العكس) بنعرض «—»
  /// بدل رقم من تقسيم تاني.
  bool _layoutOk(Book b) => progressMatchesLayout(
        savedSig: b.layoutSig,
        currentSig: layoutSigOf(MediaQuery.sizeOf(context), store.fontScale),
      );

  /// هل نعرض تقدّم للكتاب؟ الموضع المخزّن كفاية حتى لو مقاس الصفحة اتغير
  /// (بعد استيراد نسخة على جهاز تاني مثلًا) — قبل كده كل الكروت كانت
  /// بتقول «—» لحد ما تفتح كل كتاب مرة.
  /// التقدّم المعروض بييجي من الموضع المخزّن (صفحة/نسبة/موضع حرف) — مش من
  /// عدد صفحات محسوب للمقاس الحالي. قبل كده أي تغيير مقاس (أو استيراد على
  /// جهاز تاني) كان بيرجّع الكروت لـ«افتح الكتاب عشان النسبة تتحسب».
  bool _hasProgress(Book b) =>
      _layoutOk(b) ||
      b.progressRatio > 0 ||
      b.totalPages > 1 ||
      b.currentPage > 1 ||
      b.charOffset > 0;

  /// النسبة المعروضة: المحسوبة على المقاس الحالي لو مطابق، وإلا النسبة
  /// المحفوظة وقت القراءة (بتفضل صح على أي مقاس).
  double _progressOf(Book b) => _layoutOk(b)
      ? b.progress
      : (b.progressRatio > 0 ? b.progressRatio : b.progress);


  // سطر حالة الكارت: النسبة دايمًا، و«فاضل N صفحة» بس لما عدد
  // الصفحات معروف فعلًا — قبل كده كان بيكتب «فاضل · صفحة» من غير رقم
  // على الكتب اللي لسه ما اتقرتش.
  String _cardStatus(Book b) =>
      bookStatusLine(b, percent: arPercent(_progressOf(b)));
  bool _searching = false;
  String _query = '';
  final _searchCtrl = TextEditingController();

  AppStore get store => widget.store;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = QareeColors.of(AppThemeLabel.fromKey(store.themeKey));
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final allBooks = store.books;
        final books = _query.isEmpty
            ? allBooks
            : allBooks
                .where((b) =>
                    b.title.contains(_query) || b.author.contains(_query))
                .toList();
        final last = store.lastBook;
        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            backgroundColor: colors.background,
            title: _searching
                ? TextField(
                    controller: _searchCtrl,
                    autofocus: true,
                    decoration: const InputDecoration(
                      hintText: 'ابحث في المكتبة…',
                      border: InputBorder.none,
                    ),
                    style: TextStyle(
                      fontFamily: 'NotoKufiArabic',
                      color: colors.text,
                    ),
                    onChanged: (v) => setState(() => _query = v),
                  )
                : const Text(
                    'مكتبتي',
                    style: TextStyle(
                      fontFamily: 'NotoKufiArabic',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
            actions: [
              IconButton(
                icon: Icon(_searching ? Icons.close : Icons.search),
                onPressed: () {
                  setState(() {
                    _searching = !_searching;
                    if (!_searching) {
                      _query = '';
                      _searchCtrl.clear();
                    }
                  });
                },
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.sort),
                onSelected: (v) => store.sortMode = v,
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'recent',
                    child: Text(
                      'آخر قراءة',
                      style: TextStyle(
                        fontFamily: 'NotoKufiArabic',
                        fontWeight: store.sortMode == 'recent'
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'alpha',
                    child: Text(
                      'الاسم',
                      style: TextStyle(
                        fontFamily: 'NotoKufiArabic',
                        fontWeight: store.sortMode == 'alpha'
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'newest',
                    child: Text(
                      'الأحدث',
                      style: TextStyle(
                        fontFamily: 'NotoKufiArabic',
                        fontWeight: store.sortMode == 'newest'
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SettingsScreen(store: store),
                  ),
                ),
              ),
            ],
          ),
          // عمود المحتوى متوسّط وبعرض أقصى على الشاشات الواسعة.
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Text(
                      // العدّاد بيعدّ اللي معروض فعلاً. وقت البحث كان بيفضل
                      // يقول عدد المكتبة كلها فوق نتيجة بحث أصغر.
                      _query.isEmpty
                          ? '${arDigits(allBooks.length)} ${allBooks.length == 1 ? 'كتاب' : 'كتب'}'
                          : '${arDigits(books.length)} من ${arDigits(allBooks.length)} كتاب',
                      style: TextStyle(
                        fontFamily: 'NotoKufiArabic',
                        color: colors.muted,
                        fontSize: 13,
                      ),
                    ),
                    if (last != null) ...[
                      const Text(' · '),
                      Text(
                        'آخر قراءة ${arRelativeDay(DateTime.fromMillisecondsSinceEpoch(last.lastOpenedAt))} الساعة ${arTime(DateTime.fromMillisecondsSinceEpoch(last.lastOpenedAt))}',
                        style: TextStyle(
                          fontFamily: 'NotoKufiArabic',
                          color: colors.muted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: books.isEmpty
                    ? _emptyState(context, colors)
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
                        children: [
                          if (last != null && _query.isEmpty)
                            _continueCard(context, colors, last),
                          ...books.map((b) => _bookCard(context, colors, b)),
                        ],
                      ),
              ),
            ],
              ),
            ),
          ),
          // الشريط السفلي كمان بعرض أقصى ومتوسّط — كان الزرارين بيتفرشوا
          // على عرض الشاشة كلها على الديسكتوب.
          // الخلفية والخط بعرض الشاشة كلها (زي أي شريط سفلي)، والأزرار
          // نفسها جوه عمود ٩٢٠ متوسّط — قبل كده الشريط كله كان مقصوص
          // على ٩٢٠ فكان باين مقطوع من الجناب.
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: colors.card,
              border: Border(top: BorderSide(color: colors.line)),
            ),
            child: SafeArea(
              top: false,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 920),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _openAdd(context, 0),
                      icon: const Icon(Icons.picture_as_pdf, size: 20),
                      label: const PlainText('ضيف كتاب'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openAdd(context, 1),
                      icon: const Icon(Icons.text_fields, size: 20),
                      label: const PlainText('كتاب من نص'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        foregroundColor: colors.primary,
                        side: BorderSide(color: colors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'NotoKufiArabic',
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _emptyState(BuildContext context, QareeColors colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.menu_book_rounded,
                size: 72, color: colors.primary.withOpacity(0.5)),
            const SizedBox(height: 16),
            PlainText(
              'مكتبتك فاضية لسه',
              style: TextStyle(
                fontFamily: 'NotoKufiArabic',
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colors.text,
              ),
            ),
            const SizedBox(height: 8),
            PlainText(
              'ضيف أول كتاب PDF أو EPUB، أو حوّل نصاً لكتاب وابدأ القراءة',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'NotoKufiArabic',
                color: colors.muted,
                height: 1.7,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () async {
                final book = await store.addSampleBook();
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('تمت إضافة الكتاب التجريبي',
                          style:
                              TextStyle(fontFamily: 'NotoKufiArabic'))),
                );
                _openReader(context, book);
              },
              icon: const Icon(Icons.auto_stories),
              label: const PlainText('جرّب بكتاب نص تجريبي'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _continueCard(BuildContext context, QareeColors colors, Book book) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.history, size: 18, color: Color(0xFFBE8A3E)),
                const SizedBox(width: 6),
                Text(
                  'كمّل من مكانك',
                  style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: colors.text,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                BookCover(book: book, width: 74, height: 104),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PlainText(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'NotoKufiArabic',
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: colors.text,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // سطر واحد دايمًا: لو ضاق المكان بنصّغر الخط بدل ما
                      // نكسّر السطر أو نقصّه بـ«…».
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: PlainText(
                          _hasProgress(book)
                              ? bookStatusLine(book,
                                  percent: arPercent(_progressOf(book)))
                              : '—',
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: 'NotoKufiArabic',
                            color: colors.muted,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ProgressBar(fraction: _hasProgress(book) ? _progressOf(book) : 0),

                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _openReader(context, book),
                child: Text(
                    'افتح على صفحة ${arDigits(book.currentPage)}'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bookCard(BuildContext context, QareeColors colors, Book book) {
    final marks = store.bookmarksOf(book.id).length;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _openReader(context, book),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(book: book, width: 62, height: 88),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            book.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'NotoKufiArabic',
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: colors.text,
                              height: 1.5,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: Icon(Icons.more_vert,
                              size: 20, color: colors.muted),
                          onSelected: (v) async {
                            if (v == 'marks') {
                              Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => BookmarksScreen(
                                    store: store, book: book),
                              ));
                            } else if (v == 'rename') {
                              await _renameDialog(context, book);
                            } else if (v == 'delete') {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('حذف الكتاب؟',
                                      style: TextStyle(
                                          fontFamily: 'NotoKufiArabic')),
                                  content: Text(
                                    'هيتمسح «${book.title}» وكل علاماته نهائياً.',
                                    style: const TextStyle(
                                        fontFamily: 'NotoKufiArabic'),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(ctx).pop(false),
                                      child: const Text('إلغاء',
                                          style: TextStyle(
                                              fontFamily: 'NotoKufiArabic')),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(ctx).pop(true),
                                      child: const Text('احذف',
                                          style: TextStyle(
                                              fontFamily: 'NotoKufiArabic',
                                              color: Colors.red)),
                                    ),
                                  ],
                                ),
                              );
                              if (ok == true) {
                                await store.deleteBook(book.id);
                              }
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'rename',
                              child: Text('تغيير الاسم',
                                  style: TextStyle(
                                      fontFamily: 'NotoKufiArabic')),
                            ),
                            const PopupMenuItem(
                              value: 'marks',
                              child: Text('العلامات والملاحظات',
                                  style: TextStyle(
                                      fontFamily: 'NotoKufiArabic')),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('حذف الكتاب',
                                  style: TextStyle(
                                      fontFamily: 'NotoKufiArabic',
                                      color: Colors.red)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    PlainText(
                      book.author.isEmpty ? '—' : book.author,
                      style: TextStyle(
                        fontFamily: 'NotoKufiArabic',
                        color: colors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ProgressBar(
                        fraction: _hasProgress(book) ? _progressOf(book) : 0,
                        height: 6),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: PlainText(
                            _hasProgress(book)
                                ? _cardStatus(book)
                                : 'افتح الكتاب عشان النسبة تتحسب',
                            maxLines: 1,
                            style: TextStyle(
                              fontFamily: 'NotoKufiArabic',
                              color: colors.muted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        if (marks > 0) ...[
                          const SizedBox(width: 8),
                          Icon(Icons.bookmark,
                              size: 14, color: colors.gold),
                          Text(
                            arDigits(marks),
                            style: TextStyle(
                              fontFamily: 'NotoKufiArabic',
                              color: colors.gold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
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

  /// حوار تغيير اسم الكتاب.
  Future<void> _renameDialog(BuildContext context, Book book) async {
    final ctrl = TextEditingController(text: book.title);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغيير اسم الكتاب',
            style: TextStyle(fontFamily: 'NotoKufiArabic')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textDirection: TextDirection.rtl,
          decoration: const InputDecoration(
            labelText: 'الاسم الجديد',
            labelStyle: TextStyle(fontFamily: 'NotoKufiArabic'),
          ),
          style: const TextStyle(fontFamily: 'NotoKufiArabic'),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء',
                style: TextStyle(fontFamily: 'NotoKufiArabic')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text('حفظ',
                style: TextStyle(fontFamily: 'NotoKufiArabic')),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (name == null || name.trim().isEmpty) return;
    final ok = await store.renameBook(book.id, name);
    if (!ok || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('اتغيّر اسم الكتاب',
          style: TextStyle(fontFamily: 'NotoKufiArabic')),
    ));
  }

  void _openAdd(BuildContext context, int tab) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddBookScreen(store: store, initialTab: tab),
      ),
    );
  }

  void _openReader(BuildContext context, Book book) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(store: store, bookId: book.id),
      ),
    );
  }
}
