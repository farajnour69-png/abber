import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'sign_image.dart';

/// صورة الإشارة لكل حرف: `assets/images/signs/letter_<id>.svg|png` (نفس صور الدروس)
String signKeyImage(String id) => signImageBase(id);

/// (الحرف اللي بينكتب، id الصورة) بنفس ترتيب التصميم
const _row1 = [
  ('ض', 'dad'), ('ص', 'sad'), ('ث', 'tha'), ('ق', 'qaf'), ('ف', 'fa'), ('غ', 'ghain'),
  ('ع', 'ain'), ('ه', 'heh'), ('خ', 'kha'), ('ح', 'hha'), ('ج', 'jim'),
];
const _row2 = [
  ('ش', 'shin'), ('س', 'sin'), ('ي', 'ya'), ('ب', 'ba'), ('ل', 'lam'), ('ا', 'alif'),
  ('ت', 'ta'), ('ن', 'nun'), ('م', 'mim'), ('ك', 'kaf'),
];
const _row3 = [
  ('ظ', 'dha'), ('ط', 'tta'), ('ذ', 'dhal'), ('د', 'dal'), ('ز', 'zay'), ('ر', 'ra'), ('و', 'waw'),
];
const _digits = ['١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩', '٠'];

/// كيبورد لغة الإشارة الفلسطينية: كل مفتاح عليه صورة اليد والحرف.
/// الطفل بيكتب بالإشارات، والرسالة بتوصل للأخصائي "Sent with signs".
class SignKeyboard extends StatefulWidget {
  const SignKeyboard({
    super.key,
    required this.onText,
    required this.onBackspace,
    required this.onSubmit,
    this.onEmoji,
    this.onSwitchKeyboard,
  });

  /// حرف/مسافة/نقطة/رقم انكتب
  final ValueChanged<String> onText;
  final VoidCallback onBackspace;

  /// زر الإرسال (→|)
  final VoidCallback onSubmit;

  /// ☺ (null = بيكتب فاصلة)
  final VoidCallback? onEmoji;

  /// 🌐 كيبورد الجهاز العادي (null = مخفي)
  final VoidCallback? onSwitchKeyboard;

  static const background = Color(0xFFD4D6DB);
  static const _grey = Color(0xFFADB3BC);

  @override
  State<SignKeyboard> createState() => _SignKeyboardState();
}

class _SignKeyboardState extends State<SignKeyboard> {
  bool _numbers = false;

  Widget _key({
    required Widget child,
    required String label,
    required VoidCallback onTap,
    double flex = 1,
    Color color = Colors.white,
  }) =>
      Expanded(
        flex: (flex * 10).round(),
        child: Padding(
          padding: const EdgeInsets.all(2.5),
          child: Semantics(
            button: true,
            label: label,
            excludeSemantics: true,
            child: Material(
              color: color,
              borderRadius: BorderRadius.circular(8),
              elevation: 1,
              shadowColor: Colors.black38,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onTap,
                child: child,
              ),
            ),
          ),
        ),
      );

  Widget _letter((String, String) k) => _key(
        label: 'حرف ${k.$1}',
        onTap: () => widget.onText(k.$1),
        child: Stack(
          children: [
            Positioned(
              top: 2,
              right: 5,
              child: Text(k.$1,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.black)),
            ),
            Positioned.fill(
              top: 14,
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: SignAssetImage(
                  signKeyImage(k.$2),
                  // لسا ما في صورة: الحرف كبير
                  fallback: Center(
                    child: FittedBox(
                      child: Text(k.$1,
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _icon(IconData icon) => Center(child: Icon(icon, color: const Color(0xFF1B2440)));

  Widget _row(List<Widget> keys, {double side = 0, double height = 66}) => SizedBox(
        height: height,
        child: Row(
          children: [
            if (side > 0) Spacer(flex: (side * 10).round()),
            ...keys,
            if (side > 0) Spacer(flex: (side * 10).round()),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final backspace = _key(
      label: 'حذف',
      onTap: widget.onBackspace,
      flex: 1.5,
      color: SignKeyboard._grey,
      child: _icon(Icons.backspace_outlined),
    );
    final bottom = SizedBox(
      height: 52,
      child: Row(
        children: [
          _key(
            label: _numbers ? 'الحروف' : 'الأرقام',
            onTap: () => setState(() => _numbers = !_numbers),
            flex: 1.5,
            color: SignKeyboard._grey,
            child: Center(
              child: Text(_numbers ? 'أ ب ت' : '١٢٣',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1B2440))),
            ),
          ),
          _key(
            label: widget.onEmoji == null ? 'فاصلة' : 'رموز تعبيرية',
            onTap: widget.onEmoji ?? () => widget.onText('،'),
            color: SignKeyboard._grey,
            child: Center(
              child: Text(widget.onEmoji == null ? '،' : '☺\n،',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, height: 1.1, color: Color(0xFF1B2440))),
            ),
          ),
          if (widget.onSwitchKeyboard != null)
            _key(
              label: 'كيبورد الجهاز',
              onTap: widget.onSwitchKeyboard!,
              color: SignKeyboard._grey,
              child: _icon(Icons.language_rounded),
            ),
          _key(
            label: 'مسافة',
            onTap: () => widget.onText(' '),
            flex: 4.5,
            color: SignKeyboard._grey,
            child: const Center(
              child: Text('مسافة', style: TextStyle(fontSize: 16, color: Color(0xFF1B2440))),
            ),
          ),
          _key(
            label: 'نقطة',
            onTap: () => widget.onText('.'),
            color: SignKeyboard._grey,
            child: const Center(
              child: Text('.', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1B2440))),
            ),
          ),
          _key(
            label: 'إرسال',
            onTap: widget.onSubmit,
            flex: 1.5,
            color: SignKeyboard._grey,
            child: _icon(Icons.keyboard_tab_rounded),
          ),
        ],
      ),
    );

    return Container(
      color: SignKeyboard.background,
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _numbers
              ? [
                  _row([
                    for (final d in _digits.take(5))
                      _key(label: d, onTap: () => widget.onText(d), child: Center(child: Text(d, style: const TextStyle(fontSize: 22)))),
                  ]),
                  _row([
                    for (final d in _digits.skip(5))
                      _key(label: d, onTap: () => widget.onText(d), child: Center(child: Text(d, style: const TextStyle(fontSize: 22)))),
                  ]),
                  _row([
                    for (final p in const ['؟', '!', '،', '-'])
                      _key(label: p, onTap: () => widget.onText(p), child: Center(child: Text(p, style: const TextStyle(fontSize: 22)))),
                    backspace,
                  ]),
                  bottom,
                ]
              : [
                  _row([for (final k in _row1) _letter(k)]),
                  _row([for (final k in _row2) _letter(k)], side: 0.5),
                  _row([
                    const Spacer(flex: 15),
                    for (final k in _row3) _letter(k),
                    const Spacer(flex: 5),
                    backspace,
                  ]),
                  bottom,
                ],
        ),
      ),
    );
  }
}
