import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/care_plan_data.dart' show arabicMonths;
import '../../models/helper_chat.dart' show clockOnly;
import '../../theme/app_colors.dart';
import '../../widgets/abber_button.dart';
import '../../widgets/abber_chip.dart';
import '../../widgets/auth_widgets.dart' show AbberLogo;
import '../settings_screens.dart' show ContactSupportScreen;
import '../../services/admin_data.dart' show ApplicationsData, TherapistApplicationData;

// ===================================================================
// طلب انضمام أخصائي (Therapist 02–05)
// الأخصائي بيعبّي بياناته ووثائقه ← فريق عبّر بيراجعها وبيعمل مقابلة ←
// بيبعتله بيانات الدخول بالإيميل (وبعدها Therapist 06: كلمة سر جديدة).
// Firestore: therapist_applications + الوثائق صور مصغّرة (services/admin_data.dart)،
// والإدارة بتراجعها من لوحة الويب.
// ===================================================================

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDark;
const _ink = AppColors.textDark;
const _muted = AppColors.neutralDark;

enum ApplicationStage { received, documentsReviewed, interview, approved }

class TherapistApplication {
  const TherapistApplication({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.country,
    required this.city,
    required this.title,
    required this.years,
    required this.specialties,
    required this.signLevel,
    required this.licenseNo,
    required this.issuer,
    required this.documents,
    required this.sentAt,
    this.stage = ApplicationStage.received,
  });

  final int id;
  final String name, email, phone, country, city, title, years, signLevel, licenseNo, issuer;
  final List<String> specialties;

  /// اسم الوثيقة ← اسم الملف المرفوع
  final Map<String, String> documents;
  final DateTime sentAt;
  final ApplicationStage stage;

  TherapistApplication withStage(ApplicationStage s) => TherapistApplication(
        id: id,
        name: name,
        email: email,
        phone: phone,
        country: country,
        city: city,
        title: title,
        years: years,
        specialties: specialties,
        signLevel: signLevel,
        licenseNo: licenseNo,
        issuer: issuer,
        documents: documents,
        sentAt: sentAt,
        stage: s,
      );
}

/// الطلبات المرسلة من هالجهاز
final therapistApplications = ValueNotifier<List<TherapistApplication>>(const []);

int _nextApplicationId = 2041;

TherapistApplication submitTherapistApplication(TherapistApplication draft) {
  final a = TherapistApplication(
    id: _nextApplicationId++,
    name: draft.name,
    email: draft.email,
    phone: draft.phone,
    country: draft.country,
    city: draft.city,
    title: draft.title,
    years: draft.years,
    specialties: draft.specialties,
    signLevel: draft.signLevel,
    licenseNo: draft.licenseNo,
    issuer: draft.issuer,
    documents: draft.documents,
    sentAt: DateTime.now(),
  );
  therapistApplications.value = [...therapistApplications.value, a];
  return a;
}

/// تقدّم الطلب (من لوحة الإدارة). TODO: Cloud Function
void advanceTherapistApplication(int id, ApplicationStage stage) => therapistApplications.value = [
      for (final a in therapistApplications.value) a.id == id ? a.withStage(stage) : a,
    ];

TherapistApplication? applicationById(int id) {
  for (final a in therapistApplications.value) {
    if (a.id == id) return a;
  }
  return null;
}

void resetTherapistApplications() {
  therapistApplications.value = const [];
  _nextApplicationId = 2041;
}

/// اختيار وثيقة (صورة) ← مسارها. بالاختبارات بنبدّلها.
/// مصغّرة عشان تنحفظ جوّا Firestore (الخطة المجانية، حد المستند 1MB).
Future<String?> Function() pickTherapistDocument = () async {
  final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 60, maxWidth: 1400, maxHeight: 1400);
  return f?.path;
};

String _fileName(String path) => path.split(RegExp(r'[\\/]')).last;

/// بيبعت الطلب والوثائق لـ Firestore (therapist_applications) بدخول مجهول.
/// [paths]: اسم الوثيقة ← مسار الصورة. بالاختبارات / بدون Firebase ما بيعمل إشي.
Future<void> sendTherapistApplication(TherapistApplication a, Map<String, String> paths) async {
  if (Firebase.apps.isEmpty) return;
  try {
    final uid = await ApplicationsData.signInApplicant();
    final docs = <({String label, String file, Uint8List bytes})>[];
    for (final MapEntry(key: label, value: path) in paths.entries) {
      final f = File(path);
      if (!f.existsSync()) continue;
      docs.add((label: label, file: _fileName(path), bytes: await f.readAsBytes()));
    }
    await ApplicationsData.submit(
      uid,
      TherapistApplicationData(
        uid: uid,
        name: a.name,
        email: a.email,
        phone: a.phone,
        country: a.country,
        city: a.city,
        title: a.title,
        years: a.years,
        specialties: a.specialties,
        signLevel: a.signLevel,
        licenseNo: a.licenseNo,
        issuer: a.issuer,
        documents: const [],
      ),
      documents: docs,
    );
  } catch (_) {
    // بدون إنترنت أو الدخول المجهول مش مفعّل: الطلب بيضل على الجهاز
  }
}

/// مدة رفع الوثيقة التجريبية. TODO: Firebase Storage (تقدّم حقيقي)
Duration documentUploadTime = const Duration(milliseconds: 1500);

const _titles = ['أخصائي نفسي', 'أخصائي نطق ولغة', 'أخصائي اجتماعي', 'مرشد تربوي', 'معالج وظيفي'];
const _yearsOptions = ['أقل من سنة', '1 – 2 سنوات', '3 – 5 سنوات', '6 – 10 سنوات', 'أكثر من 10 سنوات'];
const _specialties = [
  'القلق والخوف',
  'الصدمات النفسية',
  'الاكتئاب',
  'العزلة والتواصل',
  'المشكلات السلوكية',
  'الإرشاد الأسري',
];
const _signLevels = ['لا أعرفها', 'مبتدئ', 'متوسط', 'متقن'];
const _countries = [('فلسطين', '+970'), ('الأردن', '+962'), ('مصر', '+20'), ('لبنان', '+961'), ('سوريا', '+963')];
const _issuers = ['وزارة الصحة', 'نقابة الأخصائيين', 'وزارة التنمية الاجتماعية', 'جهة أخرى'];

/// (الاسم، الأيقونة، مطلوبة؟)
const _documents = [
  ('صورة الهوية الشخصية', Icons.badge_outlined, true),
  ('الشهادة الجامعية', Icons.school_outlined, true),
  ('رخصة مزاولة المهنة', Icons.description_outlined, true),
  ('شهادات تدريب إضافية (اختياري)', Icons.upload_outlined, false),
];

InputDecoration _field(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.neutral, fontSize: 15),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: _teal, width: 1.5)),
    );

Widget _label(String text, [String? hint]) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Text.rich(TextSpan(children: [
        TextSpan(text: text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
        if (hint != null) TextSpan(text: ' $hint', style: const TextStyle(fontSize: 12, color: _muted)),
      ])),
    );

// Primary Large 56 من الديزاين سيستم
Widget _bigButton(String text, VoidCallback? onTap, {Key? key}) =>
    AbberButton(text, buttonKey: key, onTap: onTap);

Widget _note(IconData icon, String text, {Color bg = AppColors.primaryLight, Color fg = _tealDark}) => Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(icon, color: fg),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13, height: 1.5, color: fg))),
        ],
      ),
    );

// ===================================================================
// 02–04 · نموذج طلب الانضمام (3 خطوات)
// ===================================================================

class TherapistJoinScreen extends StatefulWidget {
  const TherapistJoinScreen({super.key});

  @override
  State<TherapistJoinScreen> createState() => _TherapistJoinScreenState();
}

class _TherapistJoinScreenState extends State<TherapistJoinScreen> {
  int _step = 0;

  // 1) البيانات الشخصية
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  int _country = 0;

  // 2) المعلومات المهنية
  String _title = _titles.first;
  String _years = _yearsOptions[2];
  final Set<String> _specs = {};
  String? _signLevel;

  // 3) الوثائق
  final _license = TextEditingController();
  String _issuer = _issuers.first;
  final Map<String, String> _uploaded = {};
  final Map<String, double> _uploading = {};
  final Map<String, Timer> _timers = {};

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _city, _license]) {
      c.dispose();
    }
    for (final t in _timers.values) {
      t.cancel();
    }
    super.dispose();
  }

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  String? _problem() => switch (_step) {
        0 when _name.text.trim().split(RegExp(r'\s+')).length < 2 => 'اكتب اسمك الكامل',
        0 when !_emailRe.hasMatch(_email.text.trim()) => 'تأكد من البريد الإلكتروني',
        0 when _phone.text.replaceAll(' ', '').length < 8 => 'تأكد من رقم الجوال',
        0 when _city.text.trim().isEmpty => 'اكتب المدينة',
        1 when _specs.isEmpty => 'اختر مجال تخصص واحدًا على الأقل',
        1 when _signLevel == null => 'اختر مستوى إتقانك للغة الإشارة',
        2 when _license.text.trim().isEmpty => 'اكتب رقم الترخيص',
        2 when _documents.where((d) => d.$3).any((d) => !_uploaded.containsKey(d.$1)) => 'ارفع الوثائق المطلوبة',
        _ => null,
      };

  void _next() {
    FocusScope.of(context).unfocus();
    final p = _problem();
    if (p != null) return _snack(p);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (_step < 2) return setState(() => _step++);
    final app = submitTherapistApplication(TherapistApplication(
      id: 0,
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: '${_countries[_country].$2} ${_phone.text.trim()}',
      country: _countries[_country].$1,
      city: _city.text.trim(),
      title: _title,
      years: _years,
      specialties: [for (final s in _specialties) if (_specs.contains(s)) s],
      signLevel: _signLevel!,
      licenseNo: _license.text.trim(),
      issuer: _issuer,
      documents: {for (final e in _uploaded.entries) e.key: _fileName(e.value)},
      sentAt: DateTime.now(),
    ));
    sendTherapistApplication(app, Map.of(_uploaded)).ignore();
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => TherapistApplicationStatusScreen(id: app.id)));
  }

  void _back() => _step > 0 ? setState(() => _step--) : Navigator.maybePop(context);

  Future<void> _pick(String doc) async {
    String? file;
    try {
      file = await pickTherapistDocument();
    } catch (_) {
      if (mounted) _snack('تعذّر فتح الملفات');
      return;
    }
    if (file == null || !mounted) return;
    final name = file;
    setState(() => _uploading[doc] = 0);
    const tick = Duration(milliseconds: 100);
    final steps = (documentUploadTime.inMilliseconds / tick.inMilliseconds).ceil().clamp(1, 1000);
    var i = 0;
    _timers[doc] = Timer.periodic(tick, (t) {
      i++;
      if (!mounted) return t.cancel();
      setState(() {
        if (i >= steps) {
          t.cancel();
          _uploading.remove(doc);
          _uploaded[doc] = name;
        } else {
          _uploading[doc] = i / steps;
        }
      });
    });
  }

  void _cancelUpload(String doc) {
    _timers.remove(doc)?.cancel();
    setState(() {
      _uploading.remove(doc);
      _uploaded.remove(doc);
    });
  }

  Widget _dropdown<T>(T value, List<T> items, String Function(T) label, ValueChanged<T> onChanged) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _ink),
            borderRadius: BorderRadius.circular(14),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w700, color: _ink),
            items: [
              for (final i in items)
                DropdownMenuItem(
                  value: i,
                  // رمز الدولة (+970) بيتكتب من الشمال لليمين
                  child: Text(label(i), textDirection: label(i).startsWith('+') ? TextDirection.ltr : null),
                ),
            ],
            onChanged: (v) => v == null ? null : setState(() => onChanged(v)),
          ),
        ),
      );

  // Figma Therapist 03: Chip من الديزاين سيستم
  Widget _chip(String text, bool on, VoidCallback onTap) =>
      AbberChip(text, selected: on, onTap: onTap);

  List<Widget> _personal() => [
        const Text('بياناتك الشخصية', style: TextStyle(fontSize: 24, color: _ink)),
        const Text('لنتمكّن من التواصل معك وتحديد موعد المقابلة.',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
        _label('الاسم الكامل'),
        TextField(
            key: const Key('join-name'),
            controller: _name,
            textInputAction: TextInputAction.next,
            decoration: _field('مثال: سارة أحمد خليل')),
        _label('البريد الإلكتروني'),
        TextField(
          key: const Key('join-email'),
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textDirection: TextDirection.ltr,
          textInputAction: TextInputAction.next,
          decoration: _field('name@example.com'),
        ),
        _label('رقم الجوال'),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: TextField(
                key: const Key('join-phone'),
                controller: _phone,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9 ]')), LengthLimitingTextInputFormatter(14)],
                decoration: _field('59X XXX XXX'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _dropdown<int>(_country, [for (var i = 0; i < _countries.length; i++) i],
                  (i) => _countries[i].$2, (v) => _country = v),
            ),
          ],
        ),
        _label('الدولة'),
        _dropdown<int>(_country, [for (var i = 0; i < _countries.length; i++) i], (i) => _countries[i].$1,
            (v) => _country = v),
        _label('المدينة'),
        TextField(key: const Key('join-city'), controller: _city, decoration: _field('مثال: غزة')),
        const SizedBox(height: 24),
        _note(Icons.lock_outline_rounded,
            'لا حاجة إلى كلمة مرور هنا، فبعد المقابلة والموافقة سنرسل إليك بيانات الدخول على بريدك الإلكتروني.'),
      ];

  List<Widget> _professional() => [
        const Text('المعلومات المهنية', style: TextStyle(fontSize: 24, color: _ink)),
        const Text('لنربطك بالأطفال الذين تناسبهم خبرتك.',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('المسمى المهني'),
                _dropdown<String>(_title, _titles, (s) => s, (v) => _title = v),
              ]),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('سنوات الخبرة'),
                _dropdown<String>(_years, _yearsOptions, (s) => s, (v) => _years = v),
              ]),
            ),
          ],
        ),
        _label('مجالات التخصص', '(يمكنك اختيار أكثر من مجال)'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in _specialties)
              _chip(s, _specs.contains(s), () => setState(() => _specs.contains(s) ? _specs.remove(s) : _specs.add(s))),
          ],
        ),
        _label('مستوى إتقانك للغة الإشارة الفلسطينية'),
        Row(
          children: [
            // Figma Therapist 03: Segment من الديزاين سيستم
            for (final l in _signLevels)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: AbberSegment(l,
                      selected: _signLevel == l, onTap: () => setState(() => _signLevel = l)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _note(Icons.info_outline_rounded,
            'لا بأس إن لم تكن تعرف لغة الإشارة، فولي الأمر يجلس مع الطفل خلال الجلسة ويساعد في التواصل.',
            bg: AppColors.warningLight, fg: AppColors.warningDarkHover),
      ];

  Widget _docTile((String, IconData, bool) d) {
    final (name, icon, _) = d;
    final file = _uploaded[name];
    final progress = _uploading[name];
    final optional = !d.$3;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: file == null && progress == null,
        label: file == null && progress == null ? 'ارفع $name' : null,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: file == null && progress == null ? () => _pick(name) : null,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: progress != null ? _teal : AppColors.neutralLight,
                width: progress != null ? 1.5 : 1,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration:
                          BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
                      child: Icon(icon, color: _tealDark),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
                          Text(
                            file != null
                                ? 'تم الرفع · ${_fileName(file)}'
                                : progress != null
                                    ? 'جارٍ الرفع... ${(progress * 100).round()}%'
                                    : optional
                                        ? 'ملف أو صورة، بحد أقصى 10 ميغابايت'
                                        : 'اضغط لرفع صورة الوثيقة',
                            style: TextStyle(
                                fontSize: 12, color: file != null ? AppColors.successDark : _muted),
                          ),
                        ],
                      ),
                    ),
                    if (file != null)
                      IconButton(
                        tooltip: 'حذف $name',
                        onPressed: () => _cancelUpload(name),
                        icon: const Icon(Icons.check_circle_outline_rounded, color: AppColors.success),
                      )
                    else if (progress != null)
                      IconButton(
                        tooltip: 'إلغاء الرفع',
                        onPressed: () => _cancelUpload(name),
                        icon: const Icon(Icons.close_rounded, color: _ink),
                      ),
                  ],
                ),
                if (progress != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                        value: progress, minHeight: 6, color: _teal, backgroundColor: AppColors.neutralLight),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _docs() => [
        const Text('الوثائق والترخيص', style: TextStyle(fontSize: 24, color: _ink)),
        const Text('تراجع إدارة عبّر وثائقك يدويًا قبل تفعيل حسابك.',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('رقم الترخيص'),
                TextField(key: const Key('join-license'), controller: _license, decoration: _field('رقم الرخصة')),
              ]),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('جهة الإصدار'),
                _dropdown<String>(_issuer, _issuers, (s) => s, (v) => _issuer = v),
              ]),
            ),
          ],
        ),
        const SizedBox(height: 14),
        for (final d in _documents) _docTile(d),
        const Row(
          children: [
            Icon(Icons.lock_outline_rounded, size: 16, color: _muted),
            SizedBox(width: 6),
            Expanded(
              child: Text('وثائقك محفوظة بأمان، ولا يطّلع عليها إلا فريق المراجعة.',
                  style: TextStyle(fontSize: 12, color: _muted)),
            ),
          ],
        ),
      ];

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _step == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.surface, AppColors.primaryLightHover],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'رجوع',
                          onPressed: _back,
                          icon: const Icon(Icons.arrow_back_ios_new, size: 22, color: _ink),
                        ),
                        const Spacer(),
                        Text('طلب الانضمام · الخطوة ${_step + 1} من 3',
                            style: const TextStyle(fontSize: 13, color: _muted)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                    child: Row(
                      children: [
                        for (var i = 0; i < 3; i++)
                          Expanded(
                            child: Container(
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                color: i <= _step ? _teal : AppColors.neutralLightActive,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                      children: switch (_step) { 0 => _personal(), 1 => _professional(), _ => _docs() },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    child: _bigButton(_step < 2 ? 'التالي' : 'إرسال طلب الانضمام',
                        _uploading.isEmpty ? _next : null,
                        key: const Key('join-next')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

// ===================================================================
// 05 · طلبك قيد المراجعة
// ===================================================================

class TherapistApplicationStatusScreen extends StatelessWidget {
  const TherapistApplicationStatusScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.surface, AppColors.primaryLightHover],
            ),
          ),
          child: SafeArea(
            child: ValueListenableBuilder(
              valueListenable: therapistApplications,
              builder: (context, _, _) {
                final a = applicationById(id);
                if (a == null) return const SizedBox.shrink();
                final s = a.stage.index;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: IconButton(
                        tooltip: 'رجوع',
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.arrow_back_ios_new, size: 22, color: _ink),
                      ),
                    ),
                    const Center(child: AbberLogo(size: 72)),
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.primaryLightActive),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.verified_user_outlined, size: 15, color: _tealDark),
                            SizedBox(width: 6),
                            Text('بوابة الأخصائي', style: TextStyle(fontSize: 12, color: _tealDark)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(a.stage == ApplicationStage.approved ? 'تمت الموافقة على طلبك' : 'طلبك قيد المراجعة',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _ink)),
                    const SizedBox(height: 8),
                    Text(
                        a.stage == ApplicationStage.approved
                            ? 'أرسلنا بيانات الدخول إلى ${a.email}. سجّل الدخول وغيّر كلمة المرور المؤقتة.'
                            : 'يراجع فريق عبّر معلوماتك المهنية ووثائقك، وسنتواصل معك لتحديد موعد المقابلة.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, height: 1.5, color: _muted)),
                    if (a.stage != ApplicationStage.approved)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('تستغرق المراجعة عادةً يوم عمل أو يومين.',
                            textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: _muted)),
                      ),
                    const SizedBox(height: 18),
                    _card(Column(
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              radius: 22,
                              backgroundColor: AppColors.primaryLight,
                              child: Icon(Icons.person_rounded, color: _muted),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('د. ${a.name}',
                                      style: const TextStyle(
                                          fontSize: 15, fontWeight: FontWeight.w800, color: _ink)),
                                  Text(a.title, style: const TextStyle(fontSize: 12, color: _muted)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                  color: s == 3 ? AppColors.successLight : AppColors.warningLight,
                                  borderRadius: BorderRadius.circular(8)),
                              child: Text(s == 3 ? 'تمت الموافقة' : 'قيد الانتظار',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: s == 3 ? AppColors.successDark : AppColors.warningDarkHover)),
                            ),
                          ],
                        ),
                        const Divider(height: 24, color: AppColors.neutralLight),
                        _kv('البريد المسجّل',
                            Text(a.email,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(fontSize: 13, color: _ink))),
                        const SizedBox(height: 8),
                        _kv(
                            'حالة الطلب',
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_rounded, size: 18, color: _tealDark),
                                SizedBox(width: 4),
                                Text('أُرسل بنجاح', style: TextStyle(fontSize: 13, color: _tealDark)),
                              ],
                            )),
                      ],
                    )),
                    const SizedBox(height: 12),
                    _card(Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('مراحل الطلب', style: TextStyle(fontSize: 13, color: _muted)),
                        const SizedBox(height: 12),
                        _step('تم استلام الطلب',
                            '${a.sentAt.day} ${arabicMonths[a.sentAt.month - 1]} · ${clockOnly(a.sentAt)}', 0, s),
                        _step('مراجعة الوثائق والترخيص',
                            s >= 1 ? 'تمت المراجعة بنجاح' : 'قيد المراجعة الآن', 1, s),
                        _step('مقابلة تعريفية قصيرة', 'يصلك رابط الاجتماع على بريدك الإلكتروني', 2, s),
                        _step('استلام بيانات الدخول', 'كلمة مرور مؤقتة على بريدك الإلكتروني', 3, s, last: true),
                      ],
                    )),
                    const SizedBox(height: 12),
                    _NoteCard(email: a.email),
                    const SizedBox(height: 18),
                    _bigButton('وصلتني بيانات الدخول', () => Navigator.maybePop(context)),
                    const SizedBox(height: 10),
                    AbberButton.secondary('عرض الطلب المُرسل', onTap: () => _showApplication(context, a)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('تحتاج إلى مساعدة؟ ', style: TextStyle(fontSize: 13, color: _muted)),
                        GestureDetector(
                          onTap: () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => const ContactSupportScreen())),
                          child: const Text('تواصل مع الدعم',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _tealDark)),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

  static Widget _card(Widget child) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.neutralLight),
        ),
        child: child,
      );

  static Widget _kv(String k, Widget v) => Row(
        children: [
          Expanded(child: Text(k, style: const TextStyle(fontSize: 13, color: _muted))),
          v,
        ],
      );

  static Widget _step(String title, String sub, int index, int stage, {bool last = false}) {
    // stage = آخر مرحلة خلصت
    final done = stage >= index;
    final current = index == stage + 1;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Icon(
                done
                    ? Icons.check_circle_rounded
                    : current
                        ? Icons.schedule_rounded
                        : Icons.radio_button_unchecked_rounded,
                color: done
                    ? _teal
                    : current
                        ? AppColors.warning
                        : AppColors.neutral,
                size: 26,
              ),
              if (!last)
                Expanded(child: Container(width: 2, color: done ? _teal : AppColors.neutralLightActive)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700, color: done || current ? _ink : _muted)),
                  Text(sub, style: const TextStyle(fontSize: 12, color: _muted)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showApplication(BuildContext context, TherapistApplication a) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: AppColors.surface,
        builder: (context) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              children: [
                Text('طلب رقم ${a.id}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink)),
                const SizedBox(height: 12),
                for (final (k, v) in [
                  ('الاسم', a.name),
                  ('البريد الإلكتروني', a.email),
                  ('الجوال', a.phone),
                  ('الدولة والمدينة', '${a.country}، ${a.city}'),
                  ('المسمى المهني', a.title),
                  ('سنوات الخبرة', a.years),
                  ('مجالات التخصص', a.specialties.join('، ')),
                  ('لغة الإشارة', a.signLevel),
                  ('رقم الترخيص', '${a.licenseNo} · ${a.issuer}'),
                  ('الوثائق', a.documents.keys.join('، ')),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 120, child: Text(k, style: const TextStyle(fontSize: 13, color: _muted))),
                        Expanded(child: Text(v, style: const TextStyle(fontSize: 14, color: _ink))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.email});
  final String email;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.secondaryLight, borderRadius: BorderRadius.circular(16)),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.notifications_none_rounded, color: AppColors.secondary),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('سنبلغك عبر البريد الإلكتروني',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.secondaryDark)),
                  Text('فور قبول طلبك، سنرسل بيانات الدخول إلى بريدك الإلكتروني.',
                      style: TextStyle(fontSize: 13, color: AppColors.secondaryDark)),
                ],
              ),
            ),
          ],
        ),
      );
}
