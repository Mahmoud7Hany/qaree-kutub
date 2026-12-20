// شيت «شكل الصفحة» — يفتح من القارئ بزر Aa.
// حجم الخط فوق السطوع (أ صغير/أ كبير + سلايدر + معاينة حية + النسبة)،
// ثم السطوع، السمة، شكل الصفحة، سرعة التقليب، وتوجلز التركيز والشاشة الصاحية.
// تعديل (١٩ ديسمبر ٢٠٢٦): شرح «وضع التركيز» بقى «ضغطة على الصفحة» (أي ضغطة بترجّع الأشرطة).
library;

import 'package:flutter/material.dart';

import '../arabic.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';

class PageShapeSheet extends StatelessWidget {
  final AppStore store;
  final VoidCallback? onFontChanged;
  /// في PDF لون الصفحة جاي من الملف نفسه، فالسمة بتغيّر الواجهة بس.
  final bool isPdf;

  const PageShapeSheet(
      {super.key,
      required this.store,
      this.onFontChanged,
      this.isPdf = false});

  @override
  Widget build(BuildContext context) {
    final colors = QareeColors.of(AppThemeLabel.fromKey(store.themeKey));
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final scale = store.fontScale;
        final pct = (scale * 100).round();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.line,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'شكل الصفحة',
                    style: TextStyle(
                      fontFamily: 'NotoKufiArabic',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: colors.text,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // ---- حجم الخط ----
                  PlainText('حجم الخط', style: _labelStyle(colors)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: colors.paper,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.line),
                    ),
                    child: Column(
                      children: [
                        PlainText(
                          'معاينة الخط',
                          style: TextStyle(
                            fontFamily: 'NotoNaskhArabic',
                            fontSize: 18 * scale,
                            height: 1.8,
                            color: colors.paperText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            _fontButton(
                              context,
                              'أ',
                              15,
                              colors,
                              onTap: () {
                                store.fontScale =
                                    (store.fontScale - 0.1).clamp(0.8, 1.6);
                                onFontChanged?.call();
                              },
                            ),
                            Expanded(
                              child: Slider(
                                value: scale,
                                min: 0.8,
                                max: 1.6,
                                divisions: 16,
                                activeColor: colors.primary,
                                onChanged: (v) {
                                  store.fontScale = v;
                                  onFontChanged?.call();
                                },
                              ),
                            ),
                            _fontButton(
                              context,
                              'أ',
                              26,
                              colors,
                              onTap: () {
                                store.fontScale =
                                    (store.fontScale + 0.1).clamp(0.8, 1.6);
                                onFontChanged?.call();
                              },
                            ),
                            const SizedBox(width: 8),
                            PlainText(
                              arDigits('$pct٪'),
                              style: TextStyle(
                                fontFamily: 'NotoKufiArabic',
                                fontWeight: FontWeight.bold,
                                color: colors.primary,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'للنص: يغيّر الحجم ويعيد تقسيم الصفحات · في PDF: الصفحة بتفضل كاملة',
                          style: TextStyle(
                            fontFamily: 'NotoKufiArabic',
                            fontSize: 11,
                            color: colors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // ---- السطوع ----
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      PlainText('سطوع الشاشة', style: _labelStyle(colors)),
                      Text(
                        store.brightness < 0
                            ? 'تلقائي'
                            : arDigits(
                                '${(store.brightness * 100).round()}٪'),
                        style: TextStyle(
                          fontFamily: 'NotoKufiArabic',
                          fontWeight: FontWeight.bold,
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(Icons.brightness_6, size: 20),
                      Expanded(
                        child: Slider(
                          // في «تلقائي» مفيش قيمة مفروضة — السلايدر
                          // بيقف على الآخر والنظام هو اللي بيتحكم.
                          value: store.brightness < 0 ? 1.0 : store.brightness,
                          min: 0.4,
                          max: 1.0,
                          activeColor: colors.primary,
                          onChanged: (v) => store.brightness = v,
                        ),
                      ),
                      TextButton(
                        onPressed: () => store.brightness = -1,
                        child: Text(
                          'تلقائي',
                          style: TextStyle(
                            fontFamily: 'NotoKufiArabic',
                            color: store.brightness < 0
                                ? colors.primary
                                : colors.muted,
                            fontWeight: store.brightness < 0
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // ---- السمة ----
                  // في وضع PDF مفيش سمة: صفحة الملف بترسم بلونها هي، فكانت
                  // الشرائح شغالة شكلاً ومابتغيّرش حاجة.
                  if (!isPdf) ...[
                  PlainText('السمة', style: _labelStyle(colors)),
                  const SizedBox(height: 8),
                  Row(
                    children: AppTheme.values.map((t) {
                      final selected = store.themeKey == t.key;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: PlainText(t.label),
                            selected: selected,
                            selectedColor: colors.primary,
                            labelStyle: TextStyle(
                              fontFamily: 'NotoKufiArabic',
                              color: selected ? Colors.white : colors.text,
                            ),
                            onSelected: (_) => store.themeKey = t.key,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  ] else ...[
                  Text(
                    'لون صفحة PDF جاي من الملف نفسه — السمة بتغيّر الواجهة بس.',
                    style: TextStyle(
                      fontFamily: 'NotoKufiArabic',
                      fontSize: 12,
                      color: colors.muted,
                    ),
                  ),
                  ],
                  const SizedBox(height: 16),
                  // ---- شكل الصفحة ----
                  PlainText('شكل الصفحة', style: _labelStyle(colors)),
                  const SizedBox(height: 8),
                  // Chips بحجم المحتوى (Wrap) — الـ Row مع Expanded كان
                  // يقصّ نص «ملاءمة العرض» لمربع (العرض المتاح أقل من
                  // النص + علامة الصح عند الاختيار).
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ('width', 'ملاءمة العرض'),
                      ('page', 'الصفحة كاملة'),
                      ('scroll', 'تمرير متصل'),
                    ].map((e) {
                      final selected = store.fitMode == e.$1;
                      return ChoiceChip(
                        label: PlainText(e.$2),
                        selected: selected,
                        selectedColor: colors.primary,
                        labelStyle: TextStyle(
                          fontFamily: 'NotoKufiArabic',
                          fontSize: 12,
                          color: selected ? Colors.white : colors.text,
                        ),
                        onSelected: (_) => store.fitMode = e.$1,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  // ---- اتجاه التقليب ----
                  PlainText('اتجاه التقليب', style: _labelStyle(colors)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ('rtl', 'من اليمين'),
                      ('ltr', 'من الشمال'),
                    ].map((e) {
                      final selected = store.flipDirection == e.$1;
                      return ChoiceChip(
                        label: PlainText(e.$2),
                        selected: selected,
                        selectedColor: colors.primary,
                        labelStyle: TextStyle(
                          fontFamily: 'NotoKufiArabic',
                          fontSize: 12,
                          color: selected ? Colors.white : colors.text,
                        ),
                        onSelected: (_) => store.flipDirection = e.$1,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  // ---- سرعة التقليب ----
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      PlainText('سرعة تقليب الصفحة', style: _labelStyle(colors)),
                      Text(
                        store.flipAnimationOff
                            ? 'فوري (بلا أنيميشن)'
                            : arDigits('${store.flipSpeedMs} مللي ثانية'),
                        style: TextStyle(
                          fontFamily: 'NotoKufiArabic',
                          fontWeight: FontWeight.bold,
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: store.flipSpeedMs.toDouble(),
                    min: 0,
                    max: 900,
                    divisions: 6,
                    activeColor: colors.primary,
                    onChanged: (v) => store.flipSpeedMs = v.round(),
                  ),
                  const SizedBox(height: 8),
                  // ---- التوجلز ----
                  SwitchListTile(
                    title: PlainText('وضع التركيز', style: _labelStyle(colors)),
                    subtitle: const PlainText(
                      'يخفي الأزرار والأشرطة — ضغطة على الصفحة ترجعهم',
                      style: TextStyle(fontFamily: 'NotoKufiArabic'),
                    ),
                    value: store.focusMode,
                    activeColor: colors.primary,
                    onChanged: (v) => store.focusMode = v,
                  ),
                  SwitchListTile(
                    title:
                        PlainText('الشاشة تفضل صاحية', style: _labelStyle(colors)),
                    subtitle: const PlainText(
                      'تمنع قفل الشاشة أثناء القراءة',
                      style: TextStyle(fontFamily: 'NotoKufiArabic'),
                    ),
                    value: store.wakeLock,
                    activeColor: colors.primary,
                    onChanged: (v) => store.wakeLock = v,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Expanded(child: SizedBox()),
                      TextButton(
                        onPressed: () => store.direction =
                            store.isRtl ? 'ltr' : 'rtl',
                        child: Text(
                          store.isRtl
                              ? 'اتجاه النص: عربي'
                              : 'اتجاه النص: لاتيني',
                          style: TextStyle(
                            fontFamily: 'NotoKufiArabic',
                            color: colors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  TextStyle _labelStyle(QareeColors colors) => TextStyle(
        fontFamily: 'NotoKufiArabic',
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: colors.text,
      );

  Widget _fontButton(
    BuildContext context,
    String label,
    double size,
    QareeColors colors, {
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: colors.line),
          borderRadius: BorderRadius.circular(12),
          color: colors.card,
        ),
        child: PlainText(
          label,
          style: TextStyle(
            fontFamily: 'NotoKufiArabic',
            fontSize: size,
            fontWeight: FontWeight.bold,
            color: colors.text,
          ),
        ),
      ),
    );
  }
}
