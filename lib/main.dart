// قارئ كتب — تطبيق قراءة عربي أوفلاين بالكامل.
// RTL بالكامل، تخزين محلي 100% (Hive)، بلا سيرفر ولا حساب.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;

import 'material_icons_subset.dart';
import 'screens/library_screen.dart';
import 'store.dart';
import 'theme.dart';

/// تحميل الخطوط وقت التشغيل — على الويب فقط — من Google Fonts.
///
/// نسخة الويب المنشورة على gh-pages لا تحتوي أي ملفات .ttf/.otf
/// ثنائية (الدفع عبر snapshot نصي فقط)، فبدون هذا التحميل تظهر
/// أيقونات Material كمربعات فاضية والنص العربي بخط احتياطي.
/// على أندرويد الخطوط مضمّنة في الـ APK ولا يُنفَّذ هذا الكود أبداً.
///
/// خطوط Noto تُحمَّل من Google Fonts (نفس روابط أداة
/// tool/fetch_assets.sh) وتُحمَّل بالتوازي. أما MaterialIcons فلا
/// يصلح له خط Google للويب (codepoints مختلفة عن خط Flutter
/// المدمج) فيُحمَّل الـ subset المضمّن في material_icons_subset.dart
/// (نفس codepoints خط Flutter بالظبط).
/// أي فشل (أوفلاين/بطء) لا يوقف التطبيق: يُستخدم الخط المضمّن إن وُجد.
Future<void> _loadWebFonts() async {
  if (!kIsWeb) return;
  // أيقونات Material — من الـ subset المضمّن (محلي، فوري).
  try {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(
        Future.value(base64Decode(kMaterialIconsSubsetBase64).buffer.asByteData()));
    await loader.load();
  } catch (_) {
    // فشل تحميل الأيقونات لا يوقف التطبيق.
  }
  const fonts = <(String family, String url)>[
    (
      'NotoKufiArabic',
      'https://fonts.gstatic.com/s/notokufiarabic/v27/CSRp4ydQnPyaDxEXLFF6LZVLKrodhu8t57o1kDc5Wh5v34bP.ttf'
    ),
    (
      'NotoKufiArabic',
      'https://fonts.gstatic.com/s/notokufiarabic/v27/CSRp4ydQnPyaDxEXLFF6LZVLKrodhu8t57o1kDc5Wh6I2IbP.ttf'
    ),
    (
      'NotoNaskhArabic',
      'https://fonts.gstatic.com/s/notonaskharabic/v44/RrQ5bpV-9Dd1b1OAGA6M9PkyDuVBePeKNaxcsss0Y7bwvc5krA.ttf'
    ),
    (
      'NotoNaskhArabic',
      'https://fonts.gstatic.com/s/notonaskharabic/v44/RrQ5bpV-9Dd1b1OAGA6M9PkyDuVBePeKNaxcsss0Y7bwWslkrA.ttf'
    ),
  ];
  Future<void> loadOne((String, String) font) async {
    final (family, url) = font;
    try {
      final resp = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200 && resp.bodyBytes.isNotEmpty) {
        final loader = FontLoader(family);
        loader.addFont(Future.value(resp.bodyBytes.buffer.asByteData()));
        await loader.load();
      }
    } catch (_) {
      // خط واحد فشل — لا يوقف التطبيق ولا باقي الخطوط.
    }
  }

  try {
    await Future.wait(fonts.map(loadOne))
        .timeout(const Duration(seconds: 12));
  } on TimeoutException {
    // انتهت المهلة — الخطوط التي اكتملت تكفي، والباقي يُتجاهل.
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _loadWebFonts();
  final store = AppStore();
  await store.init();
  runApp(MyApp(store: store));
}

class MyApp extends StatelessWidget {
  final AppStore store;
  const MyApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final theme = AppThemeLabel.fromKey(store.themeKey);
        return MaterialApp(
          title: 'قارئ كتب',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(theme),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => Directionality(
            textDirection:
                store.isRtl ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.shrink(),
          ),
          home: store.ready
              ? LibraryScreen(store: store)
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
        );
      },
    );
  }
}
