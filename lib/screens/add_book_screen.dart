// شاشة «ضيف كتاب» — تاب «ملف PDF» و«كتاب من نص».
// عنوان + نص + سطر «هيتقسّم على N صفحة على مقاس شاشتك» (يُحسَب فعلياً)
// + خيار «ضيفه كفصل جديد» + زر «حوّله لكتاب».
//
// تعديل (١٩ ديسمبر ٢٠٢٦): الملف التالف بقى له رسالة خطأ واضحة جوه الشاشة
// (مش توست بيطير)، وفيه مؤشر «بيتم قراءة الملف…» أثناء فتح PDF كبير،
// والملف الفاشل بيتشال من الخانة بدل ما يفضل معلّق فيها.
library;

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import '../arabic.dart';
import '../models.dart';
import '../pagination.dart';
import '../epub_import.dart';
import '../store.dart';
import '../theme.dart';
import 'reader_screen.dart';

class AddBookScreen extends StatefulWidget {
  final AppStore store;
  final int initialTab;
  const AddBookScreen({super.key, required this.store, this.initialTab = 0});

  @override
  State<AddBookScreen> createState() => _AddBookScreenState();
}

class _AddBookScreenState extends State<AddBookScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _titleCtrl = TextEditingController();
  final _textCtrl = TextEditingController();
  final _chapterCtrl = TextEditingController();
  Uint8List? _pdfBytes;
  String? _pdfName;
  int? _pdfPages;
  bool _busy = false;
  // فصول/مؤلف EPUB لو المستخدم استورد ملف EPUB.
  List<Chapter>? _epubChapters;
  String? _epubAuthor;
  // رسالة فشل الحفظ — من غيرها كان الزر بيفضل «بيتم الحفظ…» للأبد.
  String? _saveError;
  String? _pdfError; // رسالة خطأ واضحة لو الملف مش PDF صالح
  String? _asChapterBookId;

  AppStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
        length: 2, vsync: this, initialIndex: widget.initialTab);
    _tabs.addListener(() => setState(() {}));
    _textCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabs.dispose();
    _titleCtrl.dispose();
    _textCtrl.dispose();
    _chapterCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPdf() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'epub'],
      withData: true,
    );
    if (res == null || res.files.isEmpty) return;
    final file = res.files.first;
    if (file.bytes == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('تعذّرت قراءة الملف',
              style: TextStyle(fontFamily: 'NotoKufiArabic'))));
      return;
    }
    // EPUB: بنفكّه ونحوّل نصه لكتاب نصي بفصوله، وبعدها الشاشة بتحوّل
    // لتاب «كتاب من نص» عشان المستخدم يراجعه ويحفظه.
    if (file.name.toLowerCase().endsWith('.epub')) {
      setState(() {
        _busy = true;
        _pdfError = null;
      });
      try {
        final eb = parseEpub(file.bytes!);
        if (!mounted) return;
        setState(() {
          _epubChapters = eb.chapters;
          _epubAuthor = eb.author;
          _textCtrl.text = eb.text;
          if (_titleCtrl.text.trim().isEmpty) _titleCtrl.text = eb.title;
          _tabs.index = 1;
          _busy = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              'اتقرأ الكتاب: ${arDigits(eb.chapters.length)} فصل — راجعه واضغط حفظ',
              style: const TextStyle(fontFamily: 'NotoKufiArabic')),
        ));
      } catch (e) {
        if (!mounted) return;
        setState(() => _busy = false);
        // رسالة عربية مفهومة — قبل كده كان بيطلع نص الاستثناء الإنجليزي
        // الخام (XmlTagException: Expected spine...).
        final msg = e is EpubFormatException
            ? e.message
            : 'الملف مش EPUB صالح — جرّب ملف تاني.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('تعذّر قراءة EPUB: $msg',
              style: const TextStyle(fontFamily: 'NotoKufiArabic')),
          duration: const Duration(seconds: 4),
        ));
      }
      return;
    }
    setState(() {
      _busy = true;
      _pdfError = null;
    });
    try {
      final doc = await PdfDocument.openData(file.bytes!);
      final pages = doc.pagesCount;
      await doc.close();
      if (pages <= 0) {
        throw const FormatException('no pages');
      }
      setState(() {
        _pdfError = null;
        _pdfBytes = file.bytes;
        _pdfName = file.name;
        _pdfPages = pages;
        if (_titleCtrl.text.isEmpty) {
          // اسم الملف بيبقى عنوان مبدئي: من غيّر الشرطة السفلية والشرطات
          // لمسافات، ومن غيّر الامتداد.
          _titleCtrl.text = file.name
              .replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '')
              .replaceAll(RegExp(r'[_-]+'), ' ')
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
        }
      });
    } catch (e) {
      if (!mounted) return;
      debugPrint('PDF open failed: $e');
      // الملف الفاشل ما يفضلش مربوط بالخانة، والرسالة تفضل ظاهرة في الشاشة.
      setState(() {
        _pdfBytes = null;
        _pdfPages = null;
        _pdfName = null;
        _pdfError = 'الملف «${file.name}» مش PDF صالح — جرّب ملف تاني.';
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('الملف مش PDF صالح — جرّب ملف تاني',
              style: TextStyle(fontFamily: 'NotoKufiArabic'))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saveError = null);
    try {
      await _saveInner();
    } catch (_) {
      // التخزين ممكن يرفض الكتابة (مساحة خلصت / حصة المتصفح). لازم
      // المستخدم يعرف إن الحفظ فشل، والزر يرجع لحالته العادية.
      if (!mounted) return;
      setState(() {
        _busy = false;
        _saveError =
            'مقدرناش نحفظ الكتاب. ممكن المساحة على الجهاز تكون خلصت — فضّي شوية مساحة وجرب تاني.';
      });
    }
  }

  Future<void> _saveInner() async {
    if (_tabs.index == 0) {
      if (_pdfBytes == null || _pdfPages == null) return;
      setState(() => _busy = true);
      // نفس الملف موجود؟ منضيفش نسخة تانية.
      final same = store.findBookWithSameContent(bytes: _pdfBytes);
      if (same != null) {
        if (!mounted) return;
        setState(() => _busy = false);
        _openExisting(same);
        return;
      }
      final book = await store.addPdfBook(
        title: _titleCtrl.text,
        bytes: _pdfBytes!,
        totalPages: _pdfPages!,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
            builder: (_) => ReaderScreen(store: store, bookId: book.id)),
      );
    } else {
      final text = _textCtrl.text.trim();
      if (text.isEmpty) return;
      setState(() => _busy = true);
      // نفس النص موجود؟ منضيفش نسخة تانية (إلا لو بيضيفه كفصل لكتاب).
      final same = _asChapterBookId == null
          ? store.findBookWithSameContent(text: text)
          : null;
      if (same != null) {
        if (!mounted) return;
        setState(() => _busy = false);
        _openExisting(same);
        return;
      }
      final book = await store.addTextBook(
        title: _titleCtrl.text,
        text: text,
        author: _epubAuthor ?? 'كتاب نصي',
        chapters: _asChapterBookId == null ? _epubChapters : null,
        existingBookId: _asChapterBookId,
        chapterTitle: _chapterCtrl.text.trim().isEmpty
            ? null
            : _chapterCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() => _busy = false);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
            builder: (_) => ReaderScreen(store: store, bookId: book.id)),
      );
    }
  }

  /// الكتاب موجود بنفس المحتوى: منضيفش نسخة تانية، بنفتح الموجود بموضعه
  /// وعلاماته، ونقول له إنه في مكتبته بالفعل.
  void _openExisting(Book b) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        'الكتاب ده موجود في مكتبتك بالفعل — فتحناه على آخر موضع',
        style: const TextStyle(fontFamily: 'NotoKufiArabic'),
      ),
      duration: const Duration(seconds: 3),
    ));
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => ReaderScreen(store: store, bookId: b.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = QareeColors.of(AppThemeLabel.fromKey(store.themeKey));
    final size = MediaQuery.of(context).size;
    final estPages = _textCtrl.text.trim().isEmpty
        ? 0
        : estimatePages(
            _textCtrl.text,
            // نفس صندوق القارئ بالظبط (عرض − ٤٨، ارتفاع − ٩٦) عشان الرقم
            // اللي بنوعد بيه هنا يساوي عدد الصفحات الفعلي بعد الفتح.
            width: size.width - 48,
            height: size.height -
                96 -
                MediaQuery.paddingOf(context).vertical,
            fontSize: store.baseFontSize,
          );
    final isPdf = _tabs.index == 0;
    final canSave = isPdf
        ? _pdfBytes != null
        : _textCtrl.text.trim().isNotEmpty;
    final textBooks =
        store.books.where((b) => b.kind == 'text').toList();

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        title: const Text('ضيف كتاب',
            style: TextStyle(
                fontFamily: 'NotoKufiArabic', fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabs,
          labelColor: colors.primary,
          unselectedLabelColor: colors.muted,
          indicatorColor: colors.primary,
          labelStyle: const TextStyle(
              fontFamily: 'NotoKufiArabic', fontWeight: FontWeight.bold),
          tabs: const [
            Tab(
                icon: Icon(Icons.picture_as_pdf),
                text: 'ملف PDF أو EPUB'),
            Tab(icon: Icon(Icons.text_fields), text: 'كتاب من نص'),
          ],
        ),
      ),
      body: AnimatedBuilder(
        animation: store,
        builder: (context, _) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: 'عنوان الكتاب',
                  labelStyle:
                      const TextStyle(fontFamily: 'NotoKufiArabic'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  filled: true,
                  fillColor: colors.card,
                ),
                style: TextStyle(
                    fontFamily: 'NotoKufiArabic', color: colors.text),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: isPdf
                    ? _pdfPane(colors)
                    : _textPane(colors, estPages),
              ),
              if (!isPdf && textBooks.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Checkbox(
                      value: _asChapterBookId != null,
                      activeColor: colors.primary,
                      onChanged: (v) => setState(() {
                        _asChapterBookId =
                            v == true ? textBooks.first.id : null;
                      }),
                    ),
                    const Text('ضيفه كفصل جديد',
                        style: TextStyle(fontFamily: 'NotoKufiArabic')),
                  ],
                ),
                if (_asChapterBookId != null) ...[
                  DropdownButtonFormField<String>(
                    value: _asChapterBookId,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16)),
                      filled: true,
                      fillColor: colors.card,
                    ),
                    items: textBooks
                        .map((b) => DropdownMenuItem(
                              value: b.id,
                              child: Text(b.title,
                                  style: const TextStyle(
                                      fontFamily: 'NotoKufiArabic')),
                            ))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _asChapterBookId = v),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _chapterCtrl,
                    decoration: InputDecoration(
                      labelText: 'عنوان الفصل الجديد',
                      labelStyle: const TextStyle(
                          fontFamily: 'NotoKufiArabic'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      filled: true,
                      fillColor: colors.card,
                    ),
                    style: TextStyle(
                        fontFamily: 'NotoKufiArabic', color: colors.text),
                  ),
                ],
              ],
              if (_saveError != null) ...[
                const SizedBox(height: 12),
                Text(
                  _saveError!,
                  style: const TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    color: Color(0xFFC62828),
                    fontSize: 13,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: canSave && !_busy ? _save : null,
                child: _busy
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            isPdf ? 'بيتم الحفظ…' : 'بيتم التحويل…',
                            style: const TextStyle(
                                fontFamily: 'NotoKufiArabic',
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      )
                    : Text(isPdf ? 'ضيف الكتاب' : 'حوّله لكتاب'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pdfPane(QareeColors colors) {
    return InkWell(
      onTap: _pickPdf,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.line, style: BorderStyle.solid),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_busy && _pdfPages == null)
              // مؤشر واضح أثناء فتح ملف كبير (كانت الشاشة ساكتة ٣٠ ثانية)
              const SizedBox(
                width: 54,
                height: 54,
                child: CircularProgressIndicator(strokeWidth: 3),
              )
            else
              Icon(Icons.picture_as_pdf,
                  size: 64, color: colors.primary.withOpacity(0.7)),
            const SizedBox(height: 12),
            if (_busy && _pdfPages == null)
              Text(
                'بيتم قراءة الملف… استنى شوية',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'NotoKufiArabic',
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
            Text(
              _pdfName ?? 'اضغط لاختيار ملف PDF أو EPUB من جهازك',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'NotoKufiArabic',
                fontWeight: FontWeight.bold,
                color: colors.text,
              ),
            ),
            if (_pdfPages != null) ...[
              const SizedBox(height: 8),
              Text(
                'عدد الصفحات: ${arDigits(_pdfPages!)}',
                style: TextStyle(
                  fontFamily: 'NotoKufiArabic',
                  color: colors.muted,
                ),
              ),
            ],
            if (_pdfError != null) ...[
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  _pdfError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    color: Color(0xFFB3261E),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'يتخزن على جهازك بس — من غير نت',
              style: TextStyle(
                fontFamily: 'NotoKufiArabic',
                color: colors.muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _textPane(QareeColors colors, int estPages) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: TextField(
            controller: _textCtrl,
            maxLines: null,
            expands: true,
            textAlignVertical: TextAlignVertical.top,
            decoration: InputDecoration(
              hintText: 'الصق النص هنا أو اكتبه…',
              hintStyle:
                  const TextStyle(fontFamily: 'NotoKufiArabic'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              filled: true,
              fillColor: colors.card,
            ),
            style: TextStyle(
              fontFamily: 'NotoNaskhArabic',
              fontSize: 17,
              height: 1.9,
              color: colors.text,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          estPages > 0
              ? 'حوالي ${arDigits(estPages)} صفحة على مقاس شاشتك'
              : 'الصق نصاً لعرض عدد الصفحات المتوقع',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'NotoKufiArabic',
            color: colors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
