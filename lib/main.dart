// قارئ كتب — تطبيق قراءة عربي أوفلاين بالكامل.
// RTL بالكامل، تخزين محلي 100% (Hive)، بلا سيرفر ولا حساب.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/library_screen.dart';
import 'store.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
