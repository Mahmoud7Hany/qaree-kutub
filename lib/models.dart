// نماذج البيانات — تُخزَّن كـ Map في Hive (بلا codegen).
// كتاب: PDF (بايتاته في صندوق منفصل) أو نص (نصه هنا).
// علامة: صفحة + موضع داخل الصفحة + نص الجملة + ملاحظة اختيارية + تاريخ.
library;

import 'dart:convert';

import 'reading_progress.dart';

class Chapter {
  final String title;
  final int startPage; // صفحة البداية (1-based) — تُحسَب بعد التقسيم
  final int charOffset; // موضع البداية داخل النص الكامل

  const Chapter({
    required this.title,
    required this.startPage,
    required this.charOffset,
  });

  Map<String, dynamic> toMap() => {
        'title': title,
        'startPage': startPage,
        'charOffset': charOffset,
      };

  factory Chapter.fromMap(Map m) => Chapter(
        title: (m['title'] ?? '').toString(),
        // الكتب المخزّنة قبل الإصلاح ممكن يكون فيها ٠ — بنصلّحها عند القراءة.
        startPage: ((m['startPage'] ?? 1) as num).toInt() < 1
            ? 1
            : ((m['startPage'] ?? 1) as num).toInt(),
        charOffset: (m['charOffset'] ?? 0) as int,
      );
}

class Book {
  final String id;
  final String title;
  final String author; // مؤلف أو نوع الكتاب
  final String kind; // 'pdf' أو 'text'
  final int totalPages;
  final int currentPage; // 1-based
  final double scrollFraction; // موضع التمرير داخل الصفحة 0..1
  final int charOffset; // للكتب النصية: موضع الحرف الحالي (لإعادة التقسيم)
  final int lastOpenedAt; // epoch ms
  final int createdAt; // epoch ms
  final List<Chapter> chapters;
  final int colorSeed; // لون الغلاف المولّد
  /// بصمة المقاس اللي اتقسم عليه الكتاب آخر مرة (عرض×ارتفاع×حجم الخط).
  /// كارت المكتبة بيقارنها بالمقاس الحالي: لو مختلفة معناها النسبة
  /// والمتبقي اتحسبوا على تقسيم تاني، فبيعرض «—» بدل رقم غلط.
  final String layoutSig;
  /// نسبة التقدم المحفوظة وقت القراءة (0..1) — بتُعرض على أي مقاس شاشة
  /// حتى لو التقسيم الحالي مختلف، بدل ما الكارت يقول «افتح الكتاب».
  final double progressRatio;

  const Book({
    required this.id,
    required this.title,
    this.author = '',
    required this.kind,
    required this.totalPages,
    this.currentPage = 1,
    this.scrollFraction = 0,
    this.charOffset = 0,
    required this.lastOpenedAt,
    required this.createdAt,
    this.chapters = const [],
    this.colorSeed = 0,
    this.layoutSig = '',
    this.progressRatio = 0,
  });

  // النسبة = موضعك في الكتاب (نفس معنى رقم الصفحة في الهيدر):
  // صفحة ١ من ٢٦ = ٤٪ وفاضل ٢٥ صفحة.
  double get progress =>
      totalPages <= 1 ? 0 : (currentPage + scrollFraction) / totalPages;

  int get remainingPages =>
      remainingPagesOf(total: totalPages, currentPage: currentPage);

  String? get chapterOfPage {
    if (chapters.isEmpty) return null;
    var name = chapters.first.title;
    for (final c in chapters) {
      if (c.startPage <= currentPage) name = c.title;
    }
    return name;
  }

  Book copyWith({
    String? title,
    String? author,
    int? totalPages,
    int? currentPage,
    double? scrollFraction,
    int? charOffset,
    int? lastOpenedAt,
    List<Chapter>? chapters,
    int? colorSeed,
    String? layoutSig,
    double? progressRatio,
  }) =>
      Book(
        id: id,
        title: title ?? this.title,
        author: author ?? this.author,
        kind: kind,
        totalPages: totalPages ?? this.totalPages,
        currentPage: currentPage ?? this.currentPage,
        scrollFraction: scrollFraction ?? this.scrollFraction,
        charOffset: charOffset ?? this.charOffset,
        lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
        createdAt: createdAt,
        chapters: chapters ?? this.chapters,
        colorSeed: colorSeed ?? this.colorSeed,
        layoutSig: layoutSig ?? this.layoutSig,
        progressRatio: progressRatio ?? this.progressRatio,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'author': author,
        'kind': kind,
        'totalPages': totalPages,
        'currentPage': currentPage,
        'scrollFraction': scrollFraction,
        'charOffset': charOffset,
        'lastOpenedAt': lastOpenedAt,
        'createdAt': createdAt,
        'chapters': chapters.map((c) => c.toMap()).toList(),
        'colorSeed': colorSeed,
        'layoutSig': layoutSig,
        'progressRatio': progressRatio,
      };

  factory Book.fromMap(Map m) => Book(
        id: (m['id'] ?? '').toString(),
        title: (m['title'] ?? 'بدون عنوان').toString(),
        author: (m['author'] ?? '').toString(),
        kind: (m['kind'] ?? 'text').toString(),
        totalPages: (m['totalPages'] ?? 1) as int,
        currentPage: (m['currentPage'] ?? 1) as int,
        scrollFraction: (m['scrollFraction'] ?? 0).toDouble(),
        charOffset: (m['charOffset'] ?? 0) as int,
        lastOpenedAt: (m['lastOpenedAt'] ?? 0) as int,
        createdAt: (m['createdAt'] ?? 0) as int,
        layoutSig: (m['layoutSig'] ?? '').toString(),
        progressRatio: ((m['progressRatio'] ?? 0) as num).toDouble(),
        chapters: ((m['chapters'] ?? []) as List)
            .map((e) => Chapter.fromMap(e as Map))
            .toList(),
        colorSeed: (m['colorSeed'] ?? 0) as int,
      );

  /// النص الكامل للكتب النصية — يُخزَّن في حقل منفصل داخل نفس الخريطة.
  static String textOf(Map m) => (m['text'] ?? '').toString();
}

class BookmarkItem {
  final String id;
  final String bookId;
  final int page; // 1-based
  final double yFraction; // موضع العلامة داخل الصفحة 0..1
  final int charOffset; // للكتب النصية: موضع الجملة داخل النص
  final String quote; // نص الجملة (قد يكون فارغاً للـ PDF)
  final String note; // الملاحظة — فارغة = علامة بلا ملاحظة
  final int createdAt; // epoch ms
  final String chapter; // اسم الفصل إن وُجد

  const BookmarkItem({
    required this.id,
    required this.bookId,
    required this.page,
    this.yFraction = 0,
    this.charOffset = 0,
    this.quote = '',
    this.note = '',
    required this.createdAt,
    this.chapter = '',
  });

  bool get hasNote => note.trim().isNotEmpty;

  Map<String, dynamic> toMap() => {
        'id': id,
        'bookId': bookId,
        'page': page,
        'yFraction': yFraction,
        'charOffset': charOffset,
        'quote': quote,
        'note': note,
        'createdAt': createdAt,
        'chapter': chapter,
      };

  factory BookmarkItem.fromMap(Map m) => BookmarkItem(
        id: (m['id'] ?? '').toString(),
        bookId: (m['bookId'] ?? '').toString(),
        page: (m['page'] ?? 1) as int,
        yFraction: (m['yFraction'] ?? 0).toDouble(),
        charOffset: (m['charOffset'] ?? 0) as int,
        quote: (m['quote'] ?? '').toString(),
        note: (m['note'] ?? '').toString(),
        createdAt: (m['createdAt'] ?? 0) as int,
        chapter: (m['chapter'] ?? '').toString(),
      );

  String toJson() => jsonEncode(toMap());
  factory BookmarkItem.fromJson(String s) =>
      BookmarkItem.fromMap(jsonDecode(s) as Map);
}
