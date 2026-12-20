import 'package:add_2_calendar/add_2_calendar.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../widgets/abber_chip.dart';
import '../models/care_plan_data.dart';
import '../models/child_progress.dart';
import '../models/helper_chat.dart';
import '../models/therapist.dart';
import '../theme/app_colors.dart';
import '../widgets/photo.dart' show photoProvider;
import '../widgets/child_avatar.dart';
import '../widgets/screen_header.dart';
import 'browse_therapists_screen.dart';
import 'child_switcher_sheet.dart';
import 'link_therapist_screens.dart';
import 'main_shell.dart';
import 'messages_screen.dart';
import 'session_screens.dart';

// ===================================================================
// الخطة الشهرية والحجز:
// Review & Pay ← Plan Activated ← Select Date & Time ← Review Booking ← Booking Confirmed
// ===================================================================

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDarkHover;
const _purple = AppColors.secondary;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;
const _line = AppColors.neutralLightActive;

/// مميزات الخطة بالشكل اللي بالتصميم (سطرين الجلسات من خطة الأخصائي)
List<String> planBenefits(CarePlan plan, String therapistFirst, {bool monthWord = false}) => [
      '${sessionsCount(plan.sessionsPerMonth)} فيديو مباشرة ${monthWord ? 'هذا الشهر' : 'شهرياً'}',
      '${plan.sessionMinutes} دقيقة لكل جلسة',
      'مراسلة آمنة مع $therapistFirst',
      'متابعة أسبوعية للأنشطة',
      'تمارين إشارة مخصّصة',
      if (!monthWord) 'متابعة مستمرة للتقدّم',
      'ملخّص تقدّم شهري',
    ];

/// اسم مسار التعلّم (لغة الإشارة الفلسطينية)
String trackOf(ChildProfile c) =>
    usesSignLanguage(c) ? 'مسار لغة الإشارة' : c.program;

bool _top(BuildContext context) => ModalRoute.of(context)?.isCurrent ?? true;

void _snack(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..clearSnackBars()
  ..showSnackBar(SnackBar(content: Text(text)));

// ===== أجزاء مشتركة =====

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(16), this.color = AppColors.surface, this.border});
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final Color? border;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border ?? AppColors.neutralLightHover),
          boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 3))],
        ),
        child: child,
      );
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.bg = AppColors.secondaryLight, this.fg = _purple, this.icon});
  final String text;
  final Color bg, fg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
            Flexible(
              child: Text(text,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, letterSpacing: 0.4, fontWeight: FontWeight.w700, color: fg)),
            ),
          ],
        ),
      );
}

/// صورة الأخصائي (أو أول حرفين) مع علامة ✓ اختيارية
class TherapistAvatar extends StatelessWidget {
  const TherapistAvatar({super.key, required this.therapist, this.radius = 26, this.badge = false});
  final Therapist therapist;
  final double radius;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final initials = therapist.name.replaceAll('د. ', '').split(' ').where((w) => w.isNotEmpty).take(2).map((w) => w[0]).join();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: AppColors.secondaryLight,
          backgroundImage: therapist.photo == null ? null : photoProvider(therapist.photo!),
          child: therapist.photo == null
              ? Text(initials, style: TextStyle(color: _purple, fontWeight: FontWeight.w700, fontSize: radius * 0.6))
              : null,
        ),
        if (badge)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              decoration: const BoxDecoration(color: AppColors.surface, shape: BoxShape.circle),
              child: const Icon(Icons.check_circle, size: 18, color: _tealDark),
            ),
          ),
      ],
    );
  }
}

Widget _therapistName(Therapist t, {double size = 17}) => Row(
      children: [
        Flexible(
          child: Text(t.name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: size, fontWeight: FontWeight.w700, color: _ink)),
        ),
        const SizedBox(width: 4),
        const Icon(Icons.verified, size: 18, color: _tealDark),
      ],
    );

Widget _check(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, size: 20, color: _tealDark),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14, height: 1.3, color: _ink))),
        ],
      ),
    );

Widget _kv(String k, String v, {bool bold = false, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(k, style: const TextStyle(fontSize: 14, color: _grey)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(v,
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 14, fontWeight: bold ? FontWeight.w700 : FontWeight.w600, color: color ?? _ink)),
          ),
        ],
      ),
    );

// أزرار الديزاين سيستم: Large 56 للزر الرئيسي تحت الشاشة
Widget _primary(String text, VoidCallback? onTap, {IconData? icon, bool busy = false}) =>
    AbberButton(text, onTap: onTap, icon: icon, iconAfter: true, busy: busy);

Widget _outlined(String text, VoidCallback onTap, {IconData? icon}) =>
    AbberButton.secondary(text, onTap: onTap, icon: icon ?? Icons.arrow_forward);

Scaffold _page({required String title, required List<Widget> children, Widget? bottom, Widget? action, bool showBack = true, VoidCallback? onBack}) =>
    Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(
              top: false,
              child: Padding(padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 10), child: bottom),
            ),
      body: Column(
        children: [
          ScreenHeader(title: title, action: action, showBack: showBack, onBack: onBack),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 24),
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const SizedBox(height: 14),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );

/// نسخة الطفل الحالية من القائمة (بعد ما انضاف الأخصائي إله)
ChildProfile currentChildFor(ChildProfile c) =>
    demoChildren.firstWhere((x) => x.name == c.name, orElse: () => c);

// ===================================================================
// 2) Plan Activated
// ===================================================================

class PlanActivatedScreen extends StatelessWidget {
  const PlanActivatedScreen({super.key, required this.child, required this.therapist});
  final ChildProfile child;
  final Therapist therapist;

  void _done(BuildContext context) {
    selectChild(child);
    goToHomeTab(context);
  }

  @override
  Widget build(BuildContext context) {
    final sub = subscriptionOf(child);
    final t = therapist;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _done(context);
      },
      child: _page(
        title: 'تم تفعيل الخطة',
        showBack: false,
        action: TextButton(
          onPressed: () => _done(context),
          child: const Text('تم', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ),
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _primary('احجز الجلسة الأولى', () {
              if (!_top(context)) return;
              Navigator.push(context, MaterialPageRoute(builder: (_) => SelectDateTimeScreen(child: child, therapist: t)));
            }, icon: Icons.calendar_month),
            const SizedBox(height: 10),
            _outlined('راسل ${t.firstName}', () {
              if (!_top(context)) return;
              Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conversation: conversationFor(t))));
            }, icon: Icons.chat_outlined),
          ],
        ),
        children: [
          // النجاح
          Column(
            children: [
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryLight,
                  border: Border.all(color: AppColors.primaryLightActive, width: 8),
                ),
                child: const Icon(Icons.check, size: 44, color: _tealDark),
              ),
              const SizedBox(height: 10),
              const _Pill('● تم تأكيد الدفع', bg: AppColors.primaryLight, fg: _tealDark),
              const SizedBox(height: 8),
              const Text('خطتك فعّالة!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _ink)),
              const SizedBox(height: 4),
              Text('أصبح ${child.firstName} مرتبطاً الآن بـ ${t.name}.',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: _grey)),
            ],
          ),
          _Card(
            child: Column(
              children: [
                Row(
                  children: [
                    TherapistAvatar(therapist: t, radius: 26),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [_therapistName(t), Text(t.specialty, style: const TextStyle(fontSize: 13, color: _grey))],
                      ),
                    ),
                    const CircleAvatar(radius: 20, backgroundColor: AppColors.secondaryLight, child: Icon(Icons.medical_services_outlined, size: 20, color: _purple)),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    children: [
                      const Expanded(child: Text('● ربط الرعاية فعّال', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _tealDark))),
                      Text('${child.name}, ${child.age}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _ink)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    _Pill('خطة فعّالة'),
                    Spacer(),
                    _Pill('فعّالة', bg: AppColors.primaryLight, fg: _tealDark, icon: Icons.check_circle_outline),
                  ],
                ),
                const SizedBox(height: 10),
                const Text('خطة الرعاية الشهرية', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                Text.rich(TextSpan(children: [
                  TextSpan(text: t.carePlan.price, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                  const TextSpan(text: ' / شهرياً', style: TextStyle(fontSize: 13, color: _grey)),
                ])),
                if (sub != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(color: AppColors.secondaryLight, borderRadius: BorderRadius.circular(10)),
                    child: Column(
                      children: [
                        _kv('فترة الخطة', shortRange(sub.start, sub.ends)),
                        _kv('تنتهي في', longDate(sub.ends)),
                      ],
                    ),
                  ),
                ],
                const Divider(height: 28, color: _line),
                const Text('مزايا الخطة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                for (final b in planBenefits(t.carePlan, t.firstName, monthWord: true)) _check(b),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('ماذا تريد أن تفعل الآن؟', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('احجز أول جلسة لـ ${child.firstName} أو ابدأ محادثة آمنة مع ${t.firstName}.',
                  style: const TextStyle(fontSize: 14, color: _grey)),
            ],
          ),
        ],
      ),
    );
  }
}

// ===================================================================
// 3) Select Date & Time
// ===================================================================

/// أوقات الجلسات المتاحة باليوم (ساعة، دقيقة)
const sessionSlots = [(10, 0), (12, 30), (14, 0), (16, 0), (18, 0)];

/// يوم متاح للحجز؟ (بعد اليوم، والجمعة والسبت والأحد عطلة العيادة)
// TODO: من تقويم الأخصائي الحقيقي
bool dayAvailable(DateTime d) {
  final now = childModeClock();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  return day.isAfter(today) &&
      day.difference(today).inDays <= 60 &&
      d.weekday != DateTime.friday &&
      d.weekday != DateTime.saturday &&
      d.weekday != DateTime.sunday;
}

/// وقت محجوز عند الأخصائي؟ (DEMO: الساعة 2 محجوزة بالأيام الزوجية)
bool slotTaken(DateTime d, (int, int) slot) => slot.$1 == 14 && d.day.isEven;

class SelectDateTimeScreen extends StatefulWidget {
  const SelectDateTimeScreen(
      {super.key, required this.child, required this.therapist, this.reschedule, this.firstSession = false});

  /// تغيير موعد جلسة محجوزة (null = حجز جديد)
  final SessionBooking? reschedule;

  /// أول جلسة مع أخصائي جديد: طلب حجز (الأخصائي بيوافق، وبعدها الدفع)
  final bool firstSession;
  final ChildProfile child;
  final Therapist therapist;

  @override
  State<SelectDateTimeScreen> createState() => _SelectDateTimeScreenState();
}

class _SelectDateTimeScreenState extends State<SelectDateTimeScreen> {
  late DateTime _month = () {
    final n = childModeClock();
    return DateTime(n.year, n.month);
  }();
  DateTime? _day;
  (int, int)? _slot;

  ChildProfile get _c => widget.child;
  Therapist get _t => widget.therapist;

  DateTime? get _start => _day == null || _slot == null ? null : DateTime(_day!.year, _day!.month, _day!.day, _slot!.$1, _slot!.$2);

  String get _tz {
    final o = DateTime.now().timeZoneOffset;
    final h = o.inHours;
    return 'GMT${h >= 0 ? '+' : ''}$h';
  }

  @override
  Widget build(BuildContext context) {
    final plan = _t.carePlan;
    final booked = sessionsBooked(_c);
    final left = sessionsLeft(_c);
    // تغيير الموعد ما بياخد من الرصيد
    final full = left == 0 && widget.reschedule == null && !widget.firstSession;
    final start = _start;
    return _page(
      title: widget.reschedule == null ? 'اختر التاريخ والوقت' : 'تغيير موعد الجلسة',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!widget.firstSession) ...[
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.verified_outlined, size: 14, color: _grey),
                SizedBox(width: 4),
                Flexible(child: Text('مشمولة في خطة الرعاية الشهرية • \$0.00 اليوم', style: TextStyle(fontSize: 12, color: _grey))),
              ],
            ),
            const SizedBox(height: 8),
          ],
          _primary('مراجعة الحجز', start == null || full
              ? null
              : () {
                  if (!_top(context)) return;
                  Navigator.push(context, MaterialPageRoute(builder: (_) => ReviewBookingScreen(child: _c, therapist: _t, start: start, replacing: widget.reschedule, firstSession: widget.firstSession)));
                }, icon: Icons.arrow_forward),
        ],
      ),
      children: [
        _Card(
          child: Column(
            children: [
              Row(
                children: [
                  TherapistAvatar(therapist: _t, radius: 24, badge: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _therapistName(_t, size: 16),
                        Text(_t.specialty, style: const TextStyle(fontSize: 12, color: _grey)),
                      ],
                    ),
                  ),
                  widget.firstSession
                      ? const _Pill('● أول جلسة', bg: AppColors.primaryLight, fg: _tealDark)
                      : const _Pill('● الخطة فعّالة', bg: AppColors.primaryLight, fg: _tealDark),
                ],
              ),
              const Divider(height: 22, color: _line),
              Row(
                children: [
                  const Icon(Icons.child_care, size: 18, color: _tealDark),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text.rich(TextSpan(children: [
                      const TextSpan(text: 'جلسة '),
                      TextSpan(text: _c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: ' • ${_c.age} سنوات'),
                    ]), style: const TextStyle(fontSize: 13, color: _ink)),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (widget.firstSession) _firstSessionPlan() else _Card(
          color: full ? AppColors.warningLight : AppColors.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.videocam_outlined, color: _tealDark),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(full ? 'لا توجد جلسات متبقية هذا الشهر' : '${sessionsCount(left)} متاحة',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        const Text('مشمولة في خطة الرعاية الشهرية الفعّالة', style: TextStyle(fontSize: 12, color: _grey)),
                      ],
                    ),
                  ),
                  if (!full) const _Pill('دون رسوم إضافية', bg: AppColors.primaryLight, fg: _tealDark),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                  full
                      ? 'حجزت كل الجلسات (${plan.sessionsLabel}) لهذه الفترة. تتجدّد جلساتك مع خطتك.'
                      : 'تشمل خطتك ${plan.sessionsLabel} مدة كل منها ${plan.sessionMinutes} دقيقة (فيديو فردي) في هذه الفترة.',
                  style: const TextStyle(fontSize: 13, height: 1.4, color: _ink)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                      child: Text(full ? 'تم حجز كل الجلسات' : 'حجز الجلسة ${booked + 1} من ${plan.sessionsPerMonth}',
                          style: const TextStyle(fontSize: 12, color: _grey))),
                  const Text('مغطّاة بالكامل من الخطة', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _tealDark)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (booked + (full ? 0 : 1)) / plan.sessionsPerMonth,
                  minHeight: 6,
                  backgroundColor: AppColors.secondaryLight,
                  color: _teal,
                ),
              ),
            ],
          ),
        ),
        _calendar(),
        if (_day != null) _times(),
        if (start != null) _details(start),
      ],
    );
  }

  /// الخطة اللي بتتفعّل بعد موافقة الأخصائي والدفع (أول جلسة)
  Widget _firstSessionPlan() {
    final plan = _t.carePlan;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.videocam_outlined, color: _tealDark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 18: خيارين للدفع (خطة شهرية أو جلسة وحدة)، والاختيار بمراجعة الحجز
                    const Text('خيارات الدفع', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    Text(
                        '${plan.priceUsd} دولار شهرياً لـ${plan.sessionsLabel}، أو ${plan.singleSessionUsd} دولار للجلسة الواحدة. '
                        'تختار طريقة الدفع في الخطوة الجاية.',
                        style: const TextStyle(fontSize: 12, height: 1.4, color: _grey)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('تشمل الخطة ${plan.sessionsLabel} علاج فردية عن بُعد كل شهر، مدة كل منها ${plan.sessionMinutes} دقيقة.',
              style: const TextStyle(fontSize: 13, height: 1.4, color: _ink)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Text('أول جلسة من ${plan.sessionsLabel}', style: const TextStyle(fontSize: 12, color: _grey))),
              const Text('بعد التفعيل', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _tealDark)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: 1 / plan.sessionsPerMonth,
              minHeight: 6,
              backgroundColor: AppColors.secondaryLight,
              color: _teal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _calendar() {
    final first = DateTime(_month.year, _month.month);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday % 7; // الأحد أول عمود
    final now = childModeClock();
    final canBack = _month.isAfter(DateTime(now.year, now.month));
    final canNext = _month.isBefore(DateTime(now.year, now.month + 2));
    Widget arrow(IconData i, bool on, int delta) => IconButton(
          tooltip: delta < 0 ? 'الشهر السابق' : 'الشهر التالي',
          icon: Icon(i, color: on ? _ink : AppColors.neutralLightActive),
          onPressed: on ? () => setState(() => _month = DateTime(_month.year, _month.month + delta)) : null,
        );
    return _Card(
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('اختر تاريخاً', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    Text('اختر يوماً متاحاً', style: TextStyle(fontSize: 12, color: _grey)),
                  ],
                ),
              ),
              arrow(Icons.chevron_left, canBack, -1),
              Text('${monthName(_month.month)}\n${_month.year}',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
              arrow(Icons.chevron_right, canNext, 1),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final d in arabicDaysFromSunday)
                Expanded(child: Center(child: Text(d, style: const TextStyle(fontSize: 11, color: _grey)))),
            ],
          ),
          const SizedBox(height: 6),
          for (var w = 0; w < ((lead + days) / 7).ceil(); w++)
            Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: () {
                      final n = w * 7 + i - lead + 1;
                      if (n < 1 || n > days) return const SizedBox(height: 44);
                      final date = DateTime(_month.year, _month.month, n);
                      final on = dayAvailable(date);
                      final sel = _day != null && date == DateTime(_day!.year, _day!.month, _day!.day);
                      return Semantics(
                        key: ValueKey('day-${date.month}-$n'),
                        button: on,
                        selected: sel,
                        label: '${fullDate(date)}${on ? '' : '، غير متاح'}',
                        excludeSemantics: true,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: on ? () => setState(() {
                                _day = date;
                                _slot = null;
                              }) : null,
                          child: SizedBox(
                            height: 44,
                            child: Center(
                              child: Container(
                                width: 38,
                                height: 38,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: sel ? _teal : null,
                                  border: sel ? Border.all(color: AppColors.primaryLightActive, width: 3) : null,
                                ),
                                child: Text('$n',
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: on ? FontWeight.w700 : FontWeight.w400,
                                        color: sel ? Colors.white : on ? _ink : AppColors.neutralLightActive)),
                              ),
                            ),
                          ),
                        ),
                      );
                    }(),
                  ),
              ],
            ),
          const Divider(height: 20, color: _line),
          const Wrap(
            spacing: 14,
            alignment: WrapAlignment.center,
            children: [
              _Legend(_teal, 'المحدّد'),
              _Legend(_ink, 'متاح'),
              _Legend(AppColors.neutralLightActive, 'غير متاح'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _times() {
    final day = _day!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('الأوقات المتاحة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        Text('الأوقات معروضة بتوقيتك المحلي ($_tz)', style: const TextStyle(fontSize: 12, color: _grey)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final s in sessionSlots)
              LayoutBuilder(builder: (context, c) {
                final taken = slotTaken(day, s);
                final sel = _slot == s;
                final label = clockOnly(DateTime(2000, 1, 1, s.$1, s.$2));
                return SizedBox(
                  width: (MediaQuery.sizeOf(context).width - AppSpacing.screen * 2 - 10) / 2,
                  height: 52,
                  child: Semantics(
                    key: ValueKey('slot-$label'),
                    button: !taken,
                    selected: sel,
                    label: '$label${taken ? '، محجوز' : ''}',
                    excludeSemantics: true,
                    child: Material(
                      color: sel ? _teal : taken ? AppColors.secondaryLight : AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: taken ? null : () => setState(() => _slot = s),
                        child: Center(
                          child: Text(sel ? '✓ $label' : label,
                              style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  decoration: taken ? TextDecoration.lineThrough : null,
                                  color: sel ? Colors.white : taken ? AppColors.neutral : _ink)),
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ],
    );
  }

  Widget _details(DateTime start) {
    final end = start.add(Duration(minutes: _t.carePlan.sessionMinutes));
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.chat_outlined, color: _tealDark, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('تفاصيل الجلسة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    Text('جلسة فيديو مع ${_t.firstName}', style: const TextStyle(fontSize: 12, color: _grey)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 22, color: _line),
          _kv('التاريخ', fullDate(start)),
          _kv('الموعد', '${timeRange(start, end)} $_tz'),
          _kv('المدة', '${_t.carePlan.sessionMinutes} دقيقة'),
          _kv('الأخصائي', _t.name, color: _tealDark),
          _kv('الطفل', _c.name),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.secondaryLight, borderRadius: BorderRadius.circular(10)),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info, size: 16, color: _purple),
                SizedBox(width: 8),
                Expanded(
                  child: Text('مواعيد مرنة: يمكنك تغيير الموعد أو إلغاؤه حتى 12 ساعة قبل الجلسة دون أن يؤثر على رصيدك الشهري.',
                      style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.secondaryDark)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.text);
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 5, backgroundColor: color),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(fontSize: 12, color: _grey)),
        ],
      );
}

// ===================================================================
// 4) Review Booking
// ===================================================================

class ReviewBookingScreen extends StatefulWidget {
  const ReviewBookingScreen(
      {super.key, required this.child, required this.therapist, required this.start, this.replacing, this.firstSession = false});

  /// أول جلسة: بيبعت طلب حجز للأخصائي بدل ما يحجز مباشرة
  final bool firstSession;

  /// الجلسة القديمة اللي بنغيّر موعدها
  final SessionBooking? replacing;
  final ChildProfile child;
  final Therapist therapist;
  final DateTime start;

  @override
  State<ReviewBookingScreen> createState() => _ReviewBookingScreenState();
}

class _ReviewBookingScreenState extends State<ReviewBookingScreen> {
  final _note = TextEditingController();
  bool _remind = true;
  bool _shareReports = true;
  bool _allowMessaging = true;

  /// "دفع لكل جلسة" بدل الخطة الشهرية (أول جلسة)
  bool _single = false;

  ChildProfile get _c => widget.child;
  Therapist get _t => widget.therapist;

  /// جلسة حضورية بعيادة الأخصائي (إذا بيقدّمها). تغيير موعد ← نفس نوع الجلسة القديمة
  late bool _inPerson = widget.replacing?.inPerson ?? (!_t.offersVideo && _t.offersInPerson);

  /// الأخصائي بيقدّم النوعين ← ولي الأمر بيختار
  bool get _canChoose => _t.offersInPerson && _t.offersVideo;

  Widget _modeChoice() => Wrap(
        spacing: 8,
        children: [
          for (final (inPerson, label, icon) in const [
            (false, 'جلسة فيديو', Icons.videocam_outlined),
            (true, 'حضوري', Icons.location_on_outlined),
          ])
            AbberChip(label,
                key: ValueKey('mode-${inPerson ? 'inperson' : 'video'}'),
                icon: icon,
                selected: _inPerson == inPerson,
                onTap: () => setState(() => _inPerson = inPerson)),
        ],
      );

  /// خيار طريقة دفع (راديو): السعر يسار، العنوان والوصف يمين
  Widget _payOption({
    required Key key,
    required bool on,
    required String title,
    required String sub,
    required String price,
    required String per,
    String? tag,
    required VoidCallback onTap,
  }) =>
      Semantics(
        key: key,
        button: true,
        selected: on,
        label: '$title $price $per',
        excludeSemantics: true,
        child: Material(
          color: on ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: on ? _teal : AppColors.neutralLightActive, width: on ? 1.5 : 1),
              ),
              child: Row(
                children: [
                  Icon(on ? Icons.radio_button_checked : Icons.radio_button_off,
                      size: 20, color: on ? _teal : AppColors.neutralLightActive),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
                            if (tag != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                    color: AppColors.successLight, borderRadius: BorderRadius.circular(999)),
                                child: Text(tag,
                                    style: const TextStyle(
                                        fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.success)),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(sub, style: const TextStyle(fontSize: 13, color: AppColors.neutralDarkActive)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(price,
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: on ? _teal : _ink)),
                      Text(per, style: const TextStyle(fontSize: 12, color: _grey)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _confirm() {
    if (!_top(context)) return;
    final old = widget.replacing;
    final b = old == null
        ? bookSession(_c, _t, widget.start, note: _note.text.trim(), remind: _remind, inPerson: _inPerson)
        : rescheduleSession(_c, old, widget.start, note: _note.text.trim(), remind: _remind, inPerson: _inPerson);
    // TODO: تذكير (local notification) قبل الجلسة بـ 30 دقيقة
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
          builder: (_) => BookingConfirmedScreen(child: _c, booking: b, rescheduled: old != null)),
      (route) => route.isFirst,
    );
  }

  /// أول جلسة: طلب حجز ← الأخصائي بيوافق ← الدفع خلال 24 ساعة
  Future<void> _sendRequest() async {
    if (!_top(context)) return;
    sendLinkRequest(_c, _t,
        firstSession: widget.start,
        note: _note.text.trim(),
        remind: _remind,
        shareReports: _shareReports,
        allowMessaging: _allowMessaging,
        singleSession: _single,
        inPerson: _inPerson);
    final nav = Navigator.of(context);
    showDialog<void>(context: context, barrierDismissible: false, builder: (_) => const _RequestSentDialog());
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    nav.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => LinkRequestScreen(child: _c)),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.start;
    final plan = _t.carePlan;
    // تغيير الموعد ما بيزيد عدد الجلسات
    final n = sessionsBooked(_c) + (widget.replacing == null ? 1 : 0);
    return _page(
      title: 'مراجعة الحجز',
      bottom: widget.firstSession
          ? _primary('إرسال طلب الحجز', _sendRequest)
          : _primary('تأكيد الحجز', _confirm, icon: Icons.arrow_forward),
      children: [
        _Card(
          child: Column(
            children: [
              Row(
                children: [
                  TherapistAvatar(therapist: _t, radius: 28, badge: true),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _therapistName(_t),
                        Text(_t.specialty, style: const TextStyle(fontSize: 12, color: _grey)),
                        Text(_t.clinic, style: const TextStyle(fontSize: 12, color: _grey)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    const Icon(Icons.child_care, size: 18, color: _tealDark),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(TextSpan(children: [
                        const TextSpan(text: 'جلسة '),
                        TextSpan(text: _c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        TextSpan(text: ' · ${_c.age} سنوات'),
                      ]), style: const TextStyle(fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('تفاصيل الجلسة', style: TextStyle(fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w600, color: _grey)),
              const SizedBox(height: 6),
              _kv('التاريخ', fullDate(start), bold: true),
              _kv('الوقت', timeRange(start, start.add(Duration(minutes: plan.sessionMinutes))), bold: true),
              if (_canChoose) ...[
                const SizedBox(height: 6),
                _modeChoice(),
                const SizedBox(height: 6),
              ] else
                _kv('النوع', _inPerson ? 'جلسة حضورية' : 'جلسة فيديو', bold: true),
              _kv('المدة', '${plan.sessionMinutes} دقيقة', bold: true),
              if (_inPerson) _kv('المكان', _t.inPersonAddress, bold: true),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(TextSpan(children: [
              TextSpan(text: 'هل هناك ما تريد أن يركّز عليه ${_t.firstName}؟ ', style: const TextStyle(fontWeight: FontWeight.w600)),
              const TextSpan(text: '(اختياري)', style: TextStyle(color: _grey)),
            ]), style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              maxLines: 3,
              minLines: 2,
              decoration: InputDecoration(
                hintText: 'مثال: ${_c.firstName} متوتر بسبب اختبار في المدرسة…',
                hintStyle: const TextStyle(color: AppColors.neutral, fontSize: 14),
                filled: true,
                fillColor: AppColors.surface,
                border: AppInputBorders.idle(),
                enabledBorder: AppInputBorders.idle(),
                focusedBorder: AppInputBorders.focused(),
              ),
            ),
          ],
        ),
        if (widget.firstSession) ...[
          _Card(
            color: AppColors.primaryLight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('أذونات المشاركة', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _tealDark)),
                _toggle('مشاركة تقارير التقدّم', _shareReports, (v) => setState(() => _shareReports = v)),
                _toggle('مراسلة آمنة · ستكرزات تحت 10 سنين وكتابة من 10', _allowMessaging, (v) => setState(() => _allowMessaging = v)),
              ],
            ),
          ),
          // اختر طريقة الدفع: خطة شهرية (الأوفر) أو دفع لكل جلسة
          const Text('اختر طريقة الدفع', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink)),
          _payOption(
            key: const ValueKey('pay-monthly'),
            on: !_single,
            title: 'خطة شهرية',
            sub: '${plan.sessionsLabel} شهرياً، يعني ${plan.perSessionInPlan} دولار للجلسة',
            price: plan.price,
            per: '/ شهرياً',
            tag: 'الأوفر',
            onTap: () => setState(() => _single = false),
          ),
          _payOption(
            key: const ValueKey('pay-single'),
            on: _single,
            title: 'دفع لكل جلسة',
            sub: 'بدون اشتراك، تدفع عند كل حجز',
            price: '\$${plan.singleSessionUsd}',
            per: '/ للجلسة',
            onTap: () => setState(() => _single = true),
          ),
          const Text('الدفع بعد موافقة الأخصائية على الموعد. تقدر تغيّر طريقة الدفع لاحقاً من «خطتي».',
              style: TextStyle(fontSize: 12, height: 1.5, color: _grey)),
        ] else
        _Card(
          color: AppColors.primaryLight,
          border: AppColors.primaryLightActive,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('مشمولة في خطتك', style: TextStyle(fontSize: 12, letterSpacing: 0.6, fontWeight: FontWeight.w700, color: _tealDark)),
                    Text('خطة الرعاية الشهرية · الجلسة $n من ${plan.sessionsPerMonth} هذا الشهر',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _ink)),
                  ],
                ),
              ),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('\$0.00', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  Text('اليوم', style: TextStyle(fontSize: 12, color: _grey)),
                ],
              ),
            ],
          ),
        ),
        _Card(
          padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
          child: Row(
            children: [
              const Icon(Icons.notifications_active_outlined, color: AppColors.secondaryDark),
              const SizedBox(width: 12),
              const Expanded(child: Text('ذكّرني قبل 30 دقيقة', style: TextStyle(fontSize: 15))),
              Switch(value: _remind, activeThumbColor: Colors.white, activeTrackColor: AppColors.secondary, onChanged: (v) => setState(() => _remind = v)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.secondaryLight, borderRadius: BorderRadius.circular(12)),
          child: const Row(
            children: [
              Icon(Icons.event_repeat, size: 20, color: AppColors.secondaryDark),
              SizedBox(width: 10),
              Expanded(child: Text('تغيير الموعد أو الإلغاء مجاناً حتى 12 ساعة قبل بدء الجلسة.', style: TextStyle(fontSize: 12, height: 1.4, color: _ink))),
            ],
          ),
        ),
      ],
    );
  }
}

// ===================================================================
// 5) Booking Confirmed
// ===================================================================

class BookingConfirmedScreen extends StatelessWidget {
  const BookingConfirmedScreen({super.key, required this.child, required this.booking, this.rescheduled = false});
  final bool rescheduled;
  final ChildProfile child;
  final SessionBooking booking;

  void _home(BuildContext context) {
    selectChild(child);
    goToHomeTab(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = booking.therapist;
    final plan = t.carePlan;
    final booked = sessionsBooked(child);
    final left = sessionsLeft(child);
    final first = booked == 1;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _home(context);
      },
      child: _page(
        title: 'تم تأكيد الحجز',
        showBack: false,
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _primary('العودة للرئيسية', () => _home(context), icon: Icons.arrow_forward),
            const SizedBox(height: 10),
            _outlined('إضافة إلى التقويم', () async {
              // بيفتح تطبيق التقويم بالجهاز والموعد معبّى
              final ok = await Add2Calendar.addEvent2Cal(Event(
                title: '${booking.modeLabel} مع ${t.name}',
                description: booking.inPerson
                    ? 'جلسة عبّر لـ ${child.name} في عيادة ${t.name}.'
                    : 'جلسة عبّر لـ ${child.name}. انضم من تطبيق عبّر قبل الموعد بـ 10 دقائق.',
                location: booking.inPerson ? t.inPersonAddress : 'تطبيق عبّر (فيديو)',
                startDate: booking.start,
                endDate: booking.end,
                androidParams: const AndroidParams(emailInvites: []),
              ));
              if (!ok && context.mounted) _snack(context, 'تعذّر فتح تطبيق التقويم');
            }, icon: Icons.edit_calendar_outlined),
          ],
        ),
        children: [
          Column(
            children: [
              const CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.primaryLight,
                child: CircleAvatar(radius: 30, backgroundColor: _teal, child: Icon(Icons.event_available, color: Colors.white, size: 30)),
              ),
              const SizedBox(height: 8),
              const _Pill('● مؤكد', bg: AppColors.successLightHover, fg: AppColors.successDark),
              const SizedBox(height: 8),
              Text(rescheduled ? 'تم نقل جلستك!' : 'تم حجز جلستك!',
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: 'تم تأكيد ${first ? 'أول ' : ''}${booking.inPerson ? 'جلسة حضورية' : 'جلسة فيديو'} لـ ${child.firstName} مع '),
                  TextSpan(text: t.name, style: const TextStyle(fontWeight: FontWeight.w700, color: _ink)),
                  const TextSpan(text: '.'),
                ]),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: _grey),
              ),
            ],
          ),
          _Card(
            border: AppColors.primaryLightActive,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const _Pill('الجلسة القادمة', bg: AppColors.primaryLight, fg: _tealDark),
                    const Spacer(),
                    booking.inPerson
                        ? const _Pill('حضوري', bg: AppColors.primaryLight, fg: _tealDark, icon: Icons.location_on)
                        : const _Pill('مكالمة فيديو', bg: AppColors.primaryLight, fg: _tealDark, icon: Icons.videocam),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 18, color: _tealDark),
                    const SizedBox(width: 8),
                    Expanded(child: Text(fullDate(booking.start), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                  ],
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 26, top: 4),
                  child: Text(timeRange(booking.start, booking.end),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _teal)),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 26, top: 6),
                  child: Row(
                    children: [
                      Expanded(child: Text('${booking.modeLabel} مدتها ${booking.minutes} دقيقة', style: const TextStyle(fontSize: 13, color: _grey))),
                      const _Pill('بتوقيتك المحلي', bg: AppColors.neutralLight, fg: _grey),
                    ],
                  ),
                ),
                if (booking.inPerson && t.inPersonAddress.isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.location_on_outlined, size: 18, color: _tealDark),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(t.inPersonAddress,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _ink))),
                      ],
                    ),
                  ),
                const Divider(height: 26, color: _line),
                Row(
                  children: [
                    TherapistAvatar(therapist: t, radius: 24, badge: true),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _therapistName(t, size: 15),
                          Text(t.specialty, style: const TextStyle(fontSize: 12, color: _grey)),
                          Text('جلسة ${child.name} • العمر ${child.age}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'راسل ${t.firstName}',
                      icon: const Icon(Icons.chat, color: _purple),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conversation: conversationFor(t)))),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.credit_card, color: _purple),
                    SizedBox(width: 8),
                    Expanded(child: Text('الخطة الشهرية', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                    _Pill('فعّالة', bg: AppColors.successLightHover, fg: AppColors.successDark),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: Text('تم حجز $booked من ${plan.sessionsPerMonth} جلسات', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
                    Text('${(booked * 100 / plan.sessionsPerMonth).round()}%', style: const TextStyle(fontSize: 13, color: _grey)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: booked / plan.sessionsPerMonth,
                    minHeight: 7,
                    backgroundColor: AppColors.neutralLight,
                    color: _teal,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                          left == 0 ? 'تم حجز كل الجلسات لهذه الفترة.' : 'متبقٍّ ${sessionsCount(left)} فيديو في هذه الفترة.',
                          style: const TextStyle(fontSize: 12, color: _grey)),
                    ),
                    const _Pill('بلا رسوم إضافية', bg: AppColors.primaryLight, fg: _tealDark),
                  ],
                ),
              ],
            ),
          ),
          if (booking.remind)
            _Card(
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.notifications_active, color: _teal),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('التذكير مفعّل', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        Text('سنُذكّرك قبل بدء الجلسة بـ 30 دقيقة.', style: TextStyle(fontSize: 12, color: _grey)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          _Card(
            color: AppColors.secondaryLight,
            border: AppColors.secondaryLightActive,
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(radius: 14, backgroundColor: _purple, child: Icon(Icons.info_outline, size: 16, color: Colors.white)),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('قبل الجلسة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _purple)),
                      SizedBox(height: 2),
                      Text('تأكد من شحن جهازك وجاهزية الكاميرا والإنترنت. تعمل الكاميرا أثناء الجلسة فقط، ولا يتم تسجيل أي شيء.',
                          style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.secondaryDark)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ===================================================================
// تفاصيل الموعد (من الـ Home)
// ===================================================================

Future<void> showBookingDetails(BuildContext context, ChildProfile child, SessionBooking b) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => SessionDetailsScreen(child: child, booking: b)));

// ===================================================================
// خطتي (من Profile). الدفع والتجديد بتطبيق المحفظة/البنك وبيتأكدوا تلقائيًا (Webhook).
// ===================================================================

class MyPlanScreen extends StatelessWidget {
  const MyPlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: subscriptions,
      builder: (context, subs, _) {
        final items = [
          for (final c in demoChildren)
            if (subs[c.name] case final s?) (c, s),
        ];
        return _page(
          title: 'خطتي',
          children: [
            if (items.isEmpty)
              _Card(
                child: Column(
                  children: [
                    const Icon(Icons.workspace_premium_outlined, size: 40, color: _teal),
                    const SizedBox(height: 10),
                    const Text('لا توجد خطط فعّالة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    const Text(
                        'عندما يوافق الأخصائي على الموعد وتدفع الخطة، تتفعّل تلقائيًا وتظهر هنا.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, height: 1.45, color: _grey)),
                    if (hasChildren) ...[
                      const SizedBox(height: 14),
                      _outlined('اربط بأخصائي', () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => TherapistsBrowseScreen(child: currentChild)));
                      }, icon: Icons.link),
                    ],
                  ],
                ),
              ),
            for (final (c, s) in items) _planCard(context, c, s),
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 16, color: _grey),
                SizedBox(width: 6),
                Expanded(
                  child: Text('يحدّد أخصائيك الخطة، وتدفعها عبر جوال باي أو البنك أو المحفظة. تتجدّد عند دفع الشهر الجديد.',
                      style: TextStyle(fontSize: 12, height: 1.4, color: _grey)),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _planCard(BuildContext context, ChildProfile c, CareSubscription s) {
    final t = s.therapist;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ChildAvatar(radius: 20, name: c.name, photo: c.photo),
              const SizedBox(width: 10),
              Expanded(child: Text(c.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
              s.isActive
                  ? const _Pill('فعّالة', bg: AppColors.successLightHover, fg: AppColors.successDark)
                  : const _Pill('انتهت', bg: AppColors.warningLightHover, fg: AppColors.warningDark),
            ],
          ),
          const Divider(height: 22, color: _line),
          Row(
            children: [
              TherapistAvatar(therapist: t, radius: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_therapistName(t, size: 14), Text(t.specialty, style: const TextStyle(fontSize: 12, color: _grey))],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _kv('خطة الرعاية الشهرية', '${t.carePlan.price} / شهرياً', bold: true),
          _kv('فترة الخطة', shortRange(s.start, s.ends)),
          _kv(s.isActive ? 'تنتهي في' : 'انتهت في', longDate(s.ends)),
          if (s.isActive) ...[
            _kv('جلسات هذه الفترة', 'محجوز ${sessionsBooked(c)} من ${t.carePlan.sessionsPerMonth}'),
            const SizedBox(height: 10),
            _primary('احجز جلسة', sessionsLeft(c) == 0
                ? null
                : () => Navigator.push(context, MaterialPageRoute(builder: (_) => SelectDateTimeScreen(child: c, therapist: t))),
                icon: Icons.calendar_month),
          ] else ...[
            const SizedBox(height: 6),
            const Text('جدّد الخطة بالدفع عبر جوال باي أو البنك أو المحفظة، وتتفعّل تلقائيًا لشهر جديد.',
                style: TextStyle(fontSize: 13, height: 1.4, color: _grey)),
          ],
        ],
      ),
    );
  }
}

/// تم إرسال طلب الحجز (بتختفي لحالها)
class _RequestSentDialog extends StatelessWidget {
  const _RequestSentDialog();

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: const Padding(
          padding: EdgeInsets.fromLTRB(28, 32, 28, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 44,
                backgroundColor: AppColors.primaryLight,
                child: CircleAvatar(radius: 26, backgroundColor: AppColors.primaryDeep, child: Icon(Icons.check_rounded, color: Colors.white, size: 30)),
              ),
              SizedBox(height: 18),
              Text('تم إرسال طلب الحجز بنجاح', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );
}

Widget _toggle(String text, bool value, ValueChanged<bool> onChanged) => Row(
      children: [
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: Colors.white,
          activeTrackColor: _purple,
        ),
      ],
    );
