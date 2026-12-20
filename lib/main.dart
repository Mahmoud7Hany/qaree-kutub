// قارئ كتب — تطبيق قراءة عربي أوفلاين بالكامل.
// RTL بالكامل، تخزين محلي 100% (Hive)، بلا سيرفر ولا حساب.
//
// تعديل (١٩ ديسمبر ٢٠٢٦): بدل الشاشة البيضا أول ما التطبيق يفتح، بقى فيه
// شاشة إقلاع بعلامة التطبيق، وتحميل الخطوط بقى في الخلفية مش بيوقف أول رسم،
// وسلوك التمرير بقى يقبل السحب بالماوس كمان مش باللمس بس.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'material_icons_subset.dart';
import 'screens/library_screen.dart';
import 'screens/lock_screen.dart';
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
  // خطوط Noto العربية مضمّنة في التطبيق (assets/fonts + قسم fonts في
  // pubspec)، فمفيش داعي نطلبها من fonts.gstatic.com في كل تشغيل بارد —
  // الطلب ده كان بيبطّأ الإقلاع ويفشل أوفلاين من غير أي فايدة.
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // تشخيص: الاستثناءات غير الملتقطة كانت بتطلع كسطر واحد من غير stack،
  // فمش باين مين اللي بيرميها. بنطبع الـstack كامل (مع الهاندلر الأصلي).
  final prevOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    debugPrint('QAREE ERROR: ${details.exception}');
    debugPrint('${details.stack}');
    prevOnError?.call(details);
  };
  runZonedGuarded(() {
    runApp(const QareeBoot());
  }, (e, st) {
    debugPrint('QAREE ZONE ERROR: $e');
    debugPrint('$st');
  });
}

/// الإقلاع: شاشة ترحيب بعلامة التطبيق بدل الشاشة البيضا، والخطوط والكتب
/// بتتحمّل في الخلفية. قبل كده كان `await _loadWebFonts()` بيوقف أول رسم
/// لحد ١٢ ثانية، فالمستخدم كان يشوف شاشة بيضا فاضية.
class QareeBoot extends StatefulWidget {
  const QareeBoot({super.key});

  @override
  State<QareeBoot> createState() => _QareeBootState();
}

class _QareeBootState extends State<QareeBoot> with WidgetsBindingObserver {
  AppStore? _store;
  // فشل فتح المخزن كان بيسيب التطبيق على سبينر أبدي — بقى فيه رسالة
  // واضحة وزرار إعادة محاولة.
  bool _failed = false;
  bool _booting = false;
  // قفل التطبيق: بيتفتح مرة واحدة في كل تشغيل لو المستخدم فعّله.
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    // القفل بيتطلب تاني كل ما التطبيق يرجع من الخلفية، مش أول تشغيل بس.
    WidgetsBinding.instance.addObserver(this);
    _boot();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      final s = _store;
      if (s != null && s.lockEnabled && _unlocked && mounted) {
        setState(() => _unlocked = false);
      }
    }
  }

  Future<void> _boot() async {
    if (_booting) return;
    _booting = true;
    if (mounted && _failed) setState(() => _failed = false);
    // الخطوط في الخلفية — أول رسم ما يستناهاش.
    unawaited(_loadWebFonts());
    final store = AppStore();
    try {
      await store.init();
    } catch (_) {
      // فشل فتح المخزن: رسالة وزرار إعادة محاولة بدل سبينر أبدي.
      _booting = false;
      if (mounted) setState(() => _failed = true);
      return;
    }
    _booting = false;
    if (!mounted) return;
    setState(() => _store = store);
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    if (store == null) {
      if (_failed) return _BootFailed(onRetry: _boot);
      return const _BootSplash();
    }
    return QareeGate(
      store: store,
      unlocked: _unlocked,
      onUnlocked: () => setState(() => _unlocked = true),
    );
  }
}

/// بوّابة القفل: القفل بيظهر قبل أي شاشة تانية كل ما التطبيق يفتح.
/// مطلعة برة QareeBoot عشان تتختبر من غير Hive.initFlutter.
class QareeGate extends StatelessWidget {
  final AppStore store;
  final bool unlocked;
  final VoidCallback onUnlocked;
  const QareeGate({
    super.key,
    required this.store,
    required this.unlocked,
    required this.onUnlocked,
  });

  @override
  Widget build(BuildContext context) {
    if (store.lockEnabled && !unlocked) {
      // شاشة القفل لازم تكون جوه MaterialApp: من غيره مفيش Directionality
      // ولا Theme، وScaffold بيرمي استثناء والتطبيق بيطلع شاشة رمادية
      // فاضية — وده كان سبب إن القفل ماكانش بيظهر خالص بعد إعادة التشغيل.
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
          textDirection: store.isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        ),
        home: LockScreen(store: store, onUnlocked: onUnlocked),
      );
    }
    return MyApp(store: store);
  }
}

/// فشل فتح المخزن: رسالة واضحة وزرار إعادة محاولة.
class _BootFailed extends StatelessWidget {
  const _BootFailed({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.sd_card_alert_outlined, size: 44),
              const SizedBox(height: 12),
              const Text(
                'تعذّر فتح مكتبتك',
                style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'حصلت مشكلة في التخزين على الجهاز. جرّب تاني.',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'NotoKufiArabic', fontSize: 13),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('إعادة المحاولة',
                    style: TextStyle(fontFamily: 'NotoKufiArabic')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شاشة الإقلاع: خلفية خضراء داكنة + الكتاب + «قارئ كتب» + مؤشر تحميل.
class _BootSplash extends StatelessWidget {
  const _BootSplash();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(AppTheme.day),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFF1F4B43),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2C6157), Color(0xFF14312A)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.menu_book_rounded,
                      size: 52, color: Color(0xFFF0CE8E)),
                ),
                const SizedBox(height: 18),
                const Text(
                  'قارئ كتب',
                  style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFF6ECD4),
                  ),
                ),
                const SizedBox(height: 22),
                const SizedBox(
                  width: 26,
                  height: 26,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFFD8A75E),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// سلوك التمرير: يسمح بالسحب بالماوس كمان (ويب/ديسك توب)، مش باللمس بس.
/// قبل كده شاشة الإعدادات وشيت «شكل الصفحة» مكانوش بيتسكرولوا بالماوس.
class QareeScrollBehavior extends MaterialScrollBehavior {
  const QareeScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.invertedStylus,
      };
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
          scrollBehavior: const QareeScrollBehavior(),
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
