// أدوات الأرقام والتنسيق العربي — كل الأرقام الظاهرة للمستخدم مشرقية.
library;

// أرقام عربية مشرقية ٠١٢٣٤٥٦٧٨٩
const _arDigits = '٠١٢٣٤٥٦٧٨٩';

/// يحوّل أي رقم (داخل نص أو رقم مستقل) إلى أرقام عربية مشرقية.
String arDigits(Object value) {
  final s = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (c >= 48 && c <= 57) {
      buf.write(_arDigits[c - 48]);
    } else {
      buf.write(s[i]);
    }
  }
  return buf.toString();
}

/// نسبة مئوية بصيغة «٤٢٪».
String arPercent(double fraction) =>
    '${arDigits((fraction * 100).round())}٪';

/// وقت بصيغة «٣:٢٠ م» من DateTime.
String arTime(DateTime dt) {
  var h = dt.hour % 12;
  if (h == 0) h = 12;
  final m = dt.minute.toString().padLeft(2, '0');
  final suffix = dt.hour < 12 ? 'ص' : 'م';
  return '${arDigits(h)}:${arDigits(m)} $suffix';
}

/// تاريخ مختصر «٤ ديسمبر».
String arDateShort(DateTime dt) {
  const months = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
  ];
  return '${arDigits(dt.day)} ${months[dt.month - 1]}';
}

/// «النهارده» / «امبارح» / تاريخ مختصر — لسطر آخر قراءة في المكتبة.
String arRelativeDay(DateTime dt) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(dt.year, dt.month, dt.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'النهارده';
  if (diff == 1) return 'امبارح';
  return arDateShort(dt);
}

/// مفتاح اليوم للإحصائيات: yyyy-MM-dd
String dayKey(DateTime dt) =>
    '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

/// هل النص عربي في معظمه؟ (لتحديد اتجاه الصفحة)
bool isMostlyArabic(String text) {
  var ar = 0;
  var en = 0;
  for (final c in text.runes) {
    if (c >= 0x0600 && c <= 0x06FF || c >= 0x0750 && c <= 0x077F) ar++;
    if (c >= 0x41 && c <= 0x5A || c >= 0x61 && c <= 0x7A) en++;
  }
  return ar >= en;
}

/// أول جملة كاملة حول موضع [index] داخل [text] — حدود الجملة: . ؟ ! ، ؛ \n
({int start, int end}) sentenceBounds(String text, int index) {
  const ends = {'.', '؟', '!', '،', '؛', '\n'};
  var start = 0;
  for (var i = index - 1; i >= 0; i--) {
    if (ends.contains(text[i])) {
      start = i + 1;
      break;
    }
  }
  var end = text.length;
  for (var i = index; i < text.length; i++) {
    if (ends.contains(text[i])) {
      end = i + 1;
      break;
    }
  }
  while (start < end && text[start].trim().isEmpty) start++;
  while (end > start && text[end - 1].trim().isEmpty) end--;
  return (start: start, end: end);
}
