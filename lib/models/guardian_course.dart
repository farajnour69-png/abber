import 'package:flutter/material.dart';

import '../demo.dart';
import '../screens/child_switcher_sheet.dart';
import 'child_progress.dart';

// ===================================================================
// كورسات ولي الأمر من قناة جمعية أطفالنا للصم (لغة الإشارة الفلسطينية)
// https://www.youtube.com/@atfalunasocietyfordeafchil9617/playlists
// كل وحدة = قائمة تشغيل، وكل درس = حلقة. الفيديوهات ملك الجمعية وبتنعرض
// بمشغّل يوتيوب الرسمي.
// TODO: المحتوى من Firestore (بيتحدّث لما الجمعية تنزّل حلقات جديدة)
// ===================================================================

class CourseLesson {
  const CourseLesson(this.id, this.title, this.words, this.tip, {this.videoId});

  /// معرّف الدرس (للحلقات = رقم فيديو يوتيوب)
  final String id;

  /// عنوان الحلقة
  final String title;

  /// الإشارات اللي بيعلّمها الدرس (فاضية للحلقات التوعوية)
  final List<String> words;

  /// متى/كيف تستعملها مع طفلك
  final String tip;

  /// حلقة يوتيوب كاملة من قناة جمعية أطفالنا للصم
  final String? videoId;

  /// "أكل، شرب، ماء"
  String get word => words.join('، ');
}

class CourseModule {
  const CourseModule(this.title, this.subtitle, this.icon, this.lessons, {required this.tip, this.playlistId});
  final String title, subtitle;
  final IconData icon;
  final List<CourseLesson> lessons;

  /// نصيحة تدريب لولي الأمر بآخر صفحة الوحدة
  final String tip;

  /// قائمة التشغيل على يوتيوب
  final String? playlistId;

  /// فيها تقييم؟ (بس الوحدات اللي بتعلّم إشارات)
  bool get hasAssessment => lessons.length >= 3 && lessons.every((l) => l.words.isNotEmpty);
}

/// حلقة من القناة
CourseLesson _ep(String videoId, String title, {List<String> words = const [], String tip = ''}) =>
    CourseLesson(videoId, title, words, tip, videoId: videoId);

/// شو بيقيس تقييم الوحدة
const assessmentSkills = [
  'التعرّف على الإشارة من فيديو',
  'اختيار الإشارة المناسبة لموقف معيّن',
  'تجربة تواصل حقيقية مع طفلك',
];

/// الكورس الأساسي: "الدليل التعليمي للغة الإشارة - مبتدئ"
final _beginner = CourseModule(
  'لغة الإشارة للمبتدئين',
  'دليل المتدرب للغة الإشارة · المستوى الأول.',
  Icons.sign_language_outlined,
  [
    _ep('DN05sxTCsmY', 'الحلقة الأولى', words: ['مقدمة السلسلة'], tip: 'شاهدا الحلقة معًا من البداية.'),
    _ep('bVfjeL1QXX0', 'حلقة التعارف', words: ['مرحبًا', 'اسمي', 'كيف حالك'], tip: 'عرّف نفسك لطفلك بالإشارة كل صباح.'),
    _ep('1Q0w4nDAQBg', 'حلقة الطعام', words: ['أكل', 'شرب', 'ماء'], tip: 'استخدم إشارات الطعام قبل كل وجبة.'),
    _ep('flm34I4wiDg', 'العائلة', words: ['أم', 'أب', 'أخ', 'أخت'], tip: 'تدرّبا على أسماء العائلة مع الصور.'),
  ],
  tip: 'تدرّب على إشارة واحدة في كل مرة خلال الروتين اليومي مع طفلك.',
  playlistId: 'PL_yF36D1yqdHMSq-57Ov32I1-urhrURKk',
);

/// قناة "Communication تواصل" (لغة الإشارة الفلسطينية، نادي الشباب الصم الفلسطيني)
/// https://www.youtube.com/@Pce.9 — قائمة "Communication تواصل"
/// مقسومة على نفس مراحل الطفل، عشان ولي الأمر يتعلّم مع طفله بنفس الترتيب:
/// الحروف ← الألوان ← الأرقام ← كلمات وجمل
const _tawasulPlaylist = 'PLWQOAgkLAivYi_T9tZhJhsppWCd8TwdDk';

final _tawasulBasics = CourseModule(
  'أساسيات الإشارة الفلسطينية',
  'من قناة تواصل · الحروف، ثم الألوان، ثم الأرقام (نفس مراحل طفلك).',
  Icons.front_hand_outlined,
  [
    _ep('C3bH3hJ1rDk', 'الحروف العربية بلغة الإشارة', tip: 'تدرّب مع طفلك على حرف اسمه أولاً.'),
    _ep('7QQDS03gDcs', 'الألوان', tip: 'سمِّ لون ملابسه بالإشارة وهو يلبس.'),
    _ep('C1mwBGYBRlU', 'الأرقام', tip: 'عدّا الأشياء حولكما بالإشارة: الصحون، الدرج، الألعاب.'),
  ],
  tip: 'هذه هي مراحل طفلك الأولى نفسها: تعلّم الحلقة، ثم تدرّبا عليها معًا في وضع الطفل.',
  playlistId: _tawasulPlaylist,
);

final _tawasulSentences = CourseModule(
  'كلمات وجمل يومية',
  'من قناة تواصل · أنا وأنت، الأسئلة، الوقت، الطعام والأماكن.',
  Icons.chat_bubble_outline,
  [
    _ep('TSRJ0msMQvc', 'أنا', tip: 'ابدأ جملك مع طفلك بإشارة «أنا»: أنا جائع، أنا سعيد.'),
    _ep('eeWe6lT6Ga0', 'أنت'),
    _ep('23M3e5tPC80', 'هل أنت؟ (جمل السؤال)', tip: 'اسأل طفلك أسئلة قصيرة بالإشارة: هل أنت جائع؟'),
    _ep('cmfQ7qSySG0', 'أين؟', tip: 'العبا "أين الكرة؟" وخبّئا الأشياء.'),
    _ep('qgB_WxUcGuA', 'الوقت وأيام الأسبوع', tip: 'اسأل طفلك كل صباح: أي يوم اليوم؟'),
    _ep('ZatMbRtF2tQ', 'الثمار (1)', tip: 'استعملا إشارات الفواكه في السوق أو المطبخ.'),
    _ep('StQ8Qk8--vQ', 'الثمار (2)'),
    _ep('mJUsOkVMVzw', 'أنواع الشاي'),
    _ep('yyeGHD7iRDI', 'المدن الفلسطينية', tip: 'أشر إلى مدينتكم ومدن الأقارب على الخريطة.'),
    _ep('PQphRokxvIY', 'أسماء الدول العربية'),
    _ep('FpOhgeztULE', 'مواقع التواصل الاجتماعي', tip: 'مفيدة للأطفال الأكبر: واتساب، يوتيوب، والمكالمات.'),
  ],
  tip: 'كوّنا جملة قصيرة كل يوم من كلمتين أو ثلاث: كلمة كلمة، ثم الجملة كاملة.',
  playlistId: _tawasulPlaylist,
);

/// المفردات الإشارية للطوارئ والمستشفى (جمعية أطفالنا + قناة تواصل)
final _emergency = CourseModule(
  'الطوارئ والمستشفى',
  'إشارات يحتاجها طفلك وقت الطوارئ وعند زيارة الطبيب.',
  Icons.local_hospital_outlined,
  [
    _ep('-qer9_C5Ypk', 'المفردات المستخدمة في أوقات الطوارئ', tip: 'علّم طفلك إشارة «ساعدني» و«ألم» قبل أي شيء.'),
    _ep('iG3vioyPMO0', 'المستشفى', tip: 'جهّز طفلك قبل زيارة الطبيب بإشارات المستشفى.'),
    _ep('7zndEHrWpNo', 'مصطلحات إشارية للطواقم الطبية (1)'),
    _ep('IalQ2qgRNQE', 'مصطلحات إشارية للطواقم الطبية (2)'),
  ],
  tip: 'احتفظ بورقة فيها إشارات الطوارئ في حقيبة طفلك، وتدرّبا عليها مرة في الأسبوع.',
  playlistId: 'PL_yF36D1yqdE6_iKHfyBPxR452M02JjuQ',
);

final _protection = CourseModule(
  'حماية الطفل',
  'رسائل توعوية للأهالي حول حماية الأطفال وحقوقهم.',
  Icons.shield_outlined,
  [
    _ep('bvzUj5OBKZI', 'رسالة إلى القلب من طفل ذي إعاقة حركية'),
    _ep('Bs4sXjGgfyI', 'حقوق الأطفال ذوي الإعاقة في التعليم'),
    _ep('qU2tPSKUkr0', 'رسالة إلى القلب من طفل ذي إعاقة'),
    _ep('FLam3NtvS7U', 'رسالة من طفل ذي إعاقة بصرية'),
    _ep('N7VCAJiRbmI', 'رسالة توعوية من طفلة حول حماية الأطفال'),
    _ep('dwxqUjBTHSk', 'حماية الأطفال ذوي الإعاقة'),
    _ep('SVrabofhclY', 'رسالة من طفلة حول حماية الأطفال ذوي الإعاقة'),
    _ep('nR9amyNrx2I', 'رسالة إلى الآباء حول حماية الأطفال'),
    _ep('xQ2mHsZ3H60', 'كلمة إلى الأطفال والأهالي'),
    _ep('2nHSAw5OA4o', 'كيف تحمي أطفالك'),
    _ep('LkYFkxPe9aM', 'كلمة إلى قلوب الأهالي'),
    _ep('EAlOFKfhPuY', 'رسالة من طفل ذي إعاقة إلى الأهالي'),
    // نصائح حول العنف المبني على النوع الاجتماعي (قائمة GBV بالقناة)
    _ep('DVVyb6jKdNE', 'الحماية من العنف · نصائح (1)'),
    _ep('ccfb4MIcdvo', 'الحماية من العنف · نصائح (2)'),
    _ep('0XfI8hRBav8', 'الحماية من العنف · نصائح (3)'),
    _ep('7by9yDwreNI', 'الحماية من العنف · نصائح (4)'),
    _ep('hr3Ms4lUhVY', 'الإعاقة حقيقة... الشمولية حق'),
  ],
  tip: 'تحدّث مع طفلك بهدوء عن جسده وحدوده، وعلّمه لمن يلجأ إذا شعر بالخطر.',
  playlistId: 'PL_yF36D1yqdGSLMWVuXTvCB4izs-m0D8Q',
);

final _hearing = CourseModule(
  'صحة السمع',
  'نشرات توعوية حول المشاكل السمعية لدى الأطفال.',
  Icons.hearing_outlined,
  [_ep('xuAZoDumrm0', 'المشاكل السمعية لدى الأطفال')],
  tip: 'راجع أخصائي السمع بانتظام، وسجّل أي تغيّر تلاحظه في استجابة طفلك.',
  playlistId: 'PL_yF36D1yqdFgtyuP2oYtKzEDp8FEybJw',
);

/// "الدليل الإشاري الشامل للمواد التعليمية" لكل صف (الصف ← قائمة التشغيل والحلقات)
const _school = <String, (String, List<(String, String)>)>{
  'الصف الثاني': ('PL_yF36D1yqdFUPN4oj4oA4wFbrGya5U1i', [
    ('Wqw-U50vMs0', 'التربية الوطنية · الفصل الأول'),
    ('4UJWY6V9pBE', 'التربية الوطنية · الفصل الثاني'),
    ('db_2P25rtk4', 'اللغة العربية · الفصل الثاني'),
    ('mdfNzL7itjQ', 'اللغة العربية · الفصل الثاني (2)'),
    ('GmUz89uMB1Y', 'التربية الإسلامية · الفصل الثاني'),
    ('QpPRbbDg8NQ', 'التربية الإسلامية · الفصل الثاني (2)'),
  ]),
  'الصف الثالث': ('PL_yF36D1yqdHIaEgnxLn2HlO8hr956Kz-', [
    ('ZODC_J4JKJ4', 'اللغة العربية'),
    ('JgXZTKlkULo', 'العلوم'),
    ('l2slUKdErPc', 'المواد الاجتماعية'),
    ('5WMg1E3NZ1w', 'التربية الإسلامية'),
  ]),
  'الصف الرابع': ('PL_yF36D1yqdFOqTIe8WoRW02sN5mViJIN', [
    ('Bh-Iz_fVYy0', 'اللغة العربية'),
    ('kf4JaV3LMHs', 'الرياضيات'),
    ('ysNcQFe4ydQ', 'العلوم'),
    ('EIKjeHFnZYw', 'المواد الاجتماعية'),
    ('54RhODqEQG0', 'التربية الإسلامية'),
  ]),
  'الصف الخامس': ('PL_yF36D1yqdHrsk9tIgv8HFA6w2I6U0FW', [
    ('SQIbJ0gPNlk', 'اللغة العربية'),
    ('PQtKUBN-NRk', 'العلوم'),
    ('nO14vOkquQo', 'المواد الاجتماعية'),
    ('OnRkCuQH_9U', 'الحاسوب'),
    ('jXqJFMqMDOk', 'التربية الإسلامية'),
  ]),
  'الصف السادس': ('PL_yF36D1yqdHVo-NfSS1ETYC1cen2uuiu', [
    ('BrUdt8RLwsI', 'اللغة العربية'),
    ('Mf03HVp9tsI', 'العلوم'),
    ('kZDLZwG9oe8', 'المواد الاجتماعية'),
    ('4mDUTMNfmfM', 'الحاسوب'),
    ('oSQ45jIFI3M', 'التربية الإسلامية'),
  ]),
  'الصف السابع': ('PL_yF36D1yqdGPk5Dop_4tI_E6qEjUiVE2', [
    ('VOuGKu_SYJ0', 'اللغة العربية'),
    ('2oZKQ5Tm4oE', 'العلوم'),
    ('0GtI3vrJKgQ', 'المواد الاجتماعية'),
    ('0k38xx14V7k', 'الحاسوب'),
    ('l8wgxRZkEug', 'التربية الإسلامية'),
  ]),
  'الصف الثامن': ('PL_yF36D1yqdGKRnhgwAvTo37z-IRRSm6I', [
    ('wo86uuyeQcM', 'اللغة العربية'),
    ('6i4naOOtVQs', 'العلوم'),
    ('WZXb0djpx18', 'المواد الاجتماعية'),
    ('jipQIMibSzg', 'الحاسوب'),
    ('09zq5swE4KA', 'التربية الإسلامية'),
  ]),
  'الصف التاسع': ('PL_yF36D1yqdHxYhUebzPRkOGa9JxregcW', [
    ('tpSeMPZtfH8', 'اللغة العربية'),
    ('WxCAkLtKgXg', 'العلوم'),
    ('fcIfyO3Bzqo', 'المواد الاجتماعية'),
    ('LAl3ROGYrFE', 'الحاسوب'),
    ('W8g1K6bvRhY', 'التربية الإسلامية'),
  ]),
};

/// الصفوف اللي إلها دليل إشاري بالقناة
List<String> get schoolGrades => _school.keys.toList();

/// "دروس المدرسة بلغة الإشارة" لصف الطفل (null = ما في صف أو ما إله دليل)
CourseModule? schoolModuleFor(String? grade) {
  final s = _school[grade];
  if (s == null) return null;
  return CourseModule(
    'دروس ${grade!} بلغة الإشارة',
    'الدليل الإشاري للمواد الدراسية، لتساعد طفلك في دروسه.',
    Icons.school_outlined,
    [for (final (id, title) in s.$2) _ep(id, title)],
    tip: 'راجع مصطلحات المادة بالإشارة قبل أن يحلّ طفلك واجباته.',
    playlistId: s.$1,
  );
}

/// كل وحدات الكورس (دروس المدرسة حسب صف الطفل المختار)
List<CourseModule> get guardianCourse => [
      _beginner,
      _tawasulBasics,
      _tawasulSentences,
      _emergency,
      _protection,
      _hearing,
      ?schoolModuleFor(hasChildren ? currentChild.grade : null),
    ];

int get courseTotal => guardianCourse.fold(0, (s, m) => s + m.lessons.length);

/// "5 دروس" / "41 درسًا"
String lessonsCount(int n) => switch (n) {
      1 => 'درس واحد',
      2 => 'درسان',
      >= 3 && <= 10 => '$n دروس',
      _ => '$n درسًا',
    };

/// "4 حلقات" / "حلقة واحدة"
String episodesCount(int n) => switch (n) {
      1 => 'حلقة واحدة',
      2 => 'حلقتان',
      >= 3 && <= 10 => '$n حلقات',
      _ => '$n حلقة',
    };

/// الحلقات اللي خلّصها ولي الأمر (حساب جديد = ولا حلقة)
final learnedLessons = ValueNotifier<Set<String>>(_initial());

/// الوحدات اللي نجح بتقييمها (رقم الوحدة)
final passedAssessments = ValueNotifier<Set<int>>(const {});

/// أيام التعلّم (لحساب الـ streak)
final _learnDays = <DateTime>{};

// DEMO: أول حلقتين من كورس المبتدئين
Set<String> _initial() => demoMode ? {for (final l in _beginner.lessons.take(2)) l.id} : {};

int get courseDone =>
    [for (final m in guardianCourse) ...m.lessons].where((l) => learnedLessons.value.contains(l.id)).length;

void markLessonLearned(CourseLesson l) {
  final t = childModeClock();
  _learnDays.add(DateTime(t.year, t.month, t.day));
  learnedLessons.value = {...learnedLessons.value, l.id};
}

void markAssessmentPassed(int module) => passedAssessments.value = {...passedAssessments.value, module};

/// أيام ورا بعض لحد اليوم فيها حلقة (بوضع الـ Demo 3)
int get guardianStreak {
  if (demoMode && _learnDays.isEmpty) return 3;
  final t = childModeClock();
  var d = DateTime(t.year, t.month, t.day);
  var n = 0;
  while (_learnDays.contains(d)) {
    n++;
    d = d.subtract(const Duration(days: 1));
  }
  return n;
}

enum ModuleState { completed, inProgress, available, locked }

int moduleDone(int i) =>
    guardianCourse[i].lessons.where((l) => learnedLessons.value.contains(l.id)).length;

bool moduleLessonsDone(int i) => moduleDone(i) == guardianCourse[i].lessons.length;

/// الوحدات مواضيع مستقلة (مبتدئين، حماية، سمع، مدرسة): ولا وحدة مقفلة
ModuleState moduleState(int i) {
  final done = moduleDone(i);
  if (done == guardianCourse[i].lessons.length) return ModuleState.completed;
  if (done > 0) return ModuleState.inProgress;
  return ModuleState.available;
}

/// حالة حلقة: مكتملة، الجاية (أول وحدة مش مكتملة)، أو لسا (مفتوحة كمان)
enum LessonState { done, current, locked }

LessonState lessonState(int module, int lesson) {
  final ls = guardianCourse[module].lessons;
  if (learnedLessons.value.contains(ls[lesson].id)) return LessonState.done;
  final first = ls.indexWhere((l) => !learnedLessons.value.contains(l.id));
  return first == lesson ? LessonState.current : LessonState.locked;
}

/// أول حلقة مش مكتملة (null = خلّص كل شي)
(int, int)? get nextLesson {
  final course = guardianCourse;
  for (var m = 0; m < course.length; m++) {
    final ls = course[m].lessons;
    for (var l = 0; l < ls.length; l++) {
      if (!learnedLessons.value.contains(ls[l].id)) return (m, l);
    }
  }
  return null;
}

void resetGuardianCourse() {
  learnedLessons.value = _initial();
  passedAssessments.value = const {};
  _learnDays.clear();
}
