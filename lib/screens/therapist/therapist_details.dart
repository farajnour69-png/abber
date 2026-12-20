import 'dart:async';

import 'package:flutter/material.dart';

import '../../demo.dart' show demoMode;

import '../../models/care_plan_data.dart' show arabicDaysFromSunday, arabicMonths, arabicWeekdays, timeRange;
import '../../services/family_chat.dart';
import '../notifications_screen.dart' show timeAgo;
import '../../models/child_progress.dart';
import '../../models/helper_chat.dart';
import '../child_switcher_sheet.dart' show ChildProfile;
import '../../models/therapist.dart';
import '../../models/protection_request.dart' show openProtectionRequest, protectionRequests;
import '../../models/therapist_workspace.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_ui.dart' show ArrowLink;
import '../../widgets/empty_state.dart';
import '../../widgets/note_bubble.dart';
import '../../widgets/video_note.dart';
import '../../services/video_notes.dart' show sendTherapistVideoNote;
import '../add_child_screens.dart' show yearsLabel;
import '../link_therapist_screens.dart';
import '../payment_receipt_screens.dart';
import '../therapist_portal_screens.dart' show TherapistPlanSetupScreen;
import 'child_protection_screens.dart';
import 'therapist_report_screens.dart';
import '../../models/therapist_reports.dart' show sentWeeklyReportsOf, sessionReports;
import 'therapist_more.dart';
import 'therapist_widgets.dart';

// ===================================================================
// Child File
// ===================================================================

class TherapistChildFileScreen extends StatefulWidget {
  const TherapistChildFileScreen({super.key, required this.child});
  final TherapistChild child;

  @override
  State<TherapistChildFileScreen> createState() => _TherapistChildFileScreenState();
}

class _TherapistChildFileScreenState extends State<TherapistChildFileScreen> {
  static const _tabs = ['نظرة عامة', 'المشاعر', 'الرحلة', 'النشاط', 'التقارير والملاحظات'];
  static const _days = arabicDaysFromSunday;
  int _tab = 0;

  // آخر نسخة (الخطة بتتغيّر لما توصل الدفعة)
  TherapistChild get _c => therapistChildren.value.firstWhere(
      (c) => c.name == widget.child.name,
      orElse: () => widget.child);

  /// Therapist 19: التقرير الأسبوعي ← بيوصل لولي الأمر بتاب التقارير
  Future<void> _writeReport() async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => TherapistWeeklyReportScreen(child: _c, therapist: demoTherapists.first)));
    if (mounted) setState(() {});
  }

  Widget _action(IconData icon, String text, VoidCallback onTap, {bool dark = false}) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Material(
            color: dark ? AppColors.primaryDeep : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Container(
                height: 66,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: dark ? null : Border.all(color: AppColors.neutralLightActive),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 20, color: dark ? Colors.white : tInk),
                    const SizedBox(height: 4),
                    FittedBox(
                      child: Text(text,
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700, color: dark ? Colors.white : tInk)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  void _chat(String name) => Navigator.push(
      context, MaterialPageRoute(builder: (_) => TherapistChatScreen(name: name)));

  /// ملاحظة سريعة لولي الأمر (Therapist 13.1): بتظهر بصفحته الرئيسية
  Future<void> _quickNote() async {
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _QuickNoteSheet(guardianFirstName: _c.guardianFirstName),
    );
    if (text == null || text.trim().isEmpty || !mounted) return;
    sendTherapistNote(_c.name, therapistNameFor(_c.name), text);
    tSnack(context, 'وصلت الملاحظة لـ${_c.guardianFirstName}');
  }

  /// "وسام من رفيقي": الأخصائي بيختار السبب وبيعطيه للطفل
  Future<void> _giveBadge() async {
    const reasons = ['لأنك كنت شجاع', 'لأنك جرّبت إشي جديد', 'لأنك حكيت عن مشاعرك', 'لأنك ما استسلمت'];
    final note = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surfaceHigh,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('أعطِ ${_c.firstName} وسام من رفيقي',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tInk)),
              const SizedBox(height: 4),
              const Text('بيظهر بجوائزه وبتوصله رسالة منك',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: tMuted)),
              const SizedBox(height: 12),
              for (final r in reasons)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AbberButton.secondary(r,
                      size: AbberButtonSize.medium, onTap: () => Navigator.pop(ctx, r)),
                ),
            ],
          ),
        ),
      ),
    );
    if (note == null || !mounted) return;
    awardTherapistBadge(_c.name, note: note);
    // TODO: Firestore — للأطفال اللي مش على هالجهاز بيوصل لما يفتحوا التطبيق
    tSnack(context, 'وصل الوسام لـ${_c.firstName} 🏅');
  }

  @override
  Widget build(BuildContext context) => TPage(
        title: 'ملف الطفل',
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            TCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      TAvatar(_c.name, photo: _c.photo, radius: 30),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_c.name,
                                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: tInk)),
                            Text('${yearsLabel(_c.age)} · ${_c.track} · ${_c.level}',
                                style: const TextStyle(fontSize: 13, color: tMuted)),
                            Text('وليّة الأمر: ${_c.guardian}', style: const TextStyle(fontSize: 13, color: tMuted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_c.planActive)
                    const TChip('● خطة الرعاية الشهرية · فعّالة', fg: AppColors.successDark, bg: AppColors.successLight)
                  else
                    const TChip('بانتظار الدفع', fg: AppColors.warningDark, bg: AppColors.warningLightHover),
                  // الدفع بيوصل للأخصائي مباشرة، وهو بيأكد الاستلام (Therapist 11.1)
                  if (!_c.planActive) ...[
                    const SizedBox(height: 8),
                    Text('يحوّل لك ${_c.guardianFirstName} المبلغ مباشرة ويرفع الإيصال، وتتفعّل الخطة بعد تأكيدك للاستلام.',
                        style: const TextStyle(fontSize: 13, height: 1.4, color: tMuted)),
                    if (linkRequests.value[_c.name]?.status == LinkStatus.paymentReview &&
                        linkRequests.value[_c.name]?.missingAt == null) ...[
                      const SizedBox(height: 10),
                      tButton(
                          'مراجعة الدفعة',
                          () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => TherapistConfirmPaymentScreen(childName: _c.name)))),
                    ],
                  ],
                  // دفعة تجديد الخطة بانتظار تأكيد الاستلام
                  if (renewalPayments.value[_c.name] case final p? when p.missingAt == null) ...[
                    const SizedBox(height: 10),
                    Text('أرسل ${_c.guardianFirstName} دفعة تجديد الخطة، وتتجدد لشهر جديد بعد تأكيدك للاستلام.',
                        style: const TextStyle(fontSize: 13, height: 1.4, color: tMuted)),
                    const SizedBox(height: 10),
                    tButton(
                        'مراجعة دفعة التجديد',
                        () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => TherapistConfirmPaymentScreen(childName: _c.name, renewal: true)))),
                  ],
                ],
              ),
            ),
            // Therapist 13: ملاحظة لولي الأمر + اكتب تقريرًا
            Row(
              children: [
                _action(Icons.edit_note_rounded, 'ملاحظة لـ${_c.guardianFirstName}', _quickNote),
                _action(Icons.description_outlined, 'اكتب تقريرًا', _writeReport, dark: true),
              ],
            ),
            const SizedBox(height: 4),
            // إجراءات إضافية: المراسلة (الطفل بس من 10 لـ 16) ووسام رفيقي
            Wrap(
              spacing: 4,
              children: [
                if (childChatAllowed(_c.age))
                  TextButton.icon(
                    onPressed: () => _chat(_c.name),
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                    label: Text('راسل ${_c.firstName}', style: const TextStyle(color: tTealDark)),
                  ),
                TextButton.icon(
                  onPressed: () => _chat(_c.guardian.split(' (').first),
                  icon: const Icon(Icons.supervisor_account_outlined, size: 18),
                  label: Text('راسل ${_c.guardianFirstName}', style: const TextStyle(color: tTealDark)),
                ),
                TextButton.icon(
                  onPressed: _giveBadge,
                  icon: const Icon(Icons.military_tech_outlined, size: 18),
                  label: const Text('أعطِ وسام', style: TextStyle(color: tTealDark)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < _tabs.length; i++)
                    InkWell(
                      onTap: () => setState(() => _tab = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border(
                              bottom: BorderSide(color: _tab == i ? tTeal : Colors.transparent, width: 2.5)),
                        ),
                        child: Text(_tabs[i],
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: _tab == i ? FontWeight.w800 : FontWeight.w500,
                                color: _tab == i ? tTealDark : tMuted)),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ...switch (_tab) {
              0 => _overview(),
              1 => _moods(),
              2 => _journeyTab(),
              3 => _activity(),
              _ => _reportsTab(),
            },
          ],
        ),
      );

  Widget _moodFace(Feeling? f, {bool today = false}) => Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: today
              ? tTealDark
              : f == null
                  ? AppColors.neutralLight
                  : negativeFeelings.contains(f)
                      ? AppColors.warningLight
                      : AppColors.primaryLight,
        ),
        child: Text(f == null ? '–' : feelingEmoji(f), style: const TextStyle(fontSize: 18)),
      );

  List<Widget> _overview() => [
        TCard(
          child: Column(
            children: [
              tSection('هذا الأسبوع'),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var d = 0; d < 7; d++)
                    Column(
                      children: [
                        Text(_days[d],
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: d == 6 ? FontWeight.w800 : FontWeight.w500,
                                color: d == 6 ? tTealDark : tMuted)),
                        const SizedBox(height: 6),
                        _moodFace(d < _c.week.length ? _c.week[d] : null, today: d == 6),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    _stat('${_c.lessonsThisWeek} دروس', 'أكملها'),
                    _stat('${_c.streak} أيام', _c.streak > 0 ? 'نشاط متواصل' : '—'),
                    _stat('${_c.checkInsThisWeek} مرات', 'سجّل شعوره'),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_c.mood case final m?)
          TCard(
            bar: negativeFeelings.contains(m) ? tPurple : tTeal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tSection('آخر تسجيل للشعور',
                    trailing: const Text('اليوم، 8:10 ص', style: TextStyle(fontSize: 12, color: tMuted))),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.secondaryLight,
                      child: Text(feelingEmoji(m), style: const TextStyle(fontSize: 22)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(feelingLabel(m),
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: tInk)),
                          const Text('من سؤال الصباح اليومي', style: TextStyle(fontSize: 12, color: tMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (negativeFeelings.contains(m)) ...[
                  const SizedBox(height: 10),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      TChip('السبب: المدرسة', fg: tInk, bg: AppColors.neutralLight, icon: Icons.school_outlined),
                      TChip('يحتاج: التحدث مع أحد',
                          fg: AppColors.secondaryDark, bg: AppColors.secondaryLight, icon: Icons.forum_outlined),
                    ],
                  ),
                ],
              ],
            ),
          ),
        // الجلسة القادمة + "جهّز الجلسة" (الرحلة بتبويبها)
        TCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    tSection('الجلسة القادمة'),
                    Text(_c.nextSession == null ? 'لا توجد جلسة محجوزة' : '${_c.nextSession} · فيديو',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                    if (_c.nextSession != null)
                      TextButton(
                        onPressed: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => TherapistPrepareSessionScreen(child: _c))),
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 36)),
                        child: const ArrowLink('جهّز الجلسة',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tTealDark)),
                      ),
                  ],
                ),
              ),
              if (_c.nextSession != null)
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.videocam_outlined, color: tTealDark),
                ),
            ],
          ),
        ),
      ];

  Widget _stat(String top, String bottom) => Expanded(
        child: Column(
          children: [
            FittedBox(
              child: Text(top, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: tInk)),
            ),
            Text(bottom, style: const TextStyle(fontSize: 12, color: tMuted)),
          ],
        ),
      );

  Widget _journey() => TCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tSection('الرحلة'),
            Row(
              children: [
                Expanded(
                  child: Text(_c.stage,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: tInk)),
                ),
                Text('${_c.signsDone} من ${_c.signsTotal} إشارة',
                    style: const TextStyle(fontSize: 12, color: tMuted)),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: _c.signsDone / _c.signsTotal,
                minHeight: 10,
                color: tTeal,
                backgroundColor: AppColors.neutralLight,
              ),
            ),
          ],
        ),
      );

  List<Widget> _moods() {
    final logged = _c.week.whereType<Feeling>().toList();
    if (logged.isEmpty) return [_empty('لا توجد متابعات هذا الأسبوع')];
    final counts = {for (final f in Feeling.values) f: logged.where((x) => x == f).length}
      ..removeWhere((_, n) => n == 0);
    final most = counts.values.reduce((a, b) => a > b ? a : b);
    final hard = logged.where(negativeFeelings.contains).length;
    return [
      TCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tSection('الأسبوع بنظرة سريعة'),
            for (final e in counts.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 96,
                      child: Text('${feelingEmoji(e.key)} ${feelingLabel(e.key)}',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: tInk)),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: e.value / most,
                          minHeight: 12,
                          color: negativeFeelings.contains(e.key) ? AppColors.warning : tTeal,
                          backgroundColor: AppColors.neutralLight,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('${e.value}', style: const TextStyle(fontWeight: FontWeight.w800, color: tInk)),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            Text(
                hard == 0
                    ? 'لا توجد أيام صعبة هذا الأسبوع 💚'
                    : '${hard == 1 ? 'يوم صعب واحد' : '$hard أيام صعبة'} هذا الأسبوع، غالباً بسبب المدرسة.',
                style: const TextStyle(fontSize: 13, color: tMuted)),
          ],
        ),
      ),
      tSection('المتابعات اليومية'),
      for (var d = 6; d >= 0; d--)
        if (d < _c.week.length && _c.week[d] != null)
          TCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                _moodFace(_c.week[d]),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(feelingLabel(_c.week[d]!),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                ),
                Text(_days[d], style: const TextStyle(color: tMuted)),
              ],
            ),
          ),
    ];
  }

  List<Widget> _journeyTab() {
    const stages = [
      'المرحلة 1 · الحروف الأولى',
      'المرحلة 2 · الاحتياجات اليومية',
      'المرحلة 3 · المدرسة والأصدقاء',
      'المرحلة 4 · المشاعر والعائلة',
    ];
    final current = stages.indexOf(_c.stage).clamp(0, stages.length - 1);
    final learned = arabicLetters.take((_c.signsDone).clamp(0, arabicLetters.length)).toList();
    return [
      _journey(),
      TCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tSection('المراحل'),
            for (var i = 0; i < stages.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                        i < current
                            ? Icons.check_circle
                            : i == current
                                ? Icons.radio_button_checked
                                : Icons.lock_outline_rounded,
                        color: i <= current ? tTeal : tMuted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(stages[i],
                          style: TextStyle(
                              fontWeight: i == current ? FontWeight.w800 : FontWeight.w500,
                              color: i <= current ? tInk : tMuted)),
                    ),
                    if (i == current) const TChip('الآن', fg: Colors.white, bg: tTeal),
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
            tSection('الحروف المتعلَّمة (${learned.length})'),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final l in learned)
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                    child: Text(l.char,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tTealDark)),
                  ),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _activity() {
    final next = arabicLetters[_c.signsDone.clamp(0, arabicLetters.length - 1)];
    final events = <(IconData, String, String)>[
      if (_c.mood case final m?) (Icons.mood_rounded, 'المتابعة: ${feelingLabel(m)}', 'اليوم، 8:10 ص'),
      if (_c.lessonsThisWeek > 0) (Icons.menu_book_rounded, 'بدأ درس: حرف ${next.name} (${next.char})', 'اليوم'),
      if (_c.lessonsThisWeek > 1) (Icons.emoji_events_outlined, 'حصل على 20 نقطة في الاختبار', 'أمس'),
      if (_c.checkInsThisWeek > 0) (Icons.sign_language_rounded, 'أرسل رسالة بالإشارة', 'أمس'),
      if (_c.streak > 0) (Icons.local_fire_department_outlined, '${_c.streak} ${streakDaysLabel(_c.streak)}', 'هذا الأسبوع'),
      (Icons.login_rounded, 'آخر فتح لعبّر', _c.lastActive.isEmpty ? '—' : _c.lastActive),
    ];
    return [
      TCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            tSection('النشاط الأخير'),
            for (final (icon, title, at) in events)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.primaryLight,
                      child: Icon(icon, size: 18, color: tTealDark),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: tInk)),
                    ),
                    Text(at, style: const TextStyle(fontSize: 12, color: tMuted)),
                  ],
                ),
              ),
          ],
        ),
      ),
      // أنشطة خاصة: مخفية عن الطفل لحد ما الأخصائي يفعّلها
      ValueListenableBuilder(
        valueListenable: therapistActivities,
        builder: (context, _, _) => TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tSection('أنشطة خاصة'),
              Text('مخفية حتى تفعّلها. عند التفعيل تظهر في شاشة «هيا نلعب» لدى ${_c.firstName}.',
                  style: const TextStyle(fontSize: 13, height: 1.4, color: tMuted)),
              for (final (id, title, about) in therapistOnlyActivities)
                SwitchListTile.adaptive(
                  key: ValueKey('therapist-activity-$id'),
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: tTeal,
                  value: therapistActivityOn(_c.name, id),
                  onChanged: (on) => setTherapistActivity(_c.name, id, on),
                  title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: tInk)),
                  subtitle: Text(about, style: const TextStyle(fontSize: 12, color: tMuted)),
                ),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _reportsTab() {
    final weekly = sentWeeklyReportsOf(_c.name);
    final sessions = [
      for (final r in sessionReports.value.values)
        if (r.child == _c.name) r,
    ]..sort((a, b) => b.start.compareTo(a.start));
    return [
      for (final r in weekly)
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tSection('تقرير أسبوعي · ${r.period}',
                  trailing: const TChip('أُرسل', fg: AppColors.successDark, bg: AppColors.successLight)),
              Text(r.therapistView, style: const TextStyle(fontSize: 14, height: 1.4, color: tInk)),
            ],
          ),
        ),
      for (final r in sessions)
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              tSection('تقرير جلسة · ${r.start.day}/${r.start.month}',
                  trailing: r.draft
                      ? const TChip('مسودة', fg: tMuted, bg: AppColors.neutralLight)
                      : r.share
                          ? const TChip('مُشارك', fg: AppColors.successDark, bg: AppColors.successLight)
                          : const TChip('خاص', fg: tPurple, bg: AppColors.secondaryLight)),
              Text(r.summary.isEmpty ? '—' : r.summary,
                  style: const TextStyle(fontSize: 14, height: 1.4, color: tInk)),
            ],
          ),
        ),
      if (weekly.isEmpty && sessions.isEmpty)
        _empty('لا توجد تقارير بعد. اضغط «اكتب تقريرًا» لإرسال تقرير أسبوعي إلى ${_c.guardianFirstName}.'),
    ];
  }

  Widget _empty(String text) => Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: tMuted)),
      );
}

/// شيت كتابة التقرير (هو اللي بيملك خانة النص، فبتضل عايشة لحد ما يسكّر)
/// ملاحظة سريعة لولي الأمر (Therapist 13.1)
class _QuickNoteSheet extends StatefulWidget {
  const _QuickNoteSheet({required this.guardianFirstName});
  final String guardianFirstName;

  @override
  State<_QuickNoteSheet> createState() => _QuickNoteSheetState();
}

class _QuickNoteSheetState extends State<_QuickNoteSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('ملاحظة سريعة لولي الأمر',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: tInk)),
              const SizedBox(height: 4),
              const Text('تظهر الملاحظة في الصفحة الرئيسية لولي الأمر.',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: tMuted)),
              const SizedBox(height: 16),
              TextField(
                controller: _text,
                autofocus: true,
                minLines: 3,
                maxLines: 5,
                maxLength: therapistNoteMax,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'مثال: نلاحظ تحسّنًا في استخدام إشارات الروتين الصباحي…',
                  filled: true,
                  fillColor: AppColors.neutralLight,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const Row(
                children: [
                  Icon(Icons.lock_outline_rounded, size: 18, color: tMuted),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text('تجنّب ذكر أسباب المشاعر، فهي تظهر للأخصائي فقط.',
                        style: TextStyle(fontSize: 12, color: tMuted)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: tButton('إرسال الملاحظة',
                        _text.text.trim().isEmpty ? null : () => Navigator.pop(context, _text.text),
                        fg: AppColors.onPrimary, height: 52),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AbberButton.secondary('إلغاء', onTap: () => Navigator.pop(context)),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}

// ===================================================================
// Needs Attention
// ===================================================================

class TherapistNeedsAttentionScreen extends StatefulWidget {
  const TherapistNeedsAttentionScreen({super.key});

  @override
  State<TherapistNeedsAttentionScreen> createState() => _TherapistNeedsAttentionScreenState();
}

class _TherapistNeedsAttentionScreenState extends State<TherapistNeedsAttentionScreen> {
  bool _showReviewed = false;

  TherapistChild? _child(String name) {
    for (final c in therapistChildren.value) {
      if (c.name == name) return c;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => TPage(
        title: 'حالات تحتاج متابعة',
        body: ListenableBuilder(
          listenable: Listenable.merge([attentionFlags, protectionRequests]),
          builder: (context, _) {
            final flags = attentionFlags.value;
            // حسب الأهمية: الحالات الحساسة، بعدين العالية، بعدين الباقي
            int rank(AttentionFlag f) => f.protection ? 0 : (f.severity == 'high' ? 1 : 2);
            final open = flags.where((f) => !f.reviewed).toList()..sort((a, b) => rank(a).compareTo(rank(b)));
            final done = flags.where((f) => f.reviewed).toList();
            final now = DateTime.now();
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                TCard(
                  child: Row(
                    children: [
                      Icon(open.isEmpty ? Icons.check_circle_outline_rounded : Icons.priority_high_rounded,
                          color: open.isEmpty ? AppColors.success : AppColors.error),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                open.isEmpty
                                    ? 'لا توجد تنبيهات تحتاج إلى مراجعتك'
                                    : open.length == 1
                                        ? 'تنبيه واحد يحتاج إلى مراجعتك'
                                        : '${open.length} تنبيهات تحتاج إلى مراجعتك',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: tInk)),
                            Text('آخر تحديث اليوم ${clockOnly(now)}',
                                style: const TextStyle(fontSize: 12, color: tMuted)),
                          ],
                        ),
                      ),
                      if (open.isNotEmpty) const TChip('حسب الأهمية', fg: tInk, bg: AppColors.neutralLight),
                    ],
                  ),
                ),
                for (final f in open) _flagCard(f),
                const SizedBox(height: 4),
                tSection('تمت مراجعتها (${done.length})',
                    trailing: const Text('حُلّت هذا الأسبوع', style: TextStyle(fontSize: 12, color: tMuted))),
                for (final f in done)
                  TCard(
                    onTap: () => setState(() => _showReviewed = !_showReviewed),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              radius: 14,
                              backgroundColor: AppColors.neutral,
                              child: Icon(Icons.check_rounded, size: 18, color: Colors.white),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(f.child,
                                      style: const TextStyle(fontWeight: FontWeight.w800, color: tInk)),
                                  Text(f.detail, style: const TextStyle(fontSize: 12, color: tMuted)),
                                ],
                              ),
                            ),
                            Icon(_showReviewed ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                                color: tMuted),
                          ],
                        ),
                        if (_showReviewed)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(f.title, style: const TextStyle(color: tInk)),
                          ),
                      ],
                    ),
                  ),
                if (done.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text('لم تتم مراجعة شيء بعد', style: TextStyle(color: tMuted)),
                  ),
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.verified_outlined, size: 20, color: tTeal),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                            'تُحتسب التنبيهات تلقائيًا بعد كل تسجيل من الطفل أو ولي الأمر، وفق معايير المتابعة النفسية للأطفال.',
                            style: TextStyle(fontSize: 12, height: 1.5, color: tMuted)),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      );

  Widget _flagCard(AttentionFlag f) {
    final c = _child(f.child);
    final icon = switch (f.kind) {
      FlagKind.sad => Icons.warning_amber_rounded,
      FlagKind.worried => Icons.sentiment_dissatisfied_rounded,
      FlagKind.inactive => Icons.timer_off_outlined,
    };
    final subtitle = c == null
        ? ''
        : f.kind == FlagKind.inactive
            ? '${yearsLabel(c.age)} · ${_guardianTitle(c.guardian)}: ${c.guardian.split(' (').first}'
            : '${yearsLabel(c.age)} · مسار ${c.track}';
    final pending = openProtectionRequest(f.child);
    return TCard(
      bar: f.severity == 'high' ? AppColors.warning : AppColors.neutral,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TAvatar(f.child, photo: c?.photo, radius: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(f.child, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: tInk)),
                    if (subtitle.isNotEmpty) Text(subtitle, style: const TextStyle(fontSize: 12, color: tMuted)),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => markFlagReviewed(f),
                child: const Text('تمت المراجعة', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(10)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 20, color: f.kind == FlagKind.inactive ? tMuted : AppColors.warningDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(f.title, style: const TextStyle(fontSize: 14, color: tInk)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(f.detail, style: const TextStyle(fontSize: 12, color: tMuted)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: f.protection
                    ? tButton(
                        pending == null ? 'طلب حماية الطفل' : 'حالة طلب الحماية',
                        () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => pending == null
                                    ? ChildProtectionRequestScreen(flag: f)
                                    : ProtectionRequestStatusScreen(id: pending.id))),
                        height: 46)
                    : tButton('ملاحظة لولي الأمر', c == null ? null : () => _note(c),
                        icon: Icons.edit_note_rounded, height: 46),
              ),
              const SizedBox(width: 8),
              if (c != null)
                tButton('افتح الملف',
                    () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => TherapistChildFileScreen(child: c))),
                    color: AppColors.neutralLight, fg: tInk, height: 46),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _note(TherapistChild c) async {
    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _QuickNoteSheet(guardianFirstName: c.guardianFirstName),
    );
    if (text == null || text.trim().isEmpty || !mounted) return;
    sendTherapistNote(c.name, therapistNameFor(c.name), text);
    tSnack(context, 'وصلت الملاحظة لـ${c.guardianFirstName}');
  }
}

// ===================================================================
// Link Requests + Review
// ===================================================================

String _ago(DateTime t) => timeAgo(t);

/// "الخميس 15 تشرين الأول · 12:30 م"
String _when(DateTime d) => '${arabicWeekdays[d.weekday - 1]} ${d.day} ${arabicMonths[d.month - 1]} · ${clockOnly(d)}';

/// "وليّة الأمر" / "وليّ الأمر" حسب صلة القرابة
String _guardianTitle(String relation) => relation.contains('الأم') ? 'وليّة الأمر' : 'وليّ الأمر';

class TherapistLinkRequestsScreen extends StatefulWidget {
  const TherapistLinkRequestsScreen({super.key, required this.therapist});
  final Therapist therapist;

  @override
  State<TherapistLinkRequestsScreen> createState() => _TherapistLinkRequestsScreenState();
}

class _TherapistLinkRequestsScreenState extends State<TherapistLinkRequestsScreen> {
  static const _states = [LinkStatus.pending, LinkStatus.accepted, LinkStatus.declined];
  int _tab = 0;

  @override
  Widget build(BuildContext context) => TPage(
        title: 'طلبات الحجز',
        body: ValueListenableBuilder(
          valueListenable: linkRequests,
          builder: (context, _, _) {
            final t = widget.therapist;
            final pending = requestsFor(t, LinkStatus.pending);
            // Accepted = قبل وولي الأمر لسا ما فعّل، أو صار مربوط
            final list = _tab == 1
                ? [
                    ...requestsFor(t, LinkStatus.paymentReview),
                    ...requestsFor(t, LinkStatus.accepted),
                    ...requestsFor(t, LinkStatus.linked),
                  ]
                : requestsFor(t, _states[_tab]);
            final labels = ['قيد الانتظار (${pending.length})', 'مقبولة', 'مرفوضة'];
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: _tab == i,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => setState(() => _tab = i),
                              child: Container(
                                height: 42,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _tab == i ? tTeal : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(labels[i],
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700, color: _tab == i ? Colors.white : tMuted)),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (final r in list) _requestCard(r),
                if (list.isEmpty)
                  // Therapist 10.1 طلبات الحجز (فارغ)
                  Padding(
                    padding: const EdgeInsets.only(top: 60),
                    child: EmptyState(
                      icon: Icons.calendar_today_outlined,
                      title: switch (_tab) { 0 => 'لا توجد طلبات حجز', 1 => 'لا توجد طلبات مقبولة', _ => 'لا توجد طلبات مرفوضة' },
                      text: 'عندما ترسل عائلة طلب حجز سيظهر هنا. حدّث أوقات عملك لتظهر في نتائج البحث.',
                      action: 'تحديث أوقات العمل',
                      onAction: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) => TherapistPlanSetupScreen(therapist: widget.therapist))),
                    ),
                  ),
              ],
            );
          },
        ),
      );

  Widget _requestCard(LinkRequest r) => TCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TAvatar(r.child.name, photo: r.child.photo, radius: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.child.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tInk)),
                      Text('${yearsLabel(r.child.age)} · ${r.child.program}',
                          style: const TextStyle(fontSize: 12, color: tMuted)),
                    ],
                  ),
                ),
                if (r.status == LinkStatus.pending)
                  const TChip('● جديد', fg: tInk, bg: AppColors.secondaryLight)
                else if (r.status == LinkStatus.paymentReview)
                  TChip(r.missingAt == null ? 'دفعة بانتظار تأكيدك' : 'بانتظار إيصال جديد',
                      fg: AppColors.warningDarker, bg: AppColors.warningLight)
                else if (r.status == LinkStatus.accepted)
                  const TChip('بانتظار الدفع', fg: AppColors.warningDark, bg: AppColors.warningLightHover)
                else
                  TChip(r.status == LinkStatus.declined ? 'مرفوض' : 'مقبول',
                      fg: r.status == LinkStatus.declined ? AppColors.errorDark : AppColors.successDark,
                      bg: r.status == LinkStatus.declined ? AppColors.errorLight : AppColors.successLight),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${_guardianTitle('(الأم)')}: سارة حسن (الأم)',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: tInk)),
                  if (r.firstSession != null) ...[
                    const SizedBox(height: 6),
                    Text('الموعد: ${_when(r.firstSession!)}', style: const TextStyle(fontSize: 13, color: tInk)),
                  ],
                  const SizedBox(height: 4),
                  Text(r.singleSession ? 'جلسة واحدة · ${r.amountUsd}\$' : 'خطة الرعاية الشهرية · ${r.amountUsd}\$ شهريًا',
                      style: const TextStyle(fontSize: 13, color: tInk)),
                  const SizedBox(height: 6),
                  const Text('وافقت على مشاركة:', style: TextStyle(fontSize: 12, color: tMuted)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (r.shareReports)
                        const TChip('تقارير التقدّم',
                            fg: tInk, bg: AppColors.primaryLightActive, icon: Icons.bar_chart_rounded),
                      if (r.allowMessaging)
                        const TChip('المراسلة', fg: tInk, bg: AppColors.primaryLightActive, icon: Icons.chat_outlined),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('أُرسل ${_ago(r.sentAt)}', style: const TextStyle(fontSize: 12, color: tMuted)),
                ],
              ),
            ),
            if (r.status == LinkStatus.paymentReview || r.status == LinkStatus.accepted) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (r.status == LinkStatus.paymentReview && r.missingAt == null) ...[
                    Expanded(
                      child: tButton(
                          'مراجعة الدفعة',
                          () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => TherapistConfirmPaymentScreen(childName: r.child.name)))),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: AbberButton.secondary('إيصال الدفع',
                            size: AbberButtonSize.medium,
                            icon: Icons.receipt_long_outlined,
                            onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ReceiptChatScreen(childName: r.child.name, therapistSide: true)))),
                  ),
                ],
              ),
            ],
            if (r.status == LinkStatus.pending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: tButton(
                        'مراجعة',
                        () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => TherapistRequestReviewScreen(
                                    request: r, therapist: widget.therapist)))),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AbberButton.secondary('رفض', size: AbberButtonSize.medium, onTap: () => declineRequest(r)),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
}

class TherapistRequestReviewScreen extends StatefulWidget {
  const TherapistRequestReviewScreen({super.key, required this.request, required this.therapist});
  final LinkRequest request;
  final Therapist therapist;

  @override
  State<TherapistRequestReviewScreen> createState() => _TherapistRequestReviewScreenState();
}

class _TherapistRequestReviewScreenState extends State<TherapistRequestReviewScreen> {
  bool _confirm = false;

  LinkRequest get _r => widget.request;

  Widget _info(IconData icon, String label, String value, {bool chip = false}) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: tTealDark),
            const SizedBox(width: 10),
            Expanded(
              child: chip
                  ? Row(
                      children: [
                        Expanded(child: Text(label, style: const TextStyle(color: tInk))),
                        TChip(value, fg: tTealDark, bg: AppColors.primaryLightActive),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: const TextStyle(color: tInk)),
                        const SizedBox(height: 4),
                        Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                      ],
                    ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = _r.child;
    final plan = widget.therapist.carePlan;
    Widget shared(String text) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              const Icon(Icons.check_circle, color: tTeal),
              const SizedBox(width: 10),
              Text(text, style: const TextStyle(fontSize: 15, color: tInk)),
            ],
          ),
        );
    final girl = c.gender == 'بنت';
    final start = _r.firstSession;
    return TPage(
      title: 'تفاصيل طلب الحجز',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          TCard(
            child: Row(
              children: [
                TAvatar(c.name, photo: c.photo, radius: 30, dot: tTeal),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: tInk)),
                      Text('${yearsLabel(c.age)} · ${c.program}', style: const TextStyle(fontSize: 13, color: tMuted)),
                      const SizedBox(height: 6),
                      TChip('وصل ${_ago(_r.sentAt)}',
                          fg: AppColors.secondaryDark, bg: AppColors.secondaryLight, icon: Icons.schedule_rounded),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (start != null)
            TCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  tSection('الموعد المطلوب'),
                  _info(Icons.calendar_today_rounded, 'التاريخ',
                      '${arabicWeekdays[start.weekday - 1]} ${start.day} ${arabicMonths[start.month - 1]}'),
                  _info(Icons.schedule_rounded, 'الوقت',
                      timeRange(start, start.add(Duration(minutes: plan.sessionMinutes)))),
                  _info(Icons.videocam_outlined, 'النوع', 'جلسة فيديو · ${plan.sessionMinutes} دقيقة'),
                ],
              ),
            ),
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tSection(girl ? 'معلومات الطفلة' : 'معلومات الطفل'),
                _info(Icons.sign_language_rounded, 'اللغة', 'لغة الإشارة الفلسطينية', chip: true),
                _info(Icons.trending_up_rounded, 'المستوى', c.level ?? (girl ? 'مبتدئة' : 'مبتدئ'), chip: true),
                _info(Icons.forum_outlined, girl ? 'تتواصل عبر' : 'يتواصل عبر',
                    c.methods.isEmpty ? 'لغة الإشارة والإيماءات والدعم البصري' : c.methods.join('، ')),
                _info(Icons.favorite_border_rounded, girl ? 'تحب' : 'يحب',
                    c.interests.isEmpty ? 'الحيوانات، الرسم، القصص' : c.interests.join('، ')),
              ],
            ),
          ),
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tSection('وليّ الأمر'),
                const Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.secondaryLight,
                      child: Text('سح', style: TextStyle(color: tPurple, fontWeight: FontWeight.w800)),
                    ),
                    SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('سارة حسن', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tInk)),
                        Text('الأم', style: TextStyle(fontSize: 12, color: tMuted)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const TChip('تظهر معلومات التواصل بعد قبول الطلب',
                    fg: AppColors.secondaryDark, bg: AppColors.secondaryLight, icon: Icons.lock_outline_rounded),
              ],
            ),
          ),
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tSection('ما تشاركه معك (بموافقة وليّ الأمر)'),
                shared('الملف الأساسي'),
                if (_r.shareReports) shared('تقارير التقدّم والمشاعر'),
                if (_r.allowMessaging) shared('مراسلة آمنة'),
              ],
            ),
          ),
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                tSection('الخطة',
                    trailing: TChip(_r.singleSession ? 'دفعة واحدة' : 'يُدفع شهريًا',
                        fg: AppColors.successDark, bg: AppColors.successLight)),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.neutralLight, borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(_r.singleSession ? 'جلسة واحدة' : 'خطة الرعاية الشهرية',
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: tInk)),
                          ),
                          Text(_r.singleSession ? '\$${_r.amountUsd} / للجلسة' : '\$${_r.amountUsd} / شهريًا',
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: tTealDark)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                          _r.singleSession
                              ? 'جلسة فيديو واحدة (${plan.sessionMinutes} دقيقة) بدون اشتراك شهري'
                              : '${plan.sessionsLabel} مع مراسلة آمنة للعائلة وتقارير أسبوعية',
                          style: const TextStyle(color: tInk)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          CheckboxListTile(
            value: _confirm,
            onChanged: (v) => setState(() => _confirm = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: tTeal,
            contentPadding: EdgeInsets.zero,
            title: Text('أؤكّد قدرتي على تقديم دعم مهني لـ${c.firstName}',
                style: const TextStyle(fontSize: 14, color: tInk)),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.schedule_rounded, size: 20, color: tTealDark),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                      'عند قبولك، يدفع وليّ الأمر لك مباشرة عبر بوابات الدفع خلال 24 ساعة، '
                      'وبعد الدفع يُفتح التواصل بينكما.',
                      style: const TextStyle(fontSize: 13, height: 1.5, color: tInk)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          tButton('قبول الطلب', _confirm ? _accept : null, icon: Icons.how_to_reg_rounded),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: () {
              declineRequest(_r);
              Navigator.pop(context);
              tSnack(context, 'تم رفض طلب ${c.firstName}. تم إشعار سارة');
            },
            icon: const Icon(Icons.close_rounded, color: AppColors.error),
            label: const Text('رفض', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  void _accept() {
    acceptRequest(_r);
    Navigator.pop(context);
    tSnack(context, 'تم القبول! تم إشعار سارة بالدفع لك. بعد استلامها فعّل الخطة من ملف ${_r.child.firstName}');
  }
}

// ===================================================================
// محادثة بسيطة
// ===================================================================

class TherapistChatScreen extends StatefulWidget {
  const TherapistChatScreen({super.key, required this.name});
  final String name;

  @override
  State<TherapistChatScreen> createState() => _TherapistChatScreenState();
}

class _TherapistChatScreenState extends State<TherapistChatScreen> {
  final _text = TextEditingController();
  late final List<(bool, String)> _msgs = [
    if (demoMode)
      for (final c in therapistChats)
        if (c.name == widget.name && !c.last.startsWith('أنت:')) (false, c.last),
  ];

  /// المحادثة مع ولي أمر طفل مرتبط (حجز مدفوع على Firestore). null = ديمو
  late final String? _familyBooking = _kid != null
      ? null
      : familyBookingWith(
          childName: therapistChildren.value
              .where((c) => c.guardian.split(' (').first == widget.name)
              .firstOrNull
              ?.name);
  StreamSubscription<List<FamilyMsg>>? _sub;

  @override
  void initState() {
    super.initState();
    final id = _familyBooking;
    if (id == null) return;
    _sub = watchFamilyChat(id).listen((list) {
      if (!mounted) return;
      setState(() => _msgs
        ..clear()
        ..addAll([for (final m in list) (m.fromTherapist, m.text)]));
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    _text.dispose();
    super.dispose();
  }

  /// المحادثة مع طفل = نفس محادثة الطفل (بيشوف ردودك، وإنت بتشوف ملصقاته)
  late final ChildProfile? _kid = childNamed(widget.name);

  void _send() {
    final t = _text.text.trim();
    if (t.isEmpty) return;
    final kid = _kid;
    if (kid != null) {
      sendTherapistMessage(kid, t);
    } else if (_familyBooking case final id?) {
      // محادثة ولي الأمر على Firestore (بترجع هون من المستمع)
      sendFamilyMessage(id, t, fromTherapist: true).ignore();
    } else {
      setState(() => _msgs.add((true, t)));
    }
    _text.clear();
  }

  bool _sendingVideo = false;

  /// ملاحظة فيديو للطفل (بس إذا ولي الأمر وافق على ملاحظات الفيديو)
  Future<void> _recordVideo(ChildProfile kid) async {
    final rec = await recordVideoNote(context, to: kid.firstName);
    if (rec == null || !mounted) return;
    setState(() => _sendingVideo = true);
    final ok = await sendTherapistVideoNote(kid, rec.$1, rec.$2);
    if (!mounted) return;
    setState(() => _sendingVideo = false);
    if (!ok) tSnack(context, 'ما انبعت الفيديو. تأكد من الإنترنت وجرّب مرة ثانية.');
  }

  Widget _videoAction(ChildProfile kid) => _sendingVideo
      ? const Padding(
          padding: EdgeInsets.all(12),
          child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2, color: tTeal)),
        )
      : IconButton(
          key: const ValueKey('therapist-video-note'),
          tooltip: 'ملاحظة فيديو',
          onPressed: () => _recordVideo(kid),
          icon: const Icon(Icons.videocam_outlined, color: tTeal),
        );

  /// نشاط للطفل (الغيمة، اعرف الشعور…) ← بطاقة بمحادثته بتفتح اللعبة
  Future<void> _sendActivity(ChildProfile kid) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surfaceHigh,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('أرسل نشاطًا لـ${kid.firstName}',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: tInk)),
            const SizedBox(height: 8),
            for (final (id, title, sub) in chatActivities)
              ListTile(
                leading: const Icon(Icons.play_circle_outline_rounded, color: tTeal),
                title: Text(title),
                subtitle: Text(sub),
                onTap: () => Navigator.pop(ctx, id),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    final a = chatActivity(id);
    if (a == null) return;
    sendTherapistMessage(kid, 'يلا نجرّب «${a.$2}» سوا!', activity: a.$1);
  }

  Widget _bubble(bool mine, String text) => Align(
        alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: const BoxConstraints(maxWidth: 280),
          decoration: BoxDecoration(
            color: mine ? tTeal : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(text, style: TextStyle(color: mine ? Colors.white : tInk)),
        ),
      );

  /// ملاحظات الطفل (زي واتساب): ملاحظاته فوق وملاحظاتك تحت، وكلها بتختفي بعد 24 ساعة
  List<Widget> _kidNotes(ChildProfile kid) {
    final now = childModeClock();
    final notes = notesOf(kid).reversed.toList(); // الأحدث أول
    final theirs = [for (final m in notes) if (m.fromChild) m];
    final mine = [for (final m in notes) if (!m.fromChild) m];
    Widget title(String t) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tInk)),
        );
    Widget empty(String t) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(t, style: const TextStyle(fontSize: 13, color: tMuted)),
        );
    Widget note(ChatMsg m, {required bool own}) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: m.video != null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VideoNoteCircle(video: m.video!, secs: m.secs, size: 180, ring: own ? tPurple : tTeal),
                      const SizedBox(height: 4),
                      Text(noteAge(m.time, now), style: const TextStyle(fontSize: 11, color: tMuted)),
                    ],
                  )
                : NoteBubble(
              text: m.activity == null ? m.text : '${m.text}\n▶ ${chatActivity(m.activity)?.$2 ?? ''}',
              image: m.image,
              age: noteAge(m.time, now),
              mine: own,
              semanticsFrom: own ? null : 'من ${kid.firstName}',
            ),
          ),
        );
    return [
      Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
        child: Text(
            'ملاحظات قصيرة بدل المحادثة: تختفي بعد 24 ساعة، ويرسل ${kid.firstName} حتى $childNotesPerDay ملاحظات كل 24 ساعة.',
            style: const TextStyle(fontSize: 12, height: 1.4, color: tTealDark)),
      ),
      title('ملاحظات ${kid.firstName}'),
      if (theirs.isEmpty) empty('لا توجد ملاحظات من ${kid.firstName} خلال آخر 24 ساعة.'),
      for (final m in theirs) note(m, own: false),
      const SizedBox(height: 8),
      title('ملاحظاتي'),
      if (mine.isEmpty) empty('أرسل ملاحظة قصيرة لـ${kid.firstName}.'),
      for (final m in mine) note(m, own: true),
    ];
  }

  /// طفل أصغر من [chatTypingAge]: بيبعت ملصقات بس، والرد تشجيع جاهز (بلا كتابة)
  Widget _praiseBar(ChildProfile kid) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: Column(
            key: const ValueKey('therapist-praise-bar'),
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('${kid.firstName} عمره ${kid.age} سنوات: أرسل ملاحظة تشجيع جاهزة',
                        style: const TextStyle(fontSize: 12, color: tMuted)),
                  ),
                  if (videoNotesAllowed(kid)) _videoAction(kid),
                  IconButton(
                    tooltip: 'أرسل نشاطًا',
                    onPressed: () => _sendActivity(kid),
                    icon: const Icon(Icons.extension_outlined, color: tTeal),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in praiseReplies)
                    ActionChip(
                      label: Text(p),
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: tTeal),
                      onPressed: () => sendTherapistMessage(kid, p),
                    ),
                ],
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => TPage(
        title: widget.name,
        body: Column(
          children: [
            Expanded(
              child: ListenableBuilder(
                listenable: chatChanged,
                builder: (context, _) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // أول المحادثة: "يمكنك الآن التواصل مع ..." (ملاحظة بالنص، مش رسالة)
                    if (!demoMode)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                                color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                            child: Text(chatIntro(widget.name.split(' ').first),
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12, color: tTealDark)),
                          ),
                        ),
                      ),
                    if (_kid case final kid?)
                      ..._kidNotes(kid)
                    else
                      for (final (mine, text) in _msgs) _bubble(mine, text),
                  ],
                ),
              ),
            ),
            if (_kid case final kid? when !childCanType(kid.age))
              _praiseBar(kid)
            else
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
                child: Row(
                  children: [
                    if (_kid case final kid?) ...[
                      IconButton(
                        tooltip: 'أرسل نشاطًا',
                        onPressed: () => _sendActivity(kid),
                        icon: const Icon(Icons.extension_outlined, color: tTeal),
                      ),
                      if (videoNotesAllowed(kid)) _videoAction(kid),
                    ],
                    Expanded(
                      child: TextField(
                        controller: _text,
                        textCapitalization: TextCapitalization.sentences,
                        onSubmitted: (_) => _send(),
                        // ملاحظة الطفل بحد 60 حرف؛ محادثة ولي الأمر بلا حد
                        maxLength: _kid == null ? null : noteMaxLength,
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: _kid == null
                              ? 'راسل ${widget.name.split(' ').first}…'
                              : 'ملاحظة لـ${widget.name.split(' ').first}…',
                          filled: true,
                          fillColor: AppColors.surface,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'إرسال',
                      onPressed: _send,
                      icon: const Icon(Icons.send_rounded, color: tTeal),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
