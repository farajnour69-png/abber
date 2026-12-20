import '../models/care_plan_data.dart';
import '../models/child_progress.dart';
import '../models/helper_chat.dart';
import '../widgets/app_ui.dart';
import 'care_plan_screens.dart';

import 'package:flutter/material.dart';

import '../models/therapist.dart';
import '../services/admin_data.dart' show ReviewsData, TherapistReview;
import '../theme/app_colors.dart';
import '../widgets/photo.dart' show photoProvider;
import '../widgets/care_plan_card.dart';
import '../widgets/child_avatar.dart';
import '../widgets/screen_header.dart';
import 'child_switcher_sheet.dart';
import 'link_therapist_screens.dart';

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDark;
const _purple = AppColors.secondary;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;
const _lavender = AppColors.secondaryLight;

/// ملف الأخصائي: بينفتح من تصفّح الأخصائيين.
class TherapistProfileScreen extends StatefulWidget {
  const TherapistProfileScreen({super.key, required this.therapist, this.initialChild});
  final Therapist therapist;

  /// الطفل اللي بنحجزله (null = الطفل المختار)
  final ChildProfile? initialChild;

  @override
  State<TherapistProfileScreen> createState() => _TherapistProfileScreenState();
}

class _TherapistProfileScreenState extends State<TherapistProfileScreen> {
  bool _aboutExpanded = false;

  Therapist get _t => widget.therapist;

  /// احجز الآن: اختيار موعد أول جلسة، وبعدها طلب الحجز للأخصائي
  void _book(ChildProfile child) {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => SelectDateTimeScreen(child: child, therapist: _t, firstSession: true)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const ScreenHeader(title: 'ملف الأخصائي'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                4,
                AppSpacing.screen,
                24,
              ),
              children: [
                _statusRow(),
                const SizedBox(height: 14),
                _headerCard(),
                const SizedBox(height: 14),
                _connectForCard(),
                const SizedBox(height: 14),
                _aboutCard(),
                const SizedBox(height: 14),
                if (_t.featuredReview != null) ...[
                  _reviewsCard(_t.featuredReview!),
                  const SizedBox(height: 14),
                ],
                CarePlanCard(
                  therapist: _t,
                  footer: _infoBox(
                    Icons.shield_outlined,
                    'يُؤكَّد الموعد بعد موافقة ${_t.role} ودفعك ${_t.g('له', 'لها')} مباشرة، ثم يُفتح التواصل بينكما.',
                  ),
                ),
                const SizedBox(height: 14),
                _slotCard(),
                const SizedBox(height: 18),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_outline, size: 14, color: _grey),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'سجلات مشفّرة يتحكّم ولي الأمر بالوصول إليها',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: _grey),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _bottomButton(),
    );
  }

  // ===== 2) سطر الحالة =====
  Widget _statusRow() {
    return Row(
      children: [
        if (_t.acceptingNewChildren)
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '● يستقبل أطفالاً جدداً',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _tealDark,
                ),
              ),
            ),
          ),
        const Spacer(),
        const Icon(Icons.verified_user_outlined, size: 16, color: _ink),
        const SizedBox(width: 4),
        const Text(
          'وضع ولي الأمر فعّال',
          style: TextStyle(fontSize: 11, color: _ink),
        ),
      ],
    );
  }

  // ===== 3) بطاقة الأخصائي =====
  Widget _headerCard() {
    final initials = _t.name
        .replaceAll('د. ', '')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0])
        .join();
    return _Card(
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 44,
                backgroundColor: AppColors.primaryLightHover,
                backgroundImage: _t.photo == null
                    ? null
                    : photoProvider(_t.photo!),
                child: _t.photo == null
                    ? Text(
                        initials,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: _tealDark,
                        ),
                      )
                    : null,
              ),
              Positioned(
                right: 0,
                bottom: 2,
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(2),
                  child: const Icon(
                    Icons.check_circle,
                    size: AppSpacing.icon,
                    color: _teal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _t.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _t.specialty,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: _tealDark,
            ),
          ),
          if (_t.focus.isNotEmpty)
            Text(
              _t.focus,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: _grey),
            ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              if (_t.credentials.isNotEmpty)
                _chip(
                  _t.credentials,
                  AppColors.neutralLight,
                  AppColors.neutralDarkHover,
                ),
              if (_t.specialistTag.isNotEmpty)
                _chip(_t.specialistTag, _lavender, _purple),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: _lavender,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _stat(
                  Icons.star_rounded,
                  AppColors.warning,
                  _t.rating.toStringAsFixed(1),
                  '${_t.reviewCount} تقييم',
                ),
                _stat(
                  Icons.history,
                  _purple,
                  '${_t.yearsExperience} سنوات',
                  'الخبرة',
                ),
                _stat(
                  Icons.videocam_outlined,
                  _teal,
                  _t.sessionsMode,
                  'الجلسات',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String text, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg),
    ),
  );

  Widget _stat(IconData icon, Color iconColor, String value, String label) =>
      Expanded(
        child: Column(
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    value,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: _grey),
            ),
          ],
        ),
      );

  // ===== 4) الطفل اللي بنربط إله =====
  Widget _connectForCard() {
    return ValueListenableBuilder<int>(
      valueListenable: currentChildIndex,
      builder: (context, _, _) {
        final child = currentChild;
        return _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Text(
                    'الربط لـ',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w600,
                      color: _grey,
                    ),
                  ),
                  Spacer(),
                  Text(
                    'الملف النشط',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _tealDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _lavender,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    ChildAvatar(
                      radius: 22,
                      name: child.name,
                      photo: child.photo,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            child.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),
                          Text.rich(
                            TextSpan(
                              text: 'العمر ${child.age} • ',
                              children: [
                                TextSpan(
                                  text: child.program,
                                  style: const TextStyle(color: _purple),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: _grey),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => showChildSwitcherSheet(context),
                      style: TextButton.styleFrom(
                        minimumSize: Size.zero,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('تغيير',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _tealDark)),
                          SizedBox(width: 2),
                          Icon(Icons.chevron_right_rounded, size: 18, color: _tealDark),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ===== 5) نبذة =====
  Widget _aboutCard() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'عن ${_t.firstName}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
              ),
              const Icon(
                Icons.help_outline,
                size: AppSpacing.icon,
                color: _teal,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _t.about,
            maxLines: _aboutExpanded ? null : 3,
            overflow: _aboutExpanded
                ? TextOverflow.visible
                : TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, height: 1.45, color: _ink),
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () => setState(() => _aboutExpanded = !_aboutExpanded),
            child: Text(
              _aboutExpanded ? 'عرض أقل' : 'اقرأ المزيد',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _tealDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===== 6) تقييمات أولياء الأمور =====
  Widget _reviewsCard(GuardianReview review) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'تقييمات أولياء الأمور',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TherapistReviewsScreen(therapist: _t),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('عرض الكل', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _tealDark)),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, size: 18, color: _tealDark),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                _t.rating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(
                        5,
                        (i) => Icon(
                          i < _t.rating.round()
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          size: 20,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                    Text(
                      'بناءً على ${_t.reviewCount} تقييماً من أولياء الأمور',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: _grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _lavender,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '“${review.quote}”',
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    fontStyle: FontStyle.italic,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        review.author,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.check_circle, size: 14, color: _teal),
                    const SizedBox(width: 3),
                    const Text(
                      'ولي أمر موثّق',
                      style: TextStyle(fontSize: 12, color: _grey),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final tag in review.tags)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(fontSize: 11, color: _ink),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===== 8) أقرب موعد =====
  Widget _slotCard() {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'أقرب موعد متاح',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    Text(
                      'أقرب وقت للاستشارة',
                      style: TextStyle(fontSize: 12, color: _grey),
                    ),
                  ],
                ),
              ),
              if (_t.timeZone.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.neutralLight,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _t.timeZone,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _grey,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLightHover,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.calendar_month_outlined,
                    size: AppSpacing.icon,
                    color: _tealDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _t.nextSlotDate,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _ink,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.timer_outlined,
                            size: 13,
                            color: _grey,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${_t.nextSlotTime} (${_t.nextSlotMinutes} دقيقة)',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: _grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => showAvailability(context, _t),
                  child: const Text(
                    'التقويم',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 15, color: _grey),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'يتم تأكيد الموعد رسمياً بعد موافقة الأخصائي على الربط. لا يُعتمد أي موعد من هذه الشاشة.',
                  style: TextStyle(fontSize: 11, height: 1.4, color: _grey),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoBox(IconData icon, String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _lavender,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: _purple),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12, height: 1.4, color: _ink),
          ),
        ),
      ],
    ),
  );

  // ===== 10) الزر الثابت تحت =====
  Widget _bottomButton() {
    return ValueListenableBuilder<int>(
      valueListenable: currentChildIndex,
      builder: (context, _, _) =>
          ValueListenableBuilder<Map<String, LinkRequest>>(
            valueListenable: linkRequests,
            builder: (context, _, _) {
              final child = widget.initialChild ?? currentChild;
              final linked = child.therapist == _t.name;
              final (label, enabled) = linked
                  ? ('الأخصائي مرتبط', false)
                  : switch (linkStatusOf(child)) {
                      LinkStatus.pending => ('طلب الحجز قيد المراجعة', false),
                      LinkStatus.accepted => ('بانتظار الدفع', false),
                      LinkStatus.paymentReview => ('جارٍ تأكيد الدفع', false),
                      _ => ('احجز الآن', true),
                    };

              return SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    8,
                    AppSpacing.screen,
                    12,
                  ),
                  // Figma 17.6: «احجز الآن» Primary Large 56
                  child: AbberButton(label,
                      onTap: enabled ? () => _book(child) : null),
                ),
              );
            },
          ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D000000),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );
}

// ===================================================================
// كل تقييمات الأخصائي
// ===================================================================

class TherapistReviewsScreen extends StatelessWidget {
  const TherapistReviewsScreen({super.key, required this.therapist});
  final Therapist therapist;

  @override
  Widget build(BuildContext context) {
    // أخصائي حقيقي: التقييمات من Firestore. التجريبي: الأمثلة الثابتة.
    if (therapist.uid.isEmpty) return _page(therapistReviews[therapist.name] ?? const []);
    return StreamBuilder<List<TherapistReview>>(
      stream: ReviewsData.watch(therapist.uid),
      builder: (context, snap) => _page([
        for (final r in snap.data ?? const <TherapistReview>[])
          (
            r.stars,
            r.name,
            r.updatedAt == null ? '' : '${arabicMonths[r.updatedAt!.month - 1]} ${r.updatedAt!.year}',
            r.text,
          ),
      ]),
    );
  }

  Widget _page(List<(int, String, String, String)> reviews) {
    return AppPage(
      title: 'تقييمات أولياء الأمور',
      children: [
        AppCard(
          child: Row(
            children: [
              Text(
                therapist.rating.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: uiInk,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        for (var i = 0; i < 5; i++)
                          Icon(
                            i < therapist.rating.round()
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 20,
                            color: AppColors.warning,
                          ),
                      ],
                    ),
                    Text(
                      '${therapist.reviewCount} تقييماً من أولياء الأمور',
                      style: const TextStyle(fontSize: 13, color: uiGrey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (reviews.isEmpty)
          const EmptyStateCard(
            icon: Icons.rate_review_outlined,
            title: 'لا توجد تقييمات بعد',
            message: 'ستظهر هنا تقييمات أولياء الأمور.',
          ),
        for (final (stars, name, date, text) in reviews)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 5; i++)
                      Icon(
                        i < stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 16,
                        color: AppColors.warning,
                      ),
                    const Spacer(),
                    Text(
                      date,
                      style: const TextStyle(fontSize: 12, color: uiGrey),
                    ),
                  ],
                ),
                if (text.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    '“$text”',
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: uiInk,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  '— $name',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: uiGrey,
                  ),
                ),
              ],
            ),
          ),
        const InfoNote(
          'يمكن فقط لأولياء الأمور الذين لديهم خطة رعاية فعّالة إضافة تقييم.',
        ),
      ],
    );
  }
}

/// مواعيد الأخصائي المتاحة (عرض). الحجز بيفتح بعد تفعيل الخطة.
Future<void> showAvailability(BuildContext context, Therapist t) {
  final now = childModeClock();
  final days = [
    for (var i = 1; i <= 21; i++)
      if (dayAvailable(DateTime(now.year, now.month, now.day + i)))
        DateTime(now.year, now.month, now.day + i),
  ].take(6).toList();
  final withPlan = [
    for (final c in demoChildren)
      if (subscriptionOf(c)?.therapist.name == t.name) c,
  ];
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceHigh,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          20,
          AppSpacing.screen,
          16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'مواعيد ${t.firstName}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'جلسات فيديو مدتها ${t.carePlan.sessionMinutes} دقيقة • ${t.timeZone.isEmpty ? 'بتوقيتك المحلي' : t.timeZone}',
              style: const TextStyle(fontSize: 13, color: uiGrey),
            ),
            const SizedBox(height: 12),
            for (final d in days)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        '${arabicWeekdays[d.weekday - 1]}، ${d.day} ${monthName(d.month)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final s in sessionSlots)
                            if (!slotTaken(d, s))
                              AppPill(
                                clockOnly(DateTime(2000, 1, 1, s.$1, s.$2)),
                                bg: AppPill.teal.$1,
                                fg: AppPill.teal.$2,
                              ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            if (withPlan.isNotEmpty)
              PrimaryButton(
                'احجز جلسة',
                icon: Icons.calendar_month,
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SelectDateTimeScreen(
                        child: withPlan.first,
                        therapist: t,
                      ),
                    ),
                  );
                },
              )
            else
              const InfoNote(
                'يمكنك الحجز بعد أن يقبل الأخصائي طلبك وتصبح الخطة الشهرية فعّالة.',
              ),
          ],
        ),
      ),
    ),
  );
}
