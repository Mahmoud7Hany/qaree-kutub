// شاشة الإعدادات: الإصدار الظاهر، الإحصائيات والهدف اليومي،
// تصدير/استيراد نسخة احتياطية JSON، وبيانات التطبيق.
library;

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_reset.dart';
import '../arabic.dart';
import '../save_text_stub.dart'
    if (dart.library.js_interop) '../save_text_web.dart';
import '../store.dart';
import '../widgets/common.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  final AppStore store;
  const SettingsScreen({super.key, required this.store});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppStore get store => widget.store;

  /// إعادة ضبط التطبيق: تأكيد على خطوتين (نص واضح باللي هيتمسح + كتابة
  /// كلمة «امسح»)، وبعدها مسح كل التخزين والكاش والـservice worker.
  Future<void> _resetApp() async {
    const red = Color(0xFFB3261E);
    const ar = TextStyle(fontFamily: 'NotoKufiArabic');
    final step1 = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة ضبط التطبيق؟',
            style: TextStyle(
                fontFamily: 'NotoKufiArabic', fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('هيتمسح نهائياً:',
                  style: TextStyle(
                      fontFamily: 'NotoKufiArabic',
                      fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Text('• كل الكتب اللي ضفتها، بما فيها ملفات PDF', style: ar),
              Text('• كل العلامات والملاحظات', style: ar),
              Text('• الإعدادات: السمة، حجم الخط، شكل الصفحة، سرعة التقليب',
                  style: ar),
              Text('• مواضع القراءة وآخر صفحة وقفت عندها', style: ar),
              Text('• الإحصائيات والهدف اليومي', style: ar),
              SizedBox(height: 10),
              Text('ومش هينفع ترجّع البيانات دي تاني.',
                  style: TextStyle(
                      fontFamily: 'NotoKufiArabic',
                      color: red,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء', style: ar),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('امسح كل حاجة',
                style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    color: red,
                    fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    if (step1 != true || !mounted) return;

    final ctrl = TextEditingController();
    final step2 = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) {
          final ok = ctrl.text.trim() == 'امسح';
          return AlertDialog(
            title: const Text('تأكيد أخير',
                style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('اكتب كلمة «امسح» تحت عشان نأكد إنك عايز تمسح كل حاجة.',
                    style: ar),
                const SizedBox(height: 10),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  onChanged: (_) => setSt(() {}),
                  style: ar,
                  decoration: const InputDecoration(
                    hintText: 'امسح',
                    hintStyle: ar,
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء', style: ar),
              ),
              TextButton(
                onPressed:
                    ok ? () => Navigator.pop(ctx, true) : null,
                child: const Text('امسح نهائياً',
                    style: TextStyle(
                        fontFamily: 'NotoKufiArabic',
                        color: red,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
    if (step2 != true || !mounted) return;
    // مسح فعلي لتخزين التطبيق على كل المنصات (كان على أندرويد مابيمسحش
    // حاجة خالص)، وبعدها على الويب reload من الشبكة كمان.
    await store.clearAll();
    hardResetApp();
    if (!kIsWeb && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('اتمسحت كل بيانات التطبيق',
            style: TextStyle(fontFamily: 'NotoKufiArabic')),
      ));
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  /// تفعيل القفل: رقم ٤ خانات + تأكيده.
  ///
  /// النسخة القديمة كانت بتقفل النافذة وبعدين تتحقق بره، وبتعمل dispose
  /// للكنترولرز فوراً ولسه الـTextField على الشاشة وقت أنيميشن الخروج —
  /// ده كان بيرمي استثناء ويسيب النافذة مفتوحة من غير أي رسالة. دلوقتي
  /// التحقق والحفظ جوه النافذة نفسها، والرسالة بتظهر جواها، ومابنقفلش
  /// النافذة غير لما الرقم يتحفظ فعلاً.
  Future<void> _setPinDialog() async {
    final p1 = TextEditingController();
    final p2 = TextEditingController();
    final err = ValueNotifier<String?>(null);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        Future<void> submit(StateSetter setLocal) async {
          final a = p1.text.trim();
          final b = p2.text.trim();
          if (a.length < 4) {
            setLocal(() => err.value = 'الرقم لازم ٤ خانات على الأقل');
            return;
          }
          if (a != b) {
            setLocal(() => err.value = 'الرقمين مش متطابقين');
            return;
          }
          final ok = await store.setLockPin(a);
          if (!ok) {
            setLocal(() => err.value = 'تعذّر حفظ الرقم — جرّب تاني');
            return;
          }
          if (ctx.mounted) Navigator.of(ctx).pop(true);
        }

        return StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            // scrollable: النافذة بتتحرك لفوق لما الكيبورد يفتح، فالأزرار
            // تفضل ظاهرة وقابلة للضغط.
            scrollable: true,
            title: const Text('رقم سري للتطبيق',
                style: TextStyle(fontFamily: 'NotoKufiArabic')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: p1,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 8,
                  textDirection: TextDirection.rtl,
                  textInputAction: TextInputAction.next,
                  // مفيش عدّاد «6/0» لاتيني — رسالة عربية بدله.
                  buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                  decoration: const InputDecoration(
                      labelText: 'الرقم (٤ خانات على الأقل)',
                      labelStyle: TextStyle(fontFamily: 'NotoKufiArabic')),
                ),
                TextField(
                  controller: p2,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 8,
                  textDirection: TextDirection.rtl,
                  textInputAction: TextInputAction.done,
                  buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
                  onSubmitted: (_) => submit(setLocal),
                  decoration: const InputDecoration(
                      labelText: 'تأكيد الرقم',
                      labelStyle: TextStyle(fontFamily: 'NotoKufiArabic')),
                ),
                ValueListenableBuilder<String?>(
                  valueListenable: err,
                  builder: (_, v, __) => v == null
                      ? const SizedBox(height: 8)
                      : Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(v,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontFamily: 'NotoKufiArabic',
                                  color: Colors.red,
                                  fontSize: 13)),
                        ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('إلغاء',
                    style: TextStyle(fontFamily: 'NotoKufiArabic')),
              ),
              TextButton(
                onPressed: () => submit(setLocal),
                child: const Text('تفعيل',
                    style: TextStyle(fontFamily: 'NotoKufiArabic')),
              ),
            ],
          ),
        );
      },
    );
    // التنظيف بعد ما النافذة تخرج من الشجرة فعلاً.
    Future<void>.delayed(const Duration(seconds: 1), () {
      p1.dispose();
      p2.dispose();
      err.dispose();
    });
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('اتفعّل قفل التطبيق — هيتطلب الرقم في كل فتح',
            style: TextStyle(fontFamily: 'NotoKufiArabic')),
      ));
    }
  }

  /// إيقاف القفل: لازم الرقم الحالي.
  Future<void> _clearPinDialog() async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إيقاف القفل',
            style: TextStyle(fontFamily: 'NotoKufiArabic')),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 8,
          textDirection: TextDirection.rtl,
          buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
          decoration: const InputDecoration(
              labelText: 'الرقم الحالي',
              labelStyle: TextStyle(fontFamily: 'NotoKufiArabic')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء',
                style: TextStyle(fontFamily: 'NotoKufiArabic')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('إيقاف',
                style: TextStyle(fontFamily: 'NotoKufiArabic')),
          ),
        ],
      ),
    );
    final pin = c.text.trim();
    // نفس مشكلة نافذة التفعيل: التنظيف بعد خروج النافذة مش قبلها.
    Future<void>.delayed(const Duration(seconds: 1), c.dispose);
    if (ok != true) return;
    if (!store.checkLockPin(pin)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('الرقم غلط',
            style: TextStyle(fontFamily: 'NotoKufiArabic')),
      ));
      return;
    }
    await store.disableLock();
  }

  Future<void> _export() async {
    debugPrint('export: tap received');
    // أي استثناء جوه التصدير كان بيسيب الزرار ميّت من غير أي رسالة
    // (كونسول: Invalid argument). بنمسكه ونقول السبب بالعربي.
    try {
      await _exportInner();
    } catch (e, st) {
      debugPrint('export failed: $e');
      debugPrint('export stack: $st');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('تعذّر تصدير النسخة الاحتياطية — $e',
            style: const TextStyle(fontFamily: 'NotoKufiArabic')),
      ));
    }
  }

  Future<void> _exportInner() async {
    final json = store.exportJson();
    // على الويب منتقي الملفات مابيدعمش الحفظ، فكان الزر بيقف ساكت من غير
    // أي ملف ولا رسالة. بننزّل الملف مباشرة من المتصفح (Blob + رابط).
    if (kIsWeb) {
      final ok = downloadTextFile('qaree-kutub-backup.json', json,
          mime: 'application/json;charset=utf-8');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          ok
              ? 'اتنزّل ملف النسخة الاحتياطية (JSON)'
              : 'تعذّر تنزيل الملف — جرّب من متصفح تاني',
          style: const TextStyle(fontFamily: 'NotoKufiArabic'),
        ),
      ));
      return;
    }
    // أندرويد/سطح المكتب: حوار حفظ ملف.
    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'حفظ النسخة الاحتياطية',
        fileName: 'qaree-kutub-backup.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: utf8.encode(json),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          path == null
              ? 'اتنسخت النسخة للحافظة — الصقها في ملف نصي'
              : 'اتحفظت النسخة الاحتياطية',
          style: const TextStyle(fontFamily: 'NotoKufiArabic'),
        ),
      ));
      if (path == null) {
        await Clipboard.setData(ClipboardData(text: json));
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: json));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('اتنسخت النسخة الاحتياطية للحافظة',
            style: TextStyle(fontFamily: 'NotoKufiArabic')),
      ));
    }
  }

  Future<void> _import() async {
    FilePickerResult? res;
    try {
      res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('تعذّر فتح ملف النسخة: $e',
            style: const TextStyle(fontFamily: 'NotoKufiArabic')),
      ));
      return;
    }
    if (res == null || res.files.isEmpty || res.files.first.bytes == null) {
      // المستخدم قفل الحوار — رسالة قصيرة بدل السكوت.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('مفيش ملف اتختار',
            style: TextStyle(fontFamily: 'NotoKufiArabic')),
      ));
      return;
    }
    final raw = res.files.first.bytes!;
    if (raw.length > AppStore.maxBackupBytes) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'ملف النسخة أكبر من الحد المسموح (٢٠ ميجا) — قسّمه أو استورد كتب أقل.',
            style: TextStyle(fontFamily: 'NotoKufiArabic')),
      ));
      return;
    }
    try {
      final (books, marks) = await store.importJson(
        utf8.decode(res.files.first.bytes!),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          _importSummary(books, marks),
          style: const TextStyle(fontFamily: 'NotoKufiArabic'),
        ),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('ملف النسخة غير صالح: $e',
            style: const TextStyle(fontFamily: 'NotoKufiArabic')),
      ));
    }
  }

  Future<void> _importFromClipboard() async {
    // قراءة الحافظة ممكن ترمي (صلاحية مرفوضة/متصفح قديم) — قبل كده كان
    // الاستثناء بيهرب والزر يبقى ساكت تماماً.
    String text = '';
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      text = data?.text ?? '';
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            'المتصفح رفض قراءة الحافظة — استخدم «استيراد نسخة احتياطية» من ملف',
            style: const TextStyle(fontFamily: 'NotoKufiArabic')),
      ));
      return;
    }
    if (text.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('الحافظة فاضية',
            style: TextStyle(fontFamily: 'NotoKufiArabic')),
      ));
      return;
    }
    try {
      final (books, marks) = await store.importJson(text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          _importSummary(books, marks),
          style: const TextStyle(fontFamily: 'NotoKufiArabic'),
        ),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('نص الحافظة مش نسخة صالحة: $e',
            style: const TextStyle(fontFamily: 'NotoKufiArabic')),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = QareeColors.of(AppThemeLabel.fromKey(store.themeKey));
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final minutes = store.todayMinutes();
        final pages = store.todayPages();
        final streak = store.streakDays();
        final goal = store.dailyGoalMinutes;
        final goalDone = goal > 0 ? (minutes / goal).clamp(0.0, 1.0) : 0.0;
        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            backgroundColor: colors.background,
            title: const Text('الإعدادات',
                style: TextStyle(
                    fontFamily: 'NotoKufiArabic',
                    fontWeight: FontWeight.bold)),
          ),
          // SingleChildScrollView + Column مش ListView: قائمة السكرول كانت
          // بترمي ArgumentError («Invalid argument: 149.75») على ضغطة جوه
          // صف التصدير، وضغطات تانية كانت بتضيع. سكرول واحد بعمود بيلغي
          // حسابات السلايفرز اللي كانت بتوقع الأرقام دي.
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              _sectionTitle(colors, 'إحصائيات القراءة'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _stat(colors, 'دقائق اليوم',
                              arDigits(minutes.round())),
                          _stat(colors, 'صفحات اليوم', arDigits(pages)),
                          _stat(colors, 'سلسلة الأيام',
                              '${arDigits(streak)} يوم'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('الهدف اليومي',
                              style: TextStyle(
                                  fontFamily: 'NotoKufiArabic',
                                  color: colors.text)),
                          Text(
                            '${arDigits(minutes.round())} من ${arDigits(goal)} دقيقة',
                            style: TextStyle(
                                fontFamily: 'NotoKufiArabic',
                                color: colors.primary,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: goalDone,
                          minHeight: 8,
                          backgroundColor: colors.line,
                          valueColor: AlwaysStoppedAnimation(colors.primary),
                        ),
                      ),
                      Slider(
                        value: goal.toDouble(),
                        min: 5,
                        max: 120,
                        divisions: 23,
                        activeColor: colors.primary,
                        label: '${arDigits(goal)} دقيقة',
                        onChanged: (v) =>
                            store.dailyGoalMinutes = v.round(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _sectionTitle(colors, 'المظهر'),
              Card(
                child: Column(
                  children: [
                    ...AppTheme.values.map(
                      (t) => RadioListTile<String>(
                        title: Text(t.label,
                            style: const TextStyle(
                                fontFamily: 'NotoKufiArabic')),
                        value: t.key,
                        groupValue: store.themeKey,
                        activeColor: colors.primary,
                        onChanged: (v) =>
                            store.themeKey = v ?? 'day',
                      ),
                    ),
                    SwitchListTile(
                      title: const PlainText('قفل التطبيق برقم سري',
                          style: TextStyle(fontFamily: 'NotoKufiArabic')),
                      subtitle: const PlainText(
                          'يطلب الرقم كل ما تفتح التطبيق. البصمة محتاجة دعم من النظام وبتتضاف لاحقًا.',
                          style: TextStyle(
                              fontFamily: 'NotoKufiArabic', fontSize: 12)),
                      value: store.lockEnabled,
                      activeColor: colors.primary,
                      onChanged: (v) async {
                        if (v) {
                          await _setPinDialog();
                        } else {
                          await _clearPinDialog();
                        }
                      },
                    ),
                    SwitchListTile(
                      title: const PlainText('اتجاه التقليب عربي (يمين ← شمال)',
                          style: TextStyle(fontFamily: 'NotoKufiArabic')),
                      value: store.flipFromRight,
                      activeColor: colors.primary,
                      onChanged: (v) =>
                          store.flipDirection = v ? 'rtl' : 'ltr',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _sectionTitle(colors, 'النسخ الاحتياطي'),
              // توضيح الفرق: النسخة الاحتياطية للاستيراد، وملف الملاحظات
              // النصي للقراءة والمشاركة — كان الاتنين بيتلخبطوا.
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                child: IgnorePointer(
                  child: Text(
                    'النسخة الاحتياطية للاستيراد (JSON) — للقراءة والمشاركة '
                    'صدّر الملاحظات من شاشة العلامات (TXT).',
                    style: TextStyle(
                        fontFamily: 'NotoKufiArabic',
                        fontSize: 12,
                        color: colors.muted),
                  ),
                ),
              ),
              Card(
                child: Column(
                  children: [
                    // الضغطة على سطر العنوان بالظبط كانت بتضيع وترمي
                    // ArgumentError من مسار الـhit-test. الغلاف ده بيخلي
                    // مستطيل الصف كله هدف واحد للضغط.
                    ListTile(
                      leading: Icon(Icons.upload, color: colors.primary),
                      title: const IgnorePointer(
                        child: Text('تصدير نسخة احتياطية (JSON)',
                            style:
                                TextStyle(fontFamily: 'NotoKufiArabic')),
                      ),
                      subtitle: const IgnorePointer(
                        child: Text('كل الكتب والعلامات والتقدم والإعدادات',
                            style:
                                TextStyle(fontFamily: 'NotoKufiArabic')),
                      ),
                      onTap: _export,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.download, color: colors.primary),
                      title: const IgnorePointer(
                        child: Text('استيراد نسخة احتياطية',
                            style:
                                TextStyle(fontFamily: 'NotoKufiArabic')),
                      ),
                      subtitle: const IgnorePointer(
                        child: Text('من ملف JSON',
                            style:
                                TextStyle(fontFamily: 'NotoKufiArabic')),
                      ),
                      onTap: _import,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.paste, color: colors.primary),
                      title: const IgnorePointer(
                        child: Text('استيراد من الحافظة',
                            style:
                                TextStyle(fontFamily: 'NotoKufiArabic')),
                      ),
                      onTap: _importFromClipboard,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _sectionTitle(colors, 'إعادة الضبط'),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.restart_alt,
                      color: Color(0xFFB3261E)),
                  title: const Text('إعادة ضبط التطبيق',
                      style: TextStyle(
                          fontFamily: 'NotoKufiArabic',
                          color: Color(0xFFB3261E),
                          fontWeight: FontWeight.bold)),
                  subtitle: const Text(
                      'يمسح كل الكتب والعلامات والإعدادات ويرجع التطبيق من الأول',
                      style: TextStyle(fontFamily: 'NotoKufiArabic')),
                  onTap: _resetApp,
                ),
              ),
              const SizedBox(height: 16),
              _sectionTitle(colors, 'عن التطبيق'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.menu_book_rounded, size: 32),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('قارئ كتب',
                                  style: TextStyle(
                                      fontFamily: 'NotoKufiArabic',
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold)),
                              Text('الإصدار ${AppStore.version}',
                                  style: TextStyle(
                                      fontFamily: 'NotoKufiArabic',
                                      color: colors.muted)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'تطبيق قراءة عربي يعمل أوفلاين بالكامل: كل الكتب والتقدم والعلامات محفوظة على جهازك فقط — بلا سيرفر ولا حساب.',
                        style: TextStyle(
                          fontFamily: 'NotoKufiArabic',
                          color: colors.muted,
                          height: 1.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionTitle(QareeColors colors, String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: IgnorePointer(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'NotoKufiArabic',
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: colors.text,
            ),
          ),
        ),
      );

  Widget _stat(QareeColors colors, String label, String value) => Column(
        children: [
          PlainText(
            value,
            style: TextStyle(
              fontFamily: 'NotoKufiArabic',
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: colors.primary,
            ),
          ),
          PlainText(
            label,
            style: TextStyle(
              fontFamily: 'NotoKufiArabic',
              color: colors.muted,
              fontSize: 12,
            ),
          ),
        ],
      );
}

// صياغة عربية سليمة لعدّ الاستيراد: «كتاب واحد»، «كتابين»، «٣ كتب»،
// وبدل «٠ علامات» بنقول «ولا علامة».
String _importSummary(int books, int marks) {
  String booksPhrase;
  if (books == 1) {
    booksPhrase = 'كتاب واحد';
  } else if (books == 2) {
    booksPhrase = 'كتابين';
  } else if (books <= 10) {
    booksPhrase = '${arDigits(books)} كتب';
  } else {
    booksPhrase = '${arDigits(books)} كتاب';
  }
  if (marks <= 0) return 'تم الاستيراد: $booksPhrase ولا علامة';
  String marksPhrase;
  if (marks == 1) {
    marksPhrase = 'علامة واحدة';
  } else if (marks == 2) {
    marksPhrase = 'علامتين';
  } else if (marks <= 10) {
    marksPhrase = '${arDigits(marks)} علامات';
  } else {
    marksPhrase = '${arDigits(marks)} علامة';
  }
  return 'تم الاستيراد: $booksPhrase و$marksPhrase';
}
