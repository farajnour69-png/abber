import 'package:flutter/material.dart';

import '../../models/care_plan_data.dart' show arabicMonths, arabicWeekdays, bookings;
import '../../models/child_progress.dart' show Feeling;
import '../../models/helper_chat.dart' show clockOnly;
import '../../models/therapist.dart';
import '../../models/therapist_reports.dart';
import '../../models/therapist_workspace.dart';
import '../../models/weekly_reports.dart';
import '../../theme/app_colors.dart';
import '../add_child_screens.dart' show yearsLabel;
import 'therapist_more.dart' show TherapistPrepareSessionScreen;
import 'therapist_widgets.dart';

/// "4:00 م" بيوم معيّن ← DateTime
DateTime atClock(DateTime day, String time) {
  final m = RegExp(r'(\d+):(\d+)\s*([صم])').firstMatch(time);
  if (m == null) return day;
  final h = int.parse(m[1]!) % 12 + (m[3] == 'م' ? 12 : 0);
  return DateTime(day.year, day.month, day.day, h, int.parse(m[2]!));
}

String _dayLabel(DateTime d) {
  final now = DateTime.now();
  final diff = DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  return switch (diff) {
    0 => 'اليوم',
    1 => 'غدًا',
    -1 => 'أمس',
    _ => '${arabicWeekdays[d.weekday - 1]} ${d.day} ${arabicMonths[d.month - 1]}',
  };
}

/// "مراجعة التقدّم" / "جلسة علاجية"
String _sessionTitle(String kind) => kind.contains('فيديو') ? 'جلسة علاجية' : kind;

Widget _heading(String text, [String? hint]) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tInk)),
          if (hint != null) Text(hint, style: const TextStyle(fontSize: 12, color: tMuted)),
        ],
      ),
    );

Widget _initial(String name, {Color bg = AppColors.secondaryLight, Color fg = tPurple}) => CircleAvatar(
      radius: 22,
      backgroundColor: bg,
      child: Text(name.characters.first, style: TextStyle(fontSize: 18, color: fg)),
    );

// Secondary Large 56 من الديزاين سيستم
Widget _outlined(String text, VoidCallback onTap, {IconData? icon, Key? key}) =>
    AbberButton.secondary(text, buttonKey: key, onTap: onTap, icon: icon);

/// قائمة توصيات قابلة للإضافة والحذف
class _Recommendations extends StatelessWidget {
  const _Recommendations({required this.items, required this.onChanged});
  final List<String> items;
  final ValueChanged<List<String>> onChanged;

  Future<void> _add(BuildContext context) async {
    final ctl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إضافة توصية'),
        content: TextField(
          controller: ctl,
          autofocus: true,
          maxLength: 120,
          decoration: const InputDecoration(hintText: 'مثال: تكرار إشارة «ساعدني» أثناء اللعب'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(context, ctl.text.trim()), child: const Text('إضافة')),
        ],
      ),
    );
    ctl.dispose();
    if (text != null && text.isNotEmpty) onChanged([...items, text]);
  }

  @override
  Widget build(BuildContext context) => TCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 11,
                      backgroundColor: AppColors.primaryLight,
                      child: Text('${i + 1}', style: const TextStyle(fontSize: 12, color: tTealDark)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(items[i], style: const TextStyle(fontSize: 14, height: 1.5, color: tInk))),
                    InkWell(
                      onTap: () => onChanged([...items]..removeAt(i)),
                      child: const Padding(
                        padding: EdgeInsets.all(2),
                        child: Icon(Icons.close_rounded, size: 18, color: tMuted, semanticLabel: 'حذف التوصية'),
                      ),
                    ),
                  ],
                ),
              ),
            InkWell(
              onTap: () => _add(context),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 20, color: tTealDark),
                    SizedBox(width: 6),
                    Text('إضافة توصية', style: TextStyle(fontWeight: FontWeight.w700, color: tTealDark)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

InputDecoration _boxDecoration() => InputDecoration(
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.neutralLightActive)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.neutralLightActive)),
    );

// ===================================================================
// 17 · تفاصيل الموعد
// ===================================================================

class TherapistAppointmentScreen extends StatelessWidget {
  const TherapistAppointmentScreen({
    super.key,
    required this.child,
    required this.start,
    required this.kind,
    required this.confirmed,
    required this.therapist,
  });

  final TherapistChild child;
  final DateTime start;
  final String kind;
  final bool confirmed;
  final Therapist therapist;

  @override
  Widget build(BuildContext context) {
    final minutes = therapist.carePlan.sessionMinutes;
    final end = start.add(Duration(minutes: minutes));
    final inPerson = kind.contains('حضوري');
    final video = !inPerson && (kind.contains('فيديو') || kind.contains('مراجعة'));
    final paid = child.planEnds != null;
    final guardianName = child.guardian.split(' (').first;
    final relation = RegExp(r'\((.+)\)').firstMatch(child.guardian)?[1] ?? '';
    final goals = sessionGoals.value[child.name] ?? const [];
    final open = goals.where((g) => !g.$2).map((g) => g.$1).toList();
    final goal = open.isNotEmpty
        ? open.join('، ')
        : 'مراجعة تقدّم ${child.firstName} في ${goalsOf(child.name).first.title}، والاتفاق مع ${_guardianWord(relation)} على أهداف الشهر القادم.';
    return TPage(
      title: 'تفاصيل الموعد',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_dayLabel(start), style: const TextStyle(fontSize: 13, color: tMuted)),
                          Text(clockOnly(start),
                              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w500, color: tInk)),
                          Text('حتى ${clockOnly(end)} · $minutes دقيقة',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tInk)),
                        ],
                      ),
                    ),
                    confirmed
                        ? const TChip('مؤكّدة', fg: AppColors.successDark, bg: AppColors.successLight)
                        : const TChip('بانتظار التأكيد', fg: AppColors.warningDarkHover, bg: AppColors.warningLight),
                  ],
                ),
                const Divider(height: 28, color: AppColors.neutralLight),
                Row(
                  children: [
                    const Icon(Icons.assignment_outlined, color: tTeal),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_sessionTitle(kind),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: tInk)),
                    ),
                    TChip(inPerson ? 'حضوري' : (video ? 'جلسة فيديو' : 'متابعة'),
                        fg: tPurple,
                        bg: AppColors.secondaryLight,
                        icon: inPerson ? Icons.location_on_outlined : Icons.videocam_outlined),
                  ],
                ),
                // الجلسة الحضورية: بعيادة الأخصائي
                if (inPerson && therapist.inPersonAddress.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on_outlined, size: 18, color: tTealDark),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(therapist.inPersonAddress,
                              style: const TextStyle(fontSize: 13, color: tInk))),
                    ],
                  ),
                ],
              ],
            ),
          ),
          _heading('المشاركون في الجلسة'),
          TCard(
            child: Column(
              children: [
                Row(
                  children: [
                    _initial(child.name),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(child.name,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: tInk)),
                          Text('الطفل · ${yearsLabel(child.age)}', style: const TextStyle(fontSize: 12, color: tMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24, color: AppColors.neutralLight),
                Row(
                  children: [
                    _initial(guardianName, bg: AppColors.primaryLight, fg: tTealDark),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(guardianName,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: tInk)),
                          Text(relation.isEmpty ? 'وليّ الأمر' : '$relation · ${_guardianWord(relation)}',
                              style: const TextStyle(fontSize: 12, color: tMuted)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _heading('حالة الدفع'),
          TCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('ضمن الخطة الشهرية',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: tInk)),
                      Text('اشتراك ${child.firstName} لهذا الشهر · \$${therapist.carePlan.priceUsd}.00',
                          style: const TextStyle(fontSize: 12, color: tMuted)),
                    ],
                  ),
                ),
                paid
                    ? const TChip('مدفوعة', fg: AppColors.successDark, bg: AppColors.successLight)
                    : const TChip('بانتظار الدفع', fg: AppColors.warningDarkHover, bg: AppColors.warningLight),
              ],
            ),
          ),
          _heading('هدف الجلسة'),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(14)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.track_changes_rounded, color: tTealDark),
                const SizedBox(width: 10),
                Expanded(child: Text(goal, style: const TextStyle(fontSize: 14, height: 1.6, color: tTealDark))),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // الحضورية: تحضير (الأهداف) بلا مكالمة
          tButton(
            inPerson ? 'تحضير الجلسة' : 'ابدأ الجلسة',
            () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => TherapistPrepareSessionScreen(child: child, inPerson: inPerson))),
            icon: inPerson ? Icons.checklist_rounded : Icons.videocam_outlined,
            fg: AppColors.onPrimary,
            height: 54,
          ),
          const SizedBox(height: 10),
          _outlined(
            'كتابة تقرير الجلسة',
            () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        TherapistSessionReportScreen(child: child, start: start, kind: kind, minutes: minutes))),
            icon: Icons.edit_note_rounded,
          ),
        ],
      ),
    );
  }
}

String _guardianWord(String relation) => relation.contains('الأم') ? 'وليّة الأمر' : 'وليّ الأمر';

// ===================================================================
// 18 · تقرير الجلسة
// ===================================================================

class TherapistSessionReportScreen extends StatefulWidget {
  const TherapistSessionReportScreen({
    super.key,
    required this.child,
    required this.start,
    required this.kind,
    required this.minutes,
  });

  final TherapistChild child;
  final DateTime start;
  final String kind;
  final int minutes;

  @override
  State<TherapistSessionReportScreen> createState() => _TherapistSessionReportScreenState();
}

class _TherapistSessionReportScreenState extends State<TherapistSessionReportScreen> {
  late final SessionReport? _saved = sessionReportOf(widget.child.name, widget.start);
  late Feeling? _mood = _saved?.mood;
  // أول هدفين محدّدين مبدئيًا (الأخصائي بيعدّل)
  late final Set<String> _worked = _saved?.worked.toSet() ?? goalsOf(widget.child.name).take(2).map((g) => g.title).toSet();
  late final Map<String, double> _progress = {for (final g in goalsOf(widget.child.name)) g.title: g.now};
  late final _summary = TextEditingController(text: _saved?.summary ?? '');
  late final _private = TextEditingController(text: _saved?.privateNote ?? '');
  late List<String> _recs = [...?_saved?.recommendations];
  late bool _share = _saved?.share ?? true;

  @override
  void dispose() {
    _summary.dispose();
    _private.dispose();
    super.dispose();
  }

  void _save({required bool draft}) {
    if (!draft && _summary.text.trim().isEmpty) {
      tSnack(context, 'اكتب ملخص الجلسة أولًا');
      return;
    }
    saveSessionReport(
      SessionReport(
        child: widget.child.name,
        start: widget.start,
        mood: _mood,
        worked: _worked,
        summary: _summary.text.trim(),
        recommendations: _recs,
        privateNote: _private.text.trim(),
        share: _share,
        draft: draft,
      ),
      progress: draft ? const {} : _progress,
    );
    Navigator.pop(context);
    tSnack(
        context,
        draft
            ? 'تم حفظ المسودة'
            : _share
                ? 'تم حفظ التقرير وإرساله إلى ${widget.child.guardianFirstName}'
                : 'تم حفظ التقرير');
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.child;
    final end = widget.start.add(Duration(minutes: widget.minutes));
    final done = !end.isAfter(DateTime.now());
    return TPage(
      title: 'تقرير الجلسة',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          TCard(
            child: Row(
              children: [
                _initial(c.name),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tInk)),
                      Text(
                          '${_sessionTitle(widget.kind)} · ${_dayLabel(widget.start)}، ${clockOnly(widget.start)} · ${widget.minutes} دقيقة',
                          style: const TextStyle(fontSize: 12, color: tMuted)),
                    ],
                  ),
                ),
                done
                    ? const TChip('مكتملة', fg: AppColors.successDark, bg: AppColors.successLight)
                    : const TChip('قادمة', fg: tPurple, bg: AppColors.secondaryLight),
              ],
            ),
          ),
          _heading('مزاج الطفل خلال الجلسة'),
          Row(
            children: [
              for (final f in sessionMoods)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: _mood == f,
                    label: sessionMoodLabel(f),
                    child: GestureDetector(
                      onTap: () => setState(() => _mood = f),
                      child: Column(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 56,
                            height: 56,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _mood == f ? AppColors.primaryLight : AppColors.surface,
                              border: Border.all(color: _mood == f ? tTeal : AppColors.neutralLight, width: 2),
                            ),
                            child: Image.asset(moodHead(f), fit: BoxFit.contain),
                          ),
                          const SizedBox(height: 4),
                          ExcludeSemantics(
                            child: Text(sessionMoodLabel(f),
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: _mood == f ? FontWeight.w800 : FontWeight.w400,
                                    color: _mood == f ? tTealDark : tMuted)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          _heading('الأهداف التي عُمل عليها'),
          TCard(
            padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
            child: Column(
              children: [
                for (final (i, g) in goalsOf(c.name).indexed) ...[
                  if (i > 0) const Divider(height: 1, color: AppColors.neutralLight),
                  Row(
                    children: [
                      Checkbox(
                        value: _worked.contains(g.title),
                        activeColor: tTeal,
                        onChanged: (v) => setState(() => v == true ? _worked.add(g.title) : _worked.remove(g.title)),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(g.title,
                                        style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: _worked.contains(g.title) ? tInk : tMuted)),
                                  ),
                                  Text('${(_progress[g.title]! * 100).round()}%',
                                      style: const TextStyle(fontSize: 13, color: tTealDark)),
                                ],
                              ),
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 6,
                                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                                  overlayShape: SliderComponentShape.noOverlay,
                                ),
                                child: Slider(
                                  value: _progress[g.title]!,
                                  divisions: 20,
                                  activeColor: tTeal,
                                  inactiveColor: AppColors.neutralLight,
                                  label: '${(_progress[g.title]! * 100).round()}%',
                                  onChanged: _worked.contains(g.title)
                                      ? (v) => setState(() => _progress[g.title] = v)
                                      : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          _heading('ملخص الجلسة'),
          TextField(
            key: const Key('session-summary'),
            controller: _summary,
            minLines: 4,
            maxLines: 8,
            maxLength: sessionSummaryMax,
            decoration: _boxDecoration().copyWith(hintText: 'ما الذي تدرّبتم عليه، وكيف تفاعل ${c.firstName}؟'),
          ),
          _heading('التوصيات لولي الأمر'),
          _Recommendations(items: _recs, onChanged: (v) => setState(() => _recs = v)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(14)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.warningDarkHover),
                    SizedBox(width: 6),
                    Text('ملاحظة خاصة · للأخصائي فقط',
                        style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.warningDarkHover)),
                  ],
                ),
                TextField(
                  key: const Key('session-private'),
                  controller: _private,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: 'لن تظهر لولي الأمر',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TCard(
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('مشاركة الملخص والتوصيات مع ولي الأمر',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tInk)),
                      Text('تظهر في تقارير ولي الأمر دون الملاحظة الخاصة.',
                          style: TextStyle(fontSize: 12, color: tMuted)),
                    ],
                  ),
                ),
                Switch(value: _share, activeTrackColor: tTeal, onChanged: (v) => setState(() => _share = v)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          tButton('حفظ التقرير', () => _save(draft: false),
              icon: Icons.save_outlined, fg: AppColors.onPrimary, height: 54),
          const SizedBox(height: 10),
          _outlined('حفظ كمسودة', () => _save(draft: true)),
        ],
      ),
    );
  }
}

// ===================================================================
// 19 · كتابة التقرير الأسبوعي
// ===================================================================

class TherapistWeeklyReportScreen extends StatefulWidget {
  const TherapistWeeklyReportScreen({super.key, required this.child, required this.therapist});
  final TherapistChild child;
  final Therapist therapist;

  @override
  State<TherapistWeeklyReportScreen> createState() => _TherapistWeeklyReportScreenState();
}

class _TherapistWeeklyReportScreenState extends State<TherapistWeeklyReportScreen> {
  late final (String, List<String>)? _draft = weeklyDrafts[widget.child.name];
  late final _summary = TextEditingController(text: _draft?.$1 ?? '');
  late List<String> _recs = [...?_draft?.$2];

  // الأسبوع الحالي من الأحد للسبت
  late final DateTime _from = () {
    final n = DateTime.now();
    final d = DateTime(n.year, n.month, n.day);
    return d.subtract(Duration(days: d.weekday % 7));
  }();
  DateTime get _to => _from.add(const Duration(days: 6));

  @override
  void dispose() {
    _summary.dispose();
    super.dispose();
  }

  int get _sessionsDone => bookings.value
      .where((b) =>
          b.childName == widget.child.name &&
          b.completedAt != null &&
          !b.start.isBefore(_from) &&
          b.start.isBefore(_to.add(const Duration(days: 1))))
      .length;

  String _period() {
    final a = _from, b = _to;
    return a.month == b.month
        ? '${a.day} – ${b.day} ${arabicMonths[b.month - 1]} ${b.year}'
        : '${a.day} ${arabicMonths[a.month - 1]} – ${b.day} ${arabicMonths[b.month - 1]} ${b.year}';
  }

  void _saveDraft() {
    weeklyDrafts[widget.child.name] = (_summary.text, _recs);
    Navigator.pop(context);
    tSnack(context, 'تم حفظ المسودة');
  }

  void _send() {
    final text = _summary.text.trim();
    if (text.isEmpty) {
      tSnack(context, 'اكتب ملخص الأخصائي أولًا');
      return;
    }
    final c = widget.child;
    final goals = goalsOf(c.name);
    final gained = goals.where((g) => g.now > g.weekStart).length;
    final first = text.split(RegExp(r'[.؛!]')).first.trim();
    sendWeeklyReport(WeeklyReport(
      child: c.name,
      period: _period(),
      status: gained >= 2
          ? 'تقدّم جيد'
          : gained == 1
              ? 'تقدّم ثابت'
              : 'يحتاج إلى تدريب',
      summary: first.isEmpty ? text : '$first.',
      therapistView: text,
      therapist: widget.therapist.name,
      lessonsDone: c.lessonsThisWeek,
      activeDays: c.streak.clamp(0, 7),
      moodLogs: c.checkInsThisWeek,
      goals: [for (final g in goals) (g.title, g.now)],
      highlights: [
        for (final g in goals)
          if (g.now > g.weekStart) 'تقدّم في «${g.title}» بنسبة ${((g.now - g.weekStart) * 100).round()}% هذا الأسبوع.',
      ],
      atHome: _recs,
    ));
    Navigator.pop(context);
    tSnack(context, 'تم إرسال التقرير إلى ${c.guardianFirstName}');
  }

  Widget _stat(String value, String label) => Expanded(
        child: TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w500, color: tTealDark)),
              Text(label, style: const TextStyle(fontSize: 12, color: tMuted)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = widget.child;
    final goals = goalsOf(c.name);
    return TPage(
      title: 'كتابة التقرير الأسبوعي',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          TCard(
            child: Row(
              children: [
                TAvatar(c.name, photo: c.photo, radius: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: tInk)),
                      Text('${yearsLabel(c.age)} · ${_guardianWord(c.guardian)}: ${c.guardian.split(' (').first}',
                          style: const TextStyle(fontSize: 12, color: tMuted)),
                      const SizedBox(height: 6),
                      TChip('الأسبوع من ${_from.day} ${arabicMonths[_from.month - 1]} إلى ${_to.day} ${arabicMonths[_to.month - 1]}',
                          fg: tTealDark, bg: AppColors.primaryLight, icon: Icons.calendar_month_outlined),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _heading('ملخص الأسبوع', 'يُعبّأ تلقائيًا من نشاط ${c.firstName} في عبّر'),
          Row(children: [
            _stat('$_sessionsDone', 'جلسات مكتملة'),
            const SizedBox(width: 10),
            _stat('${c.checkInsThisWeek}', 'تسجيلات للمشاعر'),
          ]),
          Row(children: [
            _stat('${c.lessonsThisWeek}', 'دروس مكتملة'),
            const SizedBox(width: 10),
            _stat('${c.streak.clamp(0, 7)} أيام', 'نشاط متواصل'),
          ]),
          _heading('تقدّم الأهداف'),
          TCard(
            child: Column(
              children: [
                for (final (i, g) in goals.indexed) ...[
                  if (i > 0) const Divider(height: 24, color: AppColors.neutralLight),
                  Row(
                    children: [
                      Expanded(
                        child: Text(g.title,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: tInk)),
                      ),
                      Text('${(g.now * 100).round()}%',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tTealDark)),
                      const SizedBox(width: 8),
                      TChip(
                        '+${((g.now - g.weekStart) * 100).round().clamp(0, 100)}% هذا الأسبوع',
                        fg: g.now > g.weekStart ? AppColors.successDark : tMuted,
                        bg: g.now > g.weekStart ? AppColors.successLight : AppColors.neutralLight,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: g.now,
                      minHeight: 6,
                      color: tTeal,
                      backgroundColor: AppColors.neutralLight,
                    ),
                  ),
                ],
              ],
            ),
          ),
          _heading('ملخص الأخصائي'),
          TextField(
            key: const Key('weekly-summary'),
            controller: _summary,
            minLines: 4,
            maxLines: 8,
            maxLength: weeklySummaryMax,
            decoration: _boxDecoration().copyWith(hintText: 'كيف كان أسبوع ${c.firstName}؟ وما الذي سنركّز عليه؟'),
          ),
          _heading('توصيات منزلية'),
          _Recommendations(items: _recs, onChanged: (v) => setState(() => _recs = v)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 20, color: tTealDark),
                SizedBox(width: 8),
                Expanded(
                  child: Text('يصل التقرير إلى ولي الأمر في قسم التقارير، ولا تظهر فيه أسباب المشاعر.',
                      style: TextStyle(fontSize: 13, height: 1.5, color: tTealDark)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          tButton('إرسال التقرير إلى ولي الأمر', _send,
              icon: Icons.send_outlined, fg: AppColors.onPrimary, height: 54),
          const SizedBox(height: 10),
          _outlined('حفظ كمسودة', _saveDraft),
        ],
      ),
    );
  }
}
