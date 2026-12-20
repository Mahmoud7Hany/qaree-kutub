// اختبار استيراد EPUB: فك الضغط + OPF + نص عربي + فصول بترتيب القراءة.
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qaree_kutub/epub_import.dart';

Uint8List makeEpub({bool withSecondChapter = true}) {
  final a = Archive();
  void add(String name, String content) {
    final b = utf8.encode(content);
    a.addFile(ArchiveFile(name, b.length, b));
  }

  add('mimetype', 'application/epub+zip');
  add(
      'META-INF/container.xml',
      '<?xml version="1.0"?><container version="1.0" '
      'xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles>'
      '<rootfile full-path="OEBPS/content.opf" '
      'media-type="application/oebps-package+xml"/></rootfiles></container>');
  add(
      'OEBPS/content.opf',
      '<?xml version="1.0"?><package xmlns="http://www.idpf.org/2007/opf" '
      'version="3.0"><metadata '
      'xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title>الأيام</dc:title>'
      '<dc:creator>طه حسين</dc:creator></metadata><manifest>'
      '<item id="c1" href="ch1.xhtml" media-type="application/xhtml+xml"/>'
      '<item id="c2" href="ch2.xhtml" media-type="application/xhtml+xml"/>'
      '</manifest><spine><itemref idref="c1"/>'
      '${withSecondChapter ? '<itemref idref="c2"/>' : ''}</spine></package>');
  add(
      'OEBPS/ch1.xhtml',
      '<html><head><title>مش ده</title></head><body>'
      '<h1>الفصل الأول</h1><p>لا يذكر لهذا اليوم اسمًا.</p>'
      '<p>وكان يتحدث عن القراءة والناس.</p></body></html>');
  add(
      'OEBPS/ch2.xhtml',
      '<html><body><h2>الفصل الثاني</h2><p>ثم خرج من البيت.</p></body></html>');
  return Uint8List.fromList(ZipEncoder().encode(a));
}

void main() {
  test('قراءة EPUB: العنوان والمؤلف والنص العربي', () {
    final book = parseEpub(makeEpub());
    expect(book.title, 'الأيام');
    expect(book.author, 'طه حسين');
    expect(book.text.contains('لا يذكر لهذا اليوم اسمًا'), true);
    expect(book.text.contains('ثم خرج من البيت'), true);
    // مفيش وسوم HTML في النص
    expect(book.text.contains('<p>'), false);
  });

  test('الفصول بترتيب القراءة ومواضعها صح', () {
    final book = parseEpub(makeEpub());
    expect(book.chapters.length, 2);
    expect(book.chapters[0].title, 'الفصل الأول');
    expect(book.chapters[1].title, 'الفصل الثاني');
    expect(book.chapters[0].charOffset, 0);
    expect(book.chapters[1].charOffset > 0, true);
    // كل عنوان فصل موجود في النص عند موضعه
    final off = book.chapters[1].charOffset;
    expect(book.text.substring(off, off + 12).startsWith('الفصل الثاني'), true);
  });

  test('ملف مش EPUB بيترفض برسالة واضحة', () {
    Object? err;
    try {
      parseEpub(Uint8List.fromList(utf8.encode('مش ملف')));
    } catch (e) {
      err = e;
    }
    expect(err, isA<EpubFormatException>());
  });

  test('عنوان الفصل الرقمي بيتحوّل لعنوان عربي ومايتكررش في النص', () {
    final a = Archive();
    void add(String name, String content) {
      final b = utf8.encode(content);
      a.addFile(ArchiveFile(name, b.length, b));
    }

    add('mimetype', 'application/epub+zip');
    add(
        'META-INF/container.xml',
        '<?xml version="1.0"?><container version="1.0" '
        'xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles>'
        '<rootfile full-path="OEBPS/content.opf" '
        'media-type="application/oebps-package+xml"/></rootfiles></container>');
    add(
        'OEBPS/content.opf',
        '<?xml version="1.0"?><package xmlns="http://www.idpf.org/2007/opf" '
        'version="3.0"><metadata '
        'xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title>كتاب</dc:title>'
        '</metadata><manifest><item id="c1" href="ch1.xhtml" '
        'media-type="application/xhtml+xml"/></manifest>'
        '<spine><itemref idref="c1"/></spine></package>');
    // عنوان الفصل رقم لاتيني بحت — ده اللي كان بيطلع «1 الفصل» مرتين.
    add(
        'OEBPS/ch1.xhtml',
        '<html><body><h1>1</h1><p>أول فصل في الكتاب.</p></body></html>');
    final bytes = Uint8List.fromList(ZipEncoder().encode(a));

    final book = parseEpub(bytes);
    expect(book.chapters.length, 1);
    expect(book.chapters.first.title, 'الفصل ١');
    // مفيش سطر عنوان مضاف من عندنا فوق النص.
    expect(book.text.contains('الفصل ١'), false);
    // والنص الأصلي موجود زي ما هو مرة واحدة.
    expect(book.text.contains('أول فصل في الكتاب.'), true);
  });
}
