import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'admin_theme.dart';
import 'admin_widgets.dart';
import 'firebase_web_options.dart';
import '../services/admin_data.dart' show ApplicationsData, BillingData, ProtectionData;
import 'screens/applications_screen.dart';
import 'screens/invoices_screen.dart';
import 'screens/overview_screen.dart';
import 'screens/protection_screen.dart';

// ===================================================================
// لوحة إدارة عبّر (Flutter Web من نفس المشروع، على Firebase Hosting)
//   تشغيل:  flutter run -d chrome -t lib/admin/main_admin.dart
//   بناء:   flutter build web -t lib/admin/main_admin.dart
// الدخول بحساب Firebase دوره admin (users/{uid}.role == 'admin') بس.
// البيانات والقواعد: services/admin_data.dart و firestore.rules.
// ===================================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (adminFirebaseConfigured) await Firebase.initializeApp(options: adminFirebaseOptions);
  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'عبّر · لوحة الأدمن',
        debugShowCheckedModeBanner: false,
        theme: adminTheme(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: adminFirebaseConfigured ? const _AuthGate() : const _NotConfigured(),
      );
}

class _NotConfigured extends StatelessWidget {
  const _NotConfigured();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SizedBox(
            width: 520,
            child: AdminPanel(
              child: Text(
                'لازم تنعبّى إعدادات Firebase للويب بملف lib/admin/firebase_web_options.dart '
                '(من Firebase Console ← Project settings ← Add app ← Web).',
                style: AdminText.body14,
              ),
            ),
          ),
        ),
      );
}

/// مين داخل؟ أدمن ← اللوحة، غير هيك ← تسجيل الدخول
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snap) {
          final user = snap.data;
          if (snap.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator(color: AdminColors.primary)));
          }
          if (user == null || user.isAnonymous) return const _AdminLogin();
          return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            future: FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
            builder: (context, p) {
              if (!p.hasData && !p.hasError) {
                return const Scaffold(body: Center(child: CircularProgressIndicator(color: AdminColors.primary)));
              }
              final d = p.data?.data();
              if (d?['role'] != 'admin') return const _AdminLogin(notAdmin: true);
              return AdminShell(adminName: d?['name'] as String? ?? user.displayName ?? '');
            },
          );
        },
      );
}

class _AdminLogin extends StatefulWidget {
  const _AdminLogin({this.notAdmin = false});
  final bool notAdmin;

  @override
  State<_AdminLogin> createState() => _AdminLoginState();
}

class _AdminLoginState extends State<_AdminLogin> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.notAdmin) {
      _error = 'هالحساب مش أدمن.';
      FirebaseAuth.instance.signOut();
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: _email.text.trim(), password: _password.text);
    } on FirebaseAuthException {
      setState(() => _error = 'الإيميل أو كلمة السر غلط.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// الدخول بحساب جوجل (نافذة منبثقة). بعدها نفس الفحص: role == 'admin'
  Future<void> _signInWithGoogle() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'}));
    } on FirebaseAuthException catch (e) {
      // سكّر النافذة بدون ما يختار حساب ← ما في رسالة
      if (e.code != 'popup-closed-by-user' && e.code != 'cancelled-popup-request') {
        setState(() => _error = e.code == 'popup-blocked'
            ? 'المتصفح منع النافذة المنبثقة. اسمح بالنوافذ المنبثقة لهالموقع وحاول مرة كمان.'
            : 'تعذّر الدخول بجوجل (${e.code}).');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _field(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: AdminText.body14.copyWith(color: AdminColors.textMuted),
        filled: true,
        fillColor: AdminColors.subtle,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AdminRadius.md), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AdminRadius.md),
            borderSide: const BorderSide(color: AdminColors.primary)),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SizedBox(
            width: 400,
            child: AdminPanel(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: AdminLogo(size: 72)),
                  const SizedBox(height: 8),
                  Text('عبّر', textAlign: TextAlign.center, style: AdminText.title22.copyWith(color: AdminColors.primary)),
                  Text('لوحة الأدمن', textAlign: TextAlign.center, style: AdminText.body13),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _email,
                    textDirection: TextDirection.ltr,
                    keyboardType: TextInputType.emailAddress,
                    style: AdminText.body14.copyWith(color: AdminColors.text),
                    decoration: _field('الإيميل'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    textDirection: TextDirection.ltr,
                    onSubmitted: (_) => _signIn(),
                    style: AdminText.body14.copyWith(color: AdminColors.text),
                    decoration: _field('كلمة السر'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: AdminText.body13.copyWith(color: AdminColors.errorStrong)),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _busy ? null : _signIn,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdminColors.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AdminRadius.md)),
                      ),
                      child: Text(_busy ? 'جارٍ الدخول…' : 'دخول',
                          style: AdminText.label14Bold.copyWith(color: AdminColors.onBrand)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Expanded(child: Divider(color: AdminColors.border)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text('أو', style: AdminText.caption11),
                      ),
                      const Expanded(child: Divider(color: AdminColors.border)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _signInWithGoogle,
                      icon: Text('G', style: AdminText.title18.copyWith(color: AdminColors.text)),
                      label: Text('الدخول بحساب جوجل', style: AdminText.label14Bold),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AdminColors.border),
                        backgroundColor: AdminColors.subtle,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AdminRadius.md)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

/// القائمة الجانبية + القسم المختار
class AdminShell extends StatefulWidget {
  const AdminShell({super.key, required this.adminName});
  final String adminName;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _section = 0;
  bool _settings = false;

  Widget _body() {
    if (_settings) return _Soon(title: 'الإعدادات', adminName: widget.adminName);
    return switch (_section) {
      0 => AdminOverviewScreen(
          adminName: widget.adminName,
          openSection: (i) => setState(() => _section = i),
        ),
      4 => AdminApplicationsScreen(adminName: widget.adminName),
      5 => AdminProtectionScreen(adminName: widget.adminName),
      6 => AdminInvoicesScreen(adminName: widget.adminName),
      final i => _Soon(title: adminNav[i].label, adminName: widget.adminName),
    };
  }

  // العدّادات الحمراء بالقائمة: طلبات انضمام جديدة، طلبات حماية مفتوحة، إيصالات للمراجعة
  late final _newApplications = ApplicationsData.applications
      .where('status', isEqualTo: 'RECEIVED')
      .snapshots()
      .map((q) => q.size);
  late final _openProtection =
      ProtectionData.requests.where('status', isEqualTo: 'REVIEW').snapshots().map((q) => q.size);
  late final _invoicesToReview =
      BillingData.invoices.where('status', isEqualTo: 'UNDER_REVIEW').snapshots().map((q) => q.size);

  Widget _counts(Widget Function(Map<int, int>) builder) => StreamBuilder<int>(
        stream: _newApplications,
        builder: (_, a) => StreamBuilder<int>(
          stream: _openProtection,
          builder: (_, p) => StreamBuilder<int>(
            stream: _invoicesToReview,
            builder: (_, i) => builder({4: a.data ?? 0, 5: p.data ?? 0, 6: i.data ?? 0}),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Row(
          children: [
            _counts((counts) => AdminSidebar(
              counts: counts,
              selected: _section,
              settingsSelected: _settings,
              onSelect: (i) => setState(() {
                _section = i;
                _settings = false;
              }),
              onSettings: () => setState(() => _settings = true),
              onSignOut: () => FirebaseAuth.instance.signOut(),
            )),
            Expanded(child: _body()),
          ],
        ),
      );
}

/// قسم لسا ما انبنى (المرحلة الجاية)
class _Soon extends StatelessWidget {
  const _Soon({required this.title, required this.adminName});
  final String title, adminName;

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(32),
        children: [
          AdminHeader(title: title, subtitle: 'هالقسم قيد البناء', adminName: adminName),
          const SizedBox(height: 24),
          AdminPanel(child: Text('بنبنيه بالمرحلة الجاية حسب تصميم الفيجما.', style: AdminText.body14)),
        ],
      );
}
