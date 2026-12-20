import 'dart:io' show File, Platform;

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:image_picker/image_picker.dart';
import '../services/photo_storage.dart'
    show supportAttachmentsEnabled, supportMaxBytes, supportMaxSize, supportQuality, uploadSupportAttachment;
import 'package:firebase_core/firebase_core.dart' show Firebase, FirebaseException;

import '../demo.dart' show demoMode;
import '../models/guardian_profile.dart';
import '../services/admin_data.dart' show SupportData;
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/photo.dart';
import '../services/account_data.dart' show setGuardianPhotoFromDevice;
import 'privacy_security_screen.dart';
import 'delete_account_screen.dart';
import '../models/notifications.dart';
import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../theme/app_colors.dart';
import '../widgets/screen_header.dart';
import '../widgets/guardian_avatar.dart';
import 'change_password_screen.dart';
import 'terms_screen.dart';

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDark;
const _purple = AppColors.secondaryDark;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;
const _cardBg = AppColors.primaryLight;
const _iconBg = AppColors.primaryLightHover;
const _bg = AppColors.background;
const _infoBg = AppColors.secondaryLightHover;

// ===================================================================
// أجزاء مشتركة
// ===================================================================

/// Scaffold بعنوان بالنص وسهم رجوع
class _Page extends StatelessWidget {
  const _Page({required this.title, required this.child, this.bottom, this.action});
  final String title;
  final Widget child;
  final Widget? bottom;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      // العنوان بالنص وعلى بعد 66 من أعلى الشاشة (ScreenHeader بدل AppBar)
      body: Column(
        children: [
          ScreenHeader(title: title, action: action),
          Expanded(child: SafeArea(top: false, child: child)),
        ],
      ),
      bottomNavigationBar: bottom,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 22, 0, 8),
        child: Text(text,
            style: const TextStyle(fontSize: 12, letterSpacing: 0.6, color: _ink)),
      );
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(children: children),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, this.trailing, this.onTap});
  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: AppSpacing.icon, color: _teal),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(title,
                    style: const TextStyle(fontSize: 15, color: _ink)),
              ),
              trailing ?? const Icon(Icons.chevron_right, color: _ink),
            ],
          ),
        ),
      );
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.text, this.link, this.onLink});
  final String text;
  final String? link;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _infoBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, size: AppSpacing.icon, color: _ink),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: const TextStyle(fontSize: 13, height: 1.4)),
                  if (link != null) ...[
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: onLink,
                      child: Text(link!,
                          style: const TextStyle(
                              fontSize: 13,
                              decoration: TextDecoration.underline)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
}

/// خانة إدخال بخلفية فاتحة + عنوان فوقها
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    this.controller,
    this.hint,
    this.maxLines = 1,
    this.keyboardType,
    this.readOnly = false,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final int maxLines;
  final TextInputType? keyboardType;
  final bool readOnly;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: keyboardType,
            readOnly: readOnly,
            style: readOnly ? const TextStyle(color: _grey) : null,
            decoration: _inputDecoration(hint),
          ),
        ],
      );
}

InputDecoration _inputDecoration(String? hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.neutral),
      filled: true,
      fillColor: _cardBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: AppInputBorders.focused(),
    );

// الزر الرئيسي تحت الشاشة (Large 56 من الديزاين سيستم)
Widget _primaryButton(String text, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 16),
      child: SafeArea(top: false, child: AbberButton(text, onTap: onTap)),
    );

/// صلة ولي الأمر بالطفل (Edit Profile و Add Child): نفس كلمات التصميم بإضافة طفل
const guardianRelationships = [
  'الأم',
  'الأب',
  'مقدّم الرعاية',
  'وصيّ قانوني',
  'أخرى',
];

void _snack(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

// ===================================================================
// 1) Settings
// ===================================================================

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.onForgotPassword, this.onSignOut});

  /// بتفتح شاشة Forgot Password (من داخل Change Password)
  final VoidCallback? onForgotPassword;

  /// بعد حذف الحساب: نفس طريق تسجيل الخروج (شاشة الدخول)
  final VoidCallback? onSignOut;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // التطبيق رح يصير عربي بس، فما في اختيار لغة.

  Widget _switch(bool value, ValueChanged<bool> onChanged) => Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: Colors.white,
        activeTrackColor: _purple,
        inactiveThumbColor: Colors.white,
        inactiveTrackColor: AppColors.neutralLightActive,
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      );

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'الإعدادات',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, 24),
        children: [
          const _SectionLabel('التفضيلات'),
          _Group(children: [
            _Row(
              icon: Icons.notifications_none,
              title: 'الإشعارات',
              trailing: _switch(notificationsEnabled.value,
                  (v) => setState(() => notificationsEnabled.value = v)),
            ),
            _Row(
              icon: Icons.dark_mode_outlined,
              title: 'الوضع الليلي',
              // بيبدّل الثيم وبيحفظه على الجهاز
              trailing: _switch(darkModeSetting.value, (v) => setDarkMode(v)),
            ),
          ]),
          const _SectionLabel('الأمان والخصوصية'),
          _Group(children: [
            // حسابات جوجل ما إلها كلمة سر بعبّر
            if (AuthService.currentHasPassword)
            _Row(
              icon: Icons.lock_outline,
              title: 'تغيير كلمة المرور',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChangePasswordScreen(
                    onForgotPassword: widget.onForgotPassword,
                  ),
                ),
              ),
            ),
            _Row(
              icon: Icons.shield_outlined,
              title: 'الخصوصية والأمان',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PrivacySecurityScreen(
                    onForgotPassword: widget.onForgotPassword,
                    onAccountDeleted: widget.onSignOut,
                  ),
                ),
              ),
            ),
            // متطلب Apple/Google: الحذف لازم يكون سهل توصله من داخل التطبيق
            _Row(
              icon: Icons.delete_outline,
              title: 'حذف الحساب',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => DeleteAccountScreen(onDeleted: widget.onSignOut)),
              ),
            ),
          ]),
          const _SectionLabel('حول التطبيق والدعم'),
          _Group(children: [
            _Row(
              icon: Icons.description_outlined,
              title: 'الشروط وسياسة الخصوصية',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const TermsScreen(requireAccept: false),
                ),
              ),
            ),
            _Row(
              icon: Icons.info_outline,
              title: 'عن عَبِّر',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AboutScreen())),
            ),
            _Row(
              icon: Icons.support_agent,
              title: 'التواصل مع الدعم',
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const ContactSupportScreen())),
            ),
          ]),
          const SizedBox(height: 40),
          const Center(
            child: Column(
              children: [
                Text('عبّر لأولياء الأمور، الإصدار 1.0.0',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                SizedBox(height: 2),
                Text('رفيقك في الرحلة العلاجية',
                    style: TextStyle(fontSize: 11, color: _grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ===================================================================
// 3) About Abber
// ===================================================================

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const items = [
      'التواصل ومتابعة المشاعر.',
      'أنشطة علاجية مناسبة للأطفال.',
      'تواصل آمن بين أولياء الأمور والأخصائيين.',
    ];

    return _Page(
      title: 'عن عَبِّر',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, 24),
        children: [
          // اللوجو
          Center(
            child: SizedBox(
              width: 90,
              height: 60,
              child: Stack(
                fit: StackFit.expand,
                children: const [
                  Image(image: AssetImage('assets/images/logo_parent_purple.png')),
                  Image(image: AssetImage('assets/images/logo_parent_green.png')),
                  Image(image: AssetImage('assets/images/logo_child.png')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Center(
            child: Text('Abber',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.neutralDarker)),
          ),
          const Center(
            child: Text('الإصدار 1.0.0',
                style: TextStyle(fontSize: 13, color: _grey)),
          ),
          const SizedBox(height: 40),
          const Center(
            child: Text('نساعد كل طفل على التعبير عن نفسه',
                style: TextStyle(fontSize: 14)),
          ),
          const SizedBox(height: 12),
          const Text(
            'يدعم عبّر الأطفال الصم وضعاف السمع في التعبير عن مشاعرهم والتواصل بأمان مع عائلاتهم وأخصائييهم.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, height: 1.5),
          ),
          const SizedBox(height: 24),
          const Text('ماذا يقدّم عبّر',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(items[i], style: const TextStyle(fontSize: 15)),
                    ),
                  ),
                  if (i != items.length - 1)
                    const Divider(height: 1, color: AppColors.primaryLightHover),
                ],
              ],
            ),
          ),
          const SizedBox(height: 70),
          const Center(
            child: Text('مقاطع لغة الإشارة الفلسطينية من قناة جمعية أطفالنا للصم وقناة تواصل ومحمد مشتهى (Hamod Tv).',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: _grey)),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text('صُمّم ليشعر كل طفل بأنه مفهوم.',
                style: TextStyle(fontSize: 12)),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text('© ${DateTime.now().year} عبّر. جميع الحقوق محفوظة.',
                style: const TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

// ===================================================================
// 4) Contact Support
// ===================================================================

/// اختيار لقطة الشاشة لطلب الدعم (مصغّرة). بالاختبارات ما في معرض صور.
Future<String?> Function() pickSupportScreenshot = () async {
  if (Platform.environment.containsKey('FLUTTER_TEST')) return 'screenshot.jpg';
  final f = await ImagePicker().pickImage(
      source: ImageSource.gallery, maxWidth: supportMaxSize, maxHeight: supportMaxSize, imageQuality: supportQuality);
  return f?.path;
};

class ContactSupportScreen extends StatefulWidget {
  const ContactSupportScreen({super.key, this.onMessageTherapist});
  final VoidCallback? onMessageTherapist;

  @override
  State<ContactSupportScreen> createState() => _ContactSupportScreenState();
}

class _ContactSupportScreenState extends State<ContactSupportScreen> {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  String? _category;

  /// لقطة الشاشة (ملف مصغّر على الجهاز). بتنرفع مع الطلب على bucket "support"
  String? _attachment;
  bool _sending = false;

  Future<void> _pickAttachment() async {
    try {
      final path = await pickSupportScreenshot();
      if (path == null || !mounted) return;
      final file = File(path);
      if (file.existsSync() && await file.length() > supportMaxBytes) {
        if (mounted) _snack(context, 'الصورة أكبر من 2 ميغابايت. اختر صورة أصغر.');
        return;
      }
      setState(() => _attachment = path);
    } catch (_) {
      if (mounted) _snack(context, 'تعذّر فتح الصور. حاول مرة أخرى.');
    }
  }

  static const _categories = [
    'الحساب وتسجيل الدخول',
    'الخطة والدفع',
    'مشكلة تقنية',
    'اقتراح',
    'أخرى',
  ];

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    if (_category == null ||
        _subject.text.trim().isEmpty ||
        _message.text.trim().isEmpty) {
      _snack(context, 'يرجى تعبئة الفئة والموضوع والرسالة');
      return;
    }
    // حساب حقيقي ← support_requests على Firestore (لوحة الإدارة بتشوفه وبترد).
    // الديمو والاختبارات: رقم تجريبي بس.
    var number = 'ABR-${1000 + DateTime.now().millisecond}';
    final user = Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser;
    if (user != null && !user.isAnonymous && !demoMode) {
      setState(() => _sending = true);
      try {
        // المعرّف أول، عشان المرفق ينرفع على {uid}/{id}.jpg قبل ما ينحفظ الطلب
        final id = SupportData.newId();
        final attached = _attachment;
        final path = attached == null ? null : await uploadSupportAttachment(attached, user.uid, id);
        if (attached != null && path == null) {
          if (mounted) {
            setState(() => _sending = false);
            _snack(context, 'تعذّر رفع الصورة. تأكد من الاتصال أو أرسل الطلب بدونها.');
          }
          return;
        }
        number = await SupportData.send(
          id: id,
          attachmentPath: path,
          uid: user.uid,
          name: user.displayName ?? '',
          email: user.email ?? '',
          category: _category!,
          subject: _subject.text.trim(),
          message: _message.text.trim(),
        );
      } on FirebaseException {
        if (mounted) {
          setState(() => _sending = false);
          _snack(context, 'تعذّر إرسال الطلب. تأكد من الاتصال وحاول مرة أخرى.');
        }
        return;
      }
      if (!mounted) return;
      setState(() => _sending = false);
    }
    if (!mounted) return;
    await showRequestSentDialog(context, number);
    if (mounted) Navigator.pop(context); // رجوع بعد ما تتسكّر النافذة
  }

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'التواصل مع الدعم',
      bottom: _primaryButton(_sending ? 'جارٍ الإرسال…' : 'إرسال الطلب', _sending ? () {} : _send),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, 16),
        children: [
          // البطاقة العلوية
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primaryLightActive),
            ),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: _teal,
                  child: Icon(Icons.support_agent, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLightActive,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text('يرد عادةً خلال 24 ساعة',
                      style: TextStyle(fontSize: 11, color: _purple)),
                ),
                const SizedBox(height: 8),
                const Text('كيف يمكننا مساعدتك؟',
                    style: TextStyle(fontSize: 21)),
                const SizedBox(height: 4),
                const Text(
                  'أرسل لنا سؤالك وسيرد فريق دعم عبّر في أقرب وقت ممكن.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          const Text('الفئة',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _category,
            // isExpanded عشان أسماء الأقسام الطويلة ما تعمل overflow
            isExpanded: true,
            hint: const Text('اختر فئة'),
            icon: const Icon(Icons.keyboard_arrow_down),
            decoration: _inputDecoration(null),
            items: _categories
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => setState(() => _category = v),
          ),
          const SizedBox(height: 16),
          _Field(
              label: 'الموضوع',
              controller: _subject,
              hint: 'صف المشكلة باختصار'),
          const SizedBox(height: 16),
          _Field(
              label: 'الرسالة',
              controller: _message,
              hint: 'أخبرنا بما حدث وكيف يمكننا المساعدة...',
              maxLines: 4),
          const SizedBox(height: 16),

          const Text('مرفق',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          // مرفق الطلب: مقفول لحد ما يجهز bucket "support" بـ Supabase
          if (supportAttachmentsEnabled)
            InkWell(
              onTap: _attachment == null ? _pickAttachment : () => setState(() => _attachment = null),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: _iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Icon(_attachment != null ? Icons.check_circle : Icons.attach_file,
                        color: _attachment != null ? _tealDark : _ink),
                    const SizedBox(height: 6),
                    Text(_attachment != null ? 'تم إرفاق الصورة · اضغط للإزالة' : 'أرفق لقطة شاشة',
                        style: const TextStyle(fontSize: 14)),
                    const Text('اختياري • صورة وحدة حتى 2 ميغابايت',
                        style: TextStyle(fontSize: 11, color: _grey)),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          _InfoBox(
            text:
                'للأسئلة المتعلقة بعلاج طفلك أو تقدّمه، تواصل مع أخصائيه مباشرة.',
            link: 'مراسلة الأخصائي',
            onLink: widget.onMessageTherapist ??
                () => _snack(context, 'افتح الرسائل من أعلى الشاشة الرئيسية للمحادثة'),
          ),
        ],
      ),
    );
  }
}

// ===================================================================
// 5) Edit Profile
// ===================================================================

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    super.key,
    this.name = '',
    this.email = '',
    this.phone = '',
    this.relationship,
  });

  final String name, email, phone;

  /// null = لسا ما اختار (حساب جديد)
  final String? relationship;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final _name = TextEditingController(text: widget.name);
  late final _email = TextEditingController(text: widget.email);
  late final _phone = TextEditingController(text: widget.phone);
  late String? _relationship = normalizeRelationship(widget.relationship);

  /// القائمة + القيمة المحفوظة إذا مش منها (قيمة قديمة)، عشان القائمة ما تنكسر
  List<String> get _relations => [
        ...guardianRelationships,
        if (_relationship != null && !guardianRelationships.contains(_relationship)) _relationship!,
      ];

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  bool _saving = false;
  bool _uploadingPhoto = false;

  /// الصورة بترفع فوراً. إذا فشل الرفع: رسالة واضحة، والصورة القديمة بتضل
  Future<void> _pickGuardianPhoto() async {
    if (_uploadingPhoto) return;
    final path = await pickPhoto(context);
    if (path == null || !mounted) return;
    while (true) {
      setState(() => _uploadingPhoto = true);
      final ok = await setGuardianPhotoFromDevice(path);
      if (!mounted) return;
      setState(() => _uploadingPhoto = false);
      if (ok) return;
      final skip = await showPhotoUploadFailed(context);
      if (!mounted || skip != false) return; // بلا صورة جديدة (بتضل القديمة)
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final name = _name.text.trim();
    if (name.isEmpty) {
      _snack(context, 'يرجى إدخال اسمك');
      return;
    }
    if (_saving) return;
    setState(() => _saving = true);
    try {
      // الاسم بحساب Firebase، والباقي محلي لحد Firestore
      await AuthService.current.updateName(name);
    } on AuthFailure catch (e) {
      if (mounted) _snack(context, e.message);
    } catch (_) {
      // ما في خدمة تسجيل (مثلاً بالاختبارات): بنكمّل محلياً
    }
    guardianName.value = name;
    guardianPhone.value = _phone.text.trim();
    guardianRelationship.value = _relationship;
    if (!mounted) return;
    setState(() => _saving = false);
    _snack(context, 'تم تحديث الملف الشخصي');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return _Page(
      title: 'تعديل الملف الشخصي',
      action: TextButton(
        onPressed: _save,
        child: const Text('حفظ',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 8, AppSpacing.screen, 24),
        children: [
          // الصورة
          Center(
            child: GestureDetector(
              onTap: _pickGuardianPhoto,
              child: Stack(
                children: [
                  // نفس صورة ولي الأمر اللي بالـ Home والـ Profile
                  GuardianAvatar(
                    name: _name.text,
                    radius: 48,
                    backgroundColor: _iconBg,
                    letterStyle: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: _teal),
                  ),
                  if (_uploadingPhoto)
                    const Positioned.fill(
                      child: Center(child: CircularProgressIndicator(color: _teal)),
                    ),
                  const Positioned(
                    right: 0,
                    bottom: 0,
                    child: CircleAvatar(
                      radius: 15,
                      backgroundColor: _teal,
                      child: Icon(Icons.photo_camera_outlined,
                          size: 16, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text('تغيير الصورة', style: TextStyle(fontSize: 15)),
          ),
          const SizedBox(height: 28),
          _Field(label: 'الاسم الكامل', controller: _name),
          const SizedBox(height: 16),
          // الإيميل للعرض بس (تغييره بده تأكيد جديد)
          _Field(
              label: 'البريد الإلكتروني',
              controller: _email,
              readOnly: true,
              hint: 'بريد تسجيل الدخول'),
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('هذا بريد تسجيل الدخول ولا يمكن تغييره من هنا.',
                style: TextStyle(fontSize: 12, color: _grey)),
          ),
          const SizedBox(height: 16),
          _Field(
              label: 'رقم الهاتف',
              controller: _phone,
              hint: '+970 59 123 4567',
              keyboardType: TextInputType.phone),
          const SizedBox(height: 16),
          const Text('صلة القرابة بالطفل',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _relationship,
            icon: const Icon(Icons.keyboard_arrow_down),
            decoration: _inputDecoration(null),
            items: _relations
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) => setState(() => _relationship = v!),
          ),
          const SizedBox(height: 36),
          const _InfoBox(
            text:
                'تُستخدم هذه المعلومات لإدارة حساب ولي الأمر والتواصل مع فريق رعاية طفلك.',
          ),
        ],
      ),
    );
  }
}

// ===================================================================
// 6) نافذة "تم إرسال الطلب"
// ===================================================================

Future<void> showRequestSentDialog(BuildContext context, String requestNumber) {
  return showDialog(
    context: context,
    barrierColor: Colors.black26,
    builder: (ctx) => Dialog(
      backgroundColor: _bg,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: _iconBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: _teal),
            ),
            const SizedBox(height: 14),
            const Text('تم إرسال الطلب',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            const Text(
              'وصلتنا رسالتك. سيردّ فريق دعم عبّر خلال 24 ساعة.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.4),
            ),
            const SizedBox(height: 18),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: _cardBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('رقم الطلب',
                        style: TextStyle(fontSize: 14)),
                  ),
                  Text('#$requestNumber',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
