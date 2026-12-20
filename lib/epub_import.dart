// استيراد كتب EPUB: فك الضغط (archive) + قراءة OPF + استخراج نص عربي
// مرتب (html). بلا مكتبات مدفوعة، وكلها Dart خالص فمفيش مخاطر بناء.
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;
import 'package:xml/xml.dart';

import 'arabic.dart';
import 'models.dart';

class EpubBook {
  final String title;
  final String author;
  final String text;
  final List<Chapter> chapters; // charOffset مضبوط، startPage بيتحسب بعدين
  const EpubBook({
    required this.title,
    required this.author,
    required this.text,
    required this.chapters,
  });
}

class EpubFormatException implements Exception {
  final String message;
  const EpubFormatException(this.message);
  @override
  String toString() => message;
}

/// النص من غير وسوم، مع سطر جديد لكل عنصر بلوك (فقرة/عنوان/سطر).
String _textOf(dom.Element root) {
  final b = StringBuffer();
  void walk(dom.Node n) {
    if (n is dom.Text) {
      final t = n.text.replaceAll('\u00A0', ' ').trim();
      if (t.isNotEmpty) b.write(t);
      return;
    }
    if (n is! dom.Element) return;
    final tag = n.localName ?? '';
    if (const {'script', 'style', 'head'}.contains(tag)) return;
    final block = const {
      'p', 'div', 'br', 'li', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
      'tr', 'section', 'article', 'blockquote', 'pre', 'hr',
    }.contains(tag);
    if (block && b.isNotEmpty) b.write('\n');
    for (final c in n.nodes) {
      walk(c);
    }
    if (block) b.write('\n');
  }

  walk(root);
  return b
      .toString()
      .split('\n')
      .map((l) => l.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
      .where((l) => l.isNotEmpty)
      .join('\n');
}

String _firstHeading(dom.Element root) {
  for (final tag in ['h1', 'h2', 'h3', 'title']) {
    final el = root.querySelector(tag);
    final t = el?.text.trim() ?? '';
    if (t.isNotEmpty && t.length <= 120) return t;
  }
  return '';
}

/// يقرأ EPUB (2 أو 3) ويرجّع النص الكامل + الفصول بترتيب القراءة.
EpubBook parseEpub(Uint8List bytes) {
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw const EpubFormatException('الملف مش EPUB صالح (مش قادر أفك ضغطه).');
  }
  ArchiveFile? fileNamed(String path) {
    for (final f in archive.files) {
      if (!f.isFile) continue;
      final n = f.name.replaceAll('\\', '/');
      if (n == path) return f;
    }
    return null;
  }

  String read(ArchiveFile f) =>
      utf8.decode(f.content as List<int>, allowMalformed: true);

  final container = fileNamed('META-INF/container.xml');
  if (container == null) {
    throw const EpubFormatException('الملف مش EPUB صالح (مفيش container.xml).');
  }
  final cxml = XmlDocument.parse(read(container));
  final rootPath = cxml
      .findAllElements('rootfile')
      .map((e) => e.getAttribute('full-path'))
      .whereType<String>()
      .firstOrNull;
  if (rootPath == null) {
    throw const EpubFormatException('الملف مش EPUB صالح (مفيش مسار الكتاب).');
  }
  final opfFile = fileNamed(rootPath);
  if (opfFile == null) {
    throw const EpubFormatException('الملف مش EPUB صالح (ملف OPF مش موجود).');
  }
  final base = rootPath.contains('/')
      ? rootPath.substring(0, rootPath.lastIndexOf('/') + 1)
      : '';
  final opf = XmlDocument.parse(read(opfFile));

  String meta(String tag) => opf
      .findAllElements(tag)
      .map((e) => e.text.trim())
      .where((t) => t.isNotEmpty)
      .firstOrNull ??
      '';

  final title = meta('dc:title').isNotEmpty
      ? meta('dc:title')
      : (meta('title').isNotEmpty ? meta('title') : 'كتاب EPUB');
  final author = meta('dc:creator').isNotEmpty
      ? meta('dc:creator')
      : (meta('creator').isNotEmpty ? meta('creator') : 'كتاب EPUB');

  final manifest = <String, String>{}; // id → href
  for (final item in opf.findAllElements('item')) {
    final id = item.getAttribute('id');
    final href = item.getAttribute('href');
    if (id != null && href != null) manifest[id] = href;
  }
  final spine = <String>[];
  for (final ref in opf.findAllElements('itemref')) {
    final idref = ref.getAttribute('idref');
    if (idref != null && manifest.containsKey(idref)) {
      spine.add(manifest[idref]!);
    }
  }
  if (spine.isEmpty) {
    throw const EpubFormatException('الملف مش EPUB صالح (مفيش صفحات في الفهرس).');
  }

  final b = StringBuffer();
  final chapters = <Chapter>[];
  var index = 0;
  for (final href in spine) {
    final path = Uri.parse(base + href).path;
    final f = fileNamed(path) ?? fileNamed(Uri.decodeFull(path));
    if (f == null) continue;
    final raw = read(f);
    dom.Document doc;
    try {
      doc = html_parser.parse(raw);
    } catch (_) {
      continue;
    }
    final body = doc.body;
    if (body == null) continue;
    final bodyText = _textOf(body);
    if (bodyText.trim().isEmpty) continue;
    index++;
    // عنوان الفصل: من عناوين الصفحة (h1/h2/h3/title)، وإلا «الفصل ١»
    // بأرقام عربية مش لاتينية. وعنوان رقمي بحت («1») بيتحوّل لعنوان
    // مفهوم — ده اللي كان بيطلع «1 الفصل» في الفهرس.
    var heading = _firstHeading(body).trim();
    if (heading.isEmpty || RegExp(r'^[0-9٠-٩]+$').hasMatch(heading)) {
      heading = 'الفصل ${arDigits(index)}';
    }
    final firstLine = bodyText.split('\n').first.trim();
    if (b.isNotEmpty) b.write('\n\n');
    chapters.add(Chapter(
      title: heading,
      startPage: 1,
      charOffset: b.length,
    ));
    // مابنكتبش سطر العنوان لو النص نفسه بيبدأ بيه — قبل كده كان بيتكتب
    // مرتين («1 الفصل» أول سطرين في كل فصل).
    final alreadyStarts = firstLine == heading ||
        firstLine.startsWith(heading) ||
        heading.startsWith(firstLine) && firstLine.length > 3;
    if (!alreadyStarts) {
      b.write(heading);
      b.write('\n');
    }
    b.write(bodyText);
  }
  if (b.isEmpty) {
    throw const EpubFormatException('الكتاب فاضي — مفيش نص أستخرجه.');
  }
  return EpubBook(
    title: title,
    author: author,
    text: b.toString(),
    chapters: chapters,
  );
}
