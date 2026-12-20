import 'package:flutter/material.dart';

import '../../demo.dart' show demoEverywhere;
import '../../services/photo_storage.dart' show profilePhotoPath, uploadPhoto;
import '../../widgets/photo.dart' show showPhotoUploadFailed;

import '../../models/care_plan_data.dart' show SessionBooking, arabicDaysFromSunday, arabicMonths, bookings, payouts;
import '../add_child_screens.dart' show yearsLabel;
import 'therapist_earnings.dart' show money;
import '../../models/child_progress.dart';
import '../../models/therapist.dart';
import '../../models/therapist_subscription.dart';
import '../../models/therapist_workspace.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/sign_keyboard.dart';
import '../delete_account_screen.dart';
import '../profile_screen.dart' show showLogoutDialog;
import '../link_therapist_screens.dart';
import '../settings_screens.dart' show AboutScreen, ContactSupportScreen;
import '../terms_screen.dart';
import '../therapist_portal_screens.dart';
import 'therapist_details.dart';
import 'therapist_report_screens.dart' show TherapistAppointmentScreen, atClock;
import 'therapist_video_call.dart';
import 'therapist_shell.dart' show TherapistMessagesScreen;
import 'payout_methods_screen.dart';
import 'therapist_subscription_screen.dart';
import 'therapist_widgets.dart';

TherapistChild? _childNamed(String name) {
  for (final c in therapistChildren.value) {
    if (c.name == name) return c;
  }
  return null;
}

const _weekdays = arabicDaysFromSunday;
const _months = arabicMonths;

String _hm(BuildContext context, int minutes) =>
    MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60));

// ===================================================================
// Schedule (تاب)
// ===================================================================

/// جدول المواعيد (Figma: Therapist 16): الأسبوع، القادمة/المكتملة/الملغاة،
/// جلسات اليوم ببطاقات (ابدأ الجلسة / عرض التفاصيل)، القادمة، وأوقات عملك
class TherapistScheduleView extends StatefulWidget {
  const TherapistScheduleView({super.key, required this.therapist, required this.open, required this.onEditPlan});
  final Therapist therapist;
  final ValueChanged<Widget> open;
  final VoidCallback onEditPlan;

  @override
  State<TherapistScheduleView> createState() => _TherapistScheduleViewState();
}

class _TherapistScheduleViewState extends State<TherapistScheduleView> {
  late DateTime _weekStart = _sunday(DateTime.now());
  late DateTime _day = _dateOnly(DateTime.now());

  /// 0 القادمة، 1 المكتملة، 2 الملغاة
  int _tab = 0;

  /// جلسات أكّدها الأخصائي من هون (يوم|وقت|طفل)
  final Set<String> _confirmed = {};

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime _sunday(DateTime d) => _dateOnly(d).subtract(Duration(days: d.weekday % 7));

  String _key(DateTime day, TherapistSession s) => '${day.toIso8601String()}|${s.time}|${s.child}';

  /// "4:00 م" + 45 دقيقة ← "4:00 – 4:45 م"
  static String _range(String time, int minutes) {
    final m = RegExp(r'(\d+):(\d+)\s*([صم])').firstMatch(time);
    if (m == null) return time;
    var h = int.parse(m[1]!) % 12 + (m[3] == 'م' ? 12 : 0);
    final start = h * 60 + int.parse(m[2]!);
    final end = start + minutes;
    String fmt(int v) {
      final hh = (v ~/ 60) % 12 == 0 ? 12 : (v ~/ 60) % 12;
      return '$hh:${(v % 60).toString().padLeft(2, '0')}';
    }

    h = end ~/ 60;
    return '${fmt(start)} – ${fmt(end)} ${h >= 12 && h < 24 ? 'م' : 'ص'}';
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.therapist;
    final days = [for (var i = 0; i < 7; i++) _weekStart.add(Duration(days: i))];
    final today = _dateOnly(DateTime.now());
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      children: [
        const Center(
          child: Text('جدول المواعيد', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: tInk)),
        ),
        const SizedBox(height: 16),
        // الشهر والأسبوع
        TCard(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('${_months[_day.month - 1]} ${_day.year}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: tInk)),
                  ),
                  IconButton(
                    tooltip: 'الأسبوع السابق',
                    onPressed: () => setState(() {
                      _weekStart = _weekStart.subtract(const Duration(days: 7));
                      _day = _weekStart;
                    }),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  IconButton(
                    tooltip: 'الأسبوع التالي',
                    onPressed: () => setState(() {
                      _weekStart = _weekStart.add(const Duration(days: 7));
                      _day = _weekStart;
                    }),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const Divider(height: 20, color: AppColors.neutralLight),
              Row(
                children: [
                  for (final d in days)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: d == _day,
                        label: '${_weekdays[d.weekday % 7]} ${d.day}',
                        excludeSemantics: true,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setState(() => _day = d),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: d == _day ? tTeal : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                FittedBox(
                                  child: Text(_weekdays[d.weekday % 7],
                                      style: TextStyle(fontSize: 11, color: d == _day ? Colors.white : tMuted)),
                                ),
                                const SizedBox(height: 2),
                                Text('${d.day}',
                                    style: TextStyle(
                                        fontSize: 16, fontWeight: FontWeight.w700, color: d == _day ? Colors.white : tInk)),
                                const SizedBox(height: 4),
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: sessionsOn(d, t).isEmpty
                                        ? AppColors.neutralLightActive
                                        : d == _day
                                            ? Colors.white
                                            : d == today
                                                ? tTeal
                                                : tPurple,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        // القادمة / المكتملة / الملغاة
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(14)),
          child: Row(
            children: [
              for (final (i, label) in const ['القادمة', 'المكتملة', 'الملغاة'].indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: _tab == i,
                    child: GestureDetector(
                      onTap: () => setState(() => _tab = i),
                      child: Container(
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _tab == i ? tTeal : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(label,
                            style: TextStyle(fontSize: 14, color: _tab == i ? Colors.white : tMuted)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...switch (_tab) {
          1 => _completed(),
          2 => [_empty('لا توجد جلسات ملغاة')],
          _ => _upcoming(today),
        },
        // أوقات عملك
        TCard(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.schedule_rounded, color: tTealDark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('أوقات عملك', style: TextStyle(fontWeight: FontWeight.w700, color: tInk)),
                    Text(
                        '${[for (final d in t.availableDays) _weekdays[d]].join('، ')} · '
                        '${_hm(context, t.hoursStart)} – ${_hm(context, t.hoursEnd)}',
                        style: const TextStyle(fontSize: 12, color: tMuted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AbberButton.secondary('إدارة الأوقات',
                  onTap: widget.onEditPlan, size: AbberButtonSize.small, expand: false),
            ],
          ),
        ),
      ],
    );
  }

  Widget _empty(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: tMuted)),
      );

  Widget _header(String text, {String? pill}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Expanded(child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: tInk))),
            if (pill != null) TChip(pill, fg: tInk, bg: AppColors.surface),
          ],
        ),
      );

  /// القادمة: جلسات اليوم المختار ببطاقات + الأيام الجاية
  List<Widget> _upcoming(DateTime today) {
    final t = widget.therapist;
    final sessions = sessionsOn(_day, t);
    final working = t.availableDays.contains(_day.weekday % 7);
    final title = _day == today ? 'جلسات اليوم' : 'جلسات ${_weekdays[_day.weekday % 7]} ${_day.day}';
    // الأيام الجاية (لحد 3 أيام فيها جلسات)
    final next = <(DateTime, TherapistSession)>[];
    for (var i = 1; i <= 14 && next.length < 3; i++) {
      final d = _day.add(Duration(days: i));
      for (final s in sessionsOn(d, t)) {
        if (next.length < 3) next.add((d, s));
      }
    }
    var startShown = false;
    return [
      _header(title, pill: sessions.isEmpty ? null : sessionsCount(sessions.length)),
      if (sessions.isEmpty)
        _empty(working ? 'لا توجد جلسات محجوزة بعد' : 'يوم عطلة، ليس ضمن مواعيدك الأسبوعية'),
      for (final s in sessions)
        () {
          // "ابدأ الجلسة" لأول جلسة فيديو مؤكدة اليوم بس
          final confirmed = s.confirmed || _confirmed.contains(_key(_day, s));
          final start = _day == today && confirmed && s.kind.contains('فيديو') && !startShown;
          if (start) startShown = true;
          return _sessionCard(s, confirmed: confirmed, start: start);
        }(),
      if (next.isNotEmpty) ...[
        const SizedBox(height: 6),
        _header('القادمة'),
        for (final (d, s) in next) _nextRow(d, s),
      ],
    ];
  }

  /// المكتملة: الجلسات اللي أكّد ولي الأمر إتمامها
  List<Widget> _completed() {
    final done = [
      for (final p in payouts.value)
        if (p.therapist.name == widget.therapist.name) p,
    ]..sort((a, b) => b.session.compareTo(a.session));
    if (done.isEmpty) return [_empty('لم تكتمل جلسات بعد. تظهر هنا بعد أن يؤكد وليّ الأمر إتمام الجلسة.')];
    return [
      for (final p in done)
        TCard(
          child: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.success),
              const SizedBox(width: 10),
              Expanded(
                child: Text('${p.childName} · ${p.session.day} ${_months[p.session.month - 1]}',
                    style: const TextStyle(fontWeight: FontWeight.w600, color: tInk)),
              ),
              Text(money(p.toTherapist), style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.successDark)),
            ],
          ),
        ),
    ];
  }

  /// Therapist 17: تفاصيل الموعد
  Widget _details(TherapistChild c, TherapistSession s, bool confirmed) => TherapistAppointmentScreen(
        child: c,
        start: atClock(_day, s.time),
        kind: s.kind,
        confirmed: confirmed,
        therapist: widget.therapist,
      );

  Widget _sessionCard(TherapistSession s, {required bool confirmed, required bool start}) {
    final c = _childNamed(s.child);
    final video = s.kind.contains('فيديو');
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: c == null ? null : () => widget.open(_details(c, s, confirmed)),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: video ? AppColors.primaryLight : AppColors.secondaryLight,
                  child: Text(s.child.characters.first,
                      style: TextStyle(fontSize: 16, color: video ? tTealDark : tPurple)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${s.child}${c == null ? '' : '  •  ${yearsLabel(c.age)}'}',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: tInk)),
                      if (c != null)
                        Text('وليّ الأمر: ${c.guardian.split(' (').first}',
                            style: const TextStyle(fontSize: 12, color: tMuted)),
                    ],
                  ),
                ),
                confirmed
                    ? const TChip('مؤكّدة', fg: AppColors.successDark, bg: AppColors.successLight)
                    : const TChip('بانتظار التأكيد', fg: AppColors.warningDarkHover, bg: AppColors.warningLight),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.neutralLight),
            ),
            child: Row(
              children: [
                const Icon(Icons.schedule_rounded, color: tTealDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(_range(s.time, widget.therapist.carePlan.sessionMinutes),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tInk)),
                ),
                TChip(video ? 'جلسة علاجية بالفيديو' : s.kind,
                    fg: video ? tPurple : tTealDark,
                    bg: video ? AppColors.secondaryLight : AppColors.primaryLight,
                    icon: video ? Icons.videocam_outlined : Icons.content_copy_rounded),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (!confirmed)
            tButton('تأكيد', () {
              setState(() => _confirmed.add(_key(_day, s)));
              tSnack(context, 'تم تأكيد الجلسة. تم إشعار ${c?.guardianFirstName ?? 'العائلة'}');
            }, fg: AppColors.onPrimary, height: 48)
          else if (start && c != null)
            tButton('ابدأ الجلسة', () => widget.open(TherapistPrepareSessionScreen(child: c)),
                icon: Icons.videocam_outlined, fg: AppColors.onPrimary, height: 48)
          else
            AbberButton.secondary('عرض التفاصيل', size: AbberButtonSize.medium, expand: false, onTap: c == null ? null : () => widget.open(_details(c, s, confirmed))),
        ],
      ),
    );
  }

  Widget _nextRow(DateTime d, TherapistSession s) {
    final c = _childNamed(s.child);
    final tomorrow = d.difference(_dateOnly(DateTime.now())).inDays == 1;
    final when = tomorrow ? 'غدًا' : '${_weekdays[d.weekday % 7]} ${d.day}';
    return TCard(
      onTap: c == null ? null : () => widget.open(TherapistChildFileScreen(child: c)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.warningLight,
            child: Text(s.child.characters.first, style: const TextStyle(color: AppColors.warningDark)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(s.child, style: const TextStyle(fontWeight: FontWeight.w600, color: tInk)),
                    ),
                    const SizedBox(width: 8),
                    if (!s.confirmed)
                      const TChip('بانتظار التأكيد', fg: AppColors.warningDarkHover, bg: AppColors.warningLight),
                  ],
                ),
                Text('$when · ${s.time} · ${s.kind}', style: const TextStyle(fontSize: 12, color: tMuted)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: tInk),
        ],
      ),
    );
  }
}


// ===================================================================
// Profile (تاب)
// ===================================================================

/// حسابي (Figma: Therapist 25): الملف، عملي، الاشتراك، الحساب والدعم، الخروج
class TherapistProfileView extends StatelessWidget {
  const TherapistProfileView({
    super.key,
    required this.therapist,
    required this.auth,
    required this.onEditPlan,
    required this.onSignOut,
    required this.open,
  });
  final Therapist therapist;
  final AuthService auth;
  final VoidCallback onEditPlan, onSignOut;
  final ValueChanged<Widget> open;

  Widget _group(List<Widget> rows) => Container(
        decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 12, endIndent: 12, color: AppColors.primaryLightActive),
              rows[i],
            ],
          ],
        ),
      );

  Widget _section(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
        child: Text(text, style: const TextStyle(fontSize: 13, color: tMuted)),
      );

  @override
  Widget build(BuildContext context) {
    final t = therapist;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      children: [
        const Center(child: Text('حسابي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: tInk))),
        const SizedBox(height: 16),
        // بطاقة الأخصائي ← ملفي المهني
        Material(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => open(TherapistProfessionalProfileScreen(therapist: t)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  TAvatar(t.name, photo: t.photo, radius: 32),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: tInk)),
                        Text(t.specialty, style: const TextStyle(fontSize: 13, color: tPurple)),
                        Text(t.email, style: const TextStyle(fontSize: 13, color: tInk)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: tInk),
                ],
              ),
            ),
          ),
        ),
        _section('عملي'),
        _group([
          _TRow(Icons.badge_outlined, 'ملفي المهني', sub: 'الشهادات والتخصص وما يراه الأهالي',
              onTap: () => open(TherapistProfessionalProfileScreen(therapist: t))),
          _TRow(Icons.edit_calendar_outlined, 'أوقات العمل', sub: 'حدّد المواعيد المتاحة للحجز', onTap: onEditPlan),
          _TRow(Icons.account_balance_wallet_outlined, 'طرق استلام الدفع',
              sub: 'جوال باي، حساب بنكي، محفظة إلكترونية', onTap: () => open(PayoutMethodsScreen(therapist: t))),
          _TRow(Icons.keyboard_alt_outlined, 'لوحة التواصل', sub: 'بطاقات ورموز مصوّرة يراسلك بها الأطفال',
              onTap: () => open(const TherapistAacScreen())),
        ]),
        _section('الاشتراك'),
        ValueListenableBuilder(
          valueListenable: therapistSubscriptions,
          builder: (context, _, _) => Container(
            padding: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SubscriptionSummaryCard(sub: subscriptionOfTherapist(t), compact: true),
                const Divider(height: 1, indent: 16, endIndent: 16, color: AppColors.primaryLightActive),
                InkWell(
                  onTap: () => open(TherapistSubscriptionScreen(therapist: t)),
                  child: const Padding(
                    padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text('إدارة الاشتراك والدفع',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tTealDark)),
                        ),
                        Icon(Icons.open_in_new_rounded, size: 20, color: tTealDark),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, size: 16, color: tMuted),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text('الدفع عبر بوابات الدفع خارج التطبيق: جوال باي، بنك فلسطين، أو محفظة إلكترونية.',
                            style: TextStyle(fontSize: 12, color: tMuted)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        _section('الحساب والدعم'),
        _group([
          _TRow(Icons.settings_outlined, 'الإعدادات',
              onTap: () => open(TherapistSettingsScreen(therapist: t, auth: auth, onSignOut: onSignOut))),
          _TRow(Icons.help_outline_rounded, 'المساعدة والدعم', onTap: () => open(const ContactSupportScreen())),
        ]),
        const SizedBox(height: 32),
        Center(
          child: TextButton.icon(
            onPressed: () async {
              if (await showLogoutDialog(context, therapist: true)) onSignOut();
            },
            icon: const Icon(Icons.logout_rounded, color: AppColors.errorDark),
            label: const Text('تسجيل الخروج', style: TextStyle(fontSize: 16, color: AppColors.errorDark)),
          ),
        ),
      ],
    );
  }
}

/// سطر إعدادات: أيقونة، عنوان (ووصف)، وسهم أو مفتاح
class _TRow extends StatelessWidget {
  const _TRow(this.icon, this.title, {this.sub, this.onTap, this.trailing});
  final IconData icon;
  final String title;
  final String? sub;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: tTealDark),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: tInk)),
                    if (sub != null) Text(sub!, style: const TextStyle(fontSize: 12, color: tMuted)),
                  ],
                ),
              ),
              trailing ?? const Icon(Icons.chevron_right_rounded, color: tInk),
            ],
          ),
        ),
      );
}

/// الإعدادات (Figma: Therapist 24)
class TherapistSettingsScreen extends StatefulWidget {
  const TherapistSettingsScreen({super.key, required this.therapist, required this.auth, required this.onSignOut});
  final Therapist therapist;
  final AuthService auth;
  final VoidCallback onSignOut;

  @override
  State<TherapistSettingsScreen> createState() => _TherapistSettingsScreenState();
}

class _TherapistSettingsScreenState extends State<TherapistSettingsScreen> {
  Therapist get _t => therapistByEmail(widget.therapist.email) ?? widget.therapist;

  Widget _switch(bool v, ValueChanged<bool> onChanged) =>
      Switch(value: v, activeThumbColor: Colors.white, activeTrackColor: AppColors.secondaryDark, onChanged: onChanged);

  Widget _group(String label, List<Widget> rows) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
            child: Text(label, style: const TextStyle(fontSize: 13, color: tMuted)),
          ),
          Container(
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
            child: Column(children: rows),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final t = _t;
    void push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return TPage(
      title: 'الإعدادات',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        children: [
          _group('العمل والتفضيلات', [
            ValueListenableBuilder(
              valueListenable: therapistNotificationsOn,
              builder: (context, on, _) => _TRow(Icons.notifications_none_rounded, 'الإشعارات',
                  trailing: _switch(on, (v) => therapistNotificationsOn.value = v)),
            ),
            // متوقف ← ما بيظهر بالبحث وما بتوصله طلبات حجز جديدة
            _TRow(Icons.dark_mode_outlined, 'استقبال حجوزات جديدة',
                trailing: _switch(t.acceptingNewChildren, (v) {
                  updateTherapist(t.copyWith(acceptingNewChildren: v));
                  setState(() {});
                })),
          ]),
          _group('الأمان والخصوصية', [
            _TRow(Icons.lock_outline_rounded, 'تغيير كلمة المرور',
                onTap: () => push(TherapistSetPasswordScreen(auth: widget.auth, therapist: t, firstTime: false))),
            _TRow(Icons.shield_outlined, 'الخصوصية والأمان',
                onTap: () => push(_TherapistPrivacyScreen(therapist: t, onSignOut: widget.onSignOut))),
          ]),
          _group('حول التطبيق والدعم', [
            _TRow(Icons.description_outlined, 'الشروط وسياسة الخصوصية',
                onTap: () => push(const TermsScreen(requireAccept: false))),
            _TRow(Icons.info_outline_rounded, 'عن عَبِّر', onTap: () => push(const AboutScreen())),
            _TRow(Icons.support_agent_rounded, 'التواصل مع الدعم', onTap: () => push(const ContactSupportScreen())),
          ]),
          const SizedBox(height: 36),
          const Center(
            child: Column(
              children: [
                Text('عبّر للأخصائيين، الإصدار 1.0.0', style: TextStyle(fontSize: 12, color: tInk)),
                SizedBox(height: 2),
                Text('رفيقك في الرحلة العلاجية', style: TextStyle(fontSize: 11, color: tMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// الخصوصية والأمان للأخصائي: كيف بنحمي بيانات الأطفال + حذف الحساب
class _TherapistPrivacyScreen extends StatelessWidget {
  const _TherapistPrivacyScreen({required this.therapist, required this.onSignOut});
  final Therapist therapist;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => TPage(
        title: 'الخصوصية والأمان',
        body: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            TCard(
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('بيانات الأطفال أمانة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                  SizedBox(height: 6),
                  Text(
                      'ترى فقط بيانات الأطفال المرتبطين بك، وبحسب الأذونات التي يختارها وليّ الأمر. لا يتم تسجيل جلسات الفيديو.',
                      style: TextStyle(fontSize: 13, height: 1.5, color: tMuted)),
                ],
              ),
            ),
            tButton('حذف الحساب', () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => DeleteAccountScreen(therapist: therapist, onDeleted: onSignOut))),
                color: AppColors.errorLight, fg: AppColors.errorDark, icon: Icons.delete_outline_rounded),
          ],
        ),
      );
}

/// ملفي المهني: الملف كما يراه الأهالي (التخصص، الشهادات، الخبرة، النبذة).
/// الأخصائي بيعدّل: الصورة، المركز، الشهادات، مجال التركيز، الخبرة، لغة الإشارة،
/// النبذة. الاسم والتخصص (من طلب الانضمام) والتقييم ما بيتعدّلوا.
class TherapistProfessionalProfileScreen extends StatefulWidget {
  const TherapistProfessionalProfileScreen({super.key, required this.therapist});
  final Therapist therapist;

  @override
  State<TherapistProfessionalProfileScreen> createState() => _TherapistProfessionalProfileScreenState();
}

class _TherapistProfessionalProfileScreenState extends State<TherapistProfessionalProfileScreen> {
  late Therapist _t = widget.therapist;

  Future<void> _edit() async {
    final updated = await Navigator.push<Therapist>(
        context, MaterialPageRoute(builder: (_) => TherapistEditProfileScreen(therapist: _t)));
    if (updated != null && mounted) setState(() => _t = updated);
  }

  @override
  Widget build(BuildContext context) {
    final t = _t;
    String orDash(String v) => v.trim().isEmpty ? '—' : v;
    Widget kv(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 110, child: Text(k, style: const TextStyle(fontSize: 13, color: tMuted))),
              Expanded(child: Text(v, style: const TextStyle(fontSize: 14, color: tInk))),
            ],
          ),
        );
    return TPage(
      title: 'ملفي المهني',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          Center(child: TAvatar(t.name, photo: t.photo, radius: 44)),
          const SizedBox(height: 10),
          Center(child: Text(t.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: tInk))),
          Center(child: Text(t.specialty, style: const TextStyle(color: tPurple))),
          const SizedBox(height: 16),
          TCard(
            child: Column(
              children: [
                kv('المركز', orDash(t.clinic)),
                kv('الشهادات', orDash(t.credentials)),
                kv('مجال التركيز', orDash(t.focus)),
                kv('الخبرة', t.yearsExperience > 0 ? yearsCount(t.yearsExperience) : '—'),
                kv('لغة الإشارة', orDash(t.signLanguage)),
                kv('الجلسات', [
                  if (t.offersVideo) 'فيديو',
                  if (t.offersInPerson) 'حضوري',
                ].join(' · ')),
                if (t.offersInPerson) kv('العنوان', t.inPersonAddress),
                kv('التقييم', t.reviewCount == 0 ? 'لا توجد تقييمات بعد' : '⭐ ${t.rating} (${t.reviewCount} تقييم)'),
              ],
            ),
          ),
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('نبذة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                const SizedBox(height: 6),
                Text(orDash(t.about), style: const TextStyle(fontSize: 13, height: 1.5, color: tInk)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          AbberButton('تعديل الملف',
              buttonKey: const ValueKey('edit-professional-profile'),
              icon: Icons.edit_outlined,
              onTap: _edit),
          const SizedBox(height: 10),
          const Text('الاسم والتخصص من طلب انضمامك. لتغييرهما تواصل مع فريق عبّر.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: tMuted)),
        ],
      ),
    );
  }
}

/// "3 سنوات" / "سنة واحدة" / "سنتان" / "11 سنة"
String yearsCount(int n) => switch (n) {
      1 => 'سنة واحدة',
      2 => 'سنتان',
      >= 3 && <= 10 => '$n سنوات',
      _ => '$n سنة',
    };

/// تعديل الملف المهني (اللي بيشوفه الأهالي)
class TherapistEditProfileScreen extends StatefulWidget {
  const TherapistEditProfileScreen({super.key, required this.therapist});
  final Therapist therapist;

  @override
  State<TherapistEditProfileScreen> createState() => _TherapistEditProfileScreenState();
}

class _TherapistEditProfileScreenState extends State<TherapistEditProfileScreen> {
  Therapist get _t => widget.therapist;
  late final _clinic = TextEditingController(text: _t.clinic);
  late final _credentials = TextEditingController(text: _t.credentials);
  late final _focus = TextEditingController(text: _t.focus);
  late final _years = TextEditingController(text: _t.yearsExperience > 0 ? '${_t.yearsExperience}' : '');
  late final _about = TextEditingController(text: _t.about);
  late String _signLanguage = _t.signLanguage;
  late bool _inPerson = _t.sessionTypes.contains('حضوري');
  late final _address = TextEditingController(text: _t.inPersonAddress);
  String? _photo; // صورة جديدة من الجهاز (لسا ما انرفعت)
  bool _saving = false;

  static const _languages = ['الفلسطينية', 'الأردنية', 'المصرية', 'السعودية', 'العربية الموحّدة'];

  @override
  void dispose() {
    for (final c in [_clinic, _credentials, _focus, _years, _about, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final path = await pickTherapistPhoto();
      if (path != null && mounted) setState(() => _photo = path);
    } catch (_) {
      if (mounted) tSnack(context, 'تعذّر فتح الصور');
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    final years = int.tryParse(_years.text.trim()) ?? 0;
    if (years < 0 || years > 60) return tSnack(context, 'سنوات الخبرة بين 0 و60');
    if (_about.text.trim().length < 20) return tSnack(context, 'اكتب نبذة قصيرة عنك (20 حرفًا على الأقل)');
    if (_inPerson && _address.text.trim().length < 8) {
      return tSnack(context, 'اكتب عنوان الجلسات الحضورية (المدينة والحي واسم العيادة)');
    }
    var photo = _t.photo;
    // صورة جديدة: بترفع هلأ، وإذا فشلت بنسأل (ما بنحفظ كأنه نجح)
    if (_photo != null) {
      if (_t.uid.isEmpty || demoEverywhere) {
        photo = _photo;
      } else {
        setState(() => _saving = true);
        final stored = await uploadPhoto(_photo!, profilePhotoPath(_t.uid));
        if (!mounted) return;
        setState(() => _saving = false);
        if (stored == null) {
          final skip = await showPhotoUploadFailed(context);
          if (!mounted || skip == null) return;
          if (skip == false) return _save();
          // كمّل بلا الصورة الجديدة (بتضل القديمة)
        } else {
          photo = stored;
        }
      }
    }
    final updated = _t.copyWith(
      clinic: _clinic.text.trim(),
      credentials: _credentials.text.trim(),
      focus: _focus.text.trim(),
      yearsExperience: years,
      signLanguage: _signLanguage,
      about: _about.text.trim(),
      photo: photo,
      sessionTypes: [
        for (final s in _t.sessionTypes)
          if (s != 'حضوري') s,
        if (_inPerson) 'حضوري',
      ],
      inPersonAddress: _inPerson ? _address.text.trim() : '',
    );
    // بالذاكرة + منشور للأهالي (therapists/{uid})
    updateTherapist(updated);
    if (!mounted) return;
    tSnack(context, 'تم حفظ ملفك المهني');
    Navigator.pop(context, updated);
  }

  Widget _field(String label, TextEditingController c,
          {int lines = 1, int max = 80, TextInputType? keyboard, String? hint}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tInk)),
            const SizedBox(height: 6),
            TextField(
              controller: c,
              minLines: lines,
              maxLines: lines == 1 ? 1 : lines + 2,
              maxLength: max,
              keyboardType: keyboard,
              decoration: InputDecoration(
                hintText: hint,
                filled: true,
                fillColor: AppColors.surface,
                counterText: lines == 1 ? '' : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final shown = _photo ?? _t.photo;
    return TPage(
      title: 'تعديل الملف المهني',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          Center(
            child: Semantics(
              button: true,
              label: 'تغيير الصورة الشخصية',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _saving ? null : _pickPhoto,
                child: Stack(
                  children: [
                    TAvatar(_t.name, photo: shown, radius: 44),
                    const PositionedDirectional(
                      end: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor: tTeal,
                        child: Icon(Icons.photo_camera_outlined, size: 16, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _field('المركز / العيادة', _clinic, hint: 'مثلاً: مركز الأمل للعلاج'),
          _field('الشهادات', _credentials, hint: 'مثلاً: ماجستير علاج نطق ولغة'),
          _field('مجال التركيز', _focus, hint: 'مثلاً: لغة الإشارة وتواصل الأطفال'),
          _field('سنوات الخبرة', _years, keyboard: TextInputType.number, max: 2),
          const Text('لغة الإشارة', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tInk)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _signLanguage,
            isExpanded: true,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
            items: [
              for (final l in {..._languages, _signLanguage}) DropdownMenuItem(value: l, child: Text(l)),
            ],
            onChanged: (v) => setState(() => _signLanguage = v ?? _signLanguage),
          ),
          const SizedBox(height: 6),
          // جلسات حضورية بالعيادة (غير الفيديو)
          SwitchListTile(
            key: const ValueKey('edit-in-person'),
            contentPadding: EdgeInsets.zero,
            value: _inPerson,
            activeThumbColor: tTeal,
            onChanged: (v) => setState(() => _inPerson = v),
            title: const Text('أستقبل جلسات حضورية',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tInk)),
            subtitle: const Text('العائلة تختار عند الحجز: فيديو أو حضوري في عيادتك',
                style: TextStyle(fontSize: 12, color: tMuted)),
          ),
          if (_inPerson)
            _field('عنوان الجلسات الحضورية', _address,
                max: 150, hint: 'المدينة – الحي، اسم العيادة أو المركز، الطابق'),
          const SizedBox(height: 8),
          _field('نبذة عنك', _about, lines: 4, max: 400),
          const SizedBox(height: 6),
          AbberButton('حفظ',
              buttonKey: const ValueKey('save-professional-profile'),
              busy: _saving,
              onTap: _save),
        ],
      ),
    );
  }
}


// ===================================================================
// القائمة ☰
// ===================================================================

class TherapistDrawer extends StatelessWidget {
  const TherapistDrawer({
    super.key,
    required this.therapist,
    required this.currentTab,
    required this.go,
    required this.open,
    required this.onSignOut,
  });
  final Therapist therapist;
  final int currentTab;
  final ValueChanged<int> go;
  final ValueChanged<Widget> open;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    void tab(int i) {
      Navigator.pop(context);
      go(i);
    }

    void page(Widget w) {
      Navigator.pop(context);
      open(w);
    }

    Widget item(IconData icon, String text, VoidCallback onTap, {bool selected = false, int badge = 0}) => ListTile(
          leading: Icon(icon, color: selected ? Colors.white : tTealDark),
          title: Text(text,
              style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Colors.white : tInk)),
          trailing: badge > 0
              ? CircleAvatar(
                  radius: 11,
                  backgroundColor: selected ? Colors.white : tPurple,
                  child: Text('$badge', style: TextStyle(fontSize: 11, color: selected ? tPurple : Colors.white)),
                )
              : null,
          selected: selected,
          selectedTileColor: tTeal,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          onTap: onTap,
        );

    final pending = requestsFor(therapist, LinkStatus.pending).length;
    final flags = attentionFlags.value.where((f) => !f.reviewed).length;
    return Drawer(
      backgroundColor: AppColors.surfaceHigh,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                TAvatar(therapist.name, photo: therapist.photo, radius: 26, dot: AppColors.success),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(therapist.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tInk)),
                      Text(therapist.specialty, style: const TextStyle(fontSize: 12, color: tMuted)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            item(Icons.home_outlined, 'الرئيسية', () => tab(0), selected: currentTab == 0),
            item(Icons.people_outline_rounded, 'أطفالي', () => tab(1), selected: currentTab == 1),
            item(Icons.calendar_month_outlined, 'الجدول', () => tab(2), selected: currentTab == 2),
            item(Icons.account_balance_wallet_outlined, 'الأرباح', () => tab(3), selected: currentTab == 3),
            item(Icons.chat_bubble_outline_rounded, 'الرسائل', () => page(const TherapistMessagesScreen())),
            const Divider(height: 24),
            item(Icons.person_add_alt_1_outlined, 'طلبات الربط',
                () => page(TherapistLinkRequestsScreen(therapist: therapist)),
                badge: pending),
            item(Icons.warning_amber_rounded, 'يحتاج انتباهاً', () => page(const TherapistNeedsAttentionScreen()),
                badge: flags),
            item(Icons.keyboard_alt_outlined, 'لوحة التواصل', () => page(const TherapistAacScreen())),
            const Divider(height: 24),
            item(Icons.person_outline_rounded, 'الحساب والإعدادات', () => tab(4), selected: currentTab == 4),
            item(Icons.support_agent_rounded, 'الدعم العلاجي', () {
              Navigator.pop(context);
              tSnack(context, 'راسل clinical@abber.app وسيساعدك فريق عبّر');
            }),
            item(Icons.logout_rounded, 'تسجيل الخروج', () async {
              Navigator.pop(context); // بنسكّر القائمة، وبعدها التأكيد
              if (await showLogoutDialog(context, therapist: true)) onSignOut();
            }),
          ],
        ),
      ),
    );
  }
}

// ===================================================================
// Abber AAC Keyboard
// ===================================================================

class TherapistAacScreen extends StatefulWidget {
  const TherapistAacScreen({super.key});

  @override
  State<TherapistAacScreen> createState() => _TherapistAacScreenState();
}

class _TherapistAacScreenState extends State<TherapistAacScreen> {
  String _category = aacCategories.first;

  /// معاينة كيبورد الإشارات (اللي بيكتب فيها الطفل)
  String _preview = '';

  Future<void> _add() async {
    final r = await showModalBottomSheet<(String, String)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceHigh,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AddTileSheet(category: _category),
    );
    if (r == null || !mounted) return;
    addAacTile(r.$1, r.$2, _category);
    tSnack(context, 'تمت إضافة «${r.$2}» إلى $_category');
  }

  @override
  Widget build(BuildContext context) => TPage(
        title: 'لوحة التواصل',
        body: ValueListenableBuilder(
          valueListenable: aacTiles,
          builder: (context, tiles, _) {
            final here = tiles.where((t) => t.category == _category).toList();
            final visible = tiles.where((t) => t.visible).length;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.secondaryLight, borderRadius: BorderRadius.circular(16)),
                  child: Text(
                      'يضغط الأطفال على هذه البطاقات لمراسلتك بالصور والإشارات. '
                      'اضغط على بطاقة لإظهارها أو إخفائها. عدد البطاقات الظاهرة: $visible.',
                      style: const TextStyle(fontSize: 13, height: 1.4, color: tInk)),
                ),
                const SizedBox(height: 14),
                tSection('لوحة الإشارات · جرّبها'),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        color: AppColors.surface,
                        padding: const EdgeInsets.all(12),
                        child: Text(_preview.isEmpty ? 'يكتب الأطفال هنا بالإشارة…' : _preview,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(fontSize: 18, color: _preview.isEmpty ? tMuted : tInk)),
                      ),
                      SignKeyboard(
                        onText: (s) => setState(() => _preview += s),
                        onBackspace: () => setState(
                            () => _preview = _preview.characters.skipLast(1).toString()),
                        onSubmit: () => setState(() => _preview = ''),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                tSection('البطاقات المصوّرة'),
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final c in aacCategories)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: AbberChip(c,
                              selected: _category == c, onTap: () => setState(() => _category = c)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  children: [
                    for (final t in here)
                      Semantics(
                        button: true,
                        toggled: t.visible,
                        label: '${t.label}، ${t.visible ? 'ظاهرة' : 'مخفية'}',
                        excludeSemantics: true,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => toggleAacTile(t),
                          child: Opacity(
                            opacity: t.visible ? 1 : 0.4,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: t.visible ? tTeal : AppColors.neutralLightActive, width: t.visible ? 2 : 1),
                              ),
                              child: Stack(
                                children: [
                                  Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(t.emoji, style: const TextStyle(fontSize: 34)),
                                        const SizedBox(height: 4),
                                        Text(t.label,
                                            style: const TextStyle(fontWeight: FontWeight.w700, color: tInk)),
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    right: 6,
                                    top: 6,
                                    child: Icon(t.visible ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                        size: 16, color: t.visible ? tTeal : tMuted),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    Semantics(
                      button: true,
                      label: 'إضافة بطاقة',
                      excludeSemantics: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _add,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.primaryLightActive),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_rounded, size: 32, color: tTealDark),
                              Text('إضافة بطاقة', style: TextStyle(fontWeight: FontWeight.w700, color: tTealDark)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );
}

class _AddTileSheet extends StatefulWidget {
  const _AddTileSheet({required this.category});
  final String category;

  @override
  State<_AddTileSheet> createState() => _AddTileSheetState();
}

class _AddTileSheetState extends State<_AddTileSheet> {
  static const _emojis = ['⭐', '❤️', '🎨', '⚽', '🐶', '🍕', '🎵', '🚌', '🏠', '🧸', '📖', '🌙'];
  final _label = TextEditingController();
  String _emoji = _emojis.first;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('بطاقة جديدة في ${widget.category}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tInk)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in _emojis)
                  AbberChip(e, selected: _emoji == e, onTap: () => setState(() => _emoji = e)),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _label,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 16,
              decoration: InputDecoration(
                hintText: 'الكلمة (مثلاً: رسم)',
                filled: true,
                fillColor: AppColors.primaryLight,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 8),
            tButton('إضافة بطاقة', () {
              final l = _label.text.trim();
              if (l.isEmpty) return;
              Navigator.pop(context, (_emoji, l));
            }, icon: Icons.add_rounded),
          ],
        ),
      );
}

// ===================================================================
// Prepare Session
// ===================================================================

class TherapistPrepareSessionScreen extends StatefulWidget {
  const TherapistPrepareSessionScreen({super.key, required this.child, this.inPerson = false});
  final TherapistChild child;

  /// جلسة حضورية: تحضير (أهداف وملاحظات) بلا زر المكالمة
  final bool inPerson;

  @override
  State<TherapistPrepareSessionScreen> createState() => _TherapistPrepareSessionScreenState();
}

class _TherapistPrepareSessionScreenState extends State<TherapistPrepareSessionScreen> {
  late final _notes = TextEditingController(text: sessionNotes[widget.child.name] ?? '');
  final _goal = TextEditingController();

  TherapistChild get _c => widget.child;

  @override
  void dispose() {
    saveSessionNote(_c.name, _notes.text);
    _notes.dispose();
    _goal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final negatives = _c.week.whereType<Feeling>().where(negativeFeelings.contains).length;
    final letters = arabicLetters.skip((_c.signsDone ~/ 2).clamp(0, arabicLetters.length - 3)).take(3);
    return TPage(
      title: 'تحضير الجلسة',
      bottom: widget.inPerson ? null : SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: tButton('بدء جلسة الفيديو', () {
            saveSessionNote(_c.name, _notes.text);
            // Therapist 21. TODO: WebRTC / Agora (نفس غرفة ولي الأمر)
            final n = DateTime.now();
            // الجلسة المحجوزة هلأ (بتنفتح قبل موعدها بـ 10 دقايق) ← نفس غرفة ولي الأمر
            SessionBooking? live;
            for (final b in bookings.value) {
              if (b.childName == _c.name && !n.isBefore(b.start.subtract(const Duration(minutes: 10))) && n.isBefore(b.end)) {
                live = b;
              }
            }
            Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => TherapistVideoCallScreen(
                        child: _c,
                        therapist: linkRequests.value[_c.name]?.therapist ?? demoTherapists.first,
                        start: live?.start ?? DateTime(n.year, n.month, n.day, n.hour, n.minute))));
          }, icon: Icons.videocam_rounded),
        ),
      ),
      body: ValueListenableBuilder(
        valueListenable: sessionGoals,
        builder: (context, goals, _) {
          final mine = goals[_c.name] ?? const [];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              TCard(
                child: Row(
                  children: [
                    TAvatar(_c.name, photo: _c.photo, radius: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_c.name,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tInk)),
                          Text(_c.nextSession == null ? 'لا توجد جلسة محجوزة' : '${_c.nextSession} · فيديو',
                              style: const TextStyle(color: tTealDark, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              TCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tSection('منذ الجلسة الأخيرة'),
                    Row(
                      children: [
                        _mini('${_c.lessonsThisWeek}', 'دروس'),
                        _mini('${_c.checkInsThisWeek}', 'متابعات'),
                        _mini('$negatives', 'أيام صعبة'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final f in _c.week)
                          Text(f == null ? '–' : feelingEmoji(f), style: const TextStyle(fontSize: 22)),
                      ],
                    ),
                    if (_c.mood case final m? when negativeFeelings.contains(m)) ...[
                      const SizedBox(height: 10),
                      TChip('الأحدث: ${feelingLabel(m)} · بخصوص المدرسة · يريد الحديث',
                          fg: AppColors.secondaryDark, bg: AppColors.secondaryLight),
                    ],
                  ],
                ),
              ),
              TCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tSection('أهداف الجلسة'),
                    for (var i = 0; i < mine.length; i++)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: tTeal,
                        value: mine[i].$2,
                        onChanged: (_) => toggleGoal(_c.name, i),
                        title: Text(mine[i].$1,
                            style: TextStyle(
                                color: tInk,
                                decoration: mine[i].$2 ? TextDecoration.lineThrough : null)),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _goal,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(hintText: 'أضف هدفاً…', isDense: true),
                            onSubmitted: (_) => _addGoal(),
                          ),
                        ),
                        IconButton(tooltip: 'إضافة هدف', onPressed: _addGoal, icon: const Icon(Icons.add_rounded)),
                      ],
                    ),
                  ],
                ),
              ),
              TCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tSection('إشارات للتدريب'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final l in letters)
                          TChip('${l.char}  ${l.name}', fg: tTealDark, bg: AppColors.primaryLight),
                        const TChip('مساعدة', fg: tTealDark, bg: AppColors.primaryLight),
                        const TChip('صديق', fg: tTealDark, bg: AppColors.primaryLight),
                      ],
                    ),
                  ],
                ),
              ),
              TCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tSection('ملاحظات خاصة', trailing: const Icon(Icons.lock_outline_rounded, size: 16, color: tMuted)),
                    TextField(
                      controller: _notes,
                      minLines: 3,
                      maxLines: 6,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'هذه الملاحظات تظهر لك فقط',
                        filled: true,
                        fillColor: AppColors.neutralLight,
                        border:
                            OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _addGoal() {
    final t = _goal.text.trim();
    if (t.isEmpty) return;
    addGoal(_c.name, t);
    _goal.clear();
  }

  Widget _mini(String big, String label) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(12)),
          child: Column(
            children: [
              Text(big, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tInk)),
              Text(label, style: const TextStyle(fontSize: 12, color: tMuted)),
            ],
          ),
        ),
      );
}
