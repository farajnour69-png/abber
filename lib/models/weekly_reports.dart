// ===================================================================
// التقارير الأسبوعية وأهداف العلاج (من الأخصائي)
// TODO: Firestore — الأخصائي بيكتبها من تطبيق الأخصائي
// ===================================================================

import 'package:flutter/foundation.dart';

class WeeklyReport {
  const WeeklyReport({
    this.child = '',
    required this.period,
    required this.status,
    required this.summary,
    required this.therapist,
    required this.highlights,
    required this.atHome,
    this.metrics = const [],
    this.lessonsDone = 0,
    this.activeDays = 0,
    this.moodLogs = 0,
    this.therapistView = '',
    this.goals = const [],
    this.moods = const [],
  });

  /// اسم الطفل (فاضي بالتقارير التجريبية القديمة)
  final String child;
  final String period, status, summary, therapist;
  final List<String> highlights, atHome;

  /// (العنوان، القيمة)
  final List<(String, String)> metrics;

  /// أرقام الأسبوع (من وضع الطفل)
  final int lessonsDone, activeDays, moodLogs;

  /// "نظرة الأخصائية" (فقرة أطول من الملخّص)
  final String therapistView;

  /// التقدّم في الأهداف هالأسبوع (الهدف، 0..1)
  final List<(String, double)> goals;

  /// المشاعر هالأسبوع (الشعور، عدد المرات)
  final List<(String, int)> moods;

  /// توصيات للأسبوع القادم = تدريب في البيت
  List<String> get recommendations => atHome;

  /// أحدث تقرير لسا ما انفتح
  bool get isNew => identical(this, weeklyReports.value.first);
}

/// كل التقارير (الأحدث أول): اللي بيبعتها الأخصائي بتنضاف فوق التجريبية
final weeklyReports = ValueNotifier<List<WeeklyReport>>(demoWeeklyReports);

/// تقارير Adam التجريبية (الأحدث أول) — نفس اللي بتنعرض بتاب Reports
const demoWeeklyReports = [
  WeeklyReport(
    period: '21 أيلول – 27 أيلول 2026',
    status: 'تقدّم جيد',
    summary:
        'أظهر آدم ثقة أكبر في التواصل وأنهى تمارين الإشارة الأسبوعية بحماس.',
    therapist: 'د. ملك المسلاتي',
    metrics: [('التواصل', 'في تحسّن'), ('الثقة', 'تتعزّز'), ('الأنشطة', '4 من 4 مكتملة')],
    lessonsDone: 4,
    activeDays: 7,
    moodLogs: 5,
    therapistView:
        'أظهر آدم تقدّمًا جيدًا في التواصل هذا الأسبوع، وأكمل أنشطته اليومية بانتظام. نلاحظ ثقة أكبر عند التعبير عن مشاعره، خاصة في المدرسة.',
    goals: [('إشارات المشاعر الأساسية', 0.70), ('طلب المساعدة بالإشارة', 0.45), ('التعبير عن الاحتياجات اليومية', 0.20)],
    moods: [('قلقان', 1), ('رايق', 1), ('مبسوط', 3)],
    highlights: [
      'استخدم إشارتَي «أكل» و«ماء» وحده في البيت.',
      'أجاب عن أسئلة المشاعر بالإشارة خلال الجلسة.',
      'أكمل الأنشطة المنزلية الأربعة.',
    ],
    atHome: [
      'استخدام إشارة «ساعدني» في المواقف اليومية.',
      'قراءة قصة «الغيمة» مع آدم مرتين.',
      'تشجيعه على تسجيل مشاعره بعد المدرسة.',
    ],
  ),
  WeeklyReport(
    period: '14 أيلول – 20 أيلول 2026',
    status: 'تقدّم ثابت',
    summary: 'تدرّب آدم على إشارات التواصل اليومية باستقلالية.',
    therapist: 'د. ملك المسلاتي',
    metrics: [('التواصل', 'ثابت'), ('الثقة', 'في ازدياد'), ('الأنشطة', '3 من 4 مكتملة')],
    highlights: ['استخدم إشارة «أكثر» وقت الوجبة الخفيفة.', 'شارك في تحية الصباح كل يوم.'],
    atHome: ['حافظوا على تدريب يومي قصير لمدة 10 دقائق.'],
  ),
  WeeklyReport(
    period: '7 أيلول – 13 أيلول 2026',
    status: 'يحتاج إلى تدريب',
    summary: 'واصل التدريب على إشارات المشاعر والاحتياجات اليومية.',
    therapistView: 'استمرّوا في التدرّب على إشارات المشاعر والاحتياجات اليومية.',
    therapist: 'د. ملك المسلاتي',
    metrics: [('التواصل', 'يحتاج إلى تدريب'), ('الثقة', 'منخفضة'), ('الأنشطة', '2 من 4 مكتملة')],
    highlights: ['تعرّف على إشارة «سعيد».'],
    atHome: ['استخدموا بطاقات المشاعر في وضع الطفل معاً.', 'احتفلوا بالإنجازات الصغيرة بالمديح.'],
  ),
  WeeklyReport(
    period: '31 آب – 6 أيلول 2026',
    status: 'تقدّم جيد',
    summary: 'تفاعل رائع مع وحدتي الحروف والتحيات الأولى.',
    therapist: 'د. ملك المسلاتي',
    metrics: [('التواصل', 'جيد'), ('الثقة', 'جيدة'), ('الأنشطة', '4 من 4 مكتملة')],
    highlights: ['تعلّم أول حرفين: أ و ب.', 'استمتع بألعاب التحية.'],
    atHome: ['كرّروا إشارات التحية مع أفراد العائلة.'],
  ),
];

class TherapyGoal {
  const TherapyGoal(this.title, this.status, this.progress, this.description);
  final String title, status, description;
  final double progress;
}

/// أهداف Adam التجريبية (الأخصائي بيحددها)
const demoGoals = [
  TherapyGoal('استخدام الإشارات اليومية باستقلالية', 'في تحسّن', 0.60,
      'استخدام 10 إشارات يومية على الأقل (أكل، ماء، مساعدة…) دون تذكير.'),
  TherapyGoal('التعرّف على المشاعر والتعبير عنها', 'قيد التقدّم', 0.45,
      'تسمية 6 مشاعر بالإشارة واستخدامها عند السؤال عن الحال.'),
  TherapyGoal('طلب المساعدة بثقة', 'يحتاج إلى تدريب', 0.35,
      'استخدام إشارة «مساعدة» مع شخص بالغ في البيت والمدرسة عند الحاجة.'),
  TherapyGoal('اتّباع تعليمات من خطوتين', 'قيد التقدّم', 0.40,
      'فهم خطوتين بالإشارة واتّباعهما (مثل «اغسل يديك ثم كُل»).'),
];
