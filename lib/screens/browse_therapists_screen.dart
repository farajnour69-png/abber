import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../widgets/abber_chip.dart';

import '../models/therapist.dart';
import '../models/therapist_subscription.dart' show subscriptionOfTherapist;
import '../theme/app_colors.dart';
import '../widgets/screen_header.dart';
import 'care_plan_screens.dart';
import 'child_switcher_sheet.dart';
import 'therapist_profile_screen.dart';

// ===================================================================
// تصفّح الأخصائيين (بدل الربط بالكود): بحث + ترتيب + فلاتر + "احجز الآن"
// TODO: Firestore (الأخصائيين الموثّقين)
// ===================================================================

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDarkHover;
const _purple = AppColors.secondaryDark;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;
const _line = AppColors.neutralLightActive;

const therapistSpecialties = ['نطق ولغة', 'نفسي للأطفال', 'سلوكي', 'لغة إشارة', 'تخاطب'];
const _sorts = ['الأعلى تقييمًا', 'الأقل سعرًا', 'الأكثر خبرة'];

/// الفلاتر المختارة
class TherapistFilters {
  const TherapistFilters({
    this.specialty,
    this.signLanguage,
    this.gender,
    this.minRating = 0,
    this.sessionType,
    this.maxPrice = 100,
  });

  final String? specialty, signLanguage, gender, sessionType;
  final double minRating;
  final int maxPrice;

  bool get isEmpty =>
      specialty == null && signLanguage == null && gender == null && minRating == 0 && sessionType == null && maxPrice >= 100;

  int get count => [specialty, signLanguage, gender, sessionType].where((v) => v != null).length +
      (minRating > 0 ? 1 : 0) +
      (maxPrice < 100 ? 1 : 0);

  bool matches(Therapist t) =>
      (specialty == null || t.specialty.contains(specialty!.split(' ').first)) &&
      (signLanguage == null || t.signLanguage.contains(signLanguage!)) &&
      (gender == null || t.gender == gender) &&
      t.rating >= minRating &&
      (sessionType == null || t.sessionTypes.contains(sessionType)) &&
      t.carePlan.priceUsd <= maxPrice;
}

class TherapistsBrowseScreen extends StatefulWidget {
  const TherapistsBrowseScreen({super.key, this.child});

  /// الطفل اللي بنحجزله (null = الطفل المختار)
  final ChildProfile? child;

  @override
  State<TherapistsBrowseScreen> createState() => _TherapistsBrowseScreenState();
}

class _TherapistsBrowseScreenState extends State<TherapistsBrowseScreen> {
  final _search = TextEditingController();
  String _sort = _sorts.first;
  String? _quick; // شريحة التخصص السريعة
  TherapistFilters _filters = const TherapistFilters();

  ChildProfile get _child => widget.child ?? currentChild;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Therapist> get _results {
    final q = _search.text.trim();
    final list = [
      for (final t in demoTherapists)
        // اشتراكه منتهي (خلصت الفترة المجانية بدون دفع) ← ما بيظهر بالبحث
        if (t.acceptingNewChildren &&
            subscriptionOfTherapist(t).canTakeNewChildren &&
            (q.isEmpty || t.name.contains(q) || t.specialty.contains(q) || t.clinic.contains(q)) &&
            (_quick == null || t.specialty.contains(_quick!.split(' ').first)) &&
            _filters.matches(t))
          t,
    ];
    list.sort((a, b) => switch (_sort) {
          'الأقل سعرًا' => a.carePlan.priceUsd.compareTo(b.carePlan.priceUsd),
          'الأكثر خبرة' => b.yearsExperience.compareTo(a.yearsExperience),
          _ => b.rating.compareTo(a.rating),
        });
    return list;
  }

  Future<void> _openFilters() async {
    final f = await Navigator.push<TherapistFilters>(
        context, MaterialPageRoute(fullscreenDialog: true, builder: (_) => TherapistFiltersScreen(initial: _filters)));
    if (f != null) setState(() => _filters = f);
  }

  void _book(Therapist t) => Navigator.push(context,
      MaterialPageRoute(builder: (_) => SelectDateTimeScreen(child: _child, therapist: t, firstSession: true)));

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const ScreenHeader(title: 'تصفّح الأخصائيين'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 6, AppSpacing.screen, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: TextField(
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'ابحث بالاسم أو التخصص...',
                            hintStyle: const TextStyle(fontSize: 14, color: _grey),
                            prefixIcon: const Icon(Icons.search, color: AppColors.neutralDark),
                            filled: true,
                            fillColor: AppColors.primaryLight,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                            border: AppInputBorders.idle(color: _teal),
                            enabledBorder: AppInputBorders.idle(color: _teal),
                            focusedBorder: AppInputBorders.focused(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Badge(
                      isLabelVisible: _filters.count > 0,
                      label: Text('${_filters.count}'),
                      backgroundColor: _teal,
                      child: Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _openFilters,
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12), border: Border.all(color: _line)),
                            child: const Icon(Icons.tune, color: _tealDark, semanticLabel: 'الفلاتر'),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      PopupMenuButton<String>(
                        initialValue: _sort,
                        onSelected: (s) => setState(() => _sort = s),
                        itemBuilder: (_) => [for (final s in _sorts) PopupMenuItem(value: s, child: Text(s))],
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _line),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.sort, size: 18, color: _tealDark),
                              const SizedBox(width: 6),
                              Text('ترتيب: $_sort', style: const TextStyle(fontSize: 13)),
                              const Icon(Icons.keyboard_arrow_down, size: 18),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _chip('الكل', _quick == null, () => setState(() => _quick = null)),
                      for (final s in therapistSpecialties.take(2))
                        _chip(s, _quick == s, () => setState(() => _quick = s)),
                    ],
                  ),
                ),
                if (!_filters.isEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final f in _activeFilters()) _removable(f.$1, f.$2),
                      TextButton(
                        onPressed: () => setState(() => _filters = const TherapistFilters()),
                        child: const Text('مسح الكل', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                  child: const Row(
                    children: [
                      Icon(Icons.verified_user_outlined, color: _tealDark),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text('نتحقّق من شهادات كل أخصائي وخبرته مع الأطفال الصم قبل ظهوره في عبّر.',
                            style: TextStyle(fontSize: 12, height: 1.4, color: _tealDark)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(results.isEmpty ? 'لا يوجد أخصائيون مطابقون' : '${results.length} أخصائيين متاحين',
                    style: const TextStyle(fontSize: 13, color: _grey)),
                const SizedBox(height: 10),
                for (final t in results) ...[
                  TherapistBrowseCard(
                    therapist: t,
                    onOpen: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => TherapistProfileScreen(therapist: t, initialChild: _child))),
                    onBook: () => _book(t),
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<(String, VoidCallback)> _activeFilters() => [
        if (_filters.specialty case final s?)
          (s, () => setState(() => _filters = _copy(specialty: () => null))),
        if (_filters.signLanguage case final s?)
          (s, () => setState(() => _filters = _copy(signLanguage: () => null))),
        if (_filters.gender case final s?) (s, () => setState(() => _filters = _copy(gender: () => null))),
        if (_filters.minRating > 0)
          ('${_filters.minRating} فأعلى', () => setState(() => _filters = _copy(minRating: 0))),
        if (_filters.sessionType case final s?)
          (s, () => setState(() => _filters = _copy(sessionType: () => null))),
        if (_filters.maxPrice < 100)
          ('حتى \$${_filters.maxPrice}', () => setState(() => _filters = _copy(maxPrice: 100))),
      ];

  TherapistFilters _copy({
    String? Function()? specialty,
    String? Function()? signLanguage,
    String? Function()? gender,
    double? minRating,
    String? Function()? sessionType,
    int? maxPrice,
  }) =>
      TherapistFilters(
        specialty: specialty == null ? _filters.specialty : specialty(),
        signLanguage: signLanguage == null ? _filters.signLanguage : signLanguage(),
        gender: gender == null ? _filters.gender : gender(),
        minRating: minRating ?? _filters.minRating,
        sessionType: sessionType == null ? _filters.sessionType : sessionType(),
        maxPrice: maxPrice ?? _filters.maxPrice,
      );

  Widget _chip(String text, bool on, VoidCallback onTap) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: AbberChip(text, selected: on, onTap: onTap),
      );

  Widget _removable(String text, VoidCallback onRemove) => InputChip(
        label: Text(text, style: const TextStyle(fontSize: 12, color: _tealDark)),
        onDeleted: onRemove,
        deleteIcon: const Icon(Icons.close, size: 16, color: _tealDark),
        backgroundColor: AppColors.primaryLight,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      );
}

/// بطاقة أخصائي بقائمة التصفّح وبـ "الأعلى تقييمًا"
class TherapistBrowseCard extends StatelessWidget {
  const TherapistBrowseCard({super.key, required this.therapist, this.onOpen, this.onBook, this.compact = false});
  final Therapist therapist;
  final VoidCallback? onOpen, onBook;

  /// بدون الوصف والسعر والحجز (قائمة "الأعلى تقييمًا" بجلساتي)
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = therapist;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: _line)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!compact) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _tag(Icons.back_hand_outlined, 'يتقن لغة الإشارة', AppColors.secondaryLight, _purple),
                    _tag(Icons.verified, 'موثّق', AppColors.primaryLight, _tealDark),
                    _tag(Icons.star_rounded, '${t.rating} (${t.reviewCount})', AppColors.warningLight, AppColors.warningDark),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  TherapistAvatar(therapist: t, radius: compact ? 24 : 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(t.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _ink)),
                            ),
                            if (compact) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.verified, size: 16, color: _tealDark),
                            ],
                          ],
                        ),
                        Text(t.specialty, style: const TextStyle(fontSize: 13, color: _teal)),
                        if (compact) ...[
                          Row(
                            children: [
                              const Icon(Icons.location_on_outlined, size: 14, color: _grey),
                              const SizedBox(width: 2),
                              Flexible(child: Text(t.clinic, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: _grey))),
                            ],
                          ),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded, size: 15, color: AppColors.warning),
                              Text(' ${t.rating} (${t.reviewCount} تقييمًا)', style: const TextStyle(fontSize: 12, color: _grey)),
                            ],
                          ),
                        ] else
                          Text('لغة الإشارة ${t.signLanguage} • ${t.yearsExperience} سنوات مع الأطفال',
                              style: const TextStyle(fontSize: 12, color: _grey)),
                      ],
                    ),
                  ),
                ],
              ),
              if (!compact) ...[
                const SizedBox(height: 12),
                Text(t.summary, style: const TextStyle(fontSize: 13, height: 1.45, color: _ink)),
                const SizedBox(height: 10),
                Text.rich(TextSpan(children: [
                  TextSpan(text: t.carePlan.price, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _teal)),
                  const TextSpan(text: ' / شهريًا', style: TextStyle(fontSize: 12, color: _grey)),
                ])),
                const Divider(height: 24, color: _line),
                Row(
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 20, color: _grey),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('أقرب موعد • ${t.nextSlotTime}', style: const TextStyle(fontSize: 12, color: _grey)),
                          Text(t.nextSlotDate.split('، ').last,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink)),
                        ],
                      ),
                    ),
                    // Figma 17.3: Secondary Small 40
                    AbberButton.secondary('احجز الآن',
                        onTap: onBook,
                        size: AbberButtonSize.small,
                        expand: false),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _tag(IconData icon, String text, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
            Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
          ],
        ),
      );
}

// ===================================================================
// الفلاتر
// ===================================================================

class TherapistFiltersScreen extends StatefulWidget {
  const TherapistFiltersScreen({super.key, required this.initial});
  final TherapistFilters initial;

  @override
  State<TherapistFiltersScreen> createState() => _TherapistFiltersScreenState();
}

class _TherapistFiltersScreenState extends State<TherapistFiltersScreen> {
  late String? _specialty = widget.initial.specialty;
  late String? _language = widget.initial.signLanguage;
  late String? _gender = widget.initial.gender;
  late double _rating = widget.initial.minRating;
  late String? _type = widget.initial.sessionType;
  late double _price = widget.initial.maxPrice.toDouble();

  Widget _group(String title, List<Widget> chips) => Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            const SizedBox(height: 10),
            Wrap(spacing: 10, runSpacing: 10, children: chips),
          ],
        ),
      );

  // Figma 17.5: Chip من الديزاين سيستم
  Widget _chip(String text, bool on, VoidCallback onTap) =>
      AbberChip(text, selected: on, onTap: onTap);

  @override
  Widget build(BuildContext context) {
    final languages = {for (final t in demoTherapists) ...t.signLanguage.split(' و')}.toList();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          ScreenHeader(
            title: 'الفلاتر',
            showBack: false,
            action: IconButton(
              tooltip: 'إغلاق',
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 16),
              children: [
                _group('التخصص', [
                  for (final s in therapistSpecialties)
                    _chip(s, _specialty == s, () => setState(() => _specialty = _specialty == s ? null : s)),
                ]),
                // كل الأخصائيين بلغة الإشارة الفلسطينية: الفلتر بيبيّن بس إذا في أكثر من لغة
                if (languages.length > 1)
                  _group('لغة الإشارة', [
                    for (final l in languages)
                      _chip(l, _language == l, () => setState(() => _language = _language == l ? null : l)),
                  ]),
                _group('الجنس', [
                  _chip('الكل', _gender == null, () => setState(() => _gender = null)),
                  _chip('أنثى', _gender == 'أنثى', () => setState(() => _gender = 'أنثى')),
                  _chip('ذكر', _gender == 'ذكر', () => setState(() => _gender = 'ذكر')),
                ]),
                _group('التقييم', [
                  _chip('الكل', _rating == 0, () => setState(() => _rating = 0)),
                  _chip('4 فأعلى', _rating == 4, () => setState(() => _rating = 4)),
                  _chip('4.5 فأعلى', _rating == 4.5, () => setState(() => _rating = 4.5)),
                ]),
                _group('نوع الجلسة', [
                  _chip('فيديو', _type == 'فيديو', () => setState(() => _type = _type == 'فيديو' ? null : 'فيديو')),
                  _chip('حضوري', _type == 'حضوري', () => setState(() => _type = _type == 'حضوري' ? null : 'حضوري')),
                ]),
                Row(
                  children: [
                    const Expanded(child: Text('السعر الشهري', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500))),
                    Text(_price >= 100 ? 'أي سعر' : 'حتى \$${_price.round()}', style: const TextStyle(color: _tealDark)),
                  ],
                ),
                Slider(
                  value: _price,
                  min: 10,
                  max: 100,
                  divisions: 18,
                  activeColor: _teal,
                  label: '\$${_price.round()}',
                  onChanged: (v) => setState(() => _price = v),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 12, AppSpacing.screen, 10),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: _line))),
          child: Row(
            children: [
              // Figma 17.5: زرين Large بنص العرض (Half Width) وبينهم 16
              Expanded(
                child: AbberButton(
                  'عرض النتائج',
                  onTap: () => Navigator.pop(
                    context,
                    TherapistFilters(
                      specialty: _specialty,
                      signLanguage: _language,
                      gender: _gender,
                      minRating: _rating,
                      sessionType: _type,
                      maxPrice: _price.round(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: AbberButton.secondary(
                  'مسح الكل',
                  onTap: () => setState(() {
                    _specialty = _language = _gender = _type = null;
                    _rating = 0;
                    _price = 100;
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
