import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'admin_theme.dart';

// ===================================================================
// قطع لوحة الإدارة المشتركة (من مكوّنات الفيجما: Admin Components / Admin Icons)
// ===================================================================

/// أيقونة من assets/admin/icons (نفس الأيقونة بالفيجما، وبنلوّنها حسب الحالة)
class AdminIcon extends StatelessWidget {
  const AdminIcon(this.name, {super.key, this.size = 20, this.color});
  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        'assets/admin/icons/$name.svg',
        width: size,
        height: size,
        colorFilter: color == null ? null : ColorFilter.mode(color!, BlendMode.srcIn),
      );
}

/// شعار عبّر (نفس شعار التطبيق: assets/icon/logo.svg)
class AdminLogo extends StatelessWidget {
  const AdminLogo({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset('assets/icon/logo.svg', width: size, height: size, semanticsLabel: 'عبّر');
}

/// عنصر بالقائمة الجانبية
typedef AdminNavItem = ({String label, String icon});

const adminNav = <AdminNavItem>[
  (label: 'نظرة عامة', icon: 'grid'),
  (label: 'أولياء الأمور', icon: 'users'),
  (label: 'الأطفال', icon: 'smile'),
  (label: 'الأخصائيين', icon: 'usercheck'),
  (label: 'طلبات الانضمام', icon: 'inbox'),
  (label: 'طلبات حماية الطفل', icon: 'shield'),
  (label: 'الاشتراكات', icon: 'card'),
  (label: 'التقارير', icon: 'chart'),
];

/// Sidebar (264px): الشعار، الأقسام (مع عدّاد)، الإعدادات وتسجيل الخروج تحت
class AdminSidebar extends StatelessWidget {
  const AdminSidebar({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.onSettings,
    required this.onSignOut,
    this.counts = const {},
    this.settingsSelected = false,
  });

  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onSettings, onSignOut;
  final bool settingsSelected;

  /// رقم أحمر جنب القسم (فهرس القسم ← العدد)
  final Map<int, int> counts;

  Widget _item(String label, String icon, {required bool active, required VoidCallback onTap, int count = 0, Color? color}) =>
      Material(
        color: active ? AdminColors.primarySoft : Colors.transparent,
        borderRadius: BorderRadius.circular(AdminRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AdminRadius.md),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                AdminIcon(icon, color: color ?? (active ? AdminColors.primary : AdminColors.navIcon)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(label,
                      style: active
                          ? AdminText.label14Bold.copyWith(color: AdminColors.primaryStrong)
                          : AdminText.label14.copyWith(color: color ?? AdminColors.textSecondary)),
                ),
                if (count > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                    decoration: BoxDecoration(color: AdminColors.error, borderRadius: BorderRadius.circular(999)),
                    child: Text('$count', style: AdminText.caption11Bold.copyWith(color: AdminColors.onBrand)),
                  ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Container(
        width: 264,
        decoration: const BoxDecoration(
          color: AdminColors.surface,
          border: BorderDirectional(end: BorderSide(color: AdminColors.border)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 8, bottom: 24),
              child: Row(
                children: [
                  const AdminLogo(size: 44),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('عبّر', style: AdminText.title22.copyWith(color: AdminColors.primary)),
                      Text('لوحة الأدمن', style: AdminText.caption11),
                    ],
                  ),
                ],
              ),
            ),
            for (var i = 0; i < adminNav.length; i++) ...[
              _item(adminNav[i].label, adminNav[i].icon,
                  active: !settingsSelected && selected == i, onTap: () => onSelect(i), count: counts[i] ?? 0),
              const SizedBox(height: 8),
            ],
            const Spacer(),
            _item('الإعدادات', 'sliders', active: settingsSelected, onTap: onSettings),
            const SizedBox(height: 8),
            _item('تسجيل الخروج', 'logout', active: false, onTap: onSignOut, color: AdminColors.error),
          ],
        ),
      );
}

/// Header: العنوان والوصف، والبحث والإشعارات والأدمن
class AdminHeader extends StatelessWidget {
  const AdminHeader({super.key, required this.title, required this.subtitle, required this.adminName, this.onSearch});
  final String title, subtitle, adminName;
  final ValueChanged<String>? onSearch;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AdminText.title22),
                const SizedBox(height: 4),
                Text(subtitle, style: AdminText.body14),
              ],
            ),
          ),
          Container(
            width: 320,
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AdminColors.surface,
              border: Border.all(color: AdminColors.border),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                const AdminIcon('search', size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    onChanged: onSearch,
                    style: AdminText.body13.copyWith(color: AdminColors.text),
                    cursorColor: AdminColors.primary,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: 'ابحث عن ولي أمر، طفل، أو أخصائي',
                      hintStyle: AdminText.body13.copyWith(color: AdminColors.textMuted),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AdminColors.surface,
              border: Border.all(color: AdminColors.border),
              shape: BoxShape.circle,
            ),
            child: const AdminIcon('bell'),
          ),
          const SizedBox(width: 12),
          CircleAvatar(
            radius: 20,
            backgroundColor: AdminColors.secondarySoft,
            child: Text(adminName.isEmpty ? 'أ' : adminName.characters.first,
                style: AdminText.label16.copyWith(color: AdminColors.secondary)),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(adminName.isEmpty ? 'الأدمن' : adminName, style: AdminText.label14),
              Text('مدير النظام', style: AdminText.caption11),
            ],
          ),
        ],
      );
}

/// بطاقة (surface + زوايا 16 + Shadow/100)
class AdminPanel extends StatelessWidget {
  const AdminPanel({super.key, required this.child, this.padding = const EdgeInsets.all(24)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: AdminColors.surface,
          borderRadius: BorderRadius.circular(AdminRadius.xl),
          boxShadow: adminShadow,
        ),
        child: child,
      );
}

/// رأس بطاقة: العنوان و«عرض الكل»
class AdminPanelHead extends StatelessWidget {
  const AdminPanelHead(this.title, {super.key, this.onAll, this.trailing});
  final String title;
  final VoidCallback? onAll;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(title, style: AdminText.title18)),
          ?trailing,
          if (onAll != null)
            InkWell(
              onTap: onAll,
              child: Text('عرض الكل', style: AdminText.label13.copyWith(color: AdminColors.primary)),
            ),
        ],
      );
}

/// Admin/KPI Card: الأيقونة والتغيّر، الرقم، والوصف
class AdminKpiCard extends StatelessWidget {
  const AdminKpiCard({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.delta,
  });

  final String value, label, icon;
  final Color iconBg, iconColor;

  /// "+3" / "+12%" (null = بلا شارة)
  final String? delta;

  @override
  Widget build(BuildContext context) => AdminPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(AdminRadius.md)),
                  child: AdminIcon(icon, size: 22, color: iconColor),
                ),
                if (delta != null) const SizedBox(width: 12),
                if (delta != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration:
                        BoxDecoration(color: AdminColors.successSoft, borderRadius: BorderRadius.circular(999)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AdminIcon('up', size: 12),
                        const SizedBox(width: 4),
                        Text(delta!,
                            textDirection: TextDirection.ltr,
                            style: AdminText.caption11Bold.copyWith(color: AdminColors.successStrong)),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(value, textAlign: TextAlign.center, style: AdminText.kpi30),
            const SizedBox(height: 12),
            Text(label, textAlign: TextAlign.center, style: AdminText.body14),
          ],
        ),
      );
}

/// شارة الحالة (مجاني، منتهي، مدفوع…)
class AdminChip extends StatelessWidget {
  const AdminChip(this.text, {super.key, required this.bg, required this.fg});
  final String text;
  final Color bg, fg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Text(text, style: AdminText.caption11Bold.copyWith(color: fg)),
      );
}

/// سطر «بتستنى قرارك»: الأيقونة، العنوان والوصف، والعدد
class AdminPendingItem extends StatelessWidget {
  const AdminPendingItem({
    super.key,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.countColor,
    this.onTap,
  });

  final String title, subtitle, icon;
  final int count;
  final Color iconBg, iconColor, countColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AdminColors.subtle,
        borderRadius: BorderRadius.circular(AdminRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AdminRadius.lg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(AdminRadius.md)),
                  child: AdminIcon(icon, color: iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AdminText.label14),
                      const SizedBox(height: 2),
                      Text(subtitle, style: AdminText.body12),
                    ],
                  ),
                ),
                Text('$count', style: AdminText.title20.copyWith(color: countColor)),
                const SizedBox(width: 8),
                const AdminIcon('left', size: 18),
              ],
            ),
          ),
        ),
      );
}

/// Admin/Activity Row: الأيقونة، العنوان والتفاصيل، والوقت
class AdminActivityRow extends StatelessWidget {
  const AdminActivityRow({super.key, required this.title, required this.subtitle, required this.time, this.last = false});
  final String title, subtitle, time;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: AdminColors.border)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: AdminColors.primarySoft, shape: BoxShape.circle),
              child: const AdminIcon('users', size: 18, color: AdminColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AdminText.label14, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AdminText.body12, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(time, style: AdminText.caption11),
          ],
        ),
      );
}

/// "قبل 5 دقائق" / "قبل ساعتين" / "أمس"
String adminTimeAgo(DateTime? t) {
  if (t == null) return '';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'الآن';
  if (d.inMinutes < 60) return 'قبل ${d.inMinutes} ${d.inMinutes <= 10 ? 'دقائق' : 'دقيقة'}';
  if (d.inHours < 24) {
    return switch (d.inHours) { 1 => 'قبل ساعة', 2 => 'قبل ساعتين', final h => 'قبل $h ساعات' };
  }
  if (d.inDays == 1) return 'أمس';
  return 'قبل ${d.inDays} أيام';
}

const adminMonths = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];
const adminWeekdays = ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];

/// "الإثنين، 16 نوفمبر 2026"
String adminLongDate(DateTime d) => '${adminWeekdays[d.weekday - 1]}، ${d.day} ${adminMonths[d.month - 1]} ${d.year}';
