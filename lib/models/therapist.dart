import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_user.dart';
import '../services/photo_storage.dart' show storagePathOf, storagePrefix;

/// عدد الجلسات بالعربي: "جلسة واحدة" / "جلستان" / "3 جلسات" / "12 جلسة"
String sessionsCount(int n) => switch (n) {
      1 => 'جلسة واحدة',
      2 => 'جلستان',
      >= 3 && <= 10 => '$n جلسات',
      _ => '$n جلسة',
    };

/// الخطة الشهرية اللي بيحددها الأخصائي (ولي الأمر بيشوفها بس، ما بيختار).
class CarePlan {
  const CarePlan({
    required this.sessionsPerMonth,
    required this.sessionMinutes,
    required this.priceUsd,
    this.name = 'خطة الرعاية الشهرية',
    int? singleSessionUsd,
  }) : _single = singleSessionUsd;

  final int sessionsPerMonth;
  final int sessionMinutes;
  final int priceUsd;
  final String name;
  final int? _single;

  /// "$25"
  String get price => '\$$priceUsd';

  /// سعر الجلسة الوحدة بدون اشتراك (مثلًا $36 لجلستين ← $24 للجلسة).
  /// إذا الأخصائي ما حدّده: سعر الجلسة بالخطة + الثلث (الخطة بتوفّر 25%)
  int get singleSessionUsd => _single ?? ((priceUsd / sessionsPerMonth) * 4 / 3).round();

  /// سعر الجلسة الوحدة بالخطة الشهرية ("18")
  String get perSessionInPlan {
    final v = priceUsd / sessionsPerMonth;
    return v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
  }

  /// "جلستان" / "جلسة واحدة" / "4 جلسات"
  String get sessionsLabel => sessionsCount(sessionsPerMonth);

  /// أول سطر بقائمة الخطة: "2 live 1-on-1 video sessions per month (45 min each)"
  String get sessionsLine =>
      '${sessionsCount(sessionsPerMonth)} فيديو مباشرة فردية شهرياً ($sessionMinutes دقيقة لكل جلسة)';

  /// كل مميزات الخطة بالترتيب: سطر الجلسات من الخطة، وبعده المميزات الثابتة.
  /// نفس القائمة بتنعرض بملف الأخصائي وبحالة Accepted، فما بيختلفوا أبداً.
  List<String> features(String therapistFirstName) => [
        sessionsLine,
        'مراسلة آمنة ومباشرة مع $therapistFirstName',
        'متابعة مستمرة لتقدّم الطفل وإنجازاته',
        'تمارين إشارة مخصّصة وأدوات للبيت',
        'ملخص تقييم شهري مكتوب للتقدّم',
      ];
}

/// تقييم ولي أمر (للعرض بملف الأخصائي)
class GuardianReview {
  const GuardianReview({
    required this.quote,
    required this.author,
    required this.tags,
  });

  final String quote;
  final String author;
  final List<String> tags;
}

class Therapist {
  const Therapist({
    required this.name,
    required this.specialty,
    required this.clinic,
    required this.code,
    required this.carePlan,
    this.focus = '',
    this.credentials = '',
    this.specialistTag = '',
    this.rating = 0,
    this.reviewCount = 0,
    this.yearsExperience = 0,
    this.sessionsMode = 'عن بُعد',
    this.acceptingNewChildren = true,
    this.about = '',
    this.featuredReview,
    this.nextSlotDate = '',
    this.nextSlotTime = '',
    this.nextSlotMinutes = 0,
    this.timeZone = '',
    this.photo,
    this.email = '',
    this.availableDays = const [0, 1, 2, 3, 4],
    this.hoursStart = 16 * 60,
    this.hoursEnd = 20 * 60,
    this.needsPasswordSetup = false,
    this.planIsDraft = false,
    this.profileIsDraft = false,
    this.gender = 'أنثى',
    this.signLanguage = 'الفلسطينية',
    this.summary = '',
    this.sessionTypes = const ['فيديو'],
    this.uid = '',
    this.inPersonAddress = '',
  });

  /// معرّف حساب الأخصائي (users/{uid} و therapists/{uid}). فاضي = أخصائي تجريبي
  final String uid;

  /// عنوان الجلسات الحضورية (العيادة / المركز). بيبيّن لولي الأمر بالحجز وبكرت الجلسة
  final String inPersonAddress;

  /// بيستقبل جلسات حضورية (ومعه عنوان)
  bool get offersInPerson => sessionTypes.contains('حضوري') && inPersonAddress.trim().isNotEmpty;

  /// بيستقبل جلسات فيديو
  bool get offersVideo => sessionTypes.contains('فيديو') || !offersInPerson;

  /// للفلاتر بتصفّح الأخصائيين
  final String gender, signLanguage;
  final List<String> sessionTypes;

  bool get isFemale => gender == 'أنثى';

  /// صيغة الفعل/الصفة حسب جنس الأخصائي: g('وافق', 'وافقت')
  String g(String male, String female) => isFemale ? female : male;

  /// "الأخصائية" / "الأخصائي"
  String get role => g('الأخصائي', 'الأخصائية');

  /// سطرين عن الأخصائي ببطاقة التصفّح
  final String summary;

  final String name, specialty, clinic, code;

  /// إيميل حساب الأخصائي (بوابة الأخصائي). الحساب بيعمله فريق عبر.
  final String email;

  /// أيام الاستشارات (0 = الأحد … 6 = السبت) وساعاتها (دقايق من نص الليل)
  final List<int> availableDays;
  final int hoursStart, hoursEnd;

  /// أول دخول: لسا بكلمة السر اللي عطاه ياها فريق عبر
  final bool needsPasswordSetup;

  /// الخطة لسا مسودة (ما حفظها من "Set Up Your Plan")
  final bool planIsDraft;

  /// الخطوة الأخيرة (Therapist 08): النبذة والصورة وأيام العمل ونوع الجلسات
  final bool profileIsDraft;
  final CarePlan carePlan;
  final String focus, credentials, specialistTag;
  final double rating;
  final int reviewCount, yearsExperience;
  final String sessionsMode;
  final bool acceptingNewChildren;
  final String about;
  final GuardianReview? featuredReview;
  final String nextSlotDate, nextSlotTime, timeZone;
  final int nextSlotMinutes;

  /// صورة من الـ assets (null = الحرفين الأولين)
  final String? photo;

  String get firstName => name.replaceAll('د. ', '').split(' ').first;

  Therapist copyWith({
    CarePlan? carePlan,
    bool? acceptingNewChildren,
    List<int>? availableDays,
    int? hoursStart,
    int? hoursEnd,
    bool? needsPasswordSetup,
    bool? planIsDraft,
    bool? profileIsDraft,
    String? about,
    List<String>? sessionTypes,
    String? photo,
    String? email,
    String? clinic,
    String? credentials,
    String? focus,
    int? yearsExperience,
    String? signLanguage,
    String? inPersonAddress,
  }) =>
      Therapist(
        name: name,
        specialty: specialty,
        clinic: clinic ?? this.clinic,
        code: code,
        carePlan: carePlan ?? this.carePlan,
        focus: focus ?? this.focus,
        credentials: credentials ?? this.credentials,
        specialistTag: specialistTag,
        rating: rating,
        reviewCount: reviewCount,
        yearsExperience: yearsExperience ?? this.yearsExperience,
        sessionsMode: sessionsMode,
        acceptingNewChildren: acceptingNewChildren ?? this.acceptingNewChildren,
        about: about ?? this.about,
        featuredReview: featuredReview,
        nextSlotDate: nextSlotDate,
        nextSlotTime: nextSlotTime,
        nextSlotMinutes: nextSlotMinutes,
        timeZone: timeZone,
        photo: photo ?? this.photo,
        email: email ?? this.email,
        availableDays: availableDays ?? this.availableDays,
        hoursStart: hoursStart ?? this.hoursStart,
        hoursEnd: hoursEnd ?? this.hoursEnd,
        needsPasswordSetup: needsPasswordSetup ?? this.needsPasswordSetup,
        planIsDraft: planIsDraft ?? this.planIsDraft,
        profileIsDraft: profileIsDraft ?? this.profileIsDraft,
        gender: gender,
        signLanguage: signLanguage ?? this.signLanguage,
        summary: summary,
        sessionTypes: sessionTypes ?? this.sessionTypes,
        uid: uid,
        inPersonAddress: inPersonAddress ?? this.inPersonAddress,
      );

  /// الملف العام (therapists/{uid}): اللي بيشوفه ولي الأمر بالبحث وبملف الأخصائي
  Map<String, dynamic> toPublicMap() => {
        'name': name,
        'specialty': specialty,
        'clinic': clinic,
        'code': code,
        'email': email,
        'focus': focus,
        'credentials': credentials,
        'specialistTag': specialistTag,
        'about': about,
        'summary': summary,
        'gender': gender,
        'signLanguage': signLanguage,
        'sessionTypes': sessionTypes,
        'inPersonAddress': inPersonAddress,
        'yearsExperience': yearsExperience,
        'availableDays': availableDays,
        'hoursStart': hoursStart,
        'hoursEnd': hoursEnd,
        'accepting': acceptingNewChildren,
        // الصورة على Supabase ← photoPath (المسار بس). القديمة (data:) أو صور
        // التطبيق ← photo. ملف على الجهاز ما بينكتب (بينرفع أول بالنشر).
        'photo': photo != null && (photo!.startsWith('data:') || photo!.startsWith('assets/')) ? photo : null,
        'photoPath': storagePathOf(photo),
        'plan': {
          'name': carePlan.name,
          'sessions': carePlan.sessionsPerMonth,
          'minutes': carePlan.sessionMinutes,
          'price': carePlan.priceUsd,
        },
        // بيظهر بالبحث بس لما يخلّص الإعداد
        'published': !planIsDraft && !profileIsDraft,
      };

  factory Therapist.fromPublicMap(String uid, Map<String, dynamic> d) {
    final plan = (d['plan'] as Map?)?.cast<String, dynamic>() ?? const {};
    List<T> list<T>(Object? v, List<T> fallback) => v is List ? v.cast<T>() : fallback;
    return Therapist(
      uid: uid,
      name: d['name'] as String? ?? '',
      specialty: d['specialty'] as String? ?? '',
      clinic: d['clinic'] as String? ?? '',
      code: d['code'] as String? ?? '',
      email: d['email'] as String? ?? '',
      focus: d['focus'] as String? ?? '',
      credentials: d['credentials'] as String? ?? '',
      specialistTag: d['specialistTag'] as String? ?? '',
      about: d['about'] as String? ?? '',
      summary: d['summary'] as String? ?? '',
      gender: d['gender'] as String? ?? 'أنثى',
      signLanguage: d['signLanguage'] as String? ?? 'الفلسطينية',
      sessionTypes: list<String>(d['sessionTypes'], const ['فيديو']),
      inPersonAddress: d['inPersonAddress'] as String? ?? '',
      yearsExperience: (d['yearsExperience'] as num?)?.toInt() ?? 0,
      availableDays: list<int>(d['availableDays'], const [0, 1, 2, 3, 4]),
      hoursStart: (d['hoursStart'] as num?)?.toInt() ?? 16 * 60,
      hoursEnd: (d['hoursEnd'] as num?)?.toInt() ?? 20 * 60,
      acceptingNewChildren: d['accepting'] as bool? ?? true,
      photo: d['photoPath'] is String ? '$storagePrefix${d['photoPath']}' : d['photo'] as String?,
      carePlan: CarePlan(
        name: plan['name'] as String? ?? 'خطة الرعاية الشهرية',
        sessionsPerMonth: (plan['sessions'] as num?)?.toInt() ?? 2,
        sessionMinutes: (plan['minutes'] as num?)?.toInt() ?? 45,
        priceUsd: (plan['price'] as num?)?.toInt() ?? 15,
      ),
      // التقييم من مجموع نجوم الأهالي (بيكتبه ولي الأمر مع تقييمه، والقواعد بتتحقق)
      rating: switch ((d['ratingSum'] as num?, (d['ratingCount'] as num?)?.toInt() ?? 0)) {
        (final s?, final c) when c > 0 => ((s / c) * 10).round() / 10,
        _ => 0,
      },
      reviewCount: (d['ratingCount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// الأخصائيين التجريبيين. مش const عشان الاختبارات تقدر تغيّر الخطة.
// TODO: من Firestore لاحقاً
final List<Therapist> demoTherapists = [
  const Therapist(
    name: 'د. ملك المسلاتي',
    specialty: 'أخصائية نطق ولغة',
    clinic: 'مركز الأمل للعلاج',
    code: '123456',
    // زي التصميم: $36 لجلستين ($18 للجلسة)
    carePlan: CarePlan(sessionsPerMonth: 2, sessionMinutes: 45, priceUsd: 36),
    focus: 'لغة الإشارة وتواصل الأطفال',
    credentials: 'MSc, SLP-CCC',
    specialistTag: 'مختصة بالصم',
    rating: 4.9,
    reviewCount: 128,
    yearsExperience: 8,
    photo: 'assets/images/therapist_malak.png',
    summary: 'تعمل مع الأطفال الصم وضعاف السمع على تقوية التواصل بالإشارة والنطق، وتشرك الأهل في كل خطوة من الخطة.',
    about:
        'تدعم ملك الأطفال الصم وضعاف السمع في تطوير التواصل والتعبير عن المشاعر ومهارات لغة الإشارة اليومية، من خلال جلسات مرحة تُشرك العائلة.',
    featuredReview: GuardianReview(
      quote:
          'تشرح ملك كل خطوة بوضوح وتعطينا أنشطة عملية نكملها في البيت.',
      author: 'لينا أ.',
      tags: ['ودودة مع الأطفال', 'تواصل واضح', 'متابعة مفيدة'],
    ),
    nextSlotDate: 'الثلاثاء، 29 أيلول',
    nextSlotTime: '4:30 م',
    nextSlotMinutes: 45,
    timeZone: 'GMT+2',
  ),
  const Therapist(
    name: 'د. سارة الخطيب',
    specialty: 'أخصائية نطق ولغة',
    clinic: 'مركز النور للتأهيل',
    code: '234567',
    carePlan: CarePlan(sessionsPerMonth: 2, sessionMinutes: 45, priceUsd: 12),
    focus: 'لغة الإشارة الفلسطينية',
    specialistTag: 'مختصة بالصم',
    rating: 4.8,
    reviewCount: 96,
    yearsExperience: 6,
    signLanguage: 'الفلسطينية',
    summary: 'تساعد الأطفال على بناء مفرداتهم الأولى بالإشارة من خلال اللعب والقصص المصوّرة، بجلسات قصيرة وممتعة.',
    about: 'تعمل سارة مع الأطفال الصم في سنواتهم الأولى، وتركّز على المفردات اليومية والقصص المصوّرة بمشاركة الأهل.',
    nextSlotDate: 'الأربعاء، 7 تشرين الأول',
    nextSlotTime: '4:00 م',
    nextSlotMinutes: 45,
    timeZone: 'GMT+2',
    availableDays: [0, 2, 3],
  ),
  const Therapist(
    name: 'أ. محمد العلي',
    specialty: 'أخصائي لغة إشارة',
    clinic: 'عيادة الإشارة',
    code: '345678',
    carePlan: CarePlan(sessionsPerMonth: 2, sessionMinutes: 45, priceUsd: 10),
    focus: 'لغة الإشارة الفلسطينية',
    rating: 4.7,
    reviewCount: 74,
    yearsExperience: 10,
    gender: 'ذكر',
    signLanguage: 'الفلسطينية',
    sessionTypes: ['فيديو', 'حضوري'],
    inPersonAddress: 'رام الله – الإرسال، عيادة الإشارة، الطابق الثاني',
    summary: 'يدرّب الأطفال وأهاليهم على لغة الإشارة اليومية، ويركّز على المحادثة داخل البيت وفي المدرسة.',
    about: 'محمد مترجم ومدرّب لغة إشارة، يعمل مع الأطفال والعائلات على التواصل اليومي في البيت والمدرسة.',
    nextSlotDate: 'الخميس، 8 تشرين الأول',
    nextSlotTime: '11:30 ص',
    nextSlotMinutes: 45,
    timeZone: 'GMT+2',
    availableDays: [1, 3, 4],
  ),
];

/// الأخصائي حسب إيميل الحساب (من الأخصائيين المحمّلين على الجهاز). null = مش موجود
Therapist? therapistByEmail(String email) {
  final e = email.trim().toLowerCase();
  if (e.isEmpty) return null;
  for (final t in demoTherapists) {
    if (t.email.toLowerCase() == e) return t;
  }
  return null;
}

/// الحساب حساب أخصائي؟ بالدور من Firestore (users/{uid}.role)، ومؤقتًا
/// كمان من [therapistByEmail] (الأخصائيين لسا ما انتقلوا لـ Firestore).
/// أخصائي عمله الأدمن بس لسا ما إله بيانات بالتطبيق ← ملف أولي بيكمّله
/// بالإعداد (كلمة سر جديدة إذا مؤقتة ← الخطة ← الملف الشخصي).
// TODO: بعد ما ينتقلوا: therapists/{uid} بدل demoTherapists
Therapist? therapistForAccount(String email, AppUser? profile) {
  final known = therapistByEmail(email);
  if (known != null) return known;
  if (profile == null || !profile.isTherapist) return null;
  return Therapist(
    uid: profile.uid,
    name: profile.name.isEmpty ? email : profile.name,
    specialty: '',
    clinic: '',
    code: profile.uid.substring(0, profile.uid.length.clamp(0, 6)).toUpperCase(),
    carePlan: const CarePlan(sessionsPerMonth: 2, sessionMinutes: 45, priceUsd: 15),
    email: email,
    needsPasswordSetup: profile.mustChangePassword,
    planIsDraft: true,
    profileIsDraft: true,
  );
}

/// بيحفظ تعديل على أخصائي (ولي الأمر بيشوف الخطة الجديدة فوراً)
void updateTherapist(Therapist updated) {
  final i = demoTherapists.indexWhere((t) => t.name == updated.name);
  if (i >= 0) {
    demoTherapists[i] = updated;
  } else if (updated.uid.isNotEmpty) {
    demoTherapists.add(updated); // أخصائي حقيقي على جهازه
  }
  _saveTherapist(updated);
  therapistPublisher?.call(updated);
}

/// بينشر ملف الأخصائي على Firestore (بيعيّنه firestore_sync للحسابات الحقيقية)
void Function(Therapist)? therapistPublisher;

// إعداد الأخصائي (كلمة السر انغيّرت، الخطة، الأيام والساعات) محفوظ على الجهاز،
// عشان بعد ما يسكّر التطبيق ما يرجع يطلب منه يغيّر كلمة السر من أول.
// TODO: Firestore (therapists/{uid}) بدل هيك
String _prefsKey(Therapist t) => 'therapist_setup_${t.email.toLowerCase()}';

Future<void> _saveTherapist(Therapist t) async {
  if (t.email.isEmpty) return;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _prefsKey(t),
        jsonEncode({
          'needsPasswordSetup': t.needsPasswordSetup,
          'planIsDraft': t.planIsDraft,
          'profileIsDraft': t.profileIsDraft,
          'about': t.about,
          'sessionTypes': t.sessionTypes,
          'inPersonAddress': t.inPersonAddress,
          'planName': t.carePlan.name,
          'sessions': t.carePlan.sessionsPerMonth,
          'minutes': t.carePlan.sessionMinutes,
          'price': t.carePlan.priceUsd,
          'days': t.availableDays,
          'hoursStart': t.hoursStart,
          'hoursEnd': t.hoursEnd,
          'accepting': t.acceptingNewChildren,
        }));
  } catch (_) {
    // ما قدرنا نحفظ (مثلاً بالاختبارات): بيضل بالذاكرة بس
  }
}

/// بيقرأ إعداد الأخصائيين المحفوظ (أول ما يفتح التطبيق)
Future<void> loadTherapistSetup() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    for (var i = 0; i < demoTherapists.length; i++) {
      final t = demoTherapists[i];
      final raw = prefs.getString(_prefsKey(t));
      if (raw == null) continue;
      final m = jsonDecode(raw) as Map<String, dynamic>;
      demoTherapists[i] = t.copyWith(
        needsPasswordSetup: m['needsPasswordSetup'] as bool?,
        planIsDraft: m['planIsDraft'] as bool?,
        profileIsDraft: m['profileIsDraft'] as bool?,
        about: m['about'] as String?,
        sessionTypes: (m['sessionTypes'] as List?)?.cast<String>(),
        inPersonAddress: m['inPersonAddress'] as String?,
        carePlan: CarePlan(
          name: m['planName'] as String? ?? t.carePlan.name,
          sessionsPerMonth: m['sessions'] as int? ?? t.carePlan.sessionsPerMonth,
          sessionMinutes: m['minutes'] as int? ?? t.carePlan.sessionMinutes,
          priceUsd: m['price'] as int? ?? t.carePlan.priceUsd,
        ),
        availableDays: (m['days'] as List?)?.cast<int>(),
        hoursStart: m['hoursStart'] as int?,
        hoursEnd: m['hoursEnd'] as int?,
        acceptingNewChildren: m['accepting'] as bool?,
      );
    }
  } catch (_) {
    // ملف تالف أو ما في تخزين: بنضل عالقيم الأصلية
  }
}

/// الأخصائي حسب الاسم (عشان نلاقي أخصائي الطفل المربوط)
Therapist? therapistByName(String? name) {
  for (final t in demoTherapists) {
    if (t.name == name) return t;
  }
  return null;
}

/// تقييمات أولياء الأمور لكل أخصائي (للعرض بشاشة Reviews). TODO: Firestore
const therapistReviews = <String, List<(int, String, String, String)>>{
  // (النجوم، الاسم، التاريخ، النص)
  'د. ملك المسلاتي': [
    (5, 'لينا أ.', 'أيلول 2026', 'تشرح ملك كل خطوة بوضوح وتعطينا أنشطة عملية نكملها في البيت.'),
    (5, 'عمر ك.', 'آب 2026', 'ابني ينتظر كل جلسة بشوق. صار يستخدم إشارتَي «ماء» و«مساعدة» وحده.'),
    (5, 'رنا س.', 'آب 2026', 'صبورة ولطيفة جداً. التقارير الأسبوعية تساعدنا نعرف بالضبط على ماذا نتدرّب.'),
    (4, 'يوسف م.', 'تموز 2026', 'جلسات رائعة. المواعيد المتاحة محدودة أحياناً، لكنها تستحق دائماً.'),
  ],
};
