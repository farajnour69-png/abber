import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/main_shell.dart';
import 'screens/sign_in_screen.dart';
import 'screens/sign_up_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/therapist/therapist_shell.dart';
import 'screens/therapist_portal_screens.dart' show therapistSignInRoute;
import 'screens/admin/admin_account.dart' show AdminChangePasswordScreen;
import 'screens/admin/admin_shell.dart';
import 'models/app_user.dart';
import 'models/therapist.dart';
import 'screens/verify_email_screen.dart';
import 'services/account_data.dart';
import 'services/auth_service.dart';
import 'services/connectivity.dart';
import 'services/firestore_sync.dart' show BookingSync;
import 'services/progress_sync.dart' show ProgressSync;
import 'services/children_store.dart' show childrenSyncError;
import 'services/photo_storage.dart' show initPhotoStorage;
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // الإعدادات بتيجي من android/app/google-services.json (أندرويد بس حالياً)
  await Firebase.initializeApp();
  // صور الحسابات على Supabase Storage (الدخول من Firebase)
  await initPhotoStorage();
  await loadDarkMode();
  await loadTherapistSetup();
  // الخروج: بنوقف الاستماع على Firestore قبل ما يروح التوكن
  AuthService.beforeSignOut = () async {
    await BookingSync.stopSync();
    ProgressSync.stop();
  };
  // أخطاء الحفظ بالخلفية (أطفال، صور) بتطلع رسالة بأي شاشة
  childrenSyncError.addListener(() {
    final m = childrenSyncError.value;
    if (m == null) return;
    appMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 6)));
  });
  runApp(AbberApp(auth: FirebaseAuthService()));
  startConnectivityWatch();
}

/// رسائل من خارج الشاشات (حفظ بالخلفية فشل...)
final appMessengerKey = GlobalKey<ScaffoldMessengerState>();

class AbberApp extends StatelessWidget {
  const AbberApp({super.key, required this.auth});

  final AuthService auth;

  @override
  Widget build(BuildContext context) {
    AuthService.current = auth;
    // مستخدم داخل من قبل ← بنقرأ ملفه (users/{uid}) وبنوجّه حسب الدور
    final Widget home = auth.currentUser == null ? _welcome(auth) : _AccountGate(auth: auth);

    // تبديل الوضع الليلي بيبني الواجهة كلها من جديد (key جديد)، عشان كل الألوان
    // تنقرا من الأول. بعدها MainShell بيرجّع المستخدم على Settings.
    return ValueListenableBuilder<bool>(
      valueListenable: darkModeSetting,
      builder: (context, dark, _) {
        appDarkMode = dark;
        return MaterialApp(
          key: ValueKey('theme-$dark'),
          scaffoldMessengerKey: appMessengerKey,
          title: 'عبّر',
          debugShowCheckedModeBanner: false,
          // التطبيق بالعربي: كل الشاشات من اليمين لليسار
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          scrollBehavior: const _NoStretchScrollBehavior(),
          theme: buildAppTheme(),
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: appOverlayStyle,
            child: ColoredBox(color: AppColors.background, child: child),
          ),
          home: home,
        );
      },
    );
  }
}

/// أول ما يفتح التطبيق ومستخدم داخل: بنقرأ ملفه من Firestore وبنوجّهه حسب
/// الدور (أخصائي ← بوابة الأخصائي، ولي أمر أو أدمن ← البيت).
/// إذا ما قدرنا نقرأ (مثلاً ما في إنترنت ولا نسخة محفوظة) بنكمّل كولي أمر.
class _AccountGate extends StatelessWidget {
  const _AccountGate({required this.auth});
  final AuthService auth;

  Future<AppUser?> _load() async {
    final cached = auth.profile;
    if (cached != null) return cached;
    try {
      return await auth.loadProfile();
    } on AuthFailure {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<AppUser?>(
        future: _load(),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Scaffold(
              backgroundColor: AppColors.background,
              body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
            );
          }
          final user = auth.currentUser;
          if (user == null) return _welcome(auth);
          // أخصائي: بالدور، ومؤقتًا كمان من قائمة الأخصائيين (therapistByEmail).
          // إذا لسا ما خلّص أول دخول ← يدخل من جديد عشان يكمّل الإعداد.
          final therapist = therapistForAccount(user.email, snap.data);
          if (therapist != null) {
            if (therapist.needsPasswordSetup || therapist.planIsDraft || therapist.profileIsDraft) {
              return _welcome(auth);
            }
            return TherapistShell(
              auth: auth,
              therapist: therapist,
              // الخروج ← دخول الأخصائي (والرجوع منها لشاشة البداية)
              onSignedOut: () {
                final nav = Navigator.of(context);
                nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => _welcome(auth)), (_) => false);
                nav.push(therapistSignInRoute(auth));
              },
            );
          }
          // الأدمن ← شاشاته (بنفس التطبيق)
          if (snap.data?.isAdmin == true) return _admin(auth);
          // ولي أمر: إيميله لازم يكون مؤكَّد
          return user.emailVerified ? _home(auth) : _welcome(auth);
        },
      );
}

/// أندرويد بيمطّ المحتوى (stretch) لما السكرول يوصل لآخره وتضلي ساحبة.
/// هون بنلغي هالتأثير بكل التطبيق، فالسكرول بيوقف عند الآخر بدون مطّ.
class _NoStretchScrollBehavior extends MaterialScrollBehavior {
  const _NoStretchScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) =>
      child;
}

Widget _welcome(AuthService auth) => Builder(
      // Builder عشان الـ context يكون تحت الـ Navigator
      builder: (context) => SplashScreen(
        onSignIn: () => Navigator.push(context, _signInRoute(auth)),
        onSignUp: () => Navigator.push(context, _signUpRoute(auth)),
      ),
    );

/// تطبيق الأدمن (Figma: الأدمن 01–06). عضو جديد بكلمة سر مؤقتة ← بيغيّرها أول
Widget _admin(AuthService auth) => Builder(
      builder: (context) {
        void out() => Navigator.pushAndRemoveUntil(context, _signInRoute(auth), (_) => false);
        if (auth.profile?.mustChangePassword == true) {
          return AdminChangePasswordScreen(
            auth: auth,
            firstTime: true,
            onDone: () => Navigator.pushAndRemoveUntil(
                context, MaterialPageRoute(builder: (_) => AdminShell(auth: auth, onSignedOut: out)), (_) => false),
          );
        }
        return AdminShell(auth: auth, onSignedOut: out);
      },
    );

Widget _home(AuthService auth) => Builder(
      builder: (context) {
        // الأدمن داخل من شاشة الدخول ← شاشاته
        if (auth.profile?.isAdmin == true) return _admin(auth);
        // كل حساب بيبلّش فاضي (إلا مع --dart-define=DEMO=true)
        final user = auth.currentUser;
        applyAccountMode(user?.email, uid: (user?.uid.isEmpty ?? true) ? null : user!.uid);
        final name = auth.currentUser?.name?.trim() ?? '';
        return MainShell(
          parentName: name,
          email: auth.currentUser?.email ?? '',
          onSignOut: () => _signOut(context, auth),
          onForgotPassword: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ForgotPasswordScreen(auth: auth),
            ),
          ),
        );
      },
    );

Future<void> _signOut(BuildContext context, AuthService auth) async {
  try {
    await auth.signOut();
    // الحساب الجاي بيبلّش من جديد (ما بيشوف أطفال الحساب اللي قبله)
    clearAccount();
  } on AuthFailure catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
    return;
  }
  if (!context.mounted) return;
  // بعد الخروج عشاشة SignIn مباشرة. السبلاش بس لما ينفتح التطبيق.
  Navigator.pushAndRemoveUntil(context, _signInRoute(auth), (_) => false);
}

/// بعد الدخول أو التأكيد: الشاشة الرئيسية بتصير لحالها بالـ stack،
/// عشان زر الرجوع ما يرجّع لشاشات التسجيل.
void _goHome(BuildContext context, AuthService auth) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => _home(auth)),
    (_) => false,
  );
}

/// بعد نجاح الدخول (بالإيميل أو بجوجل)
void _afterSignIn(BuildContext context, AuthService auth) {
  final user = auth.currentUser;
  // الأدمن: حسابه بينعمل من الفريق (ما في تأكيد إيميل)
  if (user != null && !user.emailVerified && auth.profile?.isAdmin != true) {
    // الحساب موجود بس الإيميل لسا مش مؤكَّد
    Navigator.push(context, _verifyEmailRoute(auth, user.email));
  } else {
    _goHome(context, auth);
  }
}

// التنقل بين SignIn و Signup بيكون pushReplacement عشان الشاشات ما تتراكم
// فوق بعض، وكل route بيعطي شاشته الـ callback تبعها مهما تكرر التنقل.
Route<void> _signInRoute(AuthService auth) => MaterialPageRoute(
      builder: (ctx) => SignInScreen(
        auth: auth,
        onCreateAccount: () =>
            Navigator.pushReplacement(ctx, _signUpRoute(auth)),
        onForgotPassword: () => Navigator.push(
          ctx,
          MaterialPageRoute(builder: (_) => ForgotPasswordScreen(auth: auth)),
        ),
        onSignedIn: () => _afterSignIn(ctx, auth),
      ),
    );

Route<void> _signUpRoute(AuthService auth) => MaterialPageRoute(
      builder: (ctx) => SignUpScreen(
        auth: auth,
        onLogIn: () => Navigator.pushReplacement(ctx, _signInRoute(auth)),
        onSignedUp: (email) =>
            Navigator.push(ctx, _verifyEmailRoute(auth, email)),
        onSignedIn: () => _afterSignIn(ctx, auth),
      ),
    );

// التأكيد برابط عالإيميل (اللي بيبعته Firebase).
Route<void> _verifyEmailRoute(AuthService auth, String email) =>
    MaterialPageRoute(
      builder: (ctx) => VerifyEmailScreen(
        auth: auth,
        email: email,
        onVerified: () => _goHome(ctx, auth),
      ),
    );
