// بحث داخل نص الكتاب — دالة نقية عشان تتختبر لوحدها.
// بترجع مواضع (char offsets) في النص الكامل + مقتطف حوالين كل نتيجة،
// والقارئ بيحوّل الموضع لرقم صفحة من التقسيم الحالي.
class SearchHit {
  final int offset; // موضع بداية الكلمة في النص الكامل
  final String snippet; // مقتطف عربي حوالين النتيجة
  const SearchHit(this.offset, this.snippet);
}

/// تبسيط النص العربي للمقارنة: تشكيل + تطويل + همزات الألف.
String _normalize(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    // تشكيل (٦٤٠–٦٥٢) وتطويل (١٦٠٠)
    if ((r >= 0x064B && r <= 0x0652) || r == 0x0640) continue;
    if (r == 0x0622 || r == 0x0623 || r == 0x0625) {
      b.writeCharCode(0x0627); // أ إ آ → ا
    } else if (r == 0x0649) {
      b.writeCharCode(0x064A); // ى → ي
    } else if (r == 0x0629) {
      b.writeCharCode(0x0647); // ة → ه
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

/// بحث غير حساس للتشكيل ولا لشكل الألف/الياء/التاء المربوطة.
List<SearchHit> searchInText(String text, String query, {int maxHits = 50}) {
  final q = _normalize(query.trim());
  if (q.isEmpty) return const [];
  final hay = _normalize(text);
  // الخريطة بين النص المبسّط والنص الأصلي (التبسيط بيغيّر الطول)
  final map = <int>[];
  var orig = 0;
  for (final r in text.runes) {
    final simple = _normalize(String.fromCharCode(r));
    for (var i = 0; i < simple.length; i++) {
      map.add(orig);
    }
    orig += String.fromCharCode(r).length;
  }
  map.add(text.length);
  final hits = <SearchHit>[];
  var from = 0;
  while (hits.length < maxHits) {
    final i = hay.indexOf(q, from);
    if (i < 0) break;
    final startOrig = i < map.length ? map[i] : text.length;
    final endSimple = (i + q.length).clamp(0, map.length - 1);
    final endOrig = map[endSimple];
    final a = (startOrig - 40).clamp(0, text.length);
    final b = (endOrig + 40).clamp(0, text.length);
    var snip = text.substring(a, b).replaceAll('\n', ' ').trim();
    if (a > 0) snip = '…$snip';
    if (b < text.length) snip = '$snip…';
    hits.add(SearchHit(startOrig, snip));
    from = i + q.length;
  }
  return hits;
}
