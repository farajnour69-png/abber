import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../widgets/abber_chip.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/payout_methods.dart';
import '../models/therapist.dart';
import 'therapist/payout_methods_screen.dart';
import '../models/therapist_subscription.dart'
    show commissionFor, freeTrialMonths, platformCommission, sessionPriceMaxUsd, sessionPriceMinUsd;
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../demo.dart' show demoEverywhere;
import '../services/photo_storage.dart' show isLocalPhoto, profilePhotoPath, uploadPhoto;
import '../widgets/photo.dart' show photoMaxSize, photoProvider, photoQuality, showPhotoUploadFailed;
import '../widgets/auth_widgets.dart';
import 'terms_screen.dart' show TermsScreen;
import 'forgot_password_screen.dart' show ForgotPasswordScreen;
import 'therapist/therapist_join_screens.dart';
import 'therapist/therapist_shell.dart';

// بوابة الأخصائي (Therapist Portal): نفس شاشة الدخول للكل. إيميل الأخصائي ← شاشاته هون.
//
// حساب الأخصائي بيعمله فريق عبر (ما في Create account هون)، وبأول دخول:
// كلمة سر جديدة ← تجهيز الخطة ← جاهز. اللي بيحفظه الأخصائي (السعر، الجلسات،
// المدة، القبول) هو نفسه اللي بيشوفه ولي الأمر بملف الأخصائي.
// TODO: Firestore (therapists/{uid}) بدل demoTherapists، وتطبيق الأخصائي الكامل (الجلسات، الأطفال، التقارير)

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDark;
const _ink = AppColors.textDark;
const _muted = AppColors.neutralDark;

/// بعد الدخول: أول مرة كلمة سر ← خطة ← جاهز (كل خطوة بس إذا لسا ما انعملت)
Future<void> continueTherapistOnboarding(
  BuildContext context,
  AuthService auth,
  Therapist t,
) async {
  var therapist = t;
  // رجع من نص الإعداد: بنطلّعه من الحساب، عشان ما يضل داخل بدون ما يخلّص
  Future<void> abort() async {
    try {
      await auth.signOut();
    } on AuthFailure {
      // مش مهم هون: المرة الجاية بيكمّل الإعداد من أوله
    }
  }

  if (therapist.needsPasswordSetup) {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            TherapistSetPasswordScreen(auth: auth, therapist: therapist),
      ),
    );
    if (ok != true) return abort();
    if (!context.mounted) return;
    therapist = therapistByEmail(therapist.email) ?? therapist;
  }
  if (therapist.planIsDraft) {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => TherapistPlanSetupScreen(therapist: therapist),
      ),
    );
    if (ok != true) return abort();
    if (!context.mounted) return;
    therapist = therapistByEmail(therapist.email) ?? therapist;
  }
  // Therapist 07.1: طرق استلام الدفع (لازم وحدة على الأقل قبل قبول أي حجز)
  if (!payoutsOf(therapist).hasAny) {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PayoutMethodsScreen(therapist: therapist, onboarding: true)),
    );
    if (ok != true) return abort();
    if (!context.mounted) return;
  }
  // Therapist 08: النبذة والصورة وأيام العمل ونوع الجلسات
  if (therapist.profileIsDraft) {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TherapistProfileSetupScreen(therapist: therapist)),
    );
    if (ok != true) return abort();
    if (!context.mounted) return;
    therapist = therapistByEmail(therapist.email) ?? therapist;
  }
  if (!context.mounted) return;
  // تطبيق الأخصائي (فوق شاشة البداية، فالخروج بيرجع لعندها)
  await Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(
      builder: (_) => TherapistShell(auth: auth, therapist: therapist),
    ),
    (r) => r.isFirst,
  );
}

// ===================================================================
// شارة "Therapist Portal" + الهيدر المشترك
// ===================================================================

class _PortalBadge extends StatelessWidget {
  const _PortalBadge();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.primaryLightActive),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.verified_user_rounded, size: 15, color: _tealDark),
        SizedBox(width: 6),
        Text(
          'بوابة الأخصائي',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: _tealDark,
          ),
        ),
      ],
    ),
  );
}

class _PortalPage extends StatelessWidget {
  const _PortalPage({required this.children});
  final List<Widget> children;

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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            0,
            AppSpacing.screen,
            24,
          ),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Visibility(
                visible: Navigator.canPop(context),
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: IconButton(
                  tooltip: 'رجوع',
                  icon: const Icon(
                    Icons.arrow_back_ios_new,
                    size: AppSpacing.icon,
                  ),
                  color: _ink,
                  onPressed: () => Navigator.maybePop(context),
                ),
              ),
            ),
            ...children,
          ],
        ),
      ),
    ),
  );
}

InputDecoration _fieldDecoration(
  String hint,
  IconData icon, {
  Widget? suffix,
}) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(color: AppColors.neutral, fontSize: 15),
  prefixIcon: Icon(icon, color: _tealDark, size: 20),
  suffixIcon: suffix,
  filled: true,
  fillColor: AppColors.surface,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
  border: AppInputBorders.idle(radius: 14, color: AppColors.primaryLightActive),
  enabledBorder: AppInputBorders.idle(
    radius: 14,
    color: AppColors.primaryLightActive,
  ),
  focusedBorder: AppInputBorders.focused(radius: 14),
);

Widget _label(String text) => Padding(
  padding: const EdgeInsets.only(bottom: 8),
  child: Text(
    text,
    style: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: _ink,
    ),
  ),
);

// الزر الرئيسي من الديزاين سيستم (Large 56)
Widget _primaryButton(String text, VoidCallback? onTap, {bool busy = false, IconData? icon}) =>
    AbberButton(text, onTap: busy ? null : onTap, busy: busy, icon: icon, iconAfter: true);

void _snack(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..clearSnackBars()
  ..showSnackBar(SnackBar(content: Text(text)));

String _initials(String name) => name
    .replaceAll('د. ', '')
    .split(' ')
    .where((w) => w.isNotEmpty)
    .take(2)
    .map((w) => w[0])
    .join();

Widget _therapistAvatar(Therapist t, double radius) => CircleAvatar(
  radius: radius,
  backgroundColor: AppColors.primaryLightActive,
  backgroundImage: t.photo == null ? null : photoProvider(t.photo!),
  child: t.photo == null
      ? Text(
          _initials(t.name),
          style: TextStyle(
            color: _tealDark,
            fontWeight: FontWeight.w800,
            fontSize: radius * 0.6,
          ),
        )
      : null,
);

// ===================================================================
// 2) أول دخول: كلمة سر جديدة
// ===================================================================

class TherapistSetPasswordScreen extends StatefulWidget {
  const TherapistSetPasswordScreen({
    super.key,
    required this.auth,
    required this.therapist,
    this.firstTime = true,
  });
  final AuthService auth;
  final Therapist therapist;

  /// أول دخول (الحساب من فريق عبر) أو تغيير عادي من البروفايل
  final bool firstTime;

  @override
  State<TherapistSetPasswordScreen> createState() =>
      _TherapistSetPasswordScreenState();
}

class _TherapistSetPasswordScreenState
    extends State<TherapistSetPasswordScreen> {
  final _new = PasswordController();
  final _confirm = PasswordController();
  final _obscure = [true, true];
  bool _busy = false;

  Therapist get _t => widget.therapist;
  String get _p => _new.text;
  // إنجليزي (زي التصميم Therapist 06): 8 أحرف، حرف كبير، حرف صغير، رقم
  bool get _len => PasswordRules(_p).length;
  bool get _upper => PasswordRules(_p).upper;
  bool get _lower => PasswordRules(_p).lower;
  bool get _digit => PasswordRules(_p).digit;
  bool get _valid => _len && _upper && _lower && _digit;

  @override
  void initState() {
    super.initState();
    _new.addListener(() => setState(() {}));
    _confirm.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_valid) {
      return _snack(context, 'كلمة المرور الجديدة لا تستوفي الشروط');
    }
    if (_new.text != _confirm.text) {
      return _snack(context, 'كلمتا المرور غير متطابقتين');
    }
    setState(() => _busy = true);
    try {
      await widget.auth.updatePassword(_new.text);
      updateTherapist(_t.copyWith(needsPasswordSetup: false));
      if (!mounted) return;
      if (!widget.firstTime) _snack(context, 'تم تحديث كلمة المرور');
      Navigator.pop(context, true);
    } on AuthFailure catch (e) {
      if (mounted) _snack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String label, PasswordController c, int i, IconData icon) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: _ink,
            ),
          ),
          const SizedBox(height: 8),
          PasswordTextField(
            controller: c,
            obscure: _obscure[i],
            autofillHints: const [AutofillHints.newPassword],
            decoration: _fieldDecoration(
              i == 0 ? 'كلمة المرور الجديدة' : 'تأكيد كلمة المرور الجديدة',
              icon,
              suffix: IconButton(
                tooltip: _obscure[i] ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                icon: Icon(
                  _obscure[i]
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.neutralDark,
                ),
                onPressed: () => setState(() => _obscure[i] = !_obscure[i]),
              ),
            ),
          ),
        ],
      );

  Widget _rule(String text, bool ok) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      children: [
        Icon(
          ok ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 20,
          color: ok ? _teal : AppColors.neutral,
        ),
        const SizedBox(width: 10),
        Text(text, style: const TextStyle(fontSize: 15, color: _ink)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => _PortalPage(
    children: [
      const Center(child: AbberLogo(size: 90)),
      const SizedBox(height: 8),
      const Center(child: _PortalBadge()),
      const SizedBox(height: 12),
      Text(
        widget.firstTime
            ? 'أهلاً بك في عبّر، د. ${_t.firstName}'
            : 'تغيير كلمة المرور',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: _ink,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        widget.firstTime
            ? 'أنشأ فريق عبّر حسابك. يرجى اختيار كلمة مرور خاصة بك للمتابعة.'
            : 'اختر كلمة مرور جديدة لحساب الأخصائي في عبّر.',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 14, height: 1.5, color: _muted),
      ),
      const SizedBox(height: 18),
      // بطاقة الأخصائي
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primaryLightActive),
        ),
        child: Row(
          children: [
            _therapistAvatar(_t, 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _t.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                    ),
                  ),
                  Text(
                    _t.specialty,
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
                  Text(
                    _t.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(color: Color(0x1A000000), blurRadius: 6),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, size: 14, color: AppColors.success),
                  SizedBox(width: 4),
                  Text(
                    'موثّق',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 22),
      _field('كلمة المرور الجديدة', _new, 0, Icons.lock_outline_rounded),
      const SizedBox(height: 18),
      _field('تأكيد كلمة المرور الجديدة', _confirm, 1, Icons.lock_reset_rounded),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'شروط كلمة المرور',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
            _rule('8 أحرف على الأقل', _len),
            _rule('حرف كبير واحد على الأقل', _upper),
            _rule('حرف صغير واحد على الأقل', _lower),
            _rule('رقم واحد', _digit),
          ],
        ),
      ),
      const SizedBox(height: 22),
      _primaryButton(
        widget.firstTime ? 'حفظ ومتابعة' : 'تحديث كلمة المرور',
        _save,
        busy: _busy,
        icon: widget.firstTime ? Icons.arrow_forward_rounded : null,
      ),
      const SizedBox(height: 10),
      const _SupportLine(),
    ],
  );
}

class _SupportLine extends StatelessWidget {
  const _SupportLine();

  @override
  // Wrap بدل Row: على الشاشات الضيقة الرابط بينزل سطر بدل ما يطلع برّا
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      const Text('تحتاج مساعدة؟ ', style: TextStyle(fontSize: 13, color: _ink)),
      InkWell(
        onTap: () => _snack(
          context,
          'راسل clinical@abber.app وسيساعدك فريق عبّر',
        ),
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Text(
            'تواصل مع الدعم العلاجي في عبّر',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _teal,
              decoration: TextDecoration.underline,
              decorationColor: _teal,
            ),
          ),
        ),
      ),
    ],
  );
}

// ===================================================================
// 3) Set Up Your Plan
// ===================================================================

class TherapistPlanSetupScreen extends StatefulWidget {
  const TherapistPlanSetupScreen({super.key, required this.therapist});
  final Therapist therapist;

  @override
  State<TherapistPlanSetupScreen> createState() =>
      _TherapistPlanSetupScreenState();
}

class _TherapistPlanSetupScreenState extends State<TherapistPlanSetupScreen> {
  late final _name = TextEditingController(
    text: widget.therapist.carePlan.name,
  );
  late final _price = TextEditingController(
    text: '${widget.therapist.carePlan.priceUsd}',
  );
  late int _sessions = widget.therapist.carePlan.sessionsPerMonth;
  late int _minutes = widget.therapist.carePlan.sessionMinutes;
  late bool _accepting = widget.therapist.acceptingNewChildren;

  Therapist get _t => widget.therapist;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final price = int.tryParse(_price.text.trim());
    final name = _name.text.trim();
    if (name.isEmpty) return _snack(context, 'يرجى إدخال اسم الخطة');
    if (price == null || price < 1) {
      return _snack(context, 'يرجى إدخال السعر الشهري');
    }
    final plan = CarePlan(sessionsPerMonth: _sessions, sessionMinutes: _minutes, priceUsd: price, name: name);
    // حدود سعر الجلسة من إعدادات المنصّة (لوحة الإدارة)
    final single = plan.singleSessionUsd;
    if (single < sessionPriceMinUsd || single > sessionPriceMaxUsd) {
      return _snack(context,
          'سعر الجلسة الواحدة (\$$single) لازم يكون بين \$$sessionPriceMinUsd و\$$sessionPriceMaxUsd. عدّل سعر الخطة.');
    }
    updateTherapist(
      _t.copyWith(
        carePlan: plan,
        acceptingNewChildren: _accepting,
        planIsDraft: false,
      ),
    );
    Navigator.pop(context, true);
  }

  Widget _card({required Widget child}) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0F000000),
          blurRadius: 10,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );

  Widget _section(String text, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: _ink,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );

  Widget _stepper() {
    Widget btn(IconData icon, String label, VoidCallback? onTap) => Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: onTap == null ? AppColors.primaryLightActive : _teal,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 48,
            child: Icon(icon, color: Colors.white),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(
            Icons.remove_rounded,
            'جلسات أقل',
            _sessions > 1 ? () => setState(() => _sessions--) : null,
          ),
          SizedBox(
            width: 44,
            child: Text(
              '$_sessions',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
          ),
          btn(
            Icons.add_rounded,
            'جلسات أكثر',
            _sessions < 8 ? () => setState(() => _sessions++) : null,
          ),
        ],
      ),
    );
  }

  /// "أرباحك من الخطة": السعر − عمولة عبّر = صافي ربحك الشهري (لكل طفل)
  Widget _earnings() {
    final price = (int.tryParse(_price.text.trim()) ?? 0).toDouble();
    final rate = commissionFor(_t);
    final fee = price * rate;
    String usd(double v) => '\$${v.toStringAsFixed(2)}';
    Widget row(String k, String v, {Color color = _muted, double size = 13, FontWeight w = FontWeight.w400}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(k, style: TextStyle(fontSize: size, color: color, fontWeight: w))),
              Text(v, textDirection: TextDirection.ltr, style: TextStyle(fontSize: size, color: color, fontWeight: w)),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('أرباحك من الخطة', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _ink)),
        const SizedBox(height: 8),
        row('سعر الخطة', usd(price), color: _ink),
        row('عمولة عبّر · ${(rate * 100).round()}%', '−${usd(fee)}'),
        const Divider(height: 18, color: AppColors.neutralLight),
        row('صافي ربحك الشهري', usd(price - fee), color: _tealDark, size: 16, w: FontWeight.w800),
        const SizedBox(height: 6),
        Text(
          rate == 0
              ? 'يدفع لك الأهالي مباشرة. مجانًا خلال أول $freeTrialMonths شهور، وبعدها تدفع لعبّر ${(platformCommission * 100).round()}% من أرباحك الشهرية.'
              : 'يدفع لك الأهالي مباشرة، وتدفع لعبّر ${(platformCommission * 100).round()}% من أرباحك الشهرية.',
          style: const TextStyle(fontSize: 11, height: 1.5, color: _muted),
        ),
      ],
    );
  }

  // Figma Therapist 07 / 08: Segment من الديزاين سيستم
  Widget _choice(String text, bool on, VoidCallback onTap) => Expanded(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: AbberSegment(text, selected: on, onTap: onTap),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      centerTitle: true,
      leading: IconButton(
        tooltip: 'رجوع',
        icon: const Icon(Icons.arrow_back_ios_new, size: AppSpacing.icon),
        onPressed: () => Navigator.maybePop(context),
      ),
      title: const Column(
        children: [
          Text(
            'إعداد خطتك الشهرية',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
          Text(
            'الخطوة 2 من 3',
            style: TextStyle(fontSize: 12, color: _muted),
          ),
        ],
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        // الأخصائي + "Draft"
        _card(
          child: Row(
            children: [
              _therapistAvatar(_t, 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _t.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.verified_rounded,
                          size: 16,
                          color: _teal,
                        ),
                      ],
                    ),
                    Text(
                      _t.specialty,
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.secondaryLightActive,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'مسودة',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        // الخطة
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _section(
                'خطتك',
                trailing: const Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: _muted,
                ),
              ),
              _label('اسم الخطة'),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: _fieldDecoration(
                  'خطة الرعاية الشهرية',
                  Icons.edit_note_rounded,
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'السعر الشهري',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                  ),
                  Text(
                    'يُدفع شهرياً',
                    style: TextStyle(fontSize: 12, color: _muted),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('plan-price'),
                controller: _price,
                onChanged: (_) => setState(() {}),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
                decoration: _fieldDecoration(
                  '25',
                  Icons.attach_money_rounded,
                  suffix: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'دولار',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _muted,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'جلسات الفيديو',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _ink,
                          ),
                        ),
                        Text(
                          'لكل طفل شهرياً',
                          style: TextStyle(fontSize: 12, color: _muted),
                        ),
                      ],
                    ),
                  ),
                  _stepper(),
                ],
              ),
              const SizedBox(height: 18),
              _label('مدة الجلسة'),
              Row(
                children: [
                  for (final m in const [30, 45, 60])
                    _choice(
                      '$m دقيقة',
                      _minutes == m,
                      () => setState(() => _minutes = m),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle, size: 20, color: _teal),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'مشمول للعائلات: مراسلة آمنة وتقارير أسبوعية.',
                        style: TextStyle(fontSize: 13, color: _ink),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // أرباحك من الخطة (بنفس نموذج العمولة: 0% بالفترة المجانية، بعدها 15%)
        _card(child: _earnings()),
        // قبول أطفال جداد
        _card(
          child: Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _accepting,
              activeThumbColor: Colors.white,
              activeTrackColor: _teal,
              onChanged: (v) => setState(() => _accepting = v),
              title: const Text(
                'استقبال أطفال جدد',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              subtitle: const Text(
                'تستطيع العائلات رؤية ملفك وطلب الرعاية',
                style: TextStyle(fontSize: 12, color: _muted),
              ),
            ),
          ),
        ),
        _primaryButton(
          'حفظ ومتابعة',
          _save,
          icon: Icons.arrow_forward_rounded,
        ),
      ],
    ),
  );
}

// ===================================================================
// Therapist 08 · أكمل ملفك الشخصي (الخطوة الأخيرة)
// ===================================================================

/// صورة الأخصائي اللي اختارها (ملف مصغّر، بينرفع لـ Supabase {uid}/profile.jpg لما ينحفظ ملفه)
final therapistPickedPhoto = ValueNotifier<String?>(null);

/// اختيار صورة الملف. بالاختبارات بنبدّلها.
Future<String?> Function() pickTherapistPhoto = () async {
  final f = await ImagePicker().pickImage(
      source: ImageSource.gallery, maxWidth: photoMaxSize, maxHeight: photoMaxSize, imageQuality: photoQuality);
  return f?.path;
};

class TherapistProfileSetupScreen extends StatefulWidget {
  const TherapistProfileSetupScreen({super.key, required this.therapist});
  final Therapist therapist;

  @override
  State<TherapistProfileSetupScreen> createState() => _TherapistProfileSetupScreenState();
}

class _TherapistProfileSetupScreenState extends State<TherapistProfileSetupScreen> {
  // بالتصميم الأسبوع بيبدأ من السبت (6) ← الجمعة (5)
  static const _order = [6, 0, 1, 2, 3, 4, 5];
  static const _dayNames = ['أحد', 'إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'];

  late final _bio = TextEditingController(text: widget.therapist.about);
  late final Set<int> _days = {...widget.therapist.availableDays};
  late int _start = widget.therapist.hoursStart;
  late int _end = widget.therapist.hoursEnd;
  late final Set<String> _types = {...widget.therapist.sessionTypes};
  late final _address = TextEditingController(text: widget.therapist.inPersonAddress);
  bool _agree = false;

  Therapist get _t => widget.therapist;

  late final _termsTap = TapGestureRecognizer()
    ..onTap = () =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => const TermsScreen(requireAccept: false)));

  @override
  void dispose() {
    _termsTap.dispose();
    _address.dispose();
    _bio.dispose();
    super.dispose();
  }

  String _time(int minutes) => MaterialLocalizations.of(context)
      .formatTimeOfDay(TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60));

  Future<void> _pickTime({required bool from}) async {
    final v = from ? _start : _end;
    final picked = await showTimePicker(
      context: context,
      helpText: from ? 'من الساعة' : 'إلى الساعة',
      initialTime: TimeOfDay(hour: v ~/ 60, minute: v % 60),
    );
    if (picked == null || !mounted) return;
    final m = picked.hour * 60 + picked.minute;
    if (from ? m >= _end : m <= _start) {
      return _snack(context, 'يجب أن يكون وقت النهاية بعد وقت البداية');
    }
    setState(() => from ? _start = m : _end = m);
  }

  Future<void> _pickPhoto() async {
    try {
      final path = await pickTherapistPhoto();
      if (path != null) therapistPickedPhoto.value = path;
    } catch (_) {
      if (mounted) _snack(context, 'تعذّر فتح الصور');
    }
  }

  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (_bio.text.trim().length < 20) return _snack(context, 'اكتب نبذة قصيرة عنك (20 حرفًا على الأقل)');
    if (_days.isEmpty) return _snack(context, 'يرجى اختيار يوم واحد على الأقل');
    if (_types.isEmpty) return _snack(context, 'اختر نوع جلسة واحدًا على الأقل');
    if (_types.contains('حضوري') && _address.text.trim().length < 8) {
      return _snack(context, 'اكتب عنوان الجلسات الحضورية (المدينة والحي واسم العيادة)');
    }
    if (!_agree) return _snack(context, 'يرجى الموافقة على شروط عمل الأخصائيين');
    // حساب حقيقي: الصورة بترفع هلأ. إذا فشلت ما بنكمّل كأنه نجح
    var photo = therapistPickedPhoto.value;
    if (photo != null && isLocalPhoto(photo) && _t.uid.isNotEmpty && !demoEverywhere) {
      setState(() => _saving = true);
      final stored = await uploadPhoto(photo, profilePhotoPath(_t.uid));
      if (!mounted) return;
      setState(() => _saving = false);
      if (stored == null) {
        final skip = await showPhotoUploadFailed(context);
        if (!mounted || skip == null) return; // حاول مرة تانية (أو سكّر)
        if (skip == false) return _save();
        photo = null; // كمّل بلا صورة
        therapistPickedPhoto.value = null;
      } else {
        photo = stored;
      }
    }
    updateTherapist(_t.copyWith(
      about: _bio.text.trim(),
      availableDays: _days.toList()..sort(),
      hoursStart: _start,
      hoursEnd: _end,
      sessionTypes: [for (final s in const ['فيديو', 'حضوري', 'رسائل']) if (_types.contains(s)) s],
      inPersonAddress: _types.contains('حضوري') ? _address.text.trim() : '',
      profileIsDraft: false,
      photo: photo,
    ));
    Navigator.pop(context, true);
  }

  Widget _tile(String text, bool on, VoidCallback onTap, {IconData? icon, double height = 52}) => Semantics(
        button: true,
        selected: on,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            height: height,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: on ? AppColors.primaryLight : AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: on ? _teal : AppColors.neutralLight, width: on ? 1.5 : 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, color: on ? _tealDark : _ink), const SizedBox(width: 8)],
                Flexible(
                  child: FittedBox(
                    child: Text(text,
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700, color: on ? _tealDark : _muted)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _timeBox(String label, int value, bool from) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label(label),
            Semantics(
              button: true,
              label: '$label ${_time(value)}',
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _pickTime(from: from),
                child: Container(
                  height: 52,
                  alignment: AlignmentDirectional.centerStart,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                  child: Text(_time(value),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
                ),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => _PortalPage(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration:
                          BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                      child: const Text('الخطوة الأخيرة · 3 من 3',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _tealDark)),
                    ),
                    const SizedBox(height: 8),
                    const Text('أكمل ملفك الشخصي', style: TextStyle(fontSize: 26, color: _ink)),
                    const Text('هكذا سيراك وليّ الأمر عند اختيار أخصائي',
                        style: TextStyle(fontSize: 13, color: _muted)),
                  ],
                ),
              ),
              ValueListenableBuilder(
                valueListenable: therapistPickedPhoto,
                builder: (context, path, _) => Semantics(
                  button: true,
                  label: 'إضافة صورة شخصية',
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _pickPhoto,
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.surface,
                        border: Border.all(color: _teal, width: 1.5),
                        image: path != null
                            ? DecorationImage(image: photoProvider(path), fit: BoxFit.cover)
                            : _t.photo != null
                                ? DecorationImage(image: photoProvider(_t.photo!), fit: BoxFit.cover)
                                : null,
                      ),
                      child: path == null && _t.photo == null
                          ? const Icon(Icons.photo_camera_outlined, color: _tealDark)
                          : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _label('نبذة عنك'),
          TextField(
            key: const ValueKey('profile-bio'),
            controller: _bio,
            minLines: 4,
            maxLines: 6,
            maxLength: 400,
            decoration: InputDecoration(
              hintText: 'حدّثنا عن خبرتك مع الأطفال وأسلوبك في الجلسات...',
              hintStyle: const TextStyle(color: AppColors.neutral, fontSize: 14),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
          _label('أيام العمل'),
          Row(
            children: [
              for (final d in _order)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: _tile(_dayNames[d], _days.contains(d),
                        () => setState(() => _days.contains(d) ? _days.remove(d) : _days.add(d)),
                        height: 44),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _timeBox('من الساعة', _start, true),
              const SizedBox(width: 10),
              _timeBox('إلى الساعة', _end, false),
            ],
          ),
          const SizedBox(height: 6),
          _label('نوع الجلسات'),
          Row(
            children: [
              for (final (type, label, icon) in const [
                ('فيديو', 'فيديو', Icons.videocam_outlined),
                ('حضوري', 'حضوري', Icons.location_on_outlined),
                ('رسائل', 'رسائل', Icons.chat_bubble_outline_rounded),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    // Figma Therapist 08: Segment من الديزاين سيستم
                    child: AbberSegment(label,
                        selected: _types.contains(type),
                        icon: icon,
                        onTap: () => setState(() => _types.contains(type) ? _types.remove(type) : _types.add(type))),
                  ),
                ),
            ],
          ),
          // جلسات حضورية: عنوان العيادة (بيبيّن لولي الأمر بالحجز وبكرت الجلسة)
          if (_types.contains('حضوري')) ...[
            _label('عنوان الجلسات الحضورية'),
            TextField(
              key: const ValueKey('profile-address'),
              controller: _address,
              maxLength: 150,
              decoration: InputDecoration(
                hintText: 'المدينة – الحي، اسم العيادة أو المركز، الطابق',
                hintStyle: const TextStyle(color: AppColors.neutral, fontSize: 14),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                key: const ValueKey('profile-agree'),
                value: _agree,
                activeColor: _teal,
                onChanged: (v) => setState(() => _agree = v ?? false),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text.rich(
                    TextSpan(
                      style: const TextStyle(fontSize: 13, height: 1.5, color: _ink),
                      children: [
                        const TextSpan(text: 'أتعهد بالحفاظ على سرية بيانات الأطفال، وأوافق على '),
                        // TextSpan (مش WidgetSpan): بخط الجهاز الكبير الـ WidgetSpan بيكبر مرتين
                        TextSpan(
                          text: 'شروط عمل الأخصائيين',
                          recognizer: _termsTap,
                          style: const TextStyle(
                              color: _tealDark,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                              decorationColor: _tealDark),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _primaryButton('حفظ والبدء', _save, busy: _saving),
        ],
      );
}


// ===================================================================
// تسجيل دخول الأخصائي (Therapist 01): من "أنا أخصائي" بشاشة الدخول
// ===================================================================

/// شاشة دخول الأخصائي (مع «نسيت كلمة المرور»): بعد خروج الأخصائي من حسابه
Route<void> therapistSignInRoute(AuthService auth) => MaterialPageRoute(
      builder: (ctx) => TherapistSignInScreen(
        auth: auth,
        onForgotPassword: () =>
            Navigator.push(ctx, MaterialPageRoute(builder: (_) => ForgotPasswordScreen(auth: auth))),
      ),
    );

/// طلب الانضمام كأخصائي (أو حالته إذا انبعت من هالجهاز)
void openTherapistJoin(BuildContext context) {
  final sent = therapistApplications.value;
  Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) =>
              sent.isEmpty ? const TherapistJoinScreen() : TherapistApplicationStatusScreen(id: sent.last.id)));
}

class TherapistSignInScreen extends StatefulWidget {
  const TherapistSignInScreen({super.key, required this.auth, this.onForgotPassword});
  final AuthService auth;
  final VoidCallback? onForgotPassword;

  @override
  State<TherapistSignInScreen> createState() => _TherapistSignInScreenState();
}

class _TherapistSignInScreenState extends State<TherapistSignInScreen> {
  final _email = TextEditingController();
  final _password = PasswordController();
  bool _obscure = true, _remember = true, _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final email = _email.text.trim();
    if (email.isEmpty || _password.text.isEmpty) {
      _snack(context, 'يرجى إدخال البريد الإلكتروني وكلمة المرور');
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.auth.signIn(email: email, password: _password.text);
      // الدور من Firestore (users/{uid}) ← أخصائي ولا لأ
      final profile = widget.auth.profile ?? await widget.auth.loadProfile();
      final therapist = therapistForAccount(email, profile);
      if (!mounted) return;
      if (therapist == null) {
        // حساب ولي أمر: مكانه شاشة الدخول العادية
        await widget.auth.signOut();
        if (mounted) _snack(context, 'هذا ليس حساب أخصائي. سجّل الدخول من شاشة وليّ الأمر.');
        return;
      }
      // TODO: "تذكّرني" (Firebase بيحفظ الجلسة افتراضياً)
      await continueTherapistOnboarding(context, widget.auth, therapist);
    } on AuthFailure catch (e) {
      if (mounted) _snack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _PortalPage(
        children: [
          const SizedBox(height: 8),
          const Center(child: AbberLogo(size: 110)),
          const SizedBox(height: 12),
          const Center(child: _PortalBadge()),
          const SizedBox(height: 12),
          const Text('مرحبًا بعودتك',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 24, color: _ink)),
          const SizedBox(height: 6),
          const Text('سجّل الدخول لمتابعة جلساتك والعائلات المرتبطة بك.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: AppColors.neutralDark)),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _label('البريد الإلكتروني'),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  textDirection: TextDirection.ltr,
                  decoration: _fieldDecoration('dr.name@abberhealth.com', Icons.mail_outline),
                ),
                const SizedBox(height: 16),
                _label('كلمة المرور'),
                PasswordTextField(
                  controller: _password,
                  obscure: _obscure,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _signIn(),
                  decoration: _fieldDecoration(
                    'أدخل كلمة المرور',
                    Icons.lock_open_outlined,
                    suffix: IconButton(
                      tooltip: _obscure ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                      icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.neutralDark),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Checkbox(
                      value: _remember,
                      activeColor: _teal,
                      onChanged: (v) => setState(() => _remember = v ?? true),
                    ),
                    const Text('تذكّرني', style: TextStyle(fontSize: 13, color: _ink)),
                    const Spacer(),
                    TextButton(
                      onPressed: widget.onForgotPassword,
                      child: const Text('نسيت كلمة المرور؟',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _primaryButton('تسجيل الدخول', _signIn, busy: _busy),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('جديد هنا؟ ', style: TextStyle(fontSize: 13, color: AppColors.neutralDark)),
              GestureDetector(
                // Therapist 02–05: طلب الانضمام (أو حالته إذا انبعت من هالجهاز)
                onTap: () => openTherapistJoin(context),
                child: const Text('انضم إلى عبّر كمستشار',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _tealDark)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('لست أخصائيًا؟ ', style: TextStyle(fontSize: 13, color: AppColors.neutralDark)),
              GestureDetector(
                onTap: () => Navigator.maybePop(context),
                child: const Text('أنا وليّ أمر',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _tealDark)),
              ),
            ],
          ),
        ],
      );
}
