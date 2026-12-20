// سمات التطبيق الثلاث: نهاري / ليلي / سيبيا — بالألوان المعتمدة بالظبط.
//
// تعديل (١٩ ديسمبر ٢٠٢٦): كل أنماط النص بقت بـ letterSpacing = ٠.
// قيم Material 3 الافتراضية (٠٫٢٥) كانت بتفصل حروف العربي في الكروت
// والملاحظات وقوائم العلامات، فالنص يبان مقطّع.
library;

import 'package:flutter/material.dart';

enum AppTheme { day, night, sepia }

extension AppThemeLabel on AppTheme {
  String get label => switch (this) {
        AppTheme.day => 'نهاري',
        AppTheme.night => 'ليلي',
        AppTheme.sepia => 'سيبيا',
      };
  String get key => name;
  static AppTheme fromKey(String? k) => switch (k) {
        'night' => AppTheme.night,
        'sepia' => AppTheme.sepia,
        _ => AppTheme.day,
      };
}

class QareeColors {
  final Color background;
  final Color card;
  final Color text;
  final Color muted;
  final Color primary; // الأخضر الأساسي
  final Color gold;
  final Color line;
  final Color paper; // ورقة القراءة
  final Color paperText;
  final Color highlightGold; // تظليل ذهبي شفاف للعلامة
  final Color highlightGreen; // تظليل أخضر شفاف للعلامة بملاحظة

  const QareeColors({
    required this.background,
    required this.card,
    required this.text,
    required this.muted,
    required this.primary,
    required this.gold,
    required this.line,
    required this.paper,
    required this.paperText,
    required this.highlightGold,
    required this.highlightGreen,
  });

  static const day = QareeColors(
    background: Color(0xFFF2EBDE),
    card: Color(0xFFFFFDF8),
    text: Color(0xFF1D1A15),
    muted: Color(0xFF8B8272),
    primary: Color(0xFF1F4B43),
    gold: Color(0xFFBE8A3E),
    line: Color(0xFFE4DAC7),
    paper: Color(0xFFFCF8EF),
    paperText: Color(0xFF1D1A15),
    highlightGold: Color(0x66E8C86A),
    highlightGreen: Color(0x662E7D5B),
  );

  static const night = QareeColors(
    background: Color(0xFF0C0B09),
    card: Color(0xFF1B1813),
    text: Color(0xFFE7DCC8),
    muted: Color(0xFF9A8F7A),
    primary: Color(0xFF2C6157),
    gold: Color(0xFFD8A75E),
    line: Color(0xFF2E2A22),
    paper: Color(0xFF17140F),
    paperText: Color(0xFFE7DCC8),
    highlightGold: Color(0x66D8A75E),
    highlightGreen: Color(0x664CAF7A),
  );

  static const sepia = QareeColors(
    background: Color(0xFFE9DCC0),
    card: Color(0xFFF6ECD4),
    text: Color(0xFF3E2F1D),
    muted: Color(0xFF8A7557),
    primary: Color(0xFF1F4B43),
    gold: Color(0xFFBE8A3E),
    line: Color(0xFFD9C8A4),
    paper: Color(0xFFF0E2C8),
    paperText: Color(0xFF3E2F1D),
    highlightGold: Color(0x66E8C86A),
    highlightGreen: Color(0x662E7D5B),
  );

  static QareeColors of(AppTheme t) => switch (t) {
        AppTheme.day => day,
        AppTheme.night => night,
        AppTheme.sepia => sepia,
      };
}

/// يبني ThemeData من ألوان السمة + الخطوط العربية.
ThemeData buildTheme(AppTheme theme) {
  final c = QareeColors.of(theme);
  final base = ThemeData(
    brightness: theme == AppTheme.night ? Brightness.dark : Brightness.light,
    fontFamily: 'NotoKufiArabic',
    scaffoldBackgroundColor: c.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: c.primary,
      brightness: theme == AppTheme.night ? Brightness.dark : Brightness.light,
      primary: c.primary,
      secondary: c.gold,
      surface: c.card,
      onSurface: c.text,
    ),
    useMaterial3: true,
  );
  return base.copyWith(
    textTheme: _noLetterSpacing(base.textTheme.apply(
      fontFamily: 'NotoKufiArabic',
      bodyColor: c.text,
      displayColor: c.text,
    )),
    appBarTheme: AppBarTheme(
      backgroundColor: c.background,
      foregroundColor: c.text,
      elevation: 0,
      centerTitle: true,
    ),
    // التوست كان ملزوق على حافة الشاشة والنص بيتقص من تحت. floating +
    // هامش سفلي بيرفعه فوق منطقة الأزرار والنص بيبان كامل.
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 56),
      backgroundColor: c.text,
      contentTextStyle: TextStyle(
        fontFamily: 'NotoKufiArabic',
        fontSize: 13,
        height: 1.5,
        color: c.background,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    cardTheme: CardTheme(
      color: c.card,
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        textStyle: const TextStyle(
          fontFamily: 'NotoKufiArabic',
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    ),
    dividerColor: c.line,
  );
}

/// يشيل letterSpacing من كل أنماط النص — الحروف العربية لازم تتلزق في بعض.
TextTheme _noLetterSpacing(TextTheme t) {
  TextStyle? f(TextStyle? s) => s?.copyWith(letterSpacing: 0);
  return t.copyWith(
    displayLarge: f(t.displayLarge),
    displayMedium: f(t.displayMedium),
    displaySmall: f(t.displaySmall),
    headlineLarge: f(t.headlineLarge),
    headlineMedium: f(t.headlineMedium),
    headlineSmall: f(t.headlineSmall),
    titleLarge: f(t.titleLarge),
    titleMedium: f(t.titleMedium),
    titleSmall: f(t.titleSmall),
    bodyLarge: f(t.bodyLarge),
    bodyMedium: f(t.bodyMedium),
    bodySmall: f(t.bodySmall),
    labelLarge: f(t.labelLarge),
    labelMedium: f(t.labelMedium),
    labelSmall: f(t.labelSmall),
  );
}
