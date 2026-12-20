import '../widgets/photo.dart';
import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../widgets/abber_chip.dart';
import '../models/guardian_profile.dart' show guardianRelationship, normalizeRelationship;
import '../theme/app_colors.dart';
import '../widgets/screen_header.dart';
import 'child_mode_setup_screens.dart';
import 'browse_therapists_screen.dart';
import 'child_switcher_sheet.dart';
import 'level_check_screens.dart';
import 'main_shell.dart';
import 'terms_screen.dart';

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDark;
const _purple = AppColors.secondary;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;

const _months = [
  'كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران',
  'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول',
];

/// العمر بالسنين من تاريخ الميلاد
int ageFrom(DateTime dob, [DateTime? today]) {
  final now = today ?? DateTime.now();
  var age = now.year - dob.year;
  if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
    age--;
  }
  return age < 0 ? 0 : age;
}

// ===================================================================
// أجزاء مشتركة
// ===================================================================

/// "STEP 1 OF 2" + اسم الخطوة + شريط التقدّم
class StepProgress extends StatelessWidget {
  const StepProgress({
    super.key,
    required this.label,
    required this.trailing,
    required this.value,
  });

  final String label, trailing;
  final double value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w700,
                        color: _tealDark)),
              ),
              const SizedBox(width: 8),
              Text(trailing,
                  style: const TextStyle(fontSize: 12, color: _grey)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 6,
              backgroundColor: AppColors.primaryLight,
              color: _teal,
            ),
          ),
        ],
      );
}

// الزر الرئيسي من الديزاين سيستم: Large 56 تحت الشاشة، Medium 48 جنب «رجوع»
Widget _primaryButton(String text, VoidCallback? onTap,
        {AbberButtonSize size = AbberButtonSize.large}) =>
    AbberButton(text, onTap: onTap, size: size);

InputDecoration _fieldDecoration(String hint, {Widget? suffix}) =>
    InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.neutral, fontSize: 14),
      filled: true,
      fillColor: AppColors.surface,
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: AppInputBorders.idle(color: AppColors.neutralLightActive),
      enabledBorder: AppInputBorders.idle(color: AppColors.neutralLightActive),
      focusedBorder: AppInputBorders.focused(),
    );

// ===================================================================
// 1) Add Child — Step 1 of 2: Basic Info
// ===================================================================

class AddChildBasicInfoScreen extends StatefulWidget {
  const AddChildBasicInfoScreen({super.key});

  @override
  State<AddChildBasicInfoScreen> createState() =>
      _AddChildBasicInfoScreenState();
}

/// صلة القرابة (من التصميم) + أيقوناتها
const _relations = [
  ('الأم', Icons.favorite_border),
  ('الأب', Icons.family_restroom),
  ('مقدّم الرعاية', Icons.volunteer_activism_outlined),
  ('وصيّ قانوني', Icons.gavel_outlined),
  ('أخرى', Icons.more_horiz),
];

/// الصفوف (إضافة الطفل وتعديله). "دروس الصف" بقسم تعلّم بتتبع الصف المختار
const childGrades = [
  'الروضة',
  'الصف الأول',
  'الصف الثاني',
  'الصف الثالث',
  'الصف الرابع',
  'الصف الخامس',
  'الصف السادس',
  'الصف السابع',
  'الصف الثامن',
  'الصف التاسع',
  'الصف العاشر فما فوق',
  'غير ملتحق بالمدرسة',
];

/// "6 سنوات" / "سنة واحدة"
String yearsLabel(int n) => switch (n) {
      0 => 'أقل من سنة',
      1 => 'سنة واحدة',
      2 => 'سنتان',
      >= 3 && <= 10 => '$n سنوات',
      _ => '$n سنة',
    };

class _AddChildBasicInfoScreenState extends State<AddChildBasicInfoScreen> {
  final _name = TextEditingController();
  DateTime? _dob;
  String? _gender;
  String? _grade;
  String? _relationship = normalizeRelationship(guardianRelationship.value);
  String? _photo; // مسار الصورة من المعرض

  bool get _canContinue =>
      _name.text.trim().isNotEmpty && _dob != null && _relationship != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 5, now.month, now.day),
      firstDate: DateTime(now.year - 18),
      lastDate: now,
      helpText: 'تاريخ الميلاد',
    );
    if (picked != null) setState(() => _dob = picked);
  }

  void _continue() {
    if (!_canContinue || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    FocusScope.of(context).unfocus();
    // أول طفل: صلة القرابة بتصير صلة ولي الأمر بحسابه
    guardianRelationship.value = normalizeRelationship(guardianRelationship.value) ?? _relationship;
    final draft = ChildProfile(
      name: _name.text.trim(),
      age: ageFrom(_dob!),
      program: '',
      gender: _gender,
      photo: _photo,
      grade: _grade,
      relationship: _relationship,
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SetUpLearningScreen(draft: draft)),
    );
  }

  Widget _required(String text, {String? trailing}) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 18),
        child: Row(
          children: [
            Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink)),
            if (trailing == null)
              const Text(' *', style: TextStyle(fontSize: 14, color: AppColors.error))
            else ...[
              const Spacer(),
              Text(trailing, style: const TextStyle(fontSize: 12, color: _grey)),
            ],
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final dob = _dob;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const ScreenHeader(
            title: 'إضافة طفل',
            subtitle: 'لنبدأ ببعض المعلومات الأساسية عن طفلك.',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen, 8, AppSpacing.screen, 24),
              children: [
                const StepProgress(
                    label: 'الخطوة 1 من 2', trailing: 'المعلومات الأساسية', value: 0.5),
                const SizedBox(height: 22),

                // الصورة (اختيارية) من المعرض
                Material(
                  color: AppColors.primaryLight.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      final path = await pickPhoto(context);
                      if (path != null) setState(() => _photo = path);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primaryLightActive, width: 1.5),
                      ),
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              CircleAvatar(
                                radius: 40,
                                backgroundColor: AppColors.primaryLightHover,
                                foregroundImage: _photo == null ? null : photoProvider(_photo!),
                                child: const Icon(Icons.face_outlined, size: 40, color: _tealDark),
                              ),
                              PositionedDirectional(
                                start: 0,
                                bottom: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: _teal,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: AppColors.surface, width: 2),
                                  ),
                                  child: const Icon(Icons.photo_camera_outlined, size: 15, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(_photo == null ? 'إضافة صورة' : 'تغيير الصورة',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink)),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                    color: AppColors.secondaryLight, borderRadius: BorderRadius.circular(6)),
                                child: const Text('اختياري', style: TextStyle(fontSize: 11, color: _purple)),
                              ),
                            ],
                          ),
                          const Text('تساعد عائلتك على تمييز الملفات بسرعة.',
                              style: TextStyle(fontSize: 12, color: _grey)),
                        ],
                      ),
                    ),
                  ),
                ),

                _required('الاسم الكامل للطفل'),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  decoration: _fieldDecoration('اسم الطفل الكامل'),
                ),

                _required('تاريخ الميلاد'),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _pickDob,
                        borderRadius: BorderRadius.circular(12),
                        child: InputDecorator(
                          decoration: _fieldDecoration('اختر التاريخ',
                              suffix: const Icon(Icons.cake_outlined, size: AppSpacing.icon, color: _teal)),
                          isEmpty: dob == null,
                          child: dob == null
                              ? null
                              : Text('${dob.day} ${_months[dob.month - 1]} ${dob.year}',
                                  style: const TextStyle(fontSize: 14, color: _ink)),
                        ),
                      ),
                    ),
                    if (dob != null) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        decoration: BoxDecoration(
                            color: AppColors.secondaryLight, borderRadius: BorderRadius.circular(12)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(yearsLabel(ageFrom(dob)),
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _purple)),
                            const SizedBox(width: 6),
                            const Icon(Icons.verified_outlined, size: 18, color: _purple),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),

                _required('الجنس', trailing: 'اختياري'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final g in ['بنت', 'ولد'])
                      AbberChip(g,
                          selected: _gender == g,
                          onTap: () => setState(() => _gender = _gender == g ? null : g)),
                  ],
                ),

                _required('الصف الدراسي', trailing: 'اختياري'),
                DropdownButtonFormField<String>(
                  initialValue: _grade,
                  isExpanded: true,
                  hint: const Text('اختر الصف'),
                  icon: const Icon(Icons.keyboard_arrow_down, size: AppSpacing.icon, color: _teal),
                  decoration: _fieldDecoration(''),
                  items: childGrades.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                  onChanged: (v) => setState(() => _grade = v),
                ),

                _required('صلة قرابتك بالطفل'),
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: Text('تحدد الأذونات وإشعارات وليّ الأمر.', style: TextStyle(fontSize: 12, color: _grey)),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final (r, icon) in _relations)
                      Semantics(
                        button: true,
                        selected: _relationship == r,
                        child: Material(
                          color: _relationship == r ? _teal : AppColors.primaryLight.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _relationship = r),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(icon, size: 18, color: _relationship == r ? Colors.white : _ink),
                                  const SizedBox(width: 6),
                                  Text(r,
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: _relationship == r ? Colors.white : _ink)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.secondaryLight, borderRadius: BorderRadius.circular(14)),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.secondaryLightActive,
                        child: Icon(Icons.shield_outlined, size: 18, color: _purple),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ضمان خصوصية البيانات',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink)),
                            SizedBox(height: 2),
                            Text('معلومات طفلك مشفّرة وخاصة، ولا يراها إلا عائلتك والأخصائي المرتبط به.',
                                style: TextStyle(fontSize: 12, height: 1.4, color: _grey)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen, 8, AppSpacing.screen, 12),
          child: _primaryButton('متابعة', _canContinue ? _continue : null),
        ),
      ),
    );
  }
}

// ===================================================================
// 2) Add Child — Step 2 of 2: إعداد التعلّم
// ===================================================================

const _otherMethod = 'طريقة أخرى';

const _methods = [
  (pslLong, Icons.sign_language_outlined),
  ('إشارات خاصة بالبيت', Icons.back_hand_outlined),
  ('الكلام وقراءة الشفاه', Icons.record_voice_over_outlined),
  ('الكتابة والصور', Icons.edit_outlined),
];

/// مستوى الإشارة (المذكّر، المؤنّث، الشرح). أول واحد = يبدأ من الأول بدون تحديد مستوى.
const _levels = [
  ('جديد على الإشارات', 'جديدة على الإشارات', 'لم يبدأ بعد.'),
  ('مبتدئ', 'مبتدئة', 'يعرف بعض الإشارات الشائعة.'),
  ('متوسط', 'متوسطة', 'يستخدم الإشارات في المواقف المألوفة.'),
  ('متمكّن', 'متمكّنة', 'يتواصل بالإشارات بشكل منتظم.'),
];

/// "ما أهم ما يحتاجه الآن؟" ← بيصير تركيز الطفل (program)
const _goals = [
  ('أعبّر عن مشاعري', 'سعيد، حزين، خائف', Icons.sentiment_satisfied_alt, AppColors.warning, AppColors.warningLight),
  ('أطلب ما أحتاجه', 'أكل، ماء، حمّام، ساعدني', Icons.back_hand_outlined, AppColors.primary, AppColors.primaryLight),
  ('أحيّي وأتعرّف على الناس', 'مرحبًا، اسمي، شكرًا', Icons.emoji_people, AppColors.secondary, AppColors.secondaryLight),
  ('أتواصل في المدرسة', 'المعلّمة، الصف، الأصدقاء', Icons.school_outlined, AppColors.primary, AppColors.primaryLight),
];

class SetUpLearningScreen extends StatefulWidget {
  const SetUpLearningScreen({super.key, required this.draft});

  /// الاسم والعمر والجنس من الخطوة الأولى
  final ChildProfile draft;

  @override
  State<SetUpLearningScreen> createState() => _SetUpLearningScreenState();
}

class _SetUpLearningScreenState extends State<SetUpLearningScreen> {
  final _methodsSelected = <String>{};
  final _other = TextEditingController();
  int? _level;
  String? _goal;
  bool _consent = false;

  ChildProfile get _c => widget.draft;
  String get _name => _c.firstName;
  bool get _girl => _c.gender == 'بنت';

  /// "تتواصل" / "يتواصل"
  String _v(String he, String she) => _girl ? she : he;

  bool get _ready => _methodsSelected.isNotEmpty && _level != null && _goal != null && _consent;

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  void _create() {
    if (!_ready || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final methods = [
      for (final m in _methods)
        if (_methodsSelected.contains(m.$1)) m.$1,
      if (_methodsSelected.contains(_otherMethod))
        _other.text.trim().isEmpty ? _otherMethod : _other.text.trim(),
    ];
    final l = _levels[_level!];
    // جديد على الإشارات ← المرحلة 1 مباشرة؛ غير هيك تحديد مستوى سريع (فيه "البدء من الأول")
    final check = _level! > 0;
    final child = ChildProfile(
      name: _c.name,
      age: _c.age,
      gender: _c.gender,
      photo: _c.photo,
      grade: _c.grade,
      relationship: _c.relationship,
      program: _goal!,
      level: _girl ? l.$2 : l.$1,
      methods: methods,
      practiceMinutes: 10,
      stage: check ? null : 1,
    );
    // بينحفظ بـ Firestore (users/{uid}/children/{id}) بمعرّف ثابت
    final saved = addChild(child);
    mainShellTab.value = 0;
    // الرجوع (من الـ Level Check أو شاشة النجاح) بيودّي عالـ Home، مش عالفورم
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => check
            ? LevelCheckIntroScreen(child: saved, seed: levelCheckSeed)
            : ChildCreatedScreen(child: saved),
      ),
      (route) => route.isFirst,
    );
  }

  Widget _sectionTitle(String title, [String? subtitle]) => Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _ink)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontSize: 12, color: _grey)),
            ],
          ],
        ),
      );

  /// صندوق قابل للاختيار (تيل للأسئلة العادية، بنفسجي للأهداف)
  Widget _selectBox({
    required bool selected,
    required VoidCallback onTap,
    required Widget child,
    bool purple = false,
    EdgeInsets padding = const EdgeInsets.all(14),
  }) {
    final accent = purple ? _purple : _teal;
    final bg = purple ? AppColors.secondaryLight : AppColors.primaryLight;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? bg : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? accent : AppColors.neutralLightActive,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _checkbox(bool on) => Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: on ? _teal : AppColors.neutralLight,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: on ? _teal : AppColors.neutralLightActive, width: 1.5),
        ),
        child: on ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
      );

  Widget _radio(bool on) => Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: on ? _teal : AppColors.neutral, width: 2),
        ),
        child: on ? const Center(child: CircleAvatar(radius: 6, backgroundColor: _teal)) : null,
      );

  @override
  Widget build(BuildContext context) {
    final otherOn = _methodsSelected.contains(_otherMethod);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          ScreenHeader(
            title: 'إعداد التعلّم',
            subtitle: 'خصّص طريقة تواصل $_name ومسار ${_v('تعلّمه', 'تعلّمها')}.',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 24),
              children: [
                const StepProgress(label: 'الخطوة 2 من 2', trailing: 'رحلة التعلّم', value: 1),

                // ===== a) طرق التواصل =====
                _sectionTitle('كيف ${_v('يتواصل', 'تتواصل')} $_name عادةً؟', 'اختر كل ما ينطبق.'),
                for (final m in [..._methods, (_otherMethod, Icons.more_horiz)]) ...[
                  _selectBox(
                    selected: _methodsSelected.contains(m.$1),
                    onTap: () => setState(() {
                      if (!_methodsSelected.remove(m.$1)) _methodsSelected.add(m.$1);
                    }),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Icon(m.$2, size: AppSpacing.icon, color: _tealDark),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(m.$1,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink)),
                        ),
                        m.$1 == _otherMethod
                            ? Icon(otherOn ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: _grey)
                            : _checkbox(_methodsSelected.contains(m.$1)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (otherOn) ...[
                  TextField(
                    controller: _other,
                    textInputAction: TextInputAction.done,
                    decoration: _fieldDecoration('صف الطريقة'),
                  ),
                  const SizedBox(height: 4),
                ],

                // ===== b) مستوى لغة الإشارة =====
                _sectionTitle('ما مستوى $_name الحالي في لغة الإشارة؟', 'اختر الأقرب.'),
                for (var i = 0; i < _levels.length; i++) ...[
                  _selectBox(
                    selected: _level == i,
                    onTap: () => setState(() => _level = i),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_girl ? _levels[i].$2 : _levels[i].$1,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink)),
                              Text(_girl ? _levels[i].$3.replaceFirst('يعرف', 'تعرف').replaceFirst('يستخدم', 'تستخدم').replaceFirst('يتواصل', 'تتواصل').replaceFirst('لم يبدأ', 'لم تبدأ') : _levels[i].$3,
                                  style: const TextStyle(fontSize: 12, color: _grey)),
                            ],
                          ),
                        ),
                        _radio(_level == i),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (_level != null && _level! > 0)
                  Text('بعد إنشاء الملف، نشاط قصير (حوالي 3 دقائق) يحدّد مرحلة البداية المناسبة لـ $_name.',
                      style: const TextStyle(fontSize: 12, color: _purple)),

                // ===== c) الأهم الآن =====
                _sectionTitle('ما أهم ما ${_v('يحتاجه', 'تحتاجه')} $_name الآن؟',
                    'سنبدأ رحلتها من هنا، ويمكنك تغييره لاحقًا.'.replaceFirst('رحلتها', _v('رحلته', 'رحلتها'))),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.92,
                  children: [
                    for (final g in _goals)
                      _selectBox(
                        purple: true,
                        selected: _goal == g.$1,
                        onTap: () => setState(() => _goal = g.$1),
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleAvatar(radius: 20, backgroundColor: g.$5, child: Icon(g.$3, color: g.$4)),
                            const SizedBox(height: 8),
                            Text(g.$1,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
                            const SizedBox(height: 2),
                            Text(g.$2,
                                maxLines: 1,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: _goal == g.$1 ? _purple : _grey)),
                          ],
                        ),
                      ),
                  ],
                ),

                // ===== d) الموافقة =====
                const SizedBox(height: 24),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _consent = !_consent),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _checkbox(_consent),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Wrap(
                          children: [
                            Text('أؤكّد أنني مخوّل بإنشاء ملف $_name وأوافق على ',
                                style: const TextStyle(fontSize: 13, color: _ink)),
                            GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const TermsScreen(requireAccept: false)),
                              ),
                              child: const Text('سياسة الخصوصية.',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      decoration: TextDecoration.underline,
                                      color: _tealDark)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 12),
          child: Row(
            children: [
              TextButton(
                onPressed: () => Navigator.maybePop(context),
                child: const Text('رجوع'),
              ),
              const SizedBox(width: 8),
              Expanded(child: _primaryButton('إنشاء الملف وبدء التعلّم', _ready ? _create : null, size: AbberButtonSize.medium)),
            ],
          ),
        ),
      ),
    );
  }
}

// ===================================================================
// 3) Child Profile Created!
// ===================================================================

class ChildCreatedScreen extends StatelessWidget {
  const ChildCreatedScreen({super.key, required this.child});
  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    final mainMethod =
        child.methods.isEmpty ? null : shortMethodLabel(child.methods.first);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned.fill(child: IgnorePointer(child: _Confetti())),
            ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen, 56, AppSpacing.screen, 24),
              children: [
                Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      CircleAvatar(
                        radius: 44,
                        backgroundColor: AppColors.primaryLight,
                        backgroundImage: child.photo == null
                            ? null
                            : photoProvider(child.photo!),
                        child: child.photo == null
                            ? Text(child.name[0].toUpperCase(),
                                style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w700,
                                    color: _tealDark))
                            : null,
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                              color: AppColors.surface, shape: BoxShape.circle),
                          child: const Icon(Icons.check_circle,
                              size: 28, color: _teal),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text('تم إنشاء ملف الطفل!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800, color: _ink)),
                const SizedBox(height: 8),
                Text(
                  'تمت إضافة ملف ${child.firstName} إلى «أطفالي». يمكنك الآن إعداد وضع الطفل أو التواصل مع أخصائي.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, height: 1.45, color: _grey),
                ),
                const SizedBox(height: 22),

                // ملخّص
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x0D000000),
                          blurRadius: 10,
                          offset: Offset(0, 3)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: AppColors.primaryLight,
                            child: Text(child.name[0].toUpperCase(),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: _tealDark)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(child.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: _ink)),
                                Text('العمر ${child.age} • ${child.program}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12, color: _grey)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.successLightHover,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text('● الملف جاهز',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.successDark)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (mainMethod != null)
                            _chip(mainMethod, AppColors.primaryLight, _tealDark, Icons.sign_language_outlined),
                          if (child.level != null)
                            _chip(child.level!, AppColors.warningLightHover, AppColors.warningDarkHover,
                                Icons.star_rounded),
                          if (child.program.isNotEmpty)
                            _chip(child.program, AppColors.secondaryLight, AppColors.secondaryDark,
                                Icons.flag_outlined),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _primaryButton('إعداد وضع الطفل', () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => FaceLoginScreen(child: child)),
                  );
                }),
                const SizedBox(height: 12),
                AbberButton.secondary(
                  'ابحث عن أخصائي',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            TherapistsBrowseScreen(child: child)),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: TextButton(
                    onPressed: () => goToHomeTab(context),
                    child: const Text('لاحقًا'),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, size: 15, color: _grey),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                          'يمكنك تعديل تفضيلات ${child.firstName} في أي وقت من ${child.gender == 'بنت' ? 'ملفها' : 'ملفه'}.',
                          style: const TextStyle(fontSize: 12, color: _grey)),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String text, Color bg, Color fg, IconData icon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 6),
            Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
          ],
        ),
      );
}

/// كونفيتي بسيطة ثابتة فوق الشاشة
class _Confetti extends StatelessWidget {
  const _Confetti();

  static const _pieces = [
    (0.08, 18.0, AppColors.primary, 8.0, true),
    (0.22, 40.0, AppColors.warning, 6.0, false),
    (0.36, 12.0, AppColors.secondary, 7.0, true),
    (0.52, 34.0, AppColors.error, 5.0, false),
    (0.66, 16.0, AppColors.primaryLightActive, 9.0, true),
    (0.8, 42.0, AppColors.secondaryLightActive, 6.0, false),
    (0.92, 20.0, AppColors.warning, 7.0, true),
    (0.14, 70.0, AppColors.secondaryLightActive, 5.0, false),
    (0.86, 74.0, AppColors.primary, 5.0, true),
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) => Stack(
          children: [
            for (final p in _pieces)
              Positioned(
                left: c.maxWidth * p.$1,
                top: p.$2,
                child: Transform.rotate(
                  angle: p.$5 ? 0.6 : 0,
                  child: Container(
                    width: p.$4,
                    height: p.$5 ? p.$4 * 1.8 : p.$4,
                    decoration: BoxDecoration(
                      color: p.$3,
                      shape: p.$5 ? BoxShape.rectangle : BoxShape.circle,
                      borderRadius: p.$5 ? BorderRadius.circular(2) : null,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}
