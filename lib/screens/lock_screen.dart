// شاشة قفل التطبيق برقم سري — بديل مضمون لما الجهاز مايدعمش البصمة،
// ومن غير أي مكتبة native (فمفيش مخاطر بناء).
import 'package:flutter/material.dart';

import '../app_reset.dart';
import '../store.dart';
import '../theme.dart';

class LockScreen extends StatefulWidget {
  final AppStore store;
  final VoidCallback onUnlocked;
  const LockScreen({
    super.key,
    required this.store,
    required this.onUnlocked,
  });

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _pin = '';
  String? _error;
  bool _busy = false;

  Future<void> _tap(String d) async {
    if (_busy) return;
    setState(() {
      _error = null;
      if (_pin.length < 6) _pin += d;
    });
    if (_pin.length >= 4 && widget.store.checkLockPin(_pin)) {
      setState(() => _busy = true);
      widget.onUnlocked();
      return;
    }
    // لو الرقم غلط ومفيش مجال يطول أكتر، نقول له.
    if (_pin.length >= 6 && !widget.store.checkLockPin(_pin)) {
      setState(() {
        _error = 'الرقم غلط — جرّب تاني';
        _pin = '';
      });
    }
  }

  void _back() => setState(() {
        if (_pin.isNotEmpty) {
          _pin = _pin.substring(0, _pin.length - 1);
        }
        _error = null;
      });

  Future<void> _confirm() async {
    if (widget.store.checkLockPin(_pin)) {
      widget.onUnlocked();
    } else {
      setState(() {
        _error = 'الرقم غلط — جرّب تاني';
        _pin = '';
      });
    }
  }

  Future<void> _forgot() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نسيت الرقم؟',
            style: TextStyle(fontFamily: 'NotoKufiArabic')),
        content: const Text(
          'مفيش طريقة لاستعادة الرقم. الطريقة الوحيدة إنك تمسح بيانات '
          'التطبيق (الكتب والعلامات والإعدادات) وتبدأ من جديد.',
          style: TextStyle(fontFamily: 'NotoKufiArabic'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء',
                style: TextStyle(fontFamily: 'NotoKufiArabic')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('امسح البيانات',
                style: TextStyle(
                    fontFamily: 'NotoKufiArabic', color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.store.clearAll();
    hardResetApp();
    widget.onUnlocked();
  }

  @override
  Widget build(BuildContext context) {
    final colors = QareeColors.of(AppThemeLabel.fromKey(widget.store.themeKey));
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 44, color: colors.primary),
              const SizedBox(height: 10),
              Text('قارئ كتب مقفول',
                  style: TextStyle(
                      fontFamily: 'NotoKufiArabic',
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: colors.text)),
              const SizedBox(height: 6),
              Text('اكتب الرقم السري',
                  style: TextStyle(
                      fontFamily: 'NotoKufiArabic', color: colors.muted)),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _pin.length.clamp(0, 6),
                  (i) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 28,
                child: _error == null
                    ? null
                    : Center(
                        child: Text(_error!,
                            style: const TextStyle(
                                fontFamily: 'NotoKufiArabic',
                                color: Colors.red)),
                      ),
              ),
              _keypad(colors),
              TextButton(
                onPressed: _forgot,
                child: Text('نسيت الرقم؟',
                    style: TextStyle(
                        fontFamily: 'NotoKufiArabic', color: colors.muted)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _keypad(QareeColors colors) {
    Widget key(String label, {VoidCallback? onTap, IconData? icon}) => Padding(
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            width: 74,
            height: 58,
            child: OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: colors.line),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: icon != null
                  ? Icon(icon, color: colors.text)
                  : Text(label,
                      style: TextStyle(
                          fontFamily: 'NotoKufiArabic',
                          fontSize: 20,
                          color: colors.text)),
            ),
          ),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in [
          ['١', '٢', '٣'],
          ['٤', '٥', '٦'],
          ['٧', '٨', '٩'],
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: row
                .map((d) => key(d,
                    onTap: () => _tap(arDigitsToLatin(d).toString())))
                .toList(),
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            key('', icon: Icons.backspace_outlined, onTap: _back),
            key('٠', onTap: () => _tap('0')),
            key('', icon: Icons.check, onTap: _confirm),
          ],
        ),
      ],
    );
  }
}

/// تحويل رقم عربي-هندي (٠..٩) لرقم لاتيني.
int arDigitsToLatin(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  final i = ar.indexOf(s);
  return i >= 0 ? i : int.tryParse(s) ?? 0;
}
