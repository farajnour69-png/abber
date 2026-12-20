import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/admin_accounts.dart';
import '../../services/admin_data.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/password_controller.dart';
import 'admin_shell.dart';
import 'admin_ui.dart';

// ===================================================================
// الأدمن 06 – حسابي: الملف الشخصي (06.1)، كلمة المرور (06.2)، فريق الإدارة
// (06.3 إضافة عضو، 06.4 تفاصيل عضو)، الأسعار والاشتراكات (06.5)، الإشعارات،
// وتأكيد تسجيل الخروج (06.6)
// ===================================================================

/// إشعارات الأدمن (users/{uid}.adminNotify)
const _notifyItems = [
  ('applications', 'طلبات انضمام جديدة', 'لما أخصائي يقدّم طلب انضمام', true),
  ('protection', 'طلبات حماية الطفل', 'إشعار فوري لأي طلب جديد أو عاجل', true),
  ('paymentFailed', 'فشل الدفع', 'لما تفشل دفعة ولي أمر أو أخصائي', true),
  ('trialEnding', 'انتهاء الفترة المجانية', 'قبل أسبوع من نهاية فترة أي أخصائي', true),
  ('weeklyEmail', 'ملخص أسبوعي بالإيميل', 'كل يوم أحد الساعة 9 الصبح', false),
];

/// صلاحيات كل دور بفريق الإدارة (نفس firestore.rules: isOwner / isSupervisor / isAdmin)
const adminPermissions = {
  'owner': ['كل الصلاحيات', 'إدارة الفريق والأدوار', 'الأسعار والاشتراكات', 'تأكيد إيصالات الاشتراك',
            'قبول الأخصائيين وحماية الطفل', 'تعطيل الحسابات'],
  'supervisor': ['قبول ورفض طلبات الانضمام', 'قرارات حماية الطفل', 'تعطيل حساب ولي أمر أو أخصائي',
                 'الرد على الدعم', 'عرض كل البيانات'],
  'support': ['عرض كل البيانات', 'الرد على طلبات الدعم'],
};

DocumentReference<Map<String, dynamic>> _me(String uid) => FirebaseFirestore.instance.collection('users').doc(uid);

class AdminAccountTab extends StatefulWidget {
  const AdminAccountTab({super.key, required this.ctx});
  final AdminContext ctx;
  @override
  State<AdminAccountTab> createState() => _AdminAccountTabState();
}

class _AdminAccountTabState extends State<AdminAccountTab> {
  Map<String, bool> _notify = {for (final n in _notifyItems) n.$1: n.$4};

  AdminContext get ctx => widget.ctx;

  @override
  void initState() {
    super.initState();
    _loadMe();
  }

  Future<void> _loadMe() async {
    try {
      final d = (await _me(ctx.uid).get()).data();
      if (!mounted || d == null) return;
      final n = (d['adminNotify'] as Map?) ?? const {};
      setState(() {
        _notify = {for (final i in _notifyItems) i.$1: n[i.$1] is bool ? n[i.$1] as bool : i.$4};
      });
    } catch (_) {
      // بلا اتصال / الاختبارات: الافتراضي
    }
  }

  void _toggle(String key, bool v) {
    setState(() => _notify[key] = v);
    _me(ctx.uid).update({'adminNotify.$key': v}).catchError((_) {
      if (mounted) aSnack(context, 'ما انحفظ التغيير. تأكد من الاتصال.');
    });
  }

  void _open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page)).then((_) {
        if (mounted) setState(() {});
      });

  Future<void> _signOut() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (s) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ATile(Icons.logout_rounded, tint: AppColors.errorLight, fg: AppColors.error, size: 56),
          const SizedBox(height: 12),
          const Text('تسجيل الخروج؟', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('رح ترجعي لشاشة الدخول، وبتقدري تدخلي من جديد بأي وقت.', textAlign: TextAlign.center, style: aSmall),
          const SizedBox(height: 20),
          // Figma 06.6: «تسجيل الخروج» أحمر Large و«إلغاء» Secondary، وبينهم 12
          AbberButton('تسجيل الخروج',
              buttonKey: const ValueKey('admin-logout-confirm'),
              color: AppColors.error,
              onTap: () => Navigator.pop(s, true)),
          const SizedBox(height: 12),
          AOutlineButton('إلغاء', onPressed: () => Navigator.pop(s, false)),
        ]),
      ),
    );
    if (ok == true) await ctx.signOut();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        const ATabTitle('حسابي'),
        Expanded(
          child: AdminBody(
            ctx: ctx,
            builder: (dir) {
              final team = dir.admins;
              final c = dir.config;
              return [
                ACard(
                  onTap: () => _open(AdminProfileScreen(ctx: ctx, role: ctx.adminRole)),
                  child: Row(children: [
                    ALetter(ctx.name, size: 56),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(ctx.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        Text('${adminRoleLabel(ctx.adminRole)} · ${ctx.email}', style: aSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ]),
                    ),
                    const Icon(Icons.chevron_left_rounded, color: aMuted),
                  ]),
                ),
                ACard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const ASectionHeader('فريق الإدارة',
                        icon: Icons.groups_outlined, subtitle: 'مين عنده صلاحية يدخل على لوحة الأدمن'),
                    ADivided([
                      for (final m in team)
                        ARow(
                          leading: ALetter(m.name, size: 40),
                          title: m.name.isEmpty ? m.email : m.name,
                          subtitle: '${adminRoleLabel(m.adminRole)} · ${m.email}',
                          trailing: m.uid == ctx.uid ? const APill('أنت') : null,
                          // تعديل الأعضاء لمدير النظام بس (القواعد كمان)
                          chevron: m.uid != ctx.uid && ctx.isOwner,
                          onTap: m.uid == ctx.uid || !ctx.isOwner
                              ? null
                              : () => _open(AdminMemberScreen(ctx: ctx, member: m)),
                        ),
                    ]),
                    if (ctx.isOwner) ...[
                      const SizedBox(height: 12),
                      // Figma 06: Secondary Small بعرض الكرت
                      AbberButton.secondary('إضافة عضو',
                          size: AbberButtonSize.small,
                          icon: Icons.add_rounded,
                          onTap: () => _open(AdminAddMemberScreen(ctx: ctx))),
                    ],
                  ]),
                ),
                ACard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ASectionHeader('حدود الأسعار والاشتراكات',
                        icon: Icons.payments_outlined,
                        subtitle: 'كل أخصائي بحدد أسعاره ضمن هالحدود، والأهالي بيدفعوله مباشرة. بعد الفترة المجانية، '
                            'الأخصائي بيدفع للتطبيق ${(c.commission * 100).round()}% من أرباحه الشهرية.'),
                    ADivided([
                      for (final (l, v) in [
                        ('الحد الأدنى لسعر الجلسة', '\$${c.sessionPriceMinUsd} / جلسة'),
                        ('الحد الأعلى لسعر الجلسة', '\$${c.sessionPriceMaxUsd} / جلسة'),
                        ('سعر الخطة الشهرية', 'يحدده الأخصائي'),
                        ('نسبة اشتراك الأخصائي', '${(c.commission * 100).round()}% من الأرباح'),
                        ('الفترة المجانية للأخصائي', '${c.freeTrialMonths} أشهر'),
                        ('طريقة الدفع', 'تحويل مباشر (إيصال)'),
                      ])
                        ARow(
                          leading: const SizedBox.shrink(),
                          title: l,
                          trailing: Text(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                          chevron: ctx.isOwner,
                          onTap: ctx.isOwner ? () => _open(AdminPricesScreen(ctx: ctx)) : null,
                        ),
                    ]),
                  ]),
                ),
                ACard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const ASectionHeader('الإشعارات', icon: Icons.notifications_none_rounded, subtitle: 'شو بدك يوصلك إشعار عنه'),
                    for (final n in _notifyItems)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _notify[n.$1] ?? n.$4,
                        onChanged: (v) => _toggle(n.$1, v),
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.secondary,
                        title: Text(n.$2, style: aBody),
                        subtitle: Text(n.$3, style: aSmall),
                      ),
                  ]),
                ),
                // Figma 06: زر Secondary Large أحمر
                AbberButton.secondary('تسجيل الخروج',
                    icon: Icons.logout_rounded, color: AppColors.error, onTap: _signOut),
              ];
            },
          ),
        ),
      ]);

}

// ----- 06.1 الملف الشخصي -----

class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({super.key, required this.ctx, required this.role});
  final AdminContext ctx;
  final String role;
  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends State<AdminProfileScreen> {
  late final _name = TextEditingController(text: widget.ctx.name);
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 2) return aSnack(context, 'اكتبي الاسم');
    setState(() => _busy = true);
    try {
      await widget.ctx.auth.updateName(name);
      await _me(widget.ctx.uid).update({'name': name});
      if (!mounted) return;
      aSnack(context, 'انحفظ الاسم');
      Navigator.pop(context);
    } catch (_) {
      if (mounted) aSnack(context, 'ما زبط. تأكد من الاتصال وحاول مرة تانية.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => APage(
        title: 'الملف الشخصي',
        bottom: APrimaryButton('حفظ التغييرات', busy: _busy, onPressed: _save),
        children: [
          Center(child: ALetter(_name.text.isEmpty ? widget.ctx.name : _name.text, size: 88)),
          ACard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('الاسم', style: TextStyle(fontSize: 13, color: aMuted)),
              const SizedBox(height: 6),
              TextField(
                controller: _name,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), isDense: true),
              ),
              const SizedBox(height: 12),
              AInfoRow('البريد الإلكتروني', widget.ctx.email, icon: Icons.mail_outline_rounded),
              AInfoRow('الدور', adminRoleLabel(widget.role), icon: Icons.admin_panel_settings_outlined),
              const Text('الدور بيتغيّر من مدير النظام بس.', style: aSmall),
            ]),
          ),
          ACard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const ASectionHeader('الأمان', icon: Icons.lock_outline_rounded),
              ARow(
                leading: const ATile(Icons.key_rounded, tint: AppColors.primaryLight, fg: aTeal, size: 36),
                title: 'تغيير كلمة المرور',
                chevron: true,
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => AdminChangePasswordScreen(auth: widget.ctx.auth))),
              ),
            ]),
          ),
        ],
      );
}

// ----- 06.2 تغيير كلمة المرور -----

class AdminChangePasswordScreen extends StatefulWidget {
  const AdminChangePasswordScreen({super.key, required this.auth, this.firstTime = false, this.onDone});
  final AuthService auth;

  /// أول دخول لعضو جديد (كلمة السر المؤقتة): ما في رجوع
  final bool firstTime;
  final VoidCallback? onDone;
  @override
  State<AdminChangePasswordScreen> createState() => _AdminChangePasswordScreenState();
}

class _AdminChangePasswordScreenState extends State<AdminChangePasswordScreen> {
  final _current = PasswordController();
  final _new = PasswordController();
  final _confirm = PasswordController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  List<(String, bool)> get _rules {
    final p = _new.text;
    return [
      ('8 خانات على الأقل', p.length >= 8),
      ('حرف كبير وحرف صغير', p.contains(RegExp('[A-Z]')) && p.contains(RegExp('[a-z]'))),
      ('رقم واحد على الأقل', p.contains(RegExp(r'\d'))),
      ('الكلمتين متطابقتين', p.isNotEmpty && p == _confirm.text),
    ];
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.reauthenticate(password: _current.text);
      await widget.auth.updatePassword(_new.text);
      final uid = widget.auth.currentUser?.uid;
      if (uid != null) await _me(uid).update({'mustChangePassword': false}).catchError((_) {});
      if (!mounted) return;
      aSnack(context, 'تغيّرت كلمة المرور');
      if (widget.onDone != null) {
        widget.onDone!();
      } else {
        Navigator.pop(context);
      }
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'ما زبط. تأكد من الاتصال وحاول مرة تانية.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String label, PasswordController c) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: PasswordTextField(
          controller: c,
          obscure: true,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: label, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final rules = _rules;
    final strength = rules.take(3).where((r) => r.$2).length;
    final ok = rules.every((r) => r.$2) && _current.text.isNotEmpty;
    final page = APage(
      title: 'تغيير كلمة المرور',
      bottom: APrimaryButton('حفظ كلمة المرور', busy: _busy, onPressed: ok ? _save : null),
      children: [
        if (widget.firstTime) const ANote('أهلًا بفريق عَبِّر! غيّري كلمة السر المؤقتة قبل ما تكمّلي.'),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _field(widget.firstTime ? 'كلمة السر المؤقتة' : 'كلمة المرور الحالية', _current),
            _field('كلمة المرور الجديدة', _new),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: strength / 3,
                minHeight: 6,
                color: [AppColors.error, AppColors.error, AppColors.warning, AppColors.success][strength],
                backgroundColor: AppColors.neutralLight,
              ),
            ),
            const SizedBox(height: 4),
            Text(['ضعيفة', 'ضعيفة', 'متوسطة', 'قوية'][strength], style: aSmall),
            const SizedBox(height: 12),
            _field('تأكيد كلمة المرور الجديدة', _confirm),
            for (final r in rules)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(children: [
                  Icon(r.$2 ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                      size: 18, color: r.$2 ? AppColors.success : aMuted),
                  const SizedBox(width: 8),
                  Text(r.$1, style: TextStyle(fontSize: 13, color: r.$2 ? aText : aMuted)),
                ]),
              ),
            if (_error != null) ...[const SizedBox(height: 8), Text(_error!, style: const TextStyle(color: AppColors.error))],
          ]),
        ),
      ],
    );
    return widget.firstTime ? PopScope(canPop: false, child: page) : page;
  }
}

// ----- 06.3 إضافة عضو -----

class AdminAddMemberScreen extends StatefulWidget {
  const AdminAddMemberScreen({super.key, required this.ctx});
  final AdminContext ctx;
  @override
  State<AdminAddMemberScreen> createState() => _AdminAddMemberScreenState();
}

class _AdminAddMemberScreenState extends State<AdminAddMemberScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  String _role = 'supervisor';
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  bool get _valid => _name.text.trim().length >= 2 && RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim());

  Future<void> _add() async {
    setState(() => _busy = true);
    final password = tempPassword();
    try {
      await createAccount(
        email: _email.text,
        name: _name.text,
        role: 'admin',
        password: password,
        extra: {'adminRole': _role, 'addedBy': widget.ctx.uid},
      );
      await widget.ctx.reload();
      if (!mounted) return;
      final login = 'عَبِّر · لوحة الإدارة\nالإيميل: ${_email.text.trim()}\nكلمة السر المؤقتة: $password';
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('انضاف العضو ✅'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('ابعتيله بيانات الدخول. بيدخل من نفس شاشة الدخول وبيغيّر كلمة السر بأول مرة:'),
            const SizedBox(height: 12),
            SelectableText(login, textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: login));
                aSnack(context, 'انتسخت بيانات الدخول');
              },
              child: const Text('نسخ'),
            ),
            TextButton(onPressed: () => Navigator.pop(d), child: const Text('تم')),
          ],
        ),
      );
      if (mounted) Navigator.pop(context);
    } on AccountExists {
      if (mounted) aSnack(context, 'في حساب من قبل على هالإيميل.');
    } catch (e) {
      debugPrint('[admin] add member failed: $e');
      if (mounted) aSnack(context, 'ما زبط. تأكد من الاتصال وحاول مرة تانية.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => APage(
        title: 'إضافة عضو',
        bottom: APrimaryButton('إضافة العضو', busy: _busy, onPressed: _valid ? _add : null),
        children: [
          ACard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(
                controller: _name,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(labelText: 'الاسم', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                    labelText: 'البريد الإلكتروني', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
              ),
            ]),
          ),
          ACard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('الدور', style: aTitle),
              RadioGroup<String>(
                groupValue: _role,
                onChanged: (v) => setState(() => _role = v ?? _role),
                child: Column(children: [
                  for (final e in adminRoles.entries)
                    RadioListTile<String>(
                      value: e.key,
                      contentPadding: EdgeInsets.zero,
                      activeColor: aTeal,
                      title: Text(e.value, style: aBody),
                      subtitle: Text(adminPermissions[e.key]!.join(' · '), style: aSmall),
                    ),
                ]),
              ),
            ]),
          ),
          const ANote('بيوصل للعضو حساب بكلمة سر مؤقتة تبعتيها إله، وبيغيّرها بأول دخول.'),
        ],
      );
}

// ----- 06.4 تفاصيل عضو الفريق -----

class AdminMemberScreen extends StatefulWidget {
  const AdminMemberScreen({super.key, required this.ctx, required this.member});
  final AdminContext ctx;
  final AdminUserRow member;
  @override
  State<AdminMemberScreen> createState() => _AdminMemberScreenState();
}

class _AdminMemberScreenState extends State<AdminMemberScreen> {
  late String _role = widget.member.adminRole;
  late final String _saved = widget.member.adminRole;
  bool _busy = false;

  Future<void> _save() async {
    setState(() => _busy = true);
    try {
      await _me(widget.member.uid).update({'adminRole': _role});
      await widget.ctx.reload();
      if (!mounted) return;
      aSnack(context, 'انحفظ الدور');
      Navigator.pop(context);
    } catch (_) {
      if (mounted) aSnack(context, 'ما زبط. تأكد من الاتصال وحاول مرة تانية.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('إزالة العضو؟'),
        content: Text('${widget.member.name} ما رح يقدر يدخل على لوحة الأدمن بعد هيك.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
          TextButton(
              onPressed: () => Navigator.pop(d, true),
              child: const Text('إزالة', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await UsersData.setDisabled(widget.member.uid, true);
      await widget.ctx.reload();
      if (!mounted) return;
      aSnack(context, 'انشال العضو من الفريق');
      Navigator.pop(context);
    } catch (_) {
      if (mounted) aSnack(context, 'ما زبط. تأكد من الاتصال وحاول مرة تانية.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.member;
    return APage(
      title: 'تفاصيل العضو',
      bottom: Column(children: [
        APrimaryButton('حفظ التغييرات', busy: _busy, onPressed: _role == _saved ? null : _save),
        const SizedBox(height: 16),
        ADangerText('إزالة من الفريق', onPressed: _busy ? null : _remove),
      ]),
      children: [
        ACard(
          child: Column(children: [
            ALetter(m.name, size: 72),
            const SizedBox(height: 8),
            Text(m.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            Text(m.email, style: aSmall),
            const SizedBox(height: 8),
            AInfoRow('الدور الحالي', adminRoleLabel(_saved)),
            AInfoRow('الحالة', m.disabled ? 'موقوف' : 'فعّال'),
            AInfoRow('انضم', aDate(m.createdAt)),
          ]),
        ),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('تغيير الدور', style: aTitle),
            ASegments(
              labels: adminRoles.values.toList(),
              index: adminRoles.keys.toList().indexOf(_role).clamp(0, 2),
              onChanged: (i) => setState(() => _role = adminRoles.keys.elementAt(i)),
            ),
            const SizedBox(height: 12),
            const Text('الصلاحيات', style: TextStyle(fontSize: 13, color: aMuted)),
            for (final p in adminPermissions[_role]!)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.success),
                  const SizedBox(width: 8),
                  Text(p, style: const TextStyle(fontSize: 13)),
                ]),
              ),
          ]),
        ),
      ],
    );
  }
}

// ----- 06.5 الأسعار والاشتراكات -----

class AdminPricesScreen extends StatefulWidget {
  const AdminPricesScreen({super.key, required this.ctx});
  final AdminContext ctx;
  @override
  State<AdminPricesScreen> createState() => _AdminPricesScreenState();
}

class _AdminPricesScreenState extends State<AdminPricesScreen> {
  late AppConfig _c = widget.ctx.dir?.config ?? const AppConfig();
  bool _busy = false;

  Future<void> _save() async {
    if (_c.sessionPriceMinUsd >= _c.sessionPriceMaxUsd) {
      return aSnack(context, 'الحد الأدنى لازم يكون أقل من الحد الأعلى');
    }
    setState(() => _busy = true);
    try {
      await ConfigData.save(_c, adminUid: widget.ctx.uid);
      await widget.ctx.reload();
      if (!mounted) return;
      aSnack(context, 'انحفظت الأسعار');
      Navigator.pop(context);
    } catch (_) {
      if (mounted) aSnack(context, 'ما زبط. تأكد من الاتصال وحاول مرة تانية.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _stepper(String label, String value, VoidCallback? minus, VoidCallback? plus) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Expanded(child: Text(label, style: aBody)),
          IconButton.outlined(tooltip: 'إنقاص', onPressed: minus, icon: const Icon(Icons.remove_rounded, size: 18)),
          SizedBox(width: 72, child: Text(value, textAlign: TextAlign.center, style: aTitle)),
          IconButton.outlined(tooltip: 'زيادة', onPressed: plus, icon: const Icon(Icons.add_rounded, size: 18)),
        ]),
      );

  AppConfig _with({int? min, int? max, double? commission, int? months}) => AppConfig(
        sessionPriceMinUsd: min ?? _c.sessionPriceMinUsd,
        sessionPriceMaxUsd: max ?? _c.sessionPriceMaxUsd,
        commission: commission ?? _c.commission,
        freeTrialMonths: months ?? _c.freeTrialMonths,
      );

  @override
  Widget build(BuildContext context) {
    final pct = (_c.commission * 100).round();
    return APage(
      title: 'الأسعار والاشتراكات',
      bottom: APrimaryButton('حفظ التغييرات', busy: _busy, onPressed: _save),
      children: [
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const ASectionHeader('سعر الجلسة', subtitle: 'كل أخصائي بيحدد سعره ضمن هالحدود'),
            _stepper('الحد الأدنى', '\$${_c.sessionPriceMinUsd}',
                _c.sessionPriceMinUsd > 1 ? () => setState(() => _c = _with(min: _c.sessionPriceMinUsd - 1)) : null,
                () => setState(() => _c = _with(min: _c.sessionPriceMinUsd + 1))),
            _stepper('الحد الأعلى', '\$${_c.sessionPriceMaxUsd}',
                _c.sessionPriceMaxUsd > 2 ? () => setState(() => _c = _with(max: _c.sessionPriceMaxUsd - 1)) : null,
                () => setState(() => _c = _with(max: _c.sessionPriceMaxUsd + 1))),
            const AInfoRow('سعر الخطة الشهرية', 'يحدده الأخصائي'),
          ]),
        ),
        ACard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const ASectionHeader('اشتراك الأخصائي', subtitle: 'نسبة من أرباحه الشهرية بعد الفترة المجانية'),
            _stepper('النسبة', '$pct%', pct > 0 ? () => setState(() => _c = _with(commission: (pct - 1) / 100)) : null,
                pct < 50 ? () => setState(() => _c = _with(commission: (pct + 1) / 100)) : null),
            _stepper('الفترة المجانية', '${_c.freeTrialMonths} أشهر',
                _c.freeTrialMonths > 0 ? () => setState(() => _c = _with(months: _c.freeTrialMonths - 1)) : null,
                _c.freeTrialMonths < 24 ? () => setState(() => _c = _with(months: _c.freeTrialMonths + 1)) : null),
          ]),
        ),
        const ANote('التغيير بيمشي على الأخصائيين الجداد والفواتير الجاية، مش على اللي انبعت قبل.'),
      ],
    );
  }
}
