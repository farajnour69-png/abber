import 'package:flutter/material.dart';

import '../../models/care_plan_data.dart' show arabicWeekdays;
import '../../theme/app_colors.dart';
import '../../widgets/abber_button.dart';

export '../../widgets/abber_button.dart';

/// أسماء الأشهر بشاشات الأدمن (زي الفيجما: نوفمبر)
const aMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

// ===================================================================
// عناصر مشتركة لشاشات الأدمن (Figma: Admin · UI عربي)
// ===================================================================

const aBg = AppColors.background;
const aTeal = AppColors.primary;
const aTealDark = AppColors.primaryDarkHover;
const aText = AppColors.textDark;
const aMuted = AppColors.neutralDark;
const aBorder = AppColors.neutralLightActive;

const aTitle = TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: aText, height: 1.5);
const aBody = TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: aText, height: 1.4);
const aSmall = TextStyle(fontSize: 12, color: aMuted, height: 1.5);

// ----- التواريخ -----

/// "28 أغسطس 2026"
String aDate(DateTime? d) => d == null ? '—' : '${d.day} ${aMonths[d.month - 1]} ${d.year}';

/// "4:12 م"
String aClock(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'ص' : 'م'}';
}

/// "اليوم · 4:12 م" / "أمس" / "14 نوفمبر 2026"
String aWhen(DateTime? d) {
  if (d == null) return '—';
  final now = DateTime.now();
  final day = DateTime(d.year, d.month, d.day);
  final today = DateTime(now.year, now.month, now.day);
  if (day == today) return 'اليوم · ${aClock(d)}';
  if (day == today.subtract(const Duration(days: 1))) return 'أمس · ${aClock(d)}';
  return aDate(d);
}

/// "قبل 5 دقائق" / "قبل ساعة" / "أمس" ...
String aAgo(DateTime? d) {
  if (d == null) return '';
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'الآن';
  if (diff.inMinutes < 60) return diff.inMinutes == 1 ? 'قبل دقيقة' : 'قبل ${diff.inMinutes} دقائق';
  if (diff.inHours < 24) return diff.inHours == 1 ? 'قبل ساعة' : 'قبل ${diff.inHours} ساعات';
  if (diff.inDays == 1) return 'أمس';
  if (diff.inDays < 7) return 'قبل ${diff.inDays} أيام';
  return aDate(d);
}

/// "الخميس 19 نوفمبر · 4:00 م"
String aSessionTime(DateTime d) =>
    '${arabicWeekdays[d.weekday - 1]} ${d.day} ${aMonths[d.month - 1]} · ${aClock(d)}';

/// "$120" / "$59.40"
String aMoney(num v) => v == v.roundToDouble() ? '\$${v.toInt()}' : '\$${v.toStringAsFixed(2)}';

/// "طفل واحد" / "طفلين" / "3 أطفال" / "12 طفل"
String aChildren(int n) => switch (n) {
      0 => 'بلا أطفال',
      1 => 'طفل واحد',
      2 => 'طفلين',
      < 11 => '$n أطفال',
      _ => '$n طفل',
    };

// ----- البطاقات -----

class ACard extends StatelessWidget {
  const ACard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => Material(
        color: color ?? AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        elevation: 0,
        shadowColor: Colors.black12,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 2, offset: Offset(0, 1))],
            ),
            child: child,
          ),
        ),
      );
}

/// رأس قسم: العنوان (+ أيقونة) يمين، وإشي اختياري يسار
class ASectionHeader extends StatelessWidget {
  const ASectionHeader(this.title, {super.key, this.icon, this.iconColor, this.trailing, this.subtitle});
  final String title;
  final IconData? icon;
  final Color? iconColor;
  final Widget? trailing;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: iconColor ?? aTeal),
                const SizedBox(width: 6),
              ],
              Expanded(child: Text(title, style: aTitle)),
              ?trailing,
            ],
          ),
          if (subtitle != null) Text(subtitle!, style: aSmall),
        ],
      );
}

/// «عرض الكل ←»
class ALink extends StatelessWidget {
  const ALink(this.label, {super.key, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: aTeal)),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_back_rounded, size: 16, color: aTeal),
          ]),
        ),
      );
}

/// بطاقة رقم (الأطفال 312 ...)
class AStat extends StatelessWidget {
  const AStat({super.key, required this.icon, required this.value, required this.label, required this.tint, required this.fg});
  final IconData icon;
  final String value, label;
  final Color tint, fg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: aBorder),
        ),
        child: Column(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 20, color: fg),
          ),
          const SizedBox(height: 8),
          FittedBox(child: Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: aText))),
          Text(label, style: aSmall, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      );
}

/// صف من بطاقتين
class APair extends StatelessWidget {
  const APair(this.a, this.b, {super.key});
  final Widget a, b;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: a),
          const SizedBox(width: 12),
          Expanded(child: b),
        ]),
      );
}

/// أيقونة بمربع ملوّن
class ATile extends StatelessWidget {
  const ATile(this.icon, {super.key, required this.tint, required this.fg, this.size = 40});
  final IconData icon;
  final Color tint, fg;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: size * 0.48, color: fg),
      );
}

/// الحرف الأول من الاسم بدائرة (بلون حسب الاسم)
class ALetter extends StatelessWidget {
  const ALetter(this.name, {super.key, this.size = 48});
  final String name;
  final double size;

  static const _palette = [
    (AppColors.primaryLightHover, AppColors.primaryDarkHover),
    (AppColors.secondaryLight, AppColors.secondary),
    (AppColors.warningLight, AppColors.warningDarker),
    (AppColors.errorLight, AppColors.errorDark),
    (AppColors.successLight, AppColors.successDark),
  ];

  @override
  Widget build(BuildContext context) {
    var clean = name.trim();
    for (final p in ['د. ', 'أ. ']) {
      if (clean.startsWith(p)) clean = clean.substring(p.length);
    }
    final letter = clean.isEmpty ? '؟' : String.fromCharCode(clean.runes.first);
    final c = _palette[clean.isEmpty ? 0 : clean.runes.first % _palette.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.$1, shape: BoxShape.circle),
      child: Text(letter, style: TextStyle(fontSize: size * 0.38, fontWeight: FontWeight.w700, color: c.$2)),
    );
  }
}

/// شارة حالة (فعّال، بانتظار المراجعة، فشل الدفع ...)
enum ATone { teal, purple, warning, error, success, neutral }

(Color, Color) toneColors(ATone t) => switch (t) {
      ATone.teal => (AppColors.primaryLightHover, AppColors.primaryDarkHover),
      ATone.purple => (AppColors.secondaryLight, AppColors.secondary),
      ATone.warning => (AppColors.warningLight, AppColors.warningDarker),
      ATone.error => (AppColors.errorLight, AppColors.errorDark),
      ATone.success => (AppColors.successLight, AppColors.successDark),
      ATone.neutral => (AppColors.neutralLight, AppColors.neutralDarkActive),
    };

class APill extends StatelessWidget {
  const APill(this.text, {super.key, this.tone = ATone.teal, this.solid = false});
  final String text;
  final ATone tone;

  /// خلفية قوية ونص أبيض (عدّاد «3»، «عاجل»)
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final c = toneColors(tone);
    final strong = switch (tone) {
      ATone.teal => AppColors.primary,
      ATone.purple => AppColors.secondary,
      ATone.warning => AppColors.warning,
      ATone.error => AppColors.error,
      ATone.success => AppColors.success,
      ATone.neutral => AppColors.neutral,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: solid ? strong : c.$1, borderRadius: BorderRadius.circular(999)),
      child: Text(text,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.5,
              color: solid ? (tone == ATone.warning ? AppColors.warningDarker : Colors.white) : c.$2)),
    );
  }
}

// ----- التبويبات والفلاتر -----

/// تبويبات بشكل كبسولة (أولياء الأمور / الأطفال / الأخصائيين)
class ASegments extends StatelessWidget {
  const ASegments({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: aBorder)),
        child: Row(children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: i == index ? aTeal : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(labels[i],
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                              color: i == index ? Colors.white : aMuted)),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );
}

/// فلتر: (الاسم، العدد، لون النقطة)
typedef AFilter = ({String label, int? count, Color? dot});

/// فلاتر أفقية بتسحب (الكل (248) · عندهم أخصائي (180) ...)
class AFilters extends StatelessWidget {
  const AFilters({super.key, required this.filters, required this.index, required this.onChanged});
  final List<AFilter> filters;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: filters.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final f = filters[i];
            final on = i == index;
            return Semantics(
              button: true,
              selected: on,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => onChanged(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: on ? aTeal : AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: on ? aTeal : aBorder),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (f.dot != null && !on) ...[
                      Container(width: 6, height: 6, decoration: BoxDecoration(color: f.dot, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                    ],
                    Text(f.count == null ? f.label : '${f.label} (${f.count})',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                            color: on ? Colors.white : aText)),
                  ]),
                ),
              ),
            );
          },
        ),
      );
}

class ASearch extends StatelessWidget {
  const ASearch({super.key, required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextField(
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 13, color: aMuted),
          prefixIcon: const Icon(Icons.search_rounded, color: aMuted),
          isDense: true,
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: aBorder)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: aBorder)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: aTeal)),
        ),
      );
}

// ----- الصفوف -----

/// صف «تسمية ... القيمة» (الإيميل، الجوال، رقم الطلب ...)
class AInfoRow extends StatelessWidget {
  const AInfoRow(this.label, this.value, {super.key, this.icon, this.valueColor, this.trailing});
  final String label, value;
  final IconData? icon;
  final Color? valueColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          if (icon != null) ...[Icon(icon, size: 18, color: aMuted), const SizedBox(width: 8)],
          Text(label, style: const TextStyle(fontSize: 13, color: aMuted)),
          const SizedBox(width: 12),
          Expanded(
            child: trailing ??
                Text(value,
                    textAlign: TextAlign.end,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: valueColor ?? aText)),
          ),
        ]),
      );
}

/// صف قائمة: أيقونة/صورة، عنوان ووصف، وإشي على الطرف التاني
class ARow extends StatelessWidget {
  const ARow({super.key, required this.leading, required this.title, this.subtitle, this.trailing, this.onTap, this.chevron = false});
  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool chevron;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: aBody),
                if (subtitle != null && subtitle!.isNotEmpty) Text(subtitle!, style: aSmall),
              ]),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            if (chevron) const Icon(Icons.chevron_left_rounded, color: aMuted),
          ]),
        ),
      );
}

/// قائمة صفوف بفواصل
class ADivided extends StatelessWidget {
  const ADivided(this.children, {super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: aBorder),
          children[i],
        ],
      ]);
}

// ----- الأزرار -----

class APrimaryButton extends StatelessWidget {
  const APrimaryButton(this.label, {super.key, required this.onPressed, this.busy = false});
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  // Figma الأدمن: الزر الرئيسي Large 56 (r16)
  @override
  Widget build(BuildContext context) =>
      AbberButton(label, onTap: busy ? null : onPressed, busy: busy);
}

class AOutlineButton extends StatelessWidget {
  const AOutlineButton(this.label,
      {super.key, required this.onPressed, this.color, this.size = AbberButtonSize.large});
  final String label;
  final VoidCallback? onPressed;

  /// لون بديل (أحمر للتعطيل). null = ألوان Secondary من الديزاين سيستم.
  final Color? color;
  final AbberButtonSize size;
  @override
  Widget build(BuildContext context) =>
      AbberButton.secondary(label, onTap: onPressed, color: color, size: size);
}

class ADangerText extends StatelessWidget {
  const ADangerText(this.label, {super.key, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  // Figma الأدمن (03.1 / 03.2 / 04.1 / 06.4): زر Secondary Large بإطار ونص أحمر #E55757
  @override
  Widget build(BuildContext context) =>
      AbberButton.secondary(label, onTap: onPressed, color: AppColors.error);
}

// ----- الشاشات -----

/// شاشة فرعية بعنوان وزر رجوع
class APage extends StatelessWidget {
  const APage({super.key, required this.title, required this.children, this.bottom});
  final String title;
  final List<Widget> children;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: aBg,
        appBar: AppBar(
          backgroundColor: aBg,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: aText)),
          leading: IconButton(
            tooltip: 'رجوع',
            icon: const Icon(Icons.chevron_right_rounded, size: 28, color: aText),
            onPressed: () => Navigator.maybePop(context),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            for (final c in children) ...[c, const SizedBox(height: 16)],
            ?bottom,
          ],
        ),
      );
}

/// عنوان التاب (بدون رجوع)
class ATabTitle extends StatelessWidget {
  const ATabTitle(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 16),
        child: Center(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: aText))),
      );
}

/// ملاحظة بخلفية خفيفة وأيقونة ℹ
class ANote extends StatelessWidget {
  const ANote(this.text, {super.key, this.tone = ATone.teal});
  final String text;
  final ATone tone;
  @override
  Widget build(BuildContext context) {
    final c = toneColors(tone);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.$1, borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline_rounded, size: 18, color: c.$2),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: TextStyle(fontSize: 12, height: 1.6, color: c.$2))),
      ]),
    );
  }
}

/// لسا عم يحمّل / فشل / فاضي
class AStateView extends StatelessWidget {
  const AStateView.loading({super.key}) : message = null, onRetry = null;
  const AStateView.error({super.key, this.onRetry}) : message = 'تعذّر تحميل البيانات. تأكد من الاتصال وحاول مرة أخرى.';
  const AStateView.empty(String this.message, {super.key}) : onRetry = null;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Center(
          child: message == null
              ? const CircularProgressIndicator(color: aTeal)
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(message!, textAlign: TextAlign.center, style: aSmall.copyWith(fontSize: 14)),
                  if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('إعادة المحاولة')),
                ]),
        ),
      );
}

void aSnack(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// تأكيد بسطر ملاحظة اختياري/إجباري. null = لغى
Future<String?> aAskNote(BuildContext context,
    {required String title, required String hint, required String confirm, bool required = true, bool danger = false}) {
  final c = TextEditingController();
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(ctx).bottom),
      child: StatefulBuilder(
        builder: (ctx, set) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          TextField(
            controller: c,
            maxLines: 3,
            maxLength: 300,
            onChanged: (_) => set(() {}),
            decoration: InputDecoration(
              hintText: hint,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 8),
          danger
              ? AbberButton(confirm,
                  color: AppColors.error,
                  onTap: required && c.text.trim().isEmpty ? null : () => Navigator.pop(ctx, c.text.trim()))
              : APrimaryButton(confirm,
                  onPressed: required && c.text.trim().isEmpty ? null : () => Navigator.pop(ctx, c.text.trim())),
        ]),
      ),
    ),
  );
}
