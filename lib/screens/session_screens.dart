import 'package:flutter/material.dart';

import '../models/care_plan_data.dart';
import '../models/child_progress.dart' show childModeClock;
import '../models/helper_chat.dart' show clockOnly;
import '../widgets/child_avatar.dart';
import '../widgets/maps_link.dart';
import 'main_shell.dart' show goToHomeTab;
import '../theme/app_colors.dart';
import '../widgets/app_ui.dart';
import 'care_plan_screens.dart';
import 'child_switcher_sheet.dart';
import 'messages_screen.dart';
import 'video_session_screen.dart';

Widget _kv(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(k, style: const TextStyle(fontSize: 13, color: uiGrey)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(v,
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: uiInk)),
          ),
        ],
      ),
    );

String _tz() {
  final h = DateTime.now().timeZoneOffset.inHours;
  return 'GMT${h >= 0 ? '+' : ''}$h';
}

Widget _therapistHeader(SessionBooking b, {required String pill, required (Color, Color) pillColors, String? sub}) =>
    Row(
      children: [
        TherapistAvatar(therapist: b.therapist, radius: 24, badge: false),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(sub == null ? b.therapist.name : 'جلسة مع ${b.therapist.name}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: uiInk)),
              Text(sub ?? b.therapist.specialty,
                  overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: uiGrey)),
            ],
          ),
        ),
        AppPill(pill, bg: pillColors.$1, fg: pillColors.$2),
      ],
    );

// ===================================================================
// تفاصيل الجلسة (جلسة جاية)
// ===================================================================

class SessionDetailsScreen extends StatelessWidget {
  const SessionDetailsScreen({super.key, required this.child, required this.booking});
  final ChildProfile child;
  final SessionBooking booking;

  Future<void> _cancel(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('إلغاء هذه الجلسة؟'),
        content: const Text('ستعود الجلسة إلى رصيد خطتك الشهرية.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إبقاء')),
          TextButton(
              onPressed: () => Navigator.pop(d, true),
              child: const Text('إلغاء الجلسة', style: TextStyle(color: AppColors.errorDark))),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      cancelBooking(child, booking);
      Navigator.pop(context);
      showAppSnack(context, 'تم إلغاء الجلسة');
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final joinable = isJoinable(b);
    final changeable = canCancelBooking(b);
    return AppPage(
      title: 'تفاصيل الجلسة',
      children: [
        AppCard(
          child: Column(
            children: [
              _therapistHeader(b, pill: 'مؤكد', pillColors: AppPill.success),
              const Divider(height: 24, color: uiLine),
              _kv('التاريخ', fullDate(b.start)),
              _kv('الوقت', '${timeRange(b.start, b.end)} (${_tz()})'),
              _kv('نوع الجلسة', b.modeLabel),
              if (b.inPerson && b.therapist.inPersonAddress.isNotEmpty) _kv('المكان', b.therapist.inPersonAddress),
              _kv('الطفل', '${child.name} · ${child.age} سنوات'),
              if (b.note.isNotEmpty) _kv('ملاحظتك', b.note),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('قبل الجلسة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: uiInk)),
              const SizedBox(height: 8),
              for (final t in b.inPerson
                  ? ['الوصول قبل الموعد بـ 10 دقائق', 'إحضار أي أدوات يستعملها ${child.firstName} للتواصل', 'إبلاغ الأخصائي مبكرًا إذا تأخرت']
                  : ['اتصال إنترنت ثابت', 'مكان هادئ ومضاء جيدًا', '${child.firstName} جالس بجانبك أمام الكاميرا'])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline, size: 20, color: AppColors.success),
                      const SizedBox(width: 10),
                      Expanded(child: Text(t, style: const TextStyle(fontSize: 14, color: uiInk))),
                    ],
                  ),
                ),
            ],
          ),
        ),
        InfoNote(changeable
            ? 'يمكنك تغيير الموعد أو إلغاؤه مجانًا حتى 12 ساعة قبل بدء الجلسة.'
            : 'لم يعد ممكنًا تغيير الموعد أو إلغاؤه، فقد بقي أقل من 12 ساعة على الجلسة.'),
        if (b.inPerson)
          // الجلسة الحضورية: الخريطة بدل "انضم إلى الجلسة"
          PrimaryButton('افتح الخريطة',
              icon: Icons.map_outlined,
              onTap: b.therapist.inPersonAddress.isEmpty ? null : () => openAddressInMaps(context, b.therapist.inPersonAddress))
        else ...[
          PrimaryButton('انضم إلى الجلسة',
              icon: Icons.videocam_outlined,
              onTap: joinable
                  ? () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => SessionLobbyScreen(booking: b, child: child)))
                  : null),
          const Center(
            child: Text('يُفتح الدخول قبل 10 دقائق من الموعد', style: TextStyle(fontSize: 12, color: uiGrey)),
          ),
        ],
        if (changeable) ...[
          SecondaryButton('تغيير الموعد',
              onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SelectDateTimeScreen(child: child, therapist: b.therapist, reschedule: b)))),
          Center(
            child: TextButton(
              onPressed: () => _cancel(context),
              child: const Text('إلغاء الجلسة',
                  style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.errorDark)),
            ),
          ),
        ],
      ],
    );
  }
}

// ===================================================================
// ملخّص الجلسة (جلسة خلصت)
// ===================================================================

class SessionSummaryScreen extends StatelessWidget {
  const SessionSummaryScreen({super.key, required this.child, required this.booking});
  final ChildProfile child;
  final SessionBooking booking;

  Widget _section(String title, List<Widget> children) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: uiInk)),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      );

  (Color, Color) _moodColors(int i) => switch (i % 3) {
        0 => (AppColors.successLight, AppColors.successDark),
        1 => (AppColors.neutralLight, uiGrey),
        _ => (AppColors.primaryLight, uiTealDark),
      };

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final s = summaryOf(b);
    final canBook = subscriptionOf(child) != null && sessionsLeft(child) > 0;
    final when = '${fullDate(b.start)} · ${b.minutes} دقيقة';
    return AppPage(
      title: 'ملخص الجلسة',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (canBook) ...[
            PrimaryButton('احجز الجلسة القادمة',
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => SelectDateTimeScreen(child: child, therapist: b.therapist)))),
            const SizedBox(height: 10),
          ],
          SecondaryButton('راسل ${b.therapist.firstName.startsWith('د') ? b.therapist.name : b.therapist.firstName}',
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => ChatScreen(conversation: conversationFor(b.therapist))))),
        ],
      ),
      children: [
        AppCard(
          child: _therapistHeader(b,
              pill: b.completed ? 'مكتملة' : 'انتهت',
              pillColors: b.completed ? AppPill.success : AppPill.neutral,
              sub: when),
        ),
        if (s == null)
          const EmptyStateCard(
            icon: Icons.edit_note,
            title: 'الملخّص قيد الكتابة',
            message: 'يكتب الأخصائي ملخّص الجلسة عادةً خلال 24 ساعة، وسنُعلمك عند وصوله.',
          )
        else ...[
          _section('مزاج ${child.firstName} خلال الجلسة', [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < s.moods.length; i++)
                  AppPill(s.moods[i], bg: _moodColors(i).$1, fg: _moodColors(i).$2),
              ],
            ),
          ]),
          _section(b.therapist.gender == 'ذكر' ? 'ملخص الأخصائي' : 'ملخص الأخصائية', [
            Text(s.summary, style: const TextStyle(fontSize: 14, height: 1.55, color: uiInk)),
          ]),
          if (s.goals.isNotEmpty)
            _section('التقدّم في أهداف الجلسة', [
              for (final (g, v) in s.goals) ...[
                Row(
                  children: [
                    Expanded(child: Text(g, style: const TextStyle(fontSize: 14, color: uiInk))),
                    Text('${(v * 100).round()}%',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: uiTeal)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                      value: v, minHeight: 8, backgroundColor: AppColors.neutralLight, color: uiTeal),
                ),
                const SizedBox(height: 12),
              ],
            ]),
          if (s.homework.isNotEmpty)
            _section('تمارين للبيت', [
              for (final h in s.homework)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_rounded, size: 18, color: uiTeal),
                      const SizedBox(width: 8),
                      Expanded(child: Text(h, style: const TextStyle(fontSize: 14, height: 1.4, color: uiInk))),
                    ],
                  ),
                ),
            ]),
        ],
      ],
    );
  }
}

// ===================================================================
// قبل الدخول: معاينة + الصوت/الميكروفون/الكاميرا + تجهيزات
// ===================================================================

class SessionLobbyScreen extends StatefulWidget {
  const SessionLobbyScreen({super.key, required this.booking, required this.child});
  final SessionBooking booking;
  final ChildProfile child;

  @override
  State<SessionLobbyScreen> createState() => _SessionLobbyScreenState();
}

class _SessionLobbyScreenState extends State<SessionLobbyScreen> {
  bool _sound = true, _mic = true, _cam = true;

  Widget _toggle(IconData on, IconData off, String label, bool value, VoidCallback onTap) => Semantics(
        button: true,
        toggled: value,
        label: label,
        child: Column(
          children: [
            Material(
              color: value ? AppColors.primaryLight : AppColors.neutralLight,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(value ? on : off, color: value ? uiTealDark : uiGrey),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 11, color: uiGrey)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final c = widget.child;
    final started = !childModeClock().isBefore(b.start);
    final t = b.therapist;
    return AppPage(
      title: 'جلسة ${c.firstName}',
      bottom: PrimaryButton('انضم الآن',
          onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                  builder: (_) => VideoSessionScreen(booking: b, child: c, mic: _mic, cam: _cam)))),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('${started ? 'تبدأ الآن' : 'تبدأ قريبًا'} · ${clockOnly(b.start)}',
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: uiInk)),
            ),
            AppPill('${t.firstName.startsWith('د') ? t.name : t.firstName} في الانتظار',
                bg: AppPill.success.$1, fg: AppPill.success.$2),
          ],
        ),
        AspectRatio(
          aspectRatio: 4 / 3,
          child: Container(
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(16)),
            alignment: Alignment.center,
            child: _cam
                ? ChildAvatarLarge(child: c)
                : const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.videocam_off_outlined, size: 40, color: uiGrey),
                      SizedBox(height: 6),
                      Text('الكاميرا متوقفة', style: TextStyle(color: uiGrey)),
                    ],
                  ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _toggle(Icons.volume_up_outlined, Icons.volume_off_outlined, 'الصوت', _sound, () => setState(() => _sound = !_sound)),
            const SizedBox(width: 22),
            _toggle(Icons.mic_none, Icons.mic_off_outlined, 'الميكروفون', _mic, () => setState(() => _mic = !_mic)),
            const SizedBox(width: 22),
            _toggle(Icons.videocam_outlined, Icons.videocam_off_outlined, 'الكاميرا', _cam, () => setState(() => _cam = !_cam)),
          ],
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('قبل الدخول', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: uiInk)),
              const SizedBox(height: 8),
              for (final s in [
                '${c.firstName} جالس بجانبك ووجهه ظاهر',
                'الإضاءة أمامكما وليس خلفكما',
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline, size: 20, color: AppColors.success),
                      const SizedBox(width: 10),
                      Expanded(child: Text(s, style: const TextStyle(fontSize: 14, color: uiInk))),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// صورة الطفل الكبيرة بمعاينة الكاميرا (لحد ما تشتغل الكاميرا الحقيقية)
class ChildAvatarLarge extends StatelessWidget {
  const ChildAvatarLarge({super.key, required this.child});
  final ChildProfile child;

  @override
  Widget build(BuildContext context) => ChildAvatar(radius: 56, name: child.name, photo: child.photo);
}

// ===================================================================
// انتهت الجلسة: تقييم + العودة / حجز الجلسة الجاية
// ===================================================================

/// تقييم ولي الأمر لكل جلسة (1..5). آخر تقييم = تقييم العائلة للأخصائي على
/// Firestore (therapists/{uid}/reviews/{bookingId}) عن طريق [onSessionRated].
final sessionRatings = ValueNotifier<Map<String, int>>({});

/// بيعيّنه firestore_sync للحسابات الحقيقية
void Function(SessionBooking b, int stars)? onSessionRated;

void rateSession(SessionBooking b, int stars) {
  sessionRatings.value = {...sessionRatings.value, '${b.childName}|${b.start.toIso8601String()}': stars};
  onSessionRated?.call(b, stars);
}

class CallEndedScreen extends StatelessWidget {
  const CallEndedScreen({super.key, required this.booking, required this.child});
  final SessionBooking booking;
  final ChildProfile child;

  String get _key => '${booking.childName}|${booking.start.toIso8601String()}';

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final t = b.therapist;
    final who = t.firstName.startsWith('د') ? t.name : t.firstName;
    final canBook = subscriptionOf(child) != null && sessionsLeft(child) > 0;
    return ValueListenableBuilder(
      valueListenable: sessionRatings,
      builder: (context, ratings, _) {
        final stars = ratings[_key] ?? 0;
        return AppPage(
          title: 'انتهت الجلسة',
          children: [
            const SizedBox(height: 8),
            const Center(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: AppColors.successLight,
                child: Icon(Icons.check_rounded, size: 32, color: AppColors.success),
              ),
            ),
            Center(
              child: Text('انتهت جلسة ${child.firstName}',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: uiInk)),
            ),
            Center(
              child: Text('${b.minutes} دقيقة مع $who · ${arabicWeekdays[b.start.weekday % 7]} ${clockOnly(b.end)}',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: uiGrey)),
            ),
            AppCard(
              child: Column(
                children: [
                  const Text('كيف كانت الجلسة؟', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: uiInk)),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 1; i <= 5; i++)
                        IconButton(
                          tooltip: '$i من 5',
                          onPressed: () => rateSession(b, i),
                          icon: Icon(i <= stars ? Icons.star_rounded : Icons.star_outline_rounded,
                              size: 34, color: AppColors.warning),
                        ),
                    ],
                  ),
                  Text(stars == 0 ? 'تقييمك يبقى سريًا ويساعدنا على تحسين التجربة.' : 'شكرًا لتقييمك!',
                      style: const TextStyle(fontSize: 12, color: uiGrey)),
                ],
              ),
            ),
            InfoNote('ستصلك ملاحظات $who وتمارين البيت خلال 24 ساعة.', icon: Icons.check_circle_outline, purple: false),
            PrimaryButton('العودة إلى الرئيسية', onTap: () => goToHomeTab(context)),
            if (canBook)
              SecondaryButton('احجز الجلسة القادمة',
                  onTap: () => Navigator.pushReplacement(
                      context, MaterialPageRoute(builder: (_) => SelectDateTimeScreen(child: child, therapist: t)))),
          ],
        );
      },
    );
  }
}