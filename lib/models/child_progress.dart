import 'dart:math';

import 'notifications.dart';
import '../demo.dart';
import 'package:flutter/foundation.dart';

import '../screens/child_switcher_sheet.dart';

// ===================================================================
// بيانات Child Mode (تجريبي بالذاكرة)
// TODO: Firestore — children/{childId}/progress و children/{childId}/checkIns
// ===================================================================

/// الساعة (الاختبارات بتغيّرها عشان تجرّب "يوم جديد")
DateTime Function() childModeClock = DateTime.now;

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);
bool sameDay(DateTime a, DateTime b) => _day(a) == _day(b);

// ===== مراحل رحلة الطفل =====
// الحروف ← الألوان ← الأرقام ← الجمل (كلمة كلمة، وبعدها الجملة كاملة).
// ولي الأمر بيتعلّم نفس المراحل بالكورسات (قناة تواصل).

enum JourneyUnit { letters, colors, numbers, sentences }

/// اسم المرحلة (عنوان على الخريطة)
String unitTitle(JourneyUnit u) => switch (u) {
      JourneyUnit.letters => 'الحروف',
      JourneyUnit.colors => 'الألوان',
      JourneyUnit.numbers => 'الأرقام',
      JourneyUnit.sentences => 'الجمل',
    };

/// "حرف" / "لون" / "رقم" / "جملة"
String unitNoun(JourneyUnit u) => switch (u) {
      JourneyUnit.letters => 'حرف',
      JourneyUnit.colors => 'لون',
      JourneyUnit.numbers => 'رقم',
      JourneyUnit.sentences => 'جملة',
    };

/// محطة بالرحلة (حرف، لون، رقم أو جملة). الاسم القديم ضل SignLetter.
/// - [char]: اللي بينكتب كبير (الحرف، الرقم، اسم اللون أو الجملة)
/// - [words]: كلمات الجملة (بتتعلّم كلمة كلمة)، فاضية لغير الجمل
/// - [color]: لون العيّنة (للألوان بس)
typedef SignLetter = ({String id, String name, String char, JourneyUnit unit, List<String> words, int color});

/// "حرف ب" / "لون أحمر" / "رقم ٣" / "جملة: أنا سعيد"
String itemLabel(SignLetter l) => switch (l.unit) {
      JourneyUnit.letters => 'حرف ${l.char}',
      JourneyUnit.colors => 'اللون ${l.name}',
      JourneyUnit.numbers => 'الرقم ${l.char}',
      JourneyUnit.sentences => 'جملة: ${l.name}',
    };

const arabicLetters = <SignLetter>[
  (id: 'alif', name: 'ألف', char: 'أ', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'ba', name: 'باء', char: 'ب', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'ta', name: 'تاء', char: 'ت', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'tha', name: 'ثاء', char: 'ث', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'jim', name: 'جيم', char: 'ج', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'hha', name: 'حاء', char: 'ح', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'kha', name: 'خاء', char: 'خ', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'dal', name: 'دال', char: 'د', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'dhal', name: 'ذال', char: 'ذ', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'ra', name: 'راء', char: 'ر', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'zay', name: 'زاي', char: 'ز', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'sin', name: 'سين', char: 'س', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'shin', name: 'شين', char: 'ش', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'sad', name: 'صاد', char: 'ص', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'dad', name: 'ضاد', char: 'ض', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'tta', name: 'طاء', char: 'ط', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'dha', name: 'ظاء', char: 'ظ', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'ain', name: 'عين', char: 'ع', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'ghain', name: 'غين', char: 'غ', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'fa', name: 'فاء', char: 'ف', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'qaf', name: 'قاف', char: 'ق', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'kaf', name: 'كاف', char: 'ك', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'lam', name: 'لام', char: 'ل', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'mim', name: 'ميم', char: 'م', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'nun', name: 'نون', char: 'ن', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'heh', name: 'هاء', char: 'هـ', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'waw', name: 'واو', char: 'و', unit: JourneyUnit.letters, words: <String>[], color: 0),
  (id: 'ya', name: 'ياء', char: 'ي', unit: JourneyUnit.letters, words: <String>[], color: 0),
];

/// المرحلة 2: الألوان (عيّنة اللون بدل الحرف)
const signColors = <SignLetter>[
  (id: 'color_red', name: 'أحمر', char: 'أحمر', unit: JourneyUnit.colors, words: <String>[], color: 0xFFE53935),
  (id: 'color_blue', name: 'أزرق', char: 'أزرق', unit: JourneyUnit.colors, words: <String>[], color: 0xFF1E88E5),
  (id: 'color_yellow', name: 'أصفر', char: 'أصفر', unit: JourneyUnit.colors, words: <String>[], color: 0xFFFDD835),
  (id: 'color_green', name: 'أخضر', char: 'أخضر', unit: JourneyUnit.colors, words: <String>[], color: 0xFF43A047),
  (id: 'color_white', name: 'أبيض', char: 'أبيض', unit: JourneyUnit.colors, words: <String>[], color: 0xFFFFFFFF),
  (id: 'color_black', name: 'أسود', char: 'أسود', unit: JourneyUnit.colors, words: <String>[], color: 0xFF212121),
];

/// المرحلة 3: الأرقام من ١ لـ ٩
const signNumbers = <SignLetter>[
  (id: 'num_1', name: 'واحد', char: '١', unit: JourneyUnit.numbers, words: <String>[], color: 0),
  (id: 'num_2', name: 'اثنان', char: '٢', unit: JourneyUnit.numbers, words: <String>[], color: 0),
  (id: 'num_3', name: 'ثلاثة', char: '٣', unit: JourneyUnit.numbers, words: <String>[], color: 0),
  (id: 'num_4', name: 'أربعة', char: '٤', unit: JourneyUnit.numbers, words: <String>[], color: 0),
  (id: 'num_5', name: 'خمسة', char: '٥', unit: JourneyUnit.numbers, words: <String>[], color: 0),
  (id: 'num_6', name: 'ستة', char: '٦', unit: JourneyUnit.numbers, words: <String>[], color: 0),
  (id: 'num_7', name: 'سبعة', char: '٧', unit: JourneyUnit.numbers, words: <String>[], color: 0),
  (id: 'num_8', name: 'ثمانية', char: '٨', unit: JourneyUnit.numbers, words: <String>[], color: 0),
  (id: 'num_9', name: 'تسعة', char: '٩', unit: JourneyUnit.numbers, words: <String>[], color: 0),
];

/// المرحلة 4: جمل قصيرة (الطفل بيتعلّم كل كلمة لحالها، وبعدين الجملة كاملة)
const signSentences = <SignLetter>[
  (id: 'sent_happy', name: 'أنا سعيد', char: 'أنا سعيد', unit: JourneyUnit.sentences, words: ['أنا', 'سعيد'], color: 0),
  (id: 'sent_hungry', name: 'أنا جائع', char: 'أنا جائع', unit: JourneyUnit.sentences, words: ['أنا', 'جائع'], color: 0),
  (id: 'sent_water', name: 'أريد ماء', char: 'أريد ماء', unit: JourneyUnit.sentences, words: ['أريد', 'ماء'], color: 0),
  (id: 'sent_mom', name: 'أين أمي؟', char: 'أين أمي؟', unit: JourneyUnit.sentences, words: ['أين', 'أمي'], color: 0),
  (id: 'sent_family', name: 'أحب عائلتي', char: 'أحب عائلتي', unit: JourneyUnit.sentences, words: ['أحب', 'عائلتي'], color: 0),
  (id: 'sent_ok', name: 'هل أنت بخير؟', char: 'هل أنت بخير؟', unit: JourneyUnit.sentences, words: ['هل', 'أنت', 'بخير'], color: 0),
];

/// كل محطات الرحلة بالترتيب: الحروف ← الألوان ← الأرقام ← الجمل
const journeyItems = <SignLetter>[...arabicLetters, ...signColors, ...signNumbers, ...signSentences];

/// أول محطة بكل مرحلة (لعناوين المراحل على الخريطة)
int unitStart(JourneyUnit u) => journeyItems.indexWhere((l) => l.unit == u);

// ===== المراجعات: كل 3 محطات من نفس المرحلة =====
// (المراجعة ما بتخلط مرحلتين؛ والباقي لو أقل من 3 بينضم للمراجعة اللي قبله)

const reviewEvery = 3;

final List<List<int>> reviewGroups = () {
  final groups = <List<int>>[];
  for (final u in JourneyUnit.values) {
    final idx = [for (var i = 0; i < journeyItems.length; i++) if (journeyItems[i].unit == u) i];
    final unit = <List<int>>[];
    for (var s = 0; s < idx.length; s += reviewEvery) {
      unit.add(idx.sublist(s, min(s + reviewEvery, idx.length)));
    }
    if (unit.length > 1 && unit.last.length < reviewEvery) unit[unit.length - 2].addAll(unit.removeLast());
    groups.addAll(unit);
  }
  // للقراءة بس (أي تعديل عليها بيخرّب ترتيب الخريطة)
  return List<List<int>>.unmodifiable([for (final g in groups) List<int>.unmodifiable(g)]);
}();

/// عدد المراجعات بالرحلة
int get reviewCount => reviewGroups.length;

/// محطة على الخريطة: حرف (index = رقم الحرف) أو مراجعة (index = رقم المراجعة)
typedef JourneyStep = ({bool review, int index});

final List<JourneyStep> journeySteps = [
  for (var i = 0; i < journeyItems.length; i++) ...[
    (review: false, index: i),
    for (var k = 0; k < reviewGroups.length; k++)
      if (reviewGroups[k].last == i) (review: true, index: k),
  ],
];

/// محطات المراجعة k (نسخة: شاشة المراجعة بتخلطها، والأصل لازم يضل مرتّب)
List<int> reviewLetters(int k) => List.of(reviewGroups[k]);

/// المراجعة اللي لازم تخلص قبل المحطة [i] (null = ما في)
int? reviewBefore(int i) {
  for (var k = 1; k < reviewGroups.length; k++) {
    if (reviewGroups[k].first == i) return k - 1;
  }
  return null;
}

/// "حرف أ" (مختصر)، و "حرف ألف (أ)" (كامل)
String letterLabel(SignLetter l, {required bool arabic}) =>
    arabic ? 'حرف ${l.char}' : 'حرف ${l.name} (${l.char})';

// ===== المشاعر =====

enum Feeling { happy, calm, sad, worried, angry, tired }

/// المشاعر اللي بعدها بنسأل "What is it about?"
const negativeFeelings = {
  Feeling.sad,
  Feeling.worried,
  Feeling.angry,
  Feeling.tired,
};

class CheckIn {
  CheckIn({
    required this.childName,
    required this.feeling,
    required this.time,
    this.topic,
    this.needsAttention = false,
  });

  final String childName; // TODO: childId لما يصير Firestore
  final Feeling feeling;
  final DateTime time;
  String? topic;

  /// نفس الشعور السلبي 3 أيام ورا بعض ← تنبيه للولي والأخصائي (مش للطفل)
  final bool needsAttention;
}

// ===== التقدّم =====

class ChildProgress {
  ChildProgress({
    this.points = 0,
    this.streak = 0,
    this.hearts = 5,
    this.completedLetters = 0,
    this.lastLessonDay,
    this.perfectQuizzes = 0,
    this.signsShared = 0,
    this.storiesDone = 0,
    this.gamesPlayed = 0,
    this.breathingDone = 0,
    this.feelingAnswers = 0,
    this.therapistBadges = 0,
    this.coloringRound = 0,
    List<CheckIn>? checkIns,
    Set<DateTime>? activeDays,
  })  : checkIns = checkIns ?? [],
        activeDays = activeDays ?? {};

  /// قصص شافها للآخر (أول قصة، قارئ صغير)
  int storiesDone;

  /// ألعاب خلّصها (أول لعبة)
  int gamesPlayed;

  /// مرات تمرين الغيمة (نفَس هادي)
  int breathingDone;

  /// إجابات صح بلعبة "اعرف الشعور" (بعرف الشعور)
  int feelingAnswers;

  /// أوسمة من الأخصائي (وسام من رفيقي). TODO: الأخصائي بيعطيها من تطبيقه
  int therapistBadges;

  /// جولات «لوّن الأشكال» اللي خلّصها (كل جولة شكلين، والجولة الجاية بتكمّل من بعدهم)
  int coloringRound;

  /// الأيام اللي عمل فيها أي نشاط (7 أيام: مش لازم ورا بعض)
  final Set<DateTime> activeDays;

  /// كل نشاط خلّصه (بيفتح ملصقات عبر)
  int get activities => completedLetters + reviewsDone.length + storiesDone + gamesPlayed + breathingDone;

  /// مرات حكى فيها ليش حاسس هيك (قلبي مفتوح)
  int get reasonsShared => checkIns.where((c) => c.topic != null).length;

  void _activeToday() => activeDays.add(_day(childModeClock()));

  void finishStory() => _did(() => storiesDone++);
  void finishGame() => _did(() => gamesPlayed++);
  void finishColoringRound() => _did(() {
        gamesPlayed++;
        coloringRound++;
      });
  void finishBreathing() => _did(() => breathingDone++);
  void correctFeelingAnswer() => _did(() => feelingAnswers++);

  void _did(void Function() change) {
    change();
    _activeToday();
    progressChanged.value++;
  }

  /// كويزات جاوبها صح من أول محاولة (شارة Very Accurate)
  int perfectQuizzes;

  /// رسائل وستيكرات بعتها لصديقه المساعد (شارة Communication Star)
  int signsShared;

  /// المراجعات اللي خلصت (مراجعة k = الحروف 3k..3k+2)
  final Set<int> reviewsDone = {};

  /// الحرف مفتوح؟ (اللي قبله خلص، وإذا بعد مجموعة 3 حروف لازم مراجعتها تخلص)
  /// بحساب الديمو كل المحطات مفتوحة ([journeyOpenAll]).
  bool letterUnlocked(int i) => journeyOpenAll || _letterReady(i);
  bool _letterReady(int i) => i <= completedLetters && !reviewNeededBefore(i);

  /// قبل الحرف [i] في مراجعة لسا ما خلصت؟
  bool reviewNeededBefore(int i) {
    final k = reviewBefore(i);
    return k != null && !reviewsDone.contains(k);
  }

  /// المراجعة مفتوحة لما محطاتها كلها تخلص
  bool reviewUnlocked(int k) => journeyOpenAll || _reviewReady(k);
  bool _reviewReady(int k) => completedLetters > reviewGroups[k].last;

  /// المحطة الحالية على الخريطة (أول شي مفتوح ولسا ما خلص) — حسب التقدّم الحقيقي
  JourneyStep? get currentStep {
    for (final s in journeySteps) {
      if (s.review) {
        if (!reviewsDone.contains(s.index) && _reviewReady(s.index)) return s;
      } else if (s.index >= completedLetters) {
        return _letterReady(s.index) ? s : null;
      }
    }
    return null;
  }

  /// مراجعة خلصت: نقاط + streak، و [perfect] = كم سؤال صح من أول محاولة
  void completeReview(int k, {required int perfect}) {
    if (!reviewsDone.contains(k)) points += 30;
    _learnedToday();
    reviewsDone.add(k);
    if (perfect == reviewGroups[k].length) perfectQuizzes++;
    progressChanged.value++;
  }

  int points;

  /// أيام ورا بعض فيها درس واحد على الأقل
  int streak;
  int hearts;

  /// عدد الحروف اللي خلصها بالترتيب (الحرف الحالي = هاد الرقم)
  int completedLetters;
  DateTime? lastLessonDay;
  final List<CheckIn> checkIns;

  int get currentLetter =>
      completedLetters.clamp(0, journeyItems.length - 1);
  bool get finishedAll => completedLetters >= journeyItems.length;

  /// تسجيل اليوم (null = لسا ما سجّل)
  CheckIn? get todayCheckIn {
    final now = childModeClock();
    for (final c in checkIns.reversed) {
      if (sameDay(c.time, now)) return c;
    }
    return null;
  }

  /// درس خلص: نقاط + streak + الحرف الجاي بينفتح
  /// يوم تعلّم (للـ streak): درس أو مراجعة
  void _learnedToday() {
    _activeToday();
    final today = _day(childModeClock());
    final last = lastLessonDay;
    if (last == null) {
      streak = 1;
    } else if (today.difference(_day(last)).inDays == 1) {
      streak++;
    } else if (today != _day(last)) {
      streak = 1;
    }
    lastLessonDay = today;
  }

  void completeLesson(int letterIndex) {
    points += 20;
    _learnedToday();
    if (letterIndex == completedLetters &&
        completedLetters < journeyItems.length) {
      completedLetters++;
    }
    progressChanged.value++;
  }

  CheckIn addCheckIn(String childName, Feeling feeling) {
    final now = childModeClock();
    // آخر يومين قبل اليوم بنفس الشعور السلبي؟
    bool sameOn(int daysAgo) {
      final d = _day(now).subtract(Duration(days: daysAgo));
      return checkIns.any((c) => sameDay(c.time, d) && c.feeling == feeling);
    }

    final attention =
        negativeFeelings.contains(feeling) && sameOn(1) && sameOn(2);
    final c = CheckIn(
      childName: childName,
      feeling: feeling,
      time: now,
      needsAttention: attention,
    );
    checkIns.add(c);
    _activeToday();
    if (attention) {
      // للولي بس (الطفل ما بيوصله شي)
      // Figma 11.6: كرت «تنبيه حالة الطفل» فوق الإشعارات (احجز جلسة / لاحقًا)
      final first = childName.split(' ').first;
      final label = switch (feeling) {
        Feeling.sad => 'حزين',
        Feeling.worried => 'قلق',
        Feeling.angry => 'غاضب',
        Feeling.tired => 'متعب',
        Feeling.happy => 'سعيد',
        Feeling.calm => 'هادئ',
      };
      notify(NoticeKind.feelings, '$first يحتاج متابعة',
          'سجّل $first شعور «$label» 3 أيام متتالية. هل ترغب في حجز جلسة؟',
          childName: childName);
    }
    progressChanged.value++;
    return c;
  }

  /// تسجيلات هالأسبوع (الإثنين ← الأحد)، null = يوم بدون تسجيل
  List<CheckIn?> thisWeek() {
    final today = _day(childModeClock());
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return [
      for (var i = 0; i < 7; i++)
        () {
          final d = monday.add(Duration(days: i));
          CheckIn? found;
          for (final c in checkIns) {
            if (sameDay(c.time, d)) found = c;
          }
          return found;
        }(),
    ];
  }
}

// ===== المستويات والشارات =====

/// حدود النقاط لكل مستوى (Level 1 = 0، Level 2 = 100، …)
const levelSteps = [0, 100, 250, 500, 1000, 2000, 4000];

int levelOf(int points) {
  var level = 1;
  for (var i = 1; i < levelSteps.length; i++) {
    if (points >= levelSteps[i]) level = i + 1;
  }
  return level;
}

/// النقاط المطلوبة للمستوى الجاي
int nextLevelPoints(int points) {
  final l = levelOf(points);
  return l < levelSteps.length ? levelSteps[l] : levelSteps.last;
}

/// شارة: العنوان، شو هي، كيف بتنكسب، والتقدّم نحوها (current من target)
typedef KidBadge = ({
  BadgeGroup group,
  String title,
  String sub,
  String how,
  int current,
  int target,
});

extension KidBadgeX on KidBadge {
  bool get earned => current >= target;

  /// نسبة التقدّم (0..1)
  double get ratio => (current / target).clamp(0.0, 1.0);
}

/// كم نقطة بياخد الطفل على كل شي (للشرح بشاشة المستويات)
const pointsPerLesson = 20;
const pointsPerReview = 30;

/// تصنيفات الأوسمة (فلاتر شاشة جوائزي)
enum BadgeGroup { journey, feelings, stories, games, companion }

String badgeGroupLabel(BadgeGroup g) => switch (g) {
      BadgeGroup.journey => 'الرحلة',
      BadgeGroup.feelings => 'المشاعر',
      BadgeGroup.stories => 'القصص',
      BadgeGroup.games => 'الألعاب',
      BadgeGroup.companion => 'رفيقي',
    };

/// الأوسمة بترتيب التصميم (Child 07 – Rewards). [companion] = اسم الأخصائي
/// اللي بيعطي "وسام من رفيقي" (null = ما في أخصائي).
List<KidBadge> badgesOf(ChildProgress p, {String? companion}) {
  final half = journeyItems.length ~/ 2;
  final who = companion ?? 'رفيقك';
  return [
    // نصوص الطفل بالفصحى. العنوان مفتاح ألوان الوسام بـ rewards_tab (_badgeStyle)
    (group: BadgeGroup.journey, title: 'أول إشارة', sub: 'تعلّمت أول إشارة',
        how: 'أنهِ درس أول حرف على خريطة الرحلة.', current: p.completedLetters, target: 1),
    (group: BadgeGroup.journey, title: 'نصف الطريق', sub: 'أنهيت نصف الرحلة',
        how: 'تابع على خريطة الرحلة حتى تتعلّم $half إشارة.', current: p.completedLetters, target: half),
    (group: BadgeGroup.journey, title: 'بطل الرحلة', sub: 'أنهِ الرحلة كلها',
        how: 'أنهِ كل مراحل الرحلة: الحروف والألوان والأرقام والجمل. أنت قادر على ذلك!', current: p.completedLetters, target: journeyItems.length),
    (group: BadgeGroup.feelings, title: 'صديق المشاعر', sub: 'تحدّث عن مشاعرك 5 مرات',
        how: 'أخبرنا بما تشعر عندما تفتح التطبيق.', current: p.checkIns.length, target: 5),
    (group: BadgeGroup.feelings, title: 'قلبي مفتوح', sub: 'أخبرنا لماذا تشعر هكذا',
        how: 'عندما تختار شعورك، أخبرنا أيضًا لماذا تشعر هكذا.', current: p.reasonsShared, target: 1),
    (group: BadgeGroup.stories, title: 'أول قصة', sub: 'شاهدت أول قصة حتى النهاية',
        how: 'افتح الحكايات وشاهد قصة حتى نهايتها.', current: p.storiesDone, target: 1),
    (group: BadgeGroup.stories, title: 'قارئ صغير', sub: 'شاهد 5 قصص',
        how: 'شاهد 5 قصص حتى النهاية من الحكايات.', current: p.storiesDone, target: 5),
    (group: BadgeGroup.games, title: 'نفَس هادئ', sub: 'جرّب الغيمة 3 مرات',
        how: 'العب لعبة الغيمة وتنفّس معها 3 مرات.', current: p.breathingDone, target: 3),
    (group: BadgeGroup.feelings, title: 'أعرف الشعور', sub: 'أجب إجابة صحيحة 10 مرات',
        how: 'العب "اعرف الشعور" وأجب إجابة صحيحة 10 مرات.', current: p.feelingAnswers, target: 10),
    (group: BadgeGroup.games, title: 'أول لعبة', sub: 'لعبت أول لعبة',
        how: 'افتح "هيا نلعب" وأنهِ أي لعبة.', current: p.gamesPlayed, target: 1),
    (group: BadgeGroup.companion, title: 'وسام من رفيقي', sub: 'من $who عندما تكون شجاعًا',
        how: 'يعطيك $who هذا الوسام عندما تكون شجاعًا في الجلسة.', current: p.therapistBadges, target: 1),
    (group: BadgeGroup.journey, title: '7 أيام', sub: 'ليس بالضرورة متتالية',
        how: 'عُد إلى عبّر 7 أيام. أي نشاط يُحسب، ولا يلزم أن تكون الأيام متتالية.',
        current: p.activeDays.length, target: 7),
  ];
}

/// عدد ملصقات عبر (كل نشاط بيفتح واحد)
const stickerNames = [
  'happy', 'worried', 'teary', 'hearteyes', 'laugh', 'wink', 'love', 'content',
  'calm', 'angry', 'crying', 'idea', 'sleepy', 'surprised', 'stars',
];

int stickersUnlocked(ChildProgress p) => p.activities.clamp(0, stickerNames.length);

/// تمييز العدد للأيام المتتالية (تحت الرقم): 1 يوم متتالٍ، 2 يومان متتاليان،
/// 3–10 أيام متتالية، 11+ يومًا متتاليًا
String streakDaysLabel(int n) => switch (n % 100) {
      1 when n == 1 => 'يوم متتالٍ',
      2 when n == 2 => 'يومان متتاليان',
      >= 3 && <= 10 => 'أيام متتالية',
      _ when n == 0 => 'أيام متتالية',
      _ => 'يومًا متتاليًا',
    };
/// بيزيد كل ما يتغيّر تقدّم أي طفل (الـ Home والـ Reports بيسمعوا)
final progressChanged = ValueNotifier<int>(0);

/// حساب الديمو: كل مراحل الرحلة مفتوحة (حروف، ألوان، أرقام، جمل) عشان تنجرّب
/// بلا ما نخلّص اللي قبلها. التقدّم الحقيقي (✓ والمحطة الحالية) ما بيتغيّر.
bool journeyOpenAll = false;

final _progress = <String, ChildProgress>{};

/// تقدّم الطفل (بيتعمل أول مرة ببيانات تجريبية)
ChildProgress progressOf(ChildProfile child) =>
    _progress.putIfAbsent(child.name, () => _demoProgress(child));

/// تغيير اسم الطفل: التقدّم بينتقل للاسم الجديد. حذف: بينمسح.
void moveChildProgress(String from, String to) {
  final p = _progress.remove(from);
  if (p != null) _progress[to] = p;
  progressChanged.value++;
}

void forgetChildProgress(String name) {
  _progress.remove(name);
  progressChanged.value++;
}

/// للاختبارات
void resetChildProgress() {
  _progress.clear();
  progressChanged.value = 0;
}

/// التقدّم المحمّل بالذاكرة (للمزامنة مع Firestore)
Map<String, ChildProgress> get loadedProgress => Map.unmodifiable(_progress);

/// تقدّم جاي من Firestore (بيحل محل اللي بالذاكرة)
void putProgress(String childName, ChildProgress p) {
  _progress[childName] = p;
  progressChanged.value++;
}

/// أكتر تسجيلات مشاعر بنحفظها بالمستند (سنة تقريبًا)، عشان يضل تحت حد 1MB
const maxStoredCheckIns = 400;

Map<String, dynamic> progressToMap(ChildProgress p) => {
      'points': p.points,
      'streak': p.streak,
      'hearts': p.hearts,
      'completedLetters': p.completedLetters,
      'lastLessonDay': p.lastLessonDay?.toIso8601String(),
      'perfectQuizzes': p.perfectQuizzes,
      'signsShared': p.signsShared,
      'storiesDone': p.storiesDone,
      'gamesPlayed': p.gamesPlayed,
      'breathingDone': p.breathingDone,
      'feelingAnswers': p.feelingAnswers,
      'therapistBadges': p.therapistBadges,
      'coloringRound': p.coloringRound,
      'reviewsDone': p.reviewsDone.toList()..sort(),
      'activeDays': [for (final d in p.activeDays) d.toIso8601String().substring(0, 10)]..sort(),
      'checkIns': [
        for (final c in p.checkIns.skip((p.checkIns.length - maxStoredCheckIns).clamp(0, p.checkIns.length)))
          {
            'feeling': c.feeling.name,
            'time': c.time.toIso8601String(),
            'topic': ?c.topic,
            if (c.needsAttention) 'attention': true,
          },
      ],
    };

ChildProgress progressFromMap(String childName, Map<String, dynamic> d) {
  int n(String k) => (d[k] as num?)?.toInt() ?? 0;
  DateTime? date(Object? v) => v is String ? DateTime.tryParse(v) : null;
  final feelings = {for (final f in Feeling.values) f.name: f};
  return ChildProgress(
    points: n('points'),
    streak: n('streak'),
    hearts: (d['hearts'] as num?)?.toInt() ?? 5,
    completedLetters: n('completedLetters'),
    lastLessonDay: date(d['lastLessonDay']),
    perfectQuizzes: n('perfectQuizzes'),
    signsShared: n('signsShared'),
    storiesDone: n('storiesDone'),
    gamesPlayed: n('gamesPlayed'),
    breathingDone: n('breathingDone'),
    feelingAnswers: n('feelingAnswers'),
    therapistBadges: n('therapistBadges'),
    coloringRound: n('coloringRound'),
    activeDays: {for (final s in (d['activeDays'] as List? ?? const [])) ?date(s)},
    checkIns: [
      for (final raw in (d['checkIns'] as List? ?? const []))
        if (raw is Map && feelings[raw['feeling']] != null && date(raw['time']) != null)
          CheckIn(
            childName: childName,
            feeling: feelings[raw['feeling']]!,
            time: date(raw['time'])!,
            topic: raw['topic'] as String?,
            needsAttention: raw['attention'] == true,
          ),
    ],
  )..reviewsDone.addAll([for (final k in (d['reviewsDone'] as List? ?? const [])) (k as num).toInt()]);
}

ChildProgress _demoProgress(ChildProfile child) {
  // حساب حقيقي ← كل طفل بيبلّش من الصفر
  if (!demoMode || child.name != 'آدم حسن') return ChildProgress();
  // Adam (حساب الديمو بيورجي كل شي): خلص 6 حروف والمراجعة الأولى، والجاي
  // مراجعة ⭐، وعنده شارات مكسوبة وشارات بالطريق، وتسجيلات مشاعر آخر 6 أيام (مش اليوم)
  final now = childModeClock();
  final today = _day(now);
  const pattern = [
    Feeling.happy,
    Feeling.calm,
    Feeling.happy,
    Feeling.worried,
    Feeling.calm,
    Feeling.happy,
  ];
  return ChildProgress(
    points: 6 * pointsPerLesson + pointsPerReview,
    streak: 3,
    completedLetters: 6,
    lastLessonDay: today.subtract(const Duration(days: 1)),
    perfectQuizzes: 3,
    signsShared: 4,
    // زي التصميم: شاف قصة، لعب لعبة، جرّب الغيمة 3 مرات، ونشط 3 أيام
    storiesDone: 1,
    gamesPlayed: 1,
    breathingDone: 3,
    feelingAnswers: 4,
    activeDays: {for (var i = 1; i <= 3; i++) today.subtract(Duration(days: i))},
    checkIns: [
      for (var i = 1; i <= pattern.length; i++)
        CheckIn(
          childName: child.name,
          feeling: pattern[pattern.length - i],
          time: today.subtract(Duration(days: i)).add(const Duration(hours: 9)),
          // حكى مرة ليش حاسس هيك (وسام "قلبي مفتوح")
          topic: i == pattern.length ? 'المدرسة' : null,
        ),
    ],
  )..reviewsDone.add(0);
}
