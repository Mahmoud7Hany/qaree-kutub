// شاشة «علامات وملاحظات» لكل كتاب.
// عدد العلامات + فلاتر (الكل / بملاحظة / علامات بس) + كارت لكل علامة
// (رقم الصفحة، الجملة معلّمة، الملاحظة، الوقت والفصل) — الضغط يقفز لمكانها.
library;

import 'package:flutter/material.dart';

import '../arabic.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import 'reader_screen.dart';

enum _Filter { all, withNote, plain }

class BookmarksScreen extends StatefulWidget {
  final AppStore store;
  final Book book;
  const BookmarksScreen({super.key, required this.store, required this.book});

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  _Filter _filter = _Filter.all;

  /// تأكيد قبل الحذف — «حذف» أحمر و«إلغاء» عادي، زي حذف الكتاب.
  Future<void> _confirmDelete(BookmarkItem mark) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف العلامة؟',
            style: TextStyle(fontFamily: 'NotoKufiArabic')),
        content: Text(
          mark.quote.isEmpty
              ? 'هيتمسح علامة صفحة ${arDigits(mark.page)} نهائياً.'
              : 'هيتمسح العلامة والملاحظة اللي عليها نهائياً.',
          style: const TextStyle(fontFamily: 'NotoKufiArabic'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء',
                style: TextStyle(fontFamily: 'NotoKufiArabic')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('احذف',
                style: TextStyle(
                    fontFamily: 'NotoKufiArabic', color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await store.deleteBookmark(mark.id);
    }
  }

  AppStore get store => widget.store;
  Book get book => widget.book;

  @override
  Widget build(BuildContext context) {
    final colors = QareeColors.of(AppThemeLabel.fromKey(store.themeKey));
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final all = store.bookmarksOf(book.id);
        final withNote = all.where((b) => b.hasNote).length;
        final filtered = switch (_filter) {
          _Filter.all => all,
          _Filter.withNote => all.where((b) => b.hasNote).toList(),
          _Filter.plain => all.where((b) => !b.hasNote).toList(),
        };
        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            backgroundColor: colors.background,
            title: const Text('علامات وملاحظات',
                style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    fontWeight: FontWeight.bold)),
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Text(
                  '${book.title} · ${arDigits(all.length)} ${all.length == 1 ? 'علامة' : 'علامات'}',
                  style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    color: colors.muted,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _chip(colors, 'الكل (${arDigits(all.length)})',
                        _Filter.all),
                    _chip(colors, 'بملاحظة (${arDigits(withNote)})',
                        _Filter.withNote),
                    _chip(colors,
                        'علامات بس (${arDigits(all.length - withNote)})',
                        _Filter.plain),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.bookmark_border,
                                size: 56,
                                color: colors.primary.withOpacity(0.5)),
                            const SizedBox(height: 12),
                            Text(
                              'مفيش علامات هنا لسه',
                              style: TextStyle(
                                fontFamily: 'NotoKufiArabic',
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: colors.text,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'اضغط مطوّلاً على أي جملة في القارئ لتعليمها',
                              style: TextStyle(
                                fontFamily: 'NotoKufiArabic',
                                color: colors.muted,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        itemCount: filtered.length,
                        itemBuilder: (context, i) =>
                            _markCard(colors, filtered[i]),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _chip(QareeColors colors, String label, _Filter f) {
    final selected = _filter == f;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: colors.primary,
        labelStyle: TextStyle(
          fontFamily: 'NotoKufiArabic',
          fontSize: 12,
          color: selected ? Colors.white : colors.text,
        ),
        onSelected: (_) => setState(() => _filter = f),
      ),
    );
  }

  Widget _markCard(QareeColors colors, BookmarkItem mark) {
    final dt = DateTime.fromMillisecondsSinceEpoch(mark.createdAt);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ReaderScreen(
                store: store,
                bookId: book.id,
                jumpToBookmark: mark,
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'صفحة ${arDigits(mark.page)}',
                      style: const TextStyle(
                        fontFamily: 'NotoKufiArabic',
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (mark.chapter.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        mark.chapter,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'NotoKufiArabic',
                          color: colors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  // زر حذف واضح بالكلمة مش أيقونة بس، ومش بيمسح غير
                  // بعد تأكيد (حذف / إلغاء).
                  TextButton.icon(
                    onPressed: () => _confirmDelete(mark),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('حذف',
                        style: TextStyle(
                            fontFamily: 'NotoKufiArabic',
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                    style: TextButton.styleFrom(
                      foregroundColor: colors.muted,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: const Size(0, 34),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (mark.quote.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: mark.hasNote
                        ? colors.highlightGreen
                        : colors.highlightGold,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    mark.quote,
                    style: TextStyle(
                      fontFamily: 'NotoNaskhArabic',
                      fontSize: 16,
                      height: 1.8,
                      color: colors.paperText,
                    ),
                  ),
                )
              else
                Text(
                  'علامة على موضع في الصفحة',
                  style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    color: colors.muted,
                  ),
                ),
              if (mark.hasNote) ...[
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.note_alt_outlined,
                        size: 16, color: colors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        mark.note,
                        style: TextStyle(
                          fontFamily: 'NotoKufiArabic',
                          color: colors.text,
                          height: 1.6,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      color: colors.muted,
                      onPressed: () => _editNote(mark),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 6),
              Text(
                '${arRelativeDay(dt)} الساعة ${arTime(dt)}',
                style: TextStyle(
                  fontFamily: 'NotoKufiArabic',
                  color: colors.muted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editNote(BookmarkItem mark) async {
    final ctrl = TextEditingController(text: mark.note);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل الملاحظة',
            style: TextStyle(fontFamily: 'NotoKufiArabic')),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'اكتب ملاحظتك…',
          ),
          style: const TextStyle(fontFamily: 'NotoKufiArabic'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء',
                style: TextStyle(fontFamily: 'NotoKufiArabic')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text('احفظ',
                style: TextStyle(fontFamily: 'NotoKufiArabic')),
          ),
        ],
      ),
    );
    if (saved != null) {
      await store.updateBookmarkNote(mark.id, saved);
    }
  }
}
