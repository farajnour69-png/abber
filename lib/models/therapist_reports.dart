import 'package:flutter/foundation.dart';

import 'care_plan_data.dart';
import 'child_progress.dart';
import 'weekly_reports.dart';
import '../widgets/mascot_image.dart' show feelingFacePath;

// ===================================================================
// تقارير الأخصائي: تقرير الجلسة (Therapist 18) والتقرير الأسبوعي (19)
// TODO: Firestore (appointments.report / weekly_reports)
// ===================================================================

/// هدف علاجي للطفل: (العنوان، التقدّم الحالي، التقدّم ببداية الأسبوع) من 0 لـ 1
typedef ChildGoal = ({String title, double now, double weekStart});

final childGoals = ValueNotifier<Map<String, List<ChildGoal>>>(_demoChildGoals());

Map<String, List<ChildGoal>> _demoChildGoals() => {
      'آدم حسن': [
        (title: 'إشارات الروتين الصباحي', now: 0.80, weekStart: 0.70),
        (title: 'التعبير عن المشاعر', now: 0.60, weekStart: 0.55),
        (title: 'التواصل مع الزملاء', now: 0.35, weekStart: 0.35),
      ],
    };

/// أهداف الطفل (أهداف عامة لأي طفل لسا ما إله أهداف)
List<ChildGoal> goalsOf(String child) =>
    childGoals.value[child] ??
    const [
      (title: 'إشارات المشاعر الأساسية', now: 0.70, weekStart: 0.60),
      (title: 'طلب المساعدة بالإشارة', now: 0.45, weekStart: 0.45),
      (title: 'التعبير عن الاحتياجات اليومية', now: 0.20, weekStart: 0.20),
    ];

void _setGoals(String child, List<ChildGoal> goals) => childGoals.value = {...childGoals.value, child: goals};

/// مزاج الطفل خلال الجلسة (بالترتيب اللي بالتصميم)
const sessionMoods = [Feeling.happy, Feeling.calm, Feeling.worried, Feeling.sad, Feeling.angry];

String sessionMoodLabel(Feeling f) => switch (f) {
      Feeling.happy => 'سعيد',
      Feeling.calm => 'هادئ',
      Feeling.worried => 'قلق',
      Feeling.sad => 'حزين',
      Feeling.angry => 'غاضب',
      Feeling.tired => 'تعبان',
    };

String moodHead(Feeling f) => feelingFacePath(f.name);

// ===== تقرير الجلسة =====

class SessionReport {
  const SessionReport({
    required this.child,
    required this.start,
    required this.mood,
    required this.worked,
    required this.summary,
    required this.recommendations,
    required this.privateNote,
    required this.share,
    required this.draft,
  });

  final String child;
  final DateTime start;
  final Feeling? mood;

  /// عناوين الأهداف اللي اشتغلوا عليها
  final Set<String> worked;
  final String summary, privateNote;
  final List<String> recommendations;

  /// مشاركة الملخص والتوصيات مع ولي الأمر (الملاحظة الخاصة ما بتنشارك أبدًا)
  final bool share;
  final bool draft;
}

const sessionSummaryMax = 500;
const weeklySummaryMax = 600;

final sessionReports = ValueNotifier<Map<String, SessionReport>>(const {});

String _key(String child, DateTime start) => '$child|${start.toIso8601String()}';

SessionReport? sessionReportOf(String child, DateTime start) => sessionReports.value[_key(child, start)];

/// بيحفظ تقرير الجلسة وتقدّم الأهداف. إذا مش مسودة ومشارَك، الملخّص بيوصل
/// لولي الأمر بشاشة "ملخص الجلسة" (لو في حجز بنفس الموعد).
void saveSessionReport(SessionReport r, {Map<String, double> progress = const {}}) {
  sessionReports.value = {...sessionReports.value, _key(r.child, r.start): r};
  if (progress.isNotEmpty) {
    _setGoals(r.child, [
      for (final g in goalsOf(r.child)) (title: g.title, now: progress[g.title] ?? g.now, weekStart: g.weekStart),
    ]);
  }
  if (r.draft || !r.share) return;
  for (final b in bookings.value) {
    if (b.childName == r.child && b.start == r.start) {
      saveSessionSummary(
        b,
        SessionSummary(
          moods: [if (r.mood != null) sessionMoodLabel(r.mood!)],
          summary: r.summary,
          goals: [
            for (final g in goalsOf(r.child))
              if (r.worked.contains(g.title)) (g.title, g.now),
          ],
          homework: r.recommendations,
        ),
      );
    }
  }
}

// ===== التقرير الأسبوعي =====

/// مسودات التقرير الأسبوعي (الطفل ← الملخّص والتوصيات)
final weeklyDrafts = <String, (String, List<String>)>{};

/// التقرير بيوصل لولي الأمر بتاب التقارير (أول تقرير بالقائمة = جديد)
void sendWeeklyReport(WeeklyReport r) {
  weeklyDrafts.remove(r.child);
  weeklyReports.value = [r, ...weeklyReports.value];
  onWeeklyReportSent?.call(r);
}

/// بيوصل التقرير لـ Firestore (bookings/{id}/reports) — بيعيّنه care_sync
void Function(WeeklyReport r)? onWeeklyReportSent;

/// تقارير طفل جاية من Firestore (الأحدث أول، بتحل محل تقاريره بالذاكرة)
void applyRemoteReports(String child, List<WeeklyReport> list) {
  weeklyReports.value = [
    ...list,
    for (final r in weeklyReports.value)
      if (r.child != child) r,
  ];
}

/// التقارير الأسبوعية اللي بعتها الأخصائي لطفل
List<WeeklyReport> sentWeeklyReportsOf(String child) => [
      for (final r in weeklyReports.value)
        if (r.child == child) r,
    ];

void resetTherapistReports() {
  childGoals.value = _demoChildGoals();
  sessionReports.value = const {};
  weeklyDrafts.clear();
  weeklyReports.value = demoWeeklyReports;
}
