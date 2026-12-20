import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart' show SvgPicture;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/demo.dart';
import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/widgets/abber_chip.dart';
import 'package:flutter_application_1/screens/sessions_screen.dart';
import 'package:flutter_application_1/models/guardian_profile.dart';
import 'package:flutter_application_1/screens/video_session_screen.dart';
import 'package:flutter_application_1/screens/privacy_security_screen.dart';
import 'package:flutter_application_1/screens/delete_account_screen.dart';
import 'package:flutter_application_1/screens/report_details_screens.dart';
import 'package:flutter_application_1/screens/lesson_player_screen.dart';
import 'package:flutter_application_1/screens/edit_child_screen.dart';
import 'package:flutter_application_1/models/notifications.dart';
import 'package:flutter_application_1/models/guardian_course.dart';
import 'package:flutter_application_1/screens/learn_screen.dart';
import 'package:flutter_application_1/screens/payment_history_screen.dart';
import 'package:flutter_application_1/widgets/sign_clip_player.dart'
    show SignEpisodePlayer;
import 'package:flutter_application_1/widgets/face_camera.dart'
    show debugFakeFaceCamera;
import 'package:flutter_application_1/widgets/feeling_mascot.dart';
import 'package:flutter_application_1/services/face_id.dart';
import 'package:flutter_application_1/screens/session_screens.dart';
import 'package:flutter_application_1/screens/child_mode/kid_games.dart';
import 'package:flutter_application_1/services/account_data.dart';
import 'package:flutter_application_1/services/child_mode_store.dart';

import 'dart:convert' show jsonDecode;

import 'package:flutter_application_1/screens/change_password_screen.dart';
import 'package:flutter_application_1/screens/add_child_screens.dart';
import 'package:flutter_application_1/screens/child_mode_setup_screens.dart';
import 'package:flutter_application_1/screens/child_switcher_sheet.dart';
import 'package:flutter_application_1/screens/my_children_screen.dart';
import 'package:flutter_application_1/screens/notifications_screen.dart';
import 'package:flutter_application_1/screens/forgot_password_screen.dart';
import 'package:flutter_application_1/screens/guardian_home_screen.dart';
import 'package:flutter_application_1/screens/level_check_screens.dart';
import 'package:flutter_application_1/models/care_plan_data.dart';
import 'package:flutter_application_1/models/chat_filter.dart';
import 'package:flutter_application_1/models/child_progress.dart';
import 'package:flutter_application_1/models/sign_clips.dart' show signClipFor;
import 'package:flutter_application_1/services/sign_matcher.dart';
import 'package:flutter_application_1/services/hand_tracker.dart'
    show SignReferences;
import 'package:flutter_application_1/models/therapist_workspace.dart'
    show childChatAllowed, therapistChatList;

import 'dart:math' show sin, cos, max;

import 'package:flutter_application_1/screens/child_mode/sign_item_view.dart'
    show signKey, wordSignKey;
import 'package:flutter_application_1/screens/care_plan_screens.dart';
import 'package:flutter_application_1/models/helper_chat.dart';
import 'package:flutter_application_1/screens/child_mode/coloring_game.dart';
import 'package:flutter_application_1/screens/child_mode/kid_stories.dart'
    show kidGames, GamesScreen;
import 'package:flutter_application_1/screens/child_mode/kid_tabs.dart';
import 'package:flutter_application_1/models/therapist.dart';
import 'package:flutter_application_1/screens/child_mode/child_face_login_screen.dart';
import 'package:flutter_application_1/screens/child_mode/child_journey_screen.dart';
import 'package:flutter_application_1/screens/child_mode/lesson_screen.dart';
import 'package:flutter_application_1/screens/child_mode/sleep_screen.dart';
import 'package:flutter_application_1/screens/child_mode/rewards_tab.dart'
    show RewardsTab;
import 'package:flutter_application_1/screens/child_mode/kid_tips.dart';
import 'package:flutter_application_1/screens/child_mode/kid_widgets.dart'
    show GuardianLock, helperOf;
import 'package:flutter_application_1/screens/therapist/therapist_details.dart';
import 'package:flutter_application_1/screens/therapist/therapist_shell.dart';
import 'package:flutter_application_1/screens/therapist/therapist_subscription_screen.dart';
import 'package:flutter_application_1/models/therapist_subscription.dart';
import 'package:flutter_application_1/widgets/sign_keyboard.dart';
import 'package:flutter_application_1/models/therapist_workspace.dart'
    show
        FlagKind,
        TherapistChild,
        aacTiles,
        addAacTile,
        addGoal,
        applyWorkspace,
        saveSessionNote,
        sessionNotes,
        toggleGoal,
        workspaceToMap,
        attentionFlags,
        childWithProgress,
        flagKey,
        flagsFromProgress,
        reviewedFlagKeys,
        requestsFor,
        resetTherapistWorkspace,
        seedDemoTherapistRequests,
        sessionGoals,
        therapistChildren,
        therapistNotes;
import 'package:flutter_application_1/screens/link_therapist_screens.dart';
import 'package:flutter_application_1/widgets/video_note.dart';
import 'package:flutter_application_1/screens/payment_receipt_screens.dart';
import 'package:flutter_application_1/models/payout_methods.dart';
import 'package:flutter_application_1/services/admin_directory.dart';
import 'package:flutter_application_1/screens/admin/admin_shell.dart';
import 'package:flutter_application_1/screens/admin/admin_reports.dart';
import 'package:flutter_application_1/services/admin_data.dart'
    show
        AdminUserRow,
        AppConfig,
        BookingPayment,
        PaymentKind,
        PaymentsData,
        TherapistBilling,
        monthKey,
        shortReviewerName;
import 'package:flutter_application_1/screens/therapist/payout_methods_screen.dart';
import 'package:flutter_application_1/screens/therapist/therapist_earnings.dart'
    show therapistLedger, EarningTxn;
import 'package:flutter_application_1/models/protection_request.dart';
import 'package:flutter_application_1/screens/therapist/child_protection_screens.dart';
import 'package:flutter_application_1/screens/therapist/therapist_report_screens.dart';
import 'package:flutter_application_1/screens/therapist/therapist_notifications.dart';
import 'package:flutter_application_1/screens/therapist/therapist_video_call.dart';
import 'package:flutter_application_1/screens/therapist/therapist_join_screens.dart';
import 'package:flutter_application_1/screens/therapist_portal_screens.dart'
    show
        TherapistPlanSetupScreen,
        TherapistProfileSetupScreen,
        TherapistSignInScreen;
import 'package:flutter_application_1/models/therapist_reports.dart';
import 'package:flutter_application_1/models/weekly_reports.dart'
    show weeklyReports;
import 'package:flutter_application_1/screens/browse_therapists_screen.dart';
import 'package:flutter_application_1/widgets/care_plan_status.dart';
import 'package:flutter_application_1/screens/therapist_profile_screen.dart';
import 'package:flutter_application_1/screens/main_shell.dart';
import 'package:flutter_application_1/screens/messages_screen.dart';
import 'package:flutter_application_1/screens/profile_screen.dart';
import 'package:flutter_application_1/screens/settings_screens.dart';
import 'package:flutter_application_1/screens/sign_in_screen.dart';
import 'package:flutter_application_1/screens/sign_up_screen.dart';
import 'package:flutter_application_1/screens/terms_screen.dart';
import 'package:flutter_application_1/screens/verify_email_screen.dart';
import 'package:flutter_application_1/services/auth_service.dart';
import 'package:flutter_application_1/models/app_user.dart';
import 'package:flutter_application_1/services/children_store.dart';
import 'package:flutter_application_1/theme/app_colors.dart';
import 'package:flutter_application_1/theme/app_theme.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_application_1/widgets/auth_widgets.dart';
import 'package:flutter_application_1/widgets/guardian_avatar.dart';
import 'package:flutter_application_1/widgets/abber_mascot.dart';
import 'package:flutter_application_1/widgets/mascot_image.dart';
import 'package:flutter_application_1/widgets/mascot_view.dart';
import 'package:flutter_application_1/widgets/screen_header.dart';
import 'package:flutter_application_1/widgets/sign_video_player.dart';

/// نسخة وهمية من خدمة التسجيل (بدون Firebase) بتقلّد سلوكه الأساسي
class FakeAuthService implements AuthService {
  final Map<String, ({String name, String password})> accounts = {};
  final Set<String> verifiedEmails = {};
  final List<String> resetEmails = [];
  int verificationEmailsSent = 0;
  String? _signedInEmail;

  /// أدوار الحسابات (زي users/{uid}.role بـ Firestore). الافتراضي ولي أمر.
  final Map<String, UserRole> roles = {};

  /// كم مرة انقرا ملف المستخدم
  int profileLoads = 0;

  @override
  AppUser? get profile {
    final email = _signedInEmail;
    if (email == null) return null;
    return AppUser(
      uid: 'uid-$email',
      email: email,
      name: accounts[email]?.name ?? '',
      role: roles[email] ?? UserRole.guardian,
    );
  }

  @override
  Future<AppUser?> loadProfile() async {
    profileLoads++;
    return profile;
  }

  @override
  AuthUser? get currentUser {
    final email = _signedInEmail;
    if (email == null) return null;
    return AuthUser(
      uid: 'uid-$email',
      email: email,
      emailVerified: verifiedEmails.contains(email),
      name: accounts[email]?.name,
      hasPassword: (accounts[email]?.password ?? '').isNotEmpty,
    );
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (accounts[email]?.password != password) {
      throw const AuthFailure('البريد الإلكتروني أو كلمة المرور غير صحيحة.');
    }
    _signedInEmail = email;
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    if (accounts.containsKey(email)) {
      throw const AuthFailure('يوجد حساب مسجّل بهذا البريد الإلكتروني.');
    }
    accounts[email] = (name: name, password: password);
    _signedInEmail = email;
  }

  /// الحساب اللي "بيختاره" المستخدم بنافذة جوجل؛ null = سكّر النافذة
  ({String name, String email})? googleAccount;

  @override
  Future<bool> signInWithGoogle() async {
    final account = googleAccount;
    if (account == null) return false;
    accounts.putIfAbsent(
      account.email,
      () => (name: account.name, password: ''),
    );
    // حسابات جوجل إيميلها مؤكَّد دايماً
    verifiedEmails.add(account.email);
    _signedInEmail = account.email;
    return true;
  }

  @override
  Future<void> sendPasswordReset(String email) async => resetEmails.add(email);

  @override
  Future<void> sendEmailVerification() async {
    final error = verificationError;
    if (error != null) throw AuthFailure(error);
    verificationEmailsSent++;
  }

  /// إذا مش null، إرسال رابط التأكيد بيفشل بهالرسالة
  String? verificationError;

  @override
  Future<bool> reloadEmailVerified() async =>
      verifiedEmails.contains(_signedInEmail);

  @override
  Future<void> signOut() async => _signedInEmail = null;

  @override
  Future<void> updatePassword(String password) async {
    final email = _signedInEmail;
    if (email == null) throw const AuthFailure('يرجى تسجيل الدخول مرة أخرى.');
    accounts[email] = (name: accounts[email]?.name ?? '', password: password);
  }

  @override
  Future<void> reauthenticate({String? password}) async {
    final email = _signedInEmail;
    if (email == null) throw const AuthFailure('يرجى تسجيل الدخول مرة أخرى.');
    if (password != null && accounts[email]?.password != password) {
      throw const AuthFailure('البريد الإلكتروني أو كلمة المرور غير صحيحة.');
    }
  }

  @override
  Future<void> updateName(String name) async {
    final e = _signedInEmail;
    if (e != null && accounts[e] != null)
      accounts[e] = (name: name, password: accounts[e]!.password);
  }

  bool deleted = false;

  @override
  Future<void> deleteAccount() async {
    accounts.remove(_signedInEmail);
    deleted = true;
    _signedInEmail = null;
  }
}

/// خط الاختبارات الافتراضي (Ahem) كل حرف فيه مربع، فالنصوص بتطلع أعرض بكثير
/// من الحقيقة وبتعطي overflow وهمي. بنحمّل Roboto الحقيقي من كاش Flutter.
Future<void> _loadRoboto() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) return;
  final loader = FontLoader('Roboto');
  for (final file in dir.listSync().whereType<File>()) {
    final name = file.uri.pathSegments.last;
    if (name.startsWith('roboto-') && name.endsWith('.ttf')) {
      final bytes = file.readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
  }
  await loader.load();
  // خط التطبيق العربي من assets، عشان قياس النصوص العربية يكون حقيقي
  final arabic = FontLoader(appFontFamily);
  for (final file in Directory('assets/fonts').listSync().whereType<File>()) {
    if (file.path.endsWith('.ttf')) {
      arabic.addFont(
        Future.value(ByteData.sublistView(file.readAsBytesSync())),
      );
    }
  }
  await arabic.load();
}

const _phone = Size(390, 844);
const _small = Size(320, 480);

/// يوم ثابت للاختبارات (خميس)
final _today = DateTime(2026, 10, 15, 10);

void main() {
  setUpAll(() async {
    await _loadRoboto();
    // الاختبارات مبنية على بيانات الـ Demo (Adam و Maya…)، إلا اللي بتطفيه
    demoEverywhere = true;
    demoMode = true;
    // حركة المسكوت المتكررة بتمنع pumpAndSettle يخلص
    MascotView.animationsEnabled = false;
    // مشغّل يوتيوب WebView، ما بيشتغل بالاختبارات
    SignVideoPlayer.youtubeEnabled = false;
  });
  final originalMalak = demoTherapists.first;

  // أخصائية للاختبار بس (التطبيق ما فيه حسابات تجريبية): حساب جديد عمله فريق عبّر
  // بكلمة سر مؤقتة، ولسا ما اختارت كلمة سر ولا جهّزت خطتها وملفها
  const testTherapistEmail = 'malak.masalaty@alamal.ps';
  const testTempPassword = 'AbberWelcome2026';
  void addNewTherapistAccount(FakeAuthService auth) {
    demoTherapists[0] = originalMalak.copyWith(
      email: testTherapistEmail,
      needsPasswordSetup: true,
      planIsDraft: true,
      profileIsDraft: true,
    );
    auth.accounts[testTherapistEmail] = (
      name: originalMalak.name,
      password: testTempPassword,
    );
    // طرق الاستلام جاهزة (زي باقي الأخصائيين التجريبيين)
    therapistPayouts.value = {
      ...therapistPayouts.value,
      testTherapistEmail: payoutsOf(originalMalak),
    };
  }

  // الحالة التجريبية المشتركة بترجع لأصلها قبل كل اختبار
  setUp(() {
    currentChildIndex.value = 0;
    linkRequests.value = const {};
    // الصور المفكوكة بتتراكم على 150 اختبار ← بنفرّغها
    imageCache
      ..clear()
      ..clearLiveImages();
    renewalPayments.value = const {};
    payments.value = const [];
    payouts.value = const [];
    demoTherapists[0] = originalMalak;
    demoChildren
      ..clear()
      ..addAll(sampleChildren);
    mainShellTab.value = 0;
    forgetGuardianPinInMemory();
    childModeSetup.clear();
    levelCheckSeed = 7;
    kidTipsEnabled = false; // اختبارات التلميحات بتشغّلها
    demoEverywhere = true;
    demoMode = true;
    // كل بيانات الحساب ترجع لبيانات الـ Demo (الكورس، الإشعارات، الصور…)
    resetAccountData();
    // الوضع النهاري، وتخزين وهمي للإعدادات
    appDarkMode = false;
    darkModeSetting.value = false;
    reopenSettingsAfterThemeChange = false;
    debugFakeFaceCamera = true; // ما في كاميرا بالاختبارات
    faceLoginAnyChild = true;
    faceId = DemoFaceIdEngine();
    SharedPreferences.setMockInitialValues({});
    // البيانات اللي بيحضّرها كل اختبار ما تنمسح لما الحساب يدخل
    markAccountApplied('test@example.com');
    childModeClock = () => _today;
    resetChildProgress();
    resetHelperData();
    resetCarePlanData();
    resetTherapistWorkspace();
  });

  // بنشغّل التطبيق وبنستنى السبلاش يخلص والبوتوم شيت يطلع
  Future<FakeAuthService> pumpApp(
    WidgetTester tester,
    Size size, {
    FakeAuthService? auth,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = auth ?? FakeAuthService();
    await tester.pumpWidget(AbberApp(auth: service));
    // precacheImage بيحمّل الصور عن جد، فلازم runAsync
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    await tester.pumpAndSettle();
    return service;
  }

  // بنضغط على ويدجت بعد ما ننزّل الـ scroll لعنده
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> fillSignUp(
    WidgetTester tester, {
    String name = 'Test User',
    String email = 'test@example.com',
    String password = 'Secret123',
    String? confirm,
  }) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), name);
    await tester.enterText(fields.at(1), email);
    await tester.enterText(fields.at(2), password);
    await tester.enterText(fields.at(3), confirm ?? password);
  }

  Future<void> fillSignIn(
    WidgetTester tester,
    String email,
    String password,
  ) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), email);
    await tester.enterText(fields.at(1), password);
  }

  final signupButton = find.widgetWithText(ElevatedButton, 'إنشاء حساب');
  final signInButton = find.widgetWithText(ElevatedButton, 'تسجيل الدخول');

  testWidgets(
    'Coloring activity: hidden until the therapist turns it on, paint stays inside, next shape',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final kid = demoChildren.first;
      addTearDown(() => therapistActivities.value = const {});
      final round0 = progressOf(kid).coloringRound;
      progressOf(kid).coloringRound = 0;
      addTearDown(() => progressOf(kid).coloringRound = round0);
      // مخفي: مش بقائمة الألعاب ولا بأنشطة المحادثة
      expect(kidGames.any((g) => g.id == 'coloring'), isFalse);
      expect(chatActivity('coloring'), isNull);
      await tester.pumpWidget(MaterialApp(home: GamesScreen(child: kid)));
      expect(find.byKey(const ValueKey('game-coloring')), findsNothing);
      // الأخصائي فعّله ← بيظهر بـ«هيا نلعب»، وسكّره ← بيختفي
      setTherapistActivity(kid.name, 'coloring', true);
      await tester.pump();
      expect(find.byKey(const ValueKey('game-coloring')), findsOneWidget);
      expect(find.text('لوّن الأشكال'), findsOneWidget);
      setTherapistActivity(kid.name, 'coloring', false);
      await tester.pump();
      expect(find.byKey(const ValueKey('game-coloring')), findsNothing);
      setTherapistActivity(kid.name, 'coloring', true);
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('game-coloring')));
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('game-coloring')),
          matching: find.text('العب'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ColoringGameScreen), findsOneWidget);
      expect(
        find.text('لوّن الدائرة، وحاول تخلّي اللون جوّا الخط'),
        findsOneWidget,
      );
      expect(find.textContaining('تلوّن 0٪'), findsOneWidget);
      final box = tester.getRect(find.byKey(const ValueKey('coloring-canvas')));
      Offset at(double x, double y) =>
          box.topLeft + Offset(box.width * x, box.height * y);

      // برا الدائرة (الزاوية) ما بينحسب
      await tester.tapAt(at(.02, .02));
      await tester.pump();
      expect(find.textContaining('تلوّن 0٪'), findsOneWidget);

      // الإصبع بيمشي على كل اللوحة سطر سطر
      final g = await tester.startGesture(at(.05, .05));
      var right = true;
      for (var y = .05; y <= .96; y += .08) {
        for (var i = 0; i <= 18; i++) {
          final x = .05 + .05 * i;
          await g.moveTo(at(right ? x : 1 - x, y));
        }
        right = !right;
      }
      await g.up();
      await tester.pump();
      expect(find.text('برافو! لوّنت الدائرة 🎉'), findsOneWidget);

      // كل الألوان: قوس قزح، وبعدين فاتح/غامق
      Color picked() => ((tester.widget<Container>(find.byKey(const ValueKey('coloring-color'))).decoration
              as BoxDecoration)
          .color!);
      expect(picked(), coloringColor(0, .5));
      final hue = tester.getRect(find.byKey(const ValueKey('coloring-hue')));
      await tester.tapAt(hue.centerLeft + Offset(hue.width * 0.62, 0));
      await tester.pump();
      expect(coloringColorName(0.62 * 360, .5), 'أزرق');
      expect(picked(), coloringColor(0.62 * 360, .5));
      final shade = tester.getRect(find.byKey(const ValueKey('coloring-shade')));
      await tester.tapAt(shade.centerLeft + Offset(shade.width * 0.15, 0));
      await tester.pump();
      expect(picked(), coloringColor(0.62 * 360, .15));
      expect(coloringColorName(0.62 * 360, .15), 'أزرق فاتح');
      expect(coloringColorName(0, 1), 'أسود');

      await tester.tap(find.byKey(const ValueKey('coloring-next')));
      await tester.pump();
      expect(
        find.text('لوّن المربع، وحاول تخلّي اللون جوّا الخط'),
        findsOneWidget,
      );
      expect(
        find.textContaining('الشكل 2 من 2'),
        findsOneWidget,
      );
      expect(find.textContaining('تلوّن 0٪'), findsOneWidget);
      // آخر شكل بالجولة ← انتهيت، والجولة الجاية بتكمّل من بعدهم
      expect(find.text('انتهيت'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('coloring-next')));
      await tester.pumpAndSettle();
      expect(find.text('لوّنت الشكلين! 🎨'), findsOneWidget);
      expect(progressOf(kid).coloringRound, 1);
      expect(coloringRoundShapes(1).map((i) => coloringShapes[i].$1), ['المثلث', 'المستطيل']);
      expect(coloringRoundShapes(2).map((i) => coloringShapes[i].$1), ['المعيّن', 'النجمة']);
      expect(coloringRoundShapes(3), coloringRoundShapes(0)); // بتلفّ
    },
  );

  test('stories: every scene has its narrator video (no video for the end question)', () {
    for (final s in storyContents.values) {
      for (var i = 1; i <= s.scenes.length; i++) {
        expect(
          File('assets/videos/signs/story_${s.id}_$i.mp4').existsSync(),
          isTrue,
          reason: 'story_${s.id}_$i.mp4',
        );
      }
    }
  });

  testWidgets('splash sheet navigates between SignIn and Signup', (
    tester,
  ) async {
    await pumpApp(tester, _phone);

    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);

    await tester.tap(find.text('إنشاء حساب'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.byType(SignInScreen), findsNothing);

    await tester.tap(find.text('سجّل الدخول'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);

    // بعد الرجوع من Signup لازم Create account يضل شغال
    await tester.tap(find.text('إنشاء حساب'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);

    // الرجوع بيودّي عالسبلاش مباشرة (الشاشات ما بتتراكم)
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsNothing);
    expect(find.byType(SignInScreen), findsNothing);
    expect(find.text('إنشاء حساب'), findsOneWidget);
  });

  testWidgets('no overflow on a small screen', (tester) async {
    await pumpApp(tester, _small);

    await tester.tap(find.text('إنشاء حساب'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);

    // عالشاشة الصغيرة المحتوى بيصير scroll، فبننزل للزر قبل الضغط
    await tapVisible(tester, find.text('سجّل الدخول'));
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  testWidgets('Signup validates the form', (tester) async {
    final auth = await pumpApp(tester, _phone);
    await tester.tap(find.text('إنشاء حساب'));
    await tester.pumpAndSettle();

    await tester.tap(signupButton);
    await tester.pump();
    expect(find.text('يرجى تعبئة جميع الحقول'), findsOneWidget);

    Future<void> submitExpecting(String message) async {
      ScaffoldMessenger.of(tester.element(signupButton)).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(signupButton);
      await tester.pump();
      expect(find.text(message), findsOneWidget);
    }

    await fillSignUp(tester, email: '0791234567', confirm: 'different');
    await submitExpecting('يرجى إدخال بريد إلكتروني صحيح');

    await fillSignUp(tester, password: 'secret123');
    await submitExpecting(
      'كلمة المرور: 8 أحرف إنجليزية على الأقل، فيها حرف كبير وحرف صغير ورقم',
    );

    await fillSignUp(tester, confirm: 'different');
    await submitExpecting('كلمتا المرور غير متطابقتين');

    expect(auth.accounts, isEmpty);
  });

  testWidgets('Signup creates the account and verifying opens Home', (
    tester,
  ) async {
    final auth = await pumpApp(tester, _small);
    await tapVisible(tester, find.text('إنشاء حساب'));
    await fillSignUp(tester);
    await tapVisible(tester, signupButton);

    expect(auth.accounts['test@example.com']?.name, 'Test User');
    expect(auth.verificationEmailsSent, 1);
    expect(find.byType(VerifyEmailScreen), findsOneWidget);
    expect(find.text('test@example.com'), findsOneWidget);

    // قبل ما يكبس الرابط: بيضل عالشاشة
    final verifiedButton = find.widgetWithText(
      ElevatedButton,
      "لقد أكّدت بريدي",
    );
    await tapVisible(tester, verifiedButton);
    expect(
      find.text('لم يتم تأكيد البريد بعد. اضغط على الرابط الذي أرسلناه.'),
      findsOneWidget,
    );
    expect(find.byType(GuardianHomeScreen), findsNothing);

    // العدّاد بينزل وبعد دقيقة بيطلع Resend link
    expect(find.text('إعادة إرسال الرابط'), findsNothing);
    await tester.pump(const Duration(seconds: 61));
    await tester.pump();
    await tapVisible(tester, find.text('إعادة إرسال الرابط'));
    expect(auth.verificationEmailsSent, 2);
    expect(find.text('1:00'), findsOneWidget);

    // بعد ما يكبس الرابط: عالشاشة الرئيسية، وما في رجوع لشاشات التسجيل
    auth.verifiedEmails.add('test@example.com');
    await tapVisible(tester, verifiedButton);
    expect(find.byType(GuardianHomeScreen), findsOneWidget);
    expect(find.textContaining(' يا Test'), findsOneWidget);
    expect(find.byType(VerifyEmailScreen), findsNothing);
    expect(
      Navigator.of(tester.element(find.byType(GuardianHomeScreen))).canPop(),
      isFalse,
    );
  });

  testWidgets('Signing in with an unverified account sends a fresh link', (
    tester,
  ) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (
        name: 'Test User',
        password: 'secret123',
      );
    await pumpApp(tester, _phone, auth: auth);
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();
    await fillSignIn(tester, 'test@example.com', 'secret123');
    await tapVisible(tester, signInButton);
    expect(find.byType(VerifyEmailScreen), findsOneWidget);
    // قبل كان ما ينبعت شي بهالحالة
    expect(auth.verificationEmailsSent, 1);
  });

  testWidgets('Failed link send shows the error and allows Resend right away', (
    tester,
  ) async {
    final auth = await pumpApp(tester, _phone);
    auth.verificationError = 'لا يوجد اتصال بالإنترنت. حاول مرة أخرى.';
    await tapVisible(tester, find.text('إنشاء حساب'));
    await fillSignUp(tester);
    await tapVisible(tester, signupButton);

    // الحساب انعمل، والشاشة فتحت وبيّنت السبب
    expect(auth.accounts['test@example.com'], isNotNull);
    expect(find.byType(VerifyEmailScreen), findsOneWidget);
    expect(
      find.text('لا يوجد اتصال بالإنترنت. حاول مرة أخرى.'),
      findsOneWidget,
    );
    expect(auth.verificationEmailsSent, 0);

    // Resend متاح فوراً (بدون ما يستنى دقيقة)
    auth.verificationError = null;
    await tapVisible(tester, find.text('إعادة إرسال الرابط'));
    expect(auth.verificationEmailsSent, 1);
    expect(find.text('تم إرسال رابط التأكيد مرة أخرى'), findsOneWidget);
  });

  testWidgets('Signup shows the error for an existing email', (tester) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (name: 'Old', password: 'x');
    await pumpApp(tester, _phone, auth: auth);
    await tester.tap(find.text('إنشاء حساب'));
    await tester.pumpAndSettle();
    await fillSignUp(tester);
    await tester.tap(signupButton);
    await tester.pumpAndSettle();

    expect(
      find.text('يوجد حساب مسجّل بهذا البريد الإلكتروني.'),
      findsOneWidget,
    );
    expect(find.byType(SignUpScreen), findsOneWidget);
  });

  test(
    'Therapist setup is saved on the device and comes back after restart',
    () async {
      SharedPreferences.setMockInitialValues({});
      final fresh = originalMalak.copyWith(
        email: testTherapistEmail,
        needsPasswordSetup: true,
        planIsDraft: true,
        profileIsDraft: true,
      );
      demoTherapists[0] = fresh;
      updateTherapist(
        fresh.copyWith(
          needsPasswordSetup: false,
          planIsDraft: false,
          carePlan: const CarePlan(
            sessionsPerMonth: 4,
            sessionMinutes: 30,
            priceUsd: 40,
            name: 'Weekly',
          ),
          availableDays: [1, 3],
        ),
      );
      await Future<void>.delayed(Duration.zero);
      // "إعادة فتح التطبيق": الذاكرة بترجع لأصلها، وبعدين بنقرا المحفوظ
      demoTherapists[0] = fresh;
      await loadTherapistSetup();
      final t = demoTherapists.first;
      expect((t.needsPasswordSetup, t.planIsDraft), (false, false));
      expect(
        (t.carePlan.priceUsd, t.carePlan.sessionsPerMonth, t.carePlan.name),
        (40, 4, 'Weekly'),
      );
      expect(t.availableDays, [1, 3]);
    },
  );

  testWidgets(
    'Therapist who backs out of the first-login password step is signed out',
    (tester) async {
      final auth = await pumpApp(tester, _phone);
      addNewTherapistAccount(auth);
      await tester.tap(find.text('تسجيل الدخول'));
      await tester.pumpAndSettle();
      await fillSignIn(tester, testTherapistEmail, testTempPassword);
      await tester.tap(signInButton);
      await tester.pumpAndSettle();
      expect(find.text('أهلاً بك في عبّر، د. ملك'), findsOneWidget);
      expect(auth.currentUser, isNotNull);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(auth.currentUser, isNull);
      expect(demoTherapists.first.needsPasswordSetup, isTrue);
    },
  );

  testWidgets(
    'Guardian Change Password checks the current password and really saves the new one',
    (tester) async {
      final auth = FakeAuthService()
        ..accounts['g@example.com'] = (name: 'G', password: 'OldPass123');
      await auth.signIn(email: 'g@example.com', password: 'OldPass123');
      AuthService.current = auth;
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'WrongPass1');
      await tester.enterText(fields.at(1), 'NewPass123');
      await tester.enterText(fields.at(2), 'NewPass123');
      await tapVisible(tester, find.text('تحديث كلمة المرور'));
      expect(find.text('كلمة المرور الحالية غير صحيحة'), findsOneWidget);
      expect(auth.accounts['g@example.com']?.password, 'OldPass123');

      await tester.enterText(fields.at(0), 'OldPass123');
      await tapVisible(tester, find.text('تحديث كلمة المرور'));
      expect(find.byType(ChangePasswordScreen), findsNothing);
      expect(auth.accounts['g@example.com']?.password, 'NewPass123');
    },
  );

  testWidgets('Therapist 02–05: join application in 3 steps → under review', (
    tester,
  ) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    resetTherapistApplications();
    pickTherapistDocument = () async => 'doc.jpg';
    documentUploadTime = const Duration(milliseconds: 300);
    await tester.pumpWidget(
      MaterialApp(home: TherapistSignInScreen(auth: FakeAuthService())),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('انضم إلى عبّر كمستشار'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapVisible(tester, find.text('انضم إلى عبّر كمستشار'));
    expect(find.text('طلب الانضمام · الخطوة 1 من 3'), findsOneWidget);

    // 02: البيانات الشخصية (لازم تكون كاملة)
    await tester.tap(find.byKey(const Key('join-next')));
    await tester.pump();
    expect(find.text('اكتب اسمك الكامل'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('join-name')),
      'سارة أحمد خليل',
    );
    await tester.enterText(
      find.byKey(const Key('join-email')),
      'sara@example.com',
    );
    await tester.enterText(find.byKey(const Key('join-phone')), '599 123 456');
    await tester.enterText(find.byKey(const Key('join-city')), 'غزة');
    await tester.tap(find.byKey(const Key('join-next')));
    await tester.pumpAndSettle();

    // 03: المعلومات المهنية
    expect(find.text('طلب الانضمام · الخطوة 2 من 3'), findsOneWidget);
    expect(
      find.textContaining('ولي الأمر يجلس مع الطفل خلال الجلسة'),
      findsOneWidget,
    );
    expect(find.textContaining('يترجم'), findsNothing);
    await tapVisible(tester, find.text('القلق والخوف'));
    await tapVisible(tester, find.text('مبتدئ'));
    await tester.tap(find.byKey(const Key('join-next')));
    await tester.pumpAndSettle();

    // 04: الوثائق (الثلاث المطلوبة)
    expect(find.text('الوثائق والترخيص'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('join-license')), 'PS-4471');
    await tester.tap(find.byKey(const Key('join-next')));
    await tester.pump();
    expect(find.text('ارفع الوثائق المطلوبة'), findsOneWidget);
    for (final d in [
      'صورة الهوية الشخصية',
      'الشهادة الجامعية',
      'رخصة مزاولة المهنة',
    ]) {
      await tester.ensureVisible(find.text(d));
      await tester.pumpAndSettle();
      await tester.tap(find.text(d));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.textContaining('جارٍ الرفع'), findsOneWidget);
      await tester.pumpAndSettle();
    }
    expect(find.text('تم الرفع · doc.jpg'), findsNWidgets(3));
    await tester.pump(const Duration(seconds: 5)); // رسالة "ارفع الوثائق" تختفي
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('join-next')));
    await tester.pumpAndSettle();

    // 05: طلبك قيد المراجعة
    expect(find.text('طلبك قيد المراجعة'), findsOneWidget);
    expect(find.text('sara@example.com'), findsOneWidget);
    final app = therapistApplications.value.single;
    expect(app.specialties, ['القلق والخوف']);
    expect(app.phone, '+970 599 123 456');
    expect(app.documents.length, 3);
    advanceTherapistApplication(app.id, ApplicationStage.approved);
    await tester.pumpAndSettle();
    expect(find.text('تمت الموافقة على طلبك'), findsOneWidget);
  });

  testWidgets(
    'Children sync to the account store with a stable id (add, rename, delete, reload)',
    (tester) async {
      final store = _MemoryChildrenStore();
      addTearDown(() => childrenStore = null);
      clearAccount();
      childrenStore = store;

      // إضافة ← معرّف ثابت + createdAt
      final ali = addChild(
        const ChildProfile(name: 'علي أحمد', age: 7, program: 'التعلّم المبكر'),
      );
      await tester.pump();
      expect(ali.id, hasLength(20));
      expect(store.docs[ali.id]?.name, 'علي أحمد');
      expect(store.created, contains(ali.id));

      // تغيير الاسم ← نفس المستند (المعرّف ما تغيّر)
      final renamed = saveChildEdits(
        ali,
        ali.copyWith(name: 'علي محمود', age: 8),
      );
      await tester.pump();
      expect(renamed.id, ali.id);
      expect(store.docs.length, 1);
      expect(store.docs[ali.id]?.name, 'علي محمود');
      expect(store.docs[ali.id]?.age, 8);

      // تعديل من شاشة تانية (بدون معرّف بالنسخة) ← نفس المستند
      updateChild(renamed.copyWith(stage: 3));
      await tester.pump();
      expect(store.docs[ali.id]?.stage, 3);

      // تحميل بعد الدخول من جديد
      demoChildren.clear();
      await loadAccountChildren();
      expect(demoChildren.map((c) => c.id), [ali.id]);
      expect(currentChild.name, 'علي محمود');

      // حذف
      deleteChild(currentChild);
      await tester.pump();
      expect(store.docs, isEmpty);
      expect(demoChildren, isEmpty);

      // الحفظ والتحميل بيتطابقوا
      const maya = ChildProfile(
        id: 'x1',
        name: 'مايا',
        age: 6,
        program: 'p',
        methods: ['لغة الإشارة الفلسطينية'],
        photo: '/data/pic.jpg',
      );
      final back = ChildProfile.fromMap('x1', maya.toMap());
      expect(back.methods, maya.methods);
      expect(
        back.photo,
        isNull,
      ); // صورة من الجهاز ما بتنحفظ (مسارها ما بيفيد على جهاز تاني)
    },
  );

  testWidgets(
    'Password fields are English only (password keyboard, LTR), masked by the app',
    (tester) async {
      final c = PasswordController();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: PasswordTextField(controller: c, obscure: true)),
        ),
      );
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.keyboardType, TextInputType.visiblePassword);
      expect(field.textDirection, TextDirection.ltr);
      expect(field.enableIMEPersonalizedLearning, isFalse);
      expect(field.enableSuggestions, isFalse);
      // الحروف العربية بتنشال، والإنجليزي والأرقام بيضلّوا
      await tester.enterText(find.byType(TextField), 'سلامAbc123');
      await tester.pump();
      expect(c.text, 'Abc123');
      final drawn = c.buildTextSpan(
        context: tester.element(find.byType(TextField)),
        withComposing: false,
      );
      expect(drawn.toPlainText(), '•' * c.text.length);

      // الشروط (زي التصميم): 8 أحرف، حرف كبير، حرف صغير، رقم
      expect(const PasswordRules('Clinic2026').ok, isTrue);
      expect(const PasswordRules('clinic2026').ok, isFalse); // بدون حرف كبير
      expect(const PasswordRules('CLINIC2026').ok, isFalse); // بدون حرف صغير
      expect(const PasswordRules('ClinicPass').ok, isFalse); // بدون رقم
      expect(const PasswordRules('Ab12').ok, isFalse); // قصيرة
    },
  );

  testWidgets('Sign-in email field is English only and left-to-right', (
    tester,
  ) async {
    final c = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AuthInputField(
            controller: c,
            hint: 'البريد',
            keyboardType: TextInputType.emailAddress,
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'سارةsara@x.ps');
    await tester.pump();
    expect(c.text, 'sara@x.ps');
    expect(
      tester.widget<TextField>(find.byType(TextField)).textDirection,
      TextDirection.ltr,
    );
  });

  testWidgets(
    'Firestore role decides routing: a therapist made by the admin goes to therapist setup',
    (tester) async {
      final auth = await pumpApp(tester, _phone);
      const email = 'new.therapist@clinic.ps';
      auth.accounts[email] = (name: 'د. ريم', password: 'Clinic2026');
      auth.verifiedEmails.add(email);
      auth.roles[email] = UserRole.therapist;
      await tester.tap(find.text('تسجيل الدخول'));
      await tester.pumpAndSettle();
      await fillSignIn(tester, email, 'Clinic2026');
      await tester.tap(signInButton);
      await tester.pumpAndSettle();
      // مش بيت ولي الأمر: إعداد الخطة (الخطوة 2 من 3)
      expect(find.text('إعداد خطتك الشهرية'), findsOneWidget);
      expect(find.byType(MainShell), findsNothing);
    },
  );

  testWidgets(
    'Admin: same SignIn opens the admin app (home, users, requests, payments, reports, account)',
    (tester) async {
      final now = DateTime.now();
      adminDirectoryOverride = () async => AdminDirectory(
        users: [
          AdminUserRow(
            uid: 'g1',
            name: 'أحمد خليل',
            email: 'ahmad.k@gmail.com',
            role: 'guardian',
            createdAt: now.subtract(const Duration(days: 2)),
          ),
          AdminUserRow(
            uid: 'g2',
            name: 'محمود ناصر',
            email: 'm.nasser@hotmail.com',
            role: 'guardian',
            createdAt: now.subtract(const Duration(hours: 3)),
          ),
          const AdminUserRow(
            uid: 'g3',
            name: 'حساب قديم',
            email: 'old@x.ps',
            role: 'guardian',
          ),
          AdminUserRow(
            uid: 't1',
            name: 'د. سارة منصور',
            email: 'sara@abber.app',
            role: 'therapist',
            createdAt: now.subtract(const Duration(days: 40)),
          ),
          AdminUserRow(
            uid: 'uid-admin@abber.app',
            name: 'نور فرج',
            email: 'admin@abber.app',
            role: 'admin',
            createdAt: now,
            adminRole: 'owner',
          ),
        ],
        children: const [
          AdminChild(
            id: 'c1',
            guardianUid: 'g1',
            name: 'سيف خليل',
            age: 7,
            gender: 'boy',
            program: 'نطق ولغة',
            level: 'متوسط',
          ),
          AdminChild(
            id: 'c2',
            guardianUid: 'g1',
            name: 'ليان خليل',
            age: 5,
            gender: 'girl',
            program: 'لغة الإشارة',
            level: '',
          ),
          AdminChild(
            id: 'c3',
            guardianUid: 'g2',
            name: 'عمر ناصر',
            age: 12,
            gender: 'boy',
            program: 'نطق ولغة',
            level: '',
          ),
        ],
        bookings: [
          AdminBooking(
            id: 'g1_t1_c1',
            guardianUid: 'g1',
            guardianName: 'أحمد خليل',
            therapistUid: 't1',
            therapistName: 'د. سارة منصور',
            childId: 'c1',
            childName: 'سيف خليل',
            state: BookingState.paid,
            singleSession: false,
            amountUsd: 120,
            planPriceUsd: 120,
            planSessions: 4,
            planEnds: now.add(const Duration(days: 10)),
          ),
        ],
        payments: [
          BookingPayment(
            id: 'first',
            bookingId: 'g1_t1_c1',
            kind: PaymentKind.plan,
            amountUsd: 120,
            payMethod: 'jawwal',
            invoice: 'INV-1',
            confirmedAt: now.subtract(const Duration(days: 1)),
          ),
        ],
        sessions: [
          AdminSession(
            bookingId: 'g1_t1_c1',
            start: now.subtract(const Duration(days: 3)),
            minutes: 45,
            completedAt: now.subtract(const Duration(days: 3)),
          ),
          AdminSession(
            bookingId: 'g1_t1_c1',
            start: now.add(const Duration(days: 2)),
            minutes: 45,
          ),
        ],
        reports: [
          AdminWeeklyReport(
            bookingId: 'g1_t1_c1',
            child: 'سيف خليل',
            therapist: 'د. سارة منصور',
            period: 'الأسبوع',
            progress: 62,
            sentAt: now.subtract(const Duration(hours: 1)),
          ),
        ],
        therapistInfo: const {
          't1': AdminTherapistInfo(
            specialty: 'نطق ولغة',
            ratingSum: 49,
            ratingCount: 10,
            published: true,
          ),
        },
        billing: {
          't1': TherapistBilling(
            uid: 't1',
            joinedAt: now.subtract(const Duration(days: 40)),
          ),
        },
        invoices: const [],
        config: const AppConfig(),
        sessionsLoaded: true,
        reportsLoaded: true,
      );
      addTearDown(() => adminDirectoryOverride = null);
      final auth = await pumpApp(tester, _phone);
      const email = 'admin@abber.app';
      auth.accounts[email] = (name: 'نور فرج', password: 'Admin2026');
      auth.roles[email] = UserRole.admin; // بلا تأكيد إيميل: حسابه من الفريق
      await tester.tap(find.text('تسجيل الدخول'));
      await tester.pumpAndSettle();
      await fillSignIn(tester, email, 'Admin2026');
      await tester.tap(signInButton);
      await tester.pumpAndSettle();
      expect(find.byType(AdminShell), findsOneWidget);
      expect(find.byType(MainShell), findsNothing);
      expect(find.textContaining('نور'), findsWidgets);
      expect(find.text('بتستنى قرارك'), findsOneWidget);
      expect(find.text('التسجيلات الجديدة'), findsOneWidget);
      // التسجيلات: 30 يوم
      await tester.tap(find.text('30 يوم'));
      await tester.pumpAndSettle();
      expect(find.text('الأسبوع 4'), findsOneWidget);

      // المستخدمين ← تفاصيل ولي الأمر (اللي بلا createdAt بيبيّن كمان)
      await tester.tap(find.bySemanticsLabel('المستخدمين'));
      await tester.pumpAndSettle();
      expect(find.text('حساب قديم'), findsOneWidget);
      await tapVisible(tester, find.text('أحمد خليل'));
      expect(find.text('تفاصيل ولي الأمر'), findsOneWidget);
      expect(find.text('الأطفال (2)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('سجل المدفوعات'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('الخطة الشهرية'), findsWidgets);
      await tester.tap(find.byTooltip('رجوع'));
      await tester.pumpAndSettle();
      // الأطفال والأخصائيين
      await tester.tap(find.text('الأطفال').first);
      await tester.pumpAndSettle();
      expect(find.text('عمر ناصر'), findsOneWidget);
      await tester.tap(find.text('الأخصائيين').first);
      await tester.pumpAndSettle();
      expect(find.text('د. سارة منصور'), findsOneWidget);

      // الطلبات والمدفوعات
      await tester.tap(find.bySemanticsLabel('الطلبات'));
      await tester.pumpAndSettle();
      expect(find.text('ما في طلبات هون'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('المدفوعات'));
      await tester.pumpAndSettle();
      expect(find.text('المعاملات'), findsOneWidget);
      expect(find.text('أحمد خليل'), findsOneWidget);

      // حسابي ← الأسعار، والخروج بتأكيد
      await tester.tap(find.bySemanticsLabel('حسابي'));
      await tester.pumpAndSettle();
      expect(find.text('فريق الإدارة'), findsOneWidget);
      expect(find.text('أنت'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('تسجيل الخروج'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tapVisible(tester, find.text('تسجيل الخروج'));
      await tester.tap(find.byKey(const ValueKey('admin-logout-confirm')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pumpAndSettle();
      expect(auth.currentUser, isNull);
      expect(find.byType(SignInScreen), findsOneWidget);
    },
  );

  testWidgets('Admin reports screen renders sessions, programs and ranking', (
    tester,
  ) async {
    tester.view.physicalSize = _phone;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final now = DateTime.now();
    final ctx =
        AdminContext(
            auth: FakeAuthService(),
            reload: () async {},
            go: (_) {},
            signOut: () async {},
          )
          ..dir = AdminDirectory(
            users: const [
              AdminUserRow(
                uid: 't1',
                name: 'د. سارة منصور',
                email: 's@a.app',
                role: 'therapist',
              ),
            ],
            children: const [
              AdminChild(
                id: 'c1',
                guardianUid: 'g1',
                name: 'سيف',
                age: 7,
                gender: '',
                program: 'نطق ولغة',
                level: '',
              ),
            ],
            bookings: const [],
            payments: const [],
            sessions: [
              AdminSession(
                bookingId: 'b',
                start: now.subtract(const Duration(days: 5)),
                minutes: 45,
              ),
            ],
            reports: const [],
            therapistInfo: const {},
            billing: const {},
            invoices: const [],
            config: const AppConfig(),
            sessionsLoaded: true,
            reportsLoaded: false,
          );
    await tester.pumpWidget(MaterialApp(home: AdminReportsScreen(ctx: ctx)));
    await tester.pumpAndSettle();
    expect(find.text('التقارير'), findsOneWidget);
    expect(find.text('نطق ولغة'), findsOneWidget);
    expect(find.textContaining('قواعد Firestore'), findsOneWidget);
    await tester.tap(find.text('7 أيام'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('الأخصائيين الأكثر نشاطًا'), 300);
    expect(find.text('د. سارة منصور'), findsOneWidget);
  });

  testWidgets(
    'Same SignIn for everyone: a therapist account → new password → plan → therapist app',
    (tester) async {
      final auth = await pumpApp(tester, _phone);
      addNewTherapistAccount(auth);
      await tester.tap(find.text('تسجيل الدخول'));
      await tester.pumpAndSettle();
      // ما في رابط منفصل للأخصائي
      expect(find.textContaining('Are you a therapist'), findsNothing);

      // كلمة سر غلط لحساب الأخصائي ← ما بيدخل
      await fillSignIn(tester, testTherapistEmail, 'wrongPass1');
      await tester.tap(signInButton);
      await tester.pumpAndSettle();
      expect(
        find.text('البريد الإلكتروني أو كلمة المرور غير صحيحة.'),
        findsOneWidget,
      );

      // حساب من فريق عبر بكلمة سر مؤقتة ← لازم يختار كلمة سر جديدة
      await fillSignIn(tester, testTherapistEmail, testTempPassword);
      await tester.tap(signInButton);
      await tester.pumpAndSettle();
      expect(find.text('أهلاً بك في عبّر، د. ملك'), findsOneWidget);
      expect(find.text(testTherapistEmail), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), 'short');
      await tester.enterText(find.byType(TextField).at(1), 'short');
      await tapVisible(tester, find.text('حفظ ومتابعة'));
      expect(find.text('كلمة المرور الجديدة لا تستوفي الشروط'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), 'ClinicPass2026');
      await tester.enterText(find.byType(TextField).at(1), 'ClinicPass2026');
      await tapVisible(tester, find.text('حفظ ومتابعة'));
      expect(auth.accounts[testTherapistEmail]?.password, 'ClinicPass2026');

      // تجهيز الخطة
      expect(find.text('إعداد خطتك الشهرية'), findsOneWidget);
      expect(find.text('الخطوة 2 من 3'), findsOneWidget);
      expect(find.text('مسودة'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('plan-price')), '30');
      await tester.pump();
      // أرباحك من الخطة: بالفترة المجانية بدون عمولة
      expect(find.text('عمولة عبّر · 0%'), findsOneWidget);
      expect(find.text('\$30.00'), findsNWidgets(2));
      await tapVisible(tester, find.bySemanticsLabel('جلسات أكثر'));
      await tapVisible(tester, find.text('60 دقيقة'));
      await tapVisible(tester, find.text('حفظ ومتابعة'));
      // حدود سعر الجلسة (إعدادات المنصّة): $30 لـ 3 جلسات ← الجلسة الوحدة $13 أقل من $15
      expect(find.textContaining('لازم يكون بين \$15 و\$40'), findsOneWidget);
      expect(find.text('أكمل ملفك الشخصي'), findsNothing);
      await tester.enterText(find.byKey(const ValueKey('plan-price')), '45');
      ScaffoldMessenger.of(
        tester.element(find.byKey(const ValueKey('plan-price'))),
      ).removeCurrentSnackBar();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('حفظ ومتابعة'));

      // Therapist 08: أكمل ملفك الشخصي
      expect(find.text('أكمل ملفك الشخصي'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('profile-bio')), 'قصير');
      await tapVisible(tester, find.text('حفظ والبدء'));
      expect(find.textContaining('20 حرفًا على الأقل'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('profile-bio')),
        'أعمل مع الأطفال الصم منذ ثماني سنوات، وأشرك الأهل في كل خطوة.',
      );
      await tapVisible(tester, find.text('سبت'));
      await tapVisible(tester, find.text('رسائل'));
      await tapVisible(tester, find.text('حفظ والبدء'));
      expect(find.textContaining('شروط عمل الأخصائيين'), findsWidgets);
      expect(find.byType(TherapistShell), findsNothing);
      await tapVisible(tester, find.byKey(const ValueKey('profile-agree')));
      await tapVisible(tester, find.text('حفظ والبدء'));
      expect(demoTherapists.first.profileIsDraft, isFalse);
      expect(demoTherapists.first.availableDays, contains(6));
      expect(demoTherapists.first.sessionTypes, ['فيديو', 'رسائل']);

      // تطبيق الأخصائي
      expect(find.byType(TherapistShell), findsOneWidget);
      expect(find.textContaining('د. ملك'), findsWidgets);
      // ولي الأمر بيشوف نفس الخطة اللي حفظها الأخصائي
      final plan = demoTherapists.first.carePlan;
      expect(
        (plan.priceUsd, plan.sessionsPerMonth, plan.sessionMinutes),
        (45, 3, 60),
      );
      expect(demoTherapists.first.planIsDraft, isFalse);
      expect(demoTherapists.first.needsPasswordSetup, isFalse);

      // طلب Maya (من Sarah) ← الأخصائي بيقبله ← Sarah بيوصلها إشعار وبتقدر تفعّل الخطة
      final maya = sampleChildren.firstWhere((c) => c.name == 'مايا حسن');
      expect(linkRequests.value[maya.name]?.status, LinkStatus.pending);
      await tester.scrollUntilVisible(
        find.text('مراجعة'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tapVisible(tester, find.text('مراجعة'));
      expect(find.byType(TherapistRequestReviewScreen), findsOneWidget);
      // Therapist 11: الموعد المطلوب والخطة اللي اختارتها ولية الأمر
      expect(find.text('الموعد المطلوب'), findsOneWidget);
      expect(find.text('جلسة فيديو · 60 دقيقة'), findsOneWidget);
      expect(find.text('معلومات الطفلة'), findsOneWidget);
      // لازم يأكّد قبل القبول
      await tester.scrollUntilVisible(
        find.text('قبول الطلب'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tapVisible(tester, find.text('قبول الطلب'));
      expect(linkRequests.value[maya.name]?.status, LinkStatus.pending);
      await tapVisible(tester, find.byType(Checkbox));
      await tapVisible(tester, find.text('قبول الطلب'));
      expect(linkRequests.value[maya.name]?.status, LinkStatus.accepted);
      expect(find.textContaining('تم إشعار سارة'), findsOneWidget);
    },
  );

  testWidgets(
    'Sign keyboard types Arabic letters, numbers, space, deletes and sends',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      var text = '';
      var sent = '';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: SignKeyboard(
                onText: (s) => text += s,
                onBackspace: () =>
                    text = text.characters.skipLast(1).toString(),
                onSubmit: () => sent = text,
              ),
            ),
          ),
        ),
      );
      // بلا صور الإشارات: الحرف نفسه بيبيّن (مرتين: الزاوية والنص)
      expect(find.text('ب'), findsWidgets);
      for (final l in ['م', 'ر', 'ح', 'ب', 'ا']) {
        await tester.tap(find.bySemanticsLabel('حرف $l'));
      }
      await tester.tap(find.bySemanticsLabel('مسافة'));
      await tester.tap(find.bySemanticsLabel('الأرقام'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('٣'));
      await tester.tap(find.bySemanticsLabel('حذف'));
      await tester.tap(find.bySemanticsLabel('الحروف'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('حرف ك'));
      await tester.tap(find.bySemanticsLabel('إرسال'));
      expect(sent, 'مرحبا ك');
    },
  );

  testWidgets(
    'Therapist sign-out asks first, then opens the therapist sign-in (not the guardian one)',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      addTearDown(resetTherapistWorkspace);
      final auth = FakeAuthService()
        ..accounts['malak.masalaty@alamal.ps'] = (
          name: 'د. ملك المسلاتي',
          password: 'Old12345',
        );
      await auth.signIn(
        email: 'malak.masalaty@alamal.ps',
        password: 'Old12345',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: const Scaffold(body: Text('البداية')),
          builder: (context, child) => child!,
        ),
      );
      final nav = tester.state<NavigatorState>(find.byType(Navigator));
      nav.push(
        MaterialPageRoute(
          builder: (_) =>
              TherapistShell(auth: auth, therapist: demoTherapists.first),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('حسابي'));
      await tester.pumpAndSettle();
      final out = find.widgetWithText(TextButton, 'تسجيل الخروج');
      // الزر بآخر الصفحة (تحت شريط التبويبات) ← بنسحب لآخرها
      await tester.scrollUntilVisible(
        out,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      await tapVisible(tester, out);
      expect(
        find.text('هل أنت متأكد أنك تريد تسجيل الخروج من حساب الأخصائي؟'),
        findsOneWidget,
      );
      // إلغاء ← بيضل داخل
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(auth.currentUser, isNotNull);

      await tapVisible(tester, out);
      await tester.tap(find.byKey(const ValueKey('logout-confirm')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pumpAndSettle();
      expect(auth.currentUser, isNull);
      expect(find.byType(TherapistSignInScreen), findsOneWidget);
      expect(find.byType(SignInScreen), findsNothing);
      // الرجوع منها ← شاشة البداية
      nav.pop();
      await tester.pumpAndSettle();
      expect(find.text('البداية'), findsOneWidget);
    },
  );

  testWidgets(
    'Therapist app: menu, schedule, AAC keyboard, prepare session, child tabs and profile',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final auth = FakeAuthService()
        ..accounts['malak.masalaty@alamal.ps'] = (
          name: 'د. ملك المسلاتي',
          password: 'Old12345',
        );
      await auth.signIn(
        email: 'malak.masalaty@alamal.ps',
        password: 'Old12345',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: TherapistShell(auth: auth, therapist: demoTherapists.first),
        ),
      );
      await tester.pumpAndSettle();

      // حسابي ← عملي ← لوحة التواصل: إخفاء رمز وإضافة رمز (ما في قائمة ☰ بالتصميم)
      expect(find.byTooltip('القائمة'), findsNothing);
      await tester.tap(find.bySemanticsLabel('حسابي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('لوحة التواصل'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('عدد البطاقات الظاهرة: 16'.replaceAll('16', '15')),
        findsOneWidget,
      );
      await tester.tap(find.bySemanticsLabel('سعيد، ظاهرة'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('سعيد، مخفية'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('إضافة بطاقة'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'الرسم');
      await tester.tap(find.text('إضافة بطاقة').last);
      await tester.pumpAndSettle();
      expect(find.text('الرسم'), findsOneWidget);
      await tester.tap(find.byTooltip('رجوع'));
      await tester.pumpAndSettle();

      // الجدول: أسبوع، والجلسة المعلّقة بتتأكّد
      await tester.tap(find.bySemanticsLabel('الجدول'));
      await tester.pumpAndSettle();
      expect(find.text('جدول المواعيد'), findsOneWidget);
      expect(find.text('جلسات اليوم'), findsOneWidget);
      expect(find.text('ابدأ الجلسة'), findsOneWidget); // أول جلسة فيديو مؤكدة
      expect(find.text('المكتملة'), findsOneWidget);
      await tapVisible(tester, find.text('تأكيد'));
      expect(find.textContaining('تم تأكيد الجلسة'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('أوقات عملك'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('إدارة الأوقات'), findsOneWidget);
      // ملف الطفل ← التبويبات ← تحضير الجلسة (من "أطفالي": جلسات الجدول بتتغيّر حسب يوم الأسبوع)
      await tester.tap(find.bySemanticsLabel('أطفالي'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.textContaining('آدم حسن').first);
      await tester.tap(find.text('المشاعر'));
      await tester.pumpAndSettle();
      expect(find.text('الأسبوع بنظرة سريعة'), findsOneWidget);
      await tester.tap(find.text('الرحلة'));
      await tester.pumpAndSettle();
      expect(find.text('الحروف المتعلَّمة (18)'), findsOneWidget);
      await tester.tap(find.text('النشاط'));
      await tester.pumpAndSettle();
      expect(find.text('النشاط الأخير'), findsOneWidget);
      await tester.tap(find.text('نظرة عامة'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('جهّز الجلسة'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tapVisible(tester, find.text('جهّز الجلسة'));
      expect(find.text('أهداف الجلسة'), findsOneWidget);
      await tester.tap(find.text('التدرّب على «مساعدة» و«استراحة» و«صديق»'));
      await tester.pumpAndSettle();
      expect(sessionGoals.value['آدم حسن']![1].$2, isTrue);
      await tester.tap(find.byTooltip('رجوع'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('رجوع'));
      await tester.pumpAndSettle();

      // حسابي (Therapist 25) ← الإعدادات (24) ← تغيير كلمة السر
      await tester.tap(find.bySemanticsLabel('حسابي'));
      await tester.pumpAndSettle();
      expect(find.text('ملفي المهني'), findsOneWidget);
      expect(find.text('الفترة المجانية'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('الإعدادات'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tapVisible(tester, find.text('الإعدادات'));
      expect(find.text('استقبال حجوزات جديدة'), findsOneWidget);
      await tapVisible(tester, find.text('تغيير كلمة المرور'));
      expect(find.text('تغيير كلمة المرور'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), 'NewClinic2026');
      await tester.enterText(find.byType(TextField).at(1), 'NewClinic2026');
      await tester.scrollUntilVisible(
        find.text('تحديث كلمة المرور'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tapVisible(tester, find.text('تحديث كلمة المرور'));
      expect(
        auth.accounts['malak.masalaty@alamal.ps']?.password,
        'NewClinic2026',
      );
      expect(find.text('تم تحديث كلمة المرور'), findsOneWidget);
    },
  );

  testWidgets(
    'Therapist 17/18: appointment details → session report reaches the guardian summary',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final adam = therapistChildren.value.firstWhere(
        (c) => c.name == 'آدم حسن',
      );
      final b = bookings.value.firstWhere((b) => b.childName == adam.name);
      await tester.pumpWidget(
        MaterialApp(
          home: TherapistAppointmentScreen(
            child: adam,
            start: b.start,
            kind: 'مراجعة التقدّم',
            confirmed: true,
            therapist: demoTherapists.first,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('المشاركون في الجلسة'), findsOneWidget);
      expect(find.text('مدفوعة'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('كتابة تقرير الجلسة'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tapVisible(tester, find.text('كتابة تقرير الجلسة'));
      expect(find.text('تقرير الجلسة'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('سعيد'));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.byKey(const Key('session-summary')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.byKey(const Key('session-summary')),
        'تفاعل آدم بشكل رائع.',
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('session-private')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.byKey(const Key('session-private')),
        'ملاحظة سرية',
      );
      await tester.scrollUntilVisible(
        find.text('حفظ التقرير'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tapVisible(tester, find.text('حفظ التقرير'));
      expect(find.text('تم حفظ التقرير وإرساله إلى سارة'), findsOneWidget);

      final s = summaryOf(b)!;
      expect(s.summary, 'تفاعل آدم بشكل رائع.');
      expect(s.moods, ['سعيد']);
      expect(s.goals.map((g) => g.$1), [
        'إشارات الروتين الصباحي',
        'التعبير عن المشاعر',
      ]);
      // الملاحظة الخاصة ما بتوصل لولي الأمر
      expect(s.summary.contains('سرية'), isFalse);
      expect(sessionReportOf(adam.name, b.start)!.privateNote, 'ملاحظة سرية');
    },
  );

  testWidgets(
    'Therapist 21: video call shows sign-to-text and ending opens the session report',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final adam = therapistChildren.value.firstWhere(
        (c) => c.name == 'آدم حسن',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: TherapistVideoCallScreen(
            child: adam,
            therapist: demoTherapists.first,
            start: DateTime.now(),
          ),
        ),
      );
      await tester.pump();
      // ترجمة الإشارات انشالت من المكالمة
      await tester.pump(const Duration(seconds: 13));
      expect(find.text('ترجمة الإشارة إلى نص'), findsNothing);
      expect(find.byKey(const Key('sign-demo-badge')), findsNothing);

      // كتم الصوت وإيقاف الكاميرا
      await tester.tap(find.bySemanticsLabel('كتم الصوت'));
      await tester.pump();
      expect(find.bySemanticsLabel('تشغيل الصوت'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('إنهاء الجلسة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إنهاء'));
      await tester.pumpAndSettle();
      expect(find.byType(TherapistSessionReportScreen), findsOneWidget);
      expect(find.byType(TherapistVideoCallScreen), findsNothing);
    },
  );

  testWidgets(
    'Therapist app: children filters, child file, needs attention and messages',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: TherapistShell(
            auth: FakeAuthService(),
            therapist: demoTherapists.first,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Needs attention من الرئيسية ← Mark as reviewed
      // Therapist 23: الإشعارات ← "حالة تحتاج متابعة" (Therapist 14)
      await tester.tap(find.byTooltip('الإشعارات'));
      await tester.pumpAndSettle();
      expect(find.text('اليوم'), findsWidgets);
      expect(find.text('طلب حجز جديد'), findsOneWidget); // طلب مايا التجريبي
      await tester.tap(find.text('حالة تحتاج متابعة').first);
      await tester.pumpAndSettle();
      expect(find.text('حالات تحتاج متابعة'), findsOneWidget);
      expect(find.text('3 تنبيهات تحتاج إلى مراجعتك'), findsOneWidget);

      // Therapist 15: لينا (حالة حساسة) ← طلب حماية الطفل ← حالة الطلب (15.1)
      await tester.tap(find.text('طلب حماية الطفل'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('ولن يُرسل أي إشعار إلى ولي الأمر'),
        findsOneWidget,
      );
      expect(find.text('حزينة · العائلة'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('إرسال الطلب إلى الإدارة'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tapVisible(tester, find.text('إرسال الطلب إلى الإدارة'));
      expect(find.text('تم إرسال طلبك إلى الإدارة'), findsOneWidget);
      expect(find.text('قيد المراجعة'), findsOneWidget);
      expect(find.text('توتر داخل الأسرة، حزن متكرر'), findsOneWidget);
      expect(find.text('جلسة فيديو خاصة، سجل المشاعر'), findsOneWidget);
      final pending = protectionRequests.value.single;
      expect(pending.urgent, isTrue);
      // الجلسة مقفولة لحد موافقة الإدارة
      final start = find.widgetWithText(ElevatedButton, 'ابدأ الجلسة الخاصة');
      expect(tester.widget<ElevatedButton>(start).onPressed, isNull);
      approveProtectionRequest(pending.id);
      await tester.pumpAndSettle();
      expect(find.text('وافقت الإدارة على طلبك'), findsOneWidget);
      expect(tester.widget<ElevatedButton>(start).onPressed, isNotNull);
      await tester.tap(find.byTooltip('رجوع'));
      await tester.pumpAndSettle();
      expect(find.text('حالة طلب الحماية'), findsOneWidget);

      await tester.tap(find.text('تمت المراجعة').first);
      await tester.pumpAndSettle();
      expect(find.text('2 تنبيهات تحتاج إلى مراجعتك'), findsOneWidget);
      expect(find.text('تمت مراجعتها (2)'), findsOneWidget);
      await tester.tap(find.byTooltip('رجوع'));
      await tester.pumpAndSettle();
      expect(find.text('الإشعارات'), findsOneWidget);
      await tester.tap(find.byTooltip('رجوع'));
      await tester.pumpAndSettle();

      // أطفالي: فلتر "يحتاج انتباهاً" والبحث
      await tester.tap(find.bySemanticsLabel('أطفالي'));
      await tester.pumpAndSettle();
      expect(find.text('لينا عودة'), findsOneWidget);
      await tester.tap(find.textContaining('يحتاجون إلى متابعة ('));
      await tester.pumpAndSettle();
      expect(find.text('لينا عودة'), findsNothing);
      expect(find.text('عمر خليل'), findsOneWidget);
      await tester.tap(find.textContaining('الكل ('));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'منى');
      await tester.pumpAndSettle();
      expect(find.text('عمر خليل'), findsOneWidget);
      expect(find.text('آدم حسن'), findsNothing);
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();

      // ملف الطفل + تقرير
      await tester.tap(find.text('آدم حسن'));
      await tester.pumpAndSettle();
      expect(find.text('ملف الطفل'), findsOneWidget);
      expect(find.textContaining('لغة الإشارة الفلسطينية'), findsOneWidget);
      expect(find.text('● خطة الرعاية الشهرية · فعّالة'), findsOneWidget);
      // المحادثة لكل الأعمار ← "راسل آدم" موجود (وهو تحت 10: ردود تشجيع جاهزة)
      expect(find.text('راسل آدم'), findsOneWidget);

      // ملاحظة سريعة لسارة ← بتظهر بصفحتها الرئيسية
      await tester.tap(find.text('ملاحظة لـسارة'));
      await tester.pumpAndSettle();
      expect(find.text('ملاحظة سريعة لولي الأمر'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        'نلاحظ تحسّنًا في إشارات الروتين الصباحي.',
      );
      await tester.pump();
      await tester.tap(find.text('إرسال الملاحظة'));
      await tester.pumpAndSettle();
      expect(
        therapistNotes.value['آدم حسن']!.text,
        'نلاحظ تحسّنًا في إشارات الروتين الصباحي.',
      );

      // Therapist 19: التقرير الأسبوعي ← بيوصل لتاب تقارير ولي الأمر
      await tester.tap(find.text('اكتب تقريرًا'));
      await tester.pumpAndSettle();
      expect(find.text('كتابة التقرير الأسبوعي'), findsOneWidget);
      expect(find.text('+10% هذا الأسبوع'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('weekly-summary')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.byKey(const Key('weekly-summary')),
        'Great week with feelings signs.',
      );
      await tester.scrollUntilVisible(
        find.text('إرسال التقرير إلى ولي الأمر'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tapVisible(tester, find.text('إرسال التقرير إلى ولي الأمر'));
      expect(find.text('تم إرسال التقرير إلى سارة'), findsOneWidget);
      expect(
        weeklyReports.value.first.therapistView,
        'Great week with feelings signs.',
      );
      expect(weeklyReports.value.first.isNew, isTrue);
      await tester.tap(find.text('التقارير والملاحظات'));
      await tester.pumpAndSettle();
      expect(find.text('Great week with feelings signs.'), findsOneWidget);
      await tester.tap(find.byTooltip('رجوع'));
      await tester.pumpAndSettle();

      // الأرباح صارت تاب
      await tester.tap(find.bySemanticsLabel('الأرباح'));
      await tester.pumpAndSettle();
      expect(find.text('دفعات هذا الشهر'), findsOneWidget);
      expect(find.text('\$396.00'), findsWidgets); // 11 اشتراك × $36
      expect(
        find.text('تصلك مباشرة من الأهالي عبر بوابات الدفع'),
        findsOneWidget,
      );

      // الرسائل (Therapist 22): من أيقونة بالرئيسية، الكل / الأهل / الأطفال 10–16
      await tester.tap(find.bySemanticsLabel('الرئيسية'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('الرسائل'));
      await tester.pumpAndSettle();
      expect(find.byType(TherapistMessagesScreen), findsOneWidget);
      expect(find.text('الكل (3)'), findsOneWidget);
      expect(find.text('ولية أمر آدم'), findsOneWidget);
      expect(find.text('12 سنة · ملاحظات الطفل'), findsOneWidget);
      expect(
        find.textContaining('ملاحظات قصيرة تختفي بعد 24 ساعة'),
        findsOneWidget,
      );
      await tester.tap(find.text('الأهل (2)'));
      await tester.pumpAndSettle();
      expect(find.text('سارة حسن'), findsOneWidget);
      expect(find.text('منى عودة'), findsOneWidget);
      expect(find.text('يوسف صالح'), findsNothing);
      await tester.tap(find.text('الأطفال 10–16 (1)'));
      await tester.pumpAndSettle();
      expect(find.text('يوسف صالح'), findsOneWidget);
      expect(find.text('سارة حسن'), findsNothing);

      // ما في "رسالة جديدة": المحادثات بتنضاف لحالها مع الحجز
      expect(find.byTooltip('رسالة جديدة'), findsNothing);
      await tester.tap(find.text('يوسف صالح'));
      await tester.pumpAndSettle();
      expect(find.byType(TherapistChatScreen), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        'Hi Yousef! Ready for today?',
      );
      await tester.tap(find.byTooltip('إرسال'));
      await tester.pumpAndSettle();
      expect(find.text('Hi Yousef! Ready for today?'), findsOneWidget);
    },
  );

  test('Real therapist account: chats come from linked families with the intro line', () {
    demoMode = false;
    addTearDown(() => demoMode = true);
    therapistChildren.value = const [];
    expect(therapistChatList(), isEmpty);
  });

  testWidgets('SignIn validates, rejects wrong password, then opens Home', (
    tester,
  ) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (
        name: 'Test User',
        password: 'secret123',
      )
      ..verifiedEmails.add('test@example.com');
    await pumpApp(tester, _phone, auth: auth);
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();

    await tester.tap(signInButton);
    await tester.pumpAndSettle();
    expect(
      find.text('يرجى إدخال البريد الإلكتروني وكلمة المرور'),
      findsOneWidget,
    );

    // الخانة Default بدون إطار، ولما تنكبس بيصير إطارها Primary Normal
    final emailField = find.byType(TextField).first;
    final decoration = tester.widget<TextField>(emailField).decoration!;
    expect(
      (decoration.enabledBorder! as OutlineInputBorder).borderSide.color,
      Colors.transparent,
    );
    expect(
      (decoration.focusedBorder! as OutlineInputBorder).borderSide.color,
      AppColors.primary,
    );
    await tester.tap(emailField);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(emailField).focusNode?.hasFocus ??
          FocusManager.instance.primaryFocus != null,
      isTrue,
    );

    await fillSignIn(tester, 'test@example.com', 'wrong');
    await tester.tap(signInButton);
    await tester.pumpAndSettle();
    expect(
      find.text('البريد الإلكتروني أو كلمة المرور غير صحيحة.'),
      findsOneWidget,
    );
    expect(find.byType(GuardianHomeScreen), findsNothing);

    await fillSignIn(tester, 'test@example.com', 'secret123');
    await tester.tap(signInButton);
    await tester.pumpAndSettle();
    expect(find.byType(GuardianHomeScreen), findsOneWidget);

    // Log out بيودّي على شاشة SignIn مباشرة (مش السبلاش)
    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();
    expect(find.text('test@example.com'), findsOneWidget);
    final logOutButton = find.widgetWithText(TextButton, 'تسجيل الخروج');
    await tester.dragUntilVisible(
      logOutButton,
      find.byType(ListView),
      const Offset(0, -300),
    );
    await tester.ensureVisible(logOutButton);
    await tester.pumpAndSettle();

    // Cancel بالديالوج: بيضل مسجّل دخول
    await tester.tap(logOutButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(auth.currentUser, isNotNull);

    await tester.tap(logOutButton);
    await tester.pumpAndSettle();
    expect(
      find.text('هل أنت متأكد أنك تريد تسجيل الخروج من حساب ولي الأمر؟'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'تسجيل الخروج'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 1)),
    );
    await tester.pumpAndSettle();
    expect(auth.currentUser, isNull);
    // بيانات الحساب انمسحت (بوضع الـ Demo بترجع البيانات التجريبية الأصلية)
    expect(hasGuardianPin, isFalse);
    expect(find.byType(GuardianHomeScreen), findsNothing);
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.text('أهلاً بك في '), findsNothing); // مش شاشة السبلاش
    // ما في شاشة وراها: سهم الرجوع مخفي، والتنقل لـ Signup والرجوع شغال
    // (بشاشة SignIn السهم بيضل حاجز مكانه بس مخفي وما بينكبس)
    expect(
      tester
          .widget<Visibility>(
            find.ancestor(
              of: find.byIcon(Icons.arrow_back_ios_new),
              matching: find.byType(Visibility),
            ),
          )
          .visible,
      isFalse,
    );
    await tester.tap(find.text('إنشاء حساب'));
    await tester.pumpAndSettle();
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_ios_new), findsNothing);
    await tester.tap(find.text('سجّل الدخول'));
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  testWidgets('SignIn with an unverified email opens the verification screen', (
    tester,
  ) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (
        name: 'Test User',
        password: 'secret123',
      );
    await pumpApp(tester, _phone, auth: auth);
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();
    await fillSignIn(tester, 'test@example.com', 'secret123');
    await tester.tap(signInButton);
    await tester.pumpAndSettle();

    expect(find.byType(VerifyEmailScreen), findsOneWidget);
    expect(find.byType(GuardianHomeScreen), findsNothing);
  });

  for (final screen in ['تسجيل الدخول', 'إنشاء حساب']) {
    testWidgets('Google button on $screen signs in and opens Home', (
      tester,
    ) async {
      final auth = await pumpApp(tester, _small);
      await tapVisible(tester, find.text(screen));
      final googleButton = find.widgetWithText(SocialButton, 'G');

      // المستخدم سكّر نافذة جوجل: ما بيصير شي ولا بتطلع رسالة خطأ
      await tapVisible(tester, googleButton);
      expect(find.byType(GuardianHomeScreen), findsNothing);
      expect(find.byType(SnackBar), findsNothing);

      auth.googleAccount = (name: 'Google User', email: 'g.user@gmail.com');
      await tapVisible(tester, googleButton);
      expect(find.byType(GuardianHomeScreen), findsOneWidget);
      expect(find.textContaining(' يا Google'), findsOneWidget);
      expect(find.byType(VerifyEmailScreen), findsNothing);
    });

    testWidgets('Only Google sign-in on $screen (no Apple / Facebook)', (
      tester,
    ) async {
      final auth = await pumpApp(tester, _small);
      await tapVisible(tester, find.text(screen));

      expect(find.byIcon(Icons.apple), findsNothing);
      expect(find.byIcon(Icons.facebook), findsNothing);
      expect(find.byType(GoogleG), findsOneWidget);

      expect(auth.currentUser, isNull);
      expect(find.byType(GuardianHomeScreen), findsNothing);
    });
  }

  testWidgets('a verified signed-in user starts on Home', (tester) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (
        name: 'Test User',
        password: 'secret123',
      )
      ..verifiedEmails.add('test@example.com');
    await auth.signIn(email: 'test@example.com', password: 'secret123');
    await pumpApp(tester, _phone, auth: auth);

    expect(find.byType(GuardianHomeScreen), findsOneWidget);
  });

  testWidgets('Home falls back to "" without a display name', (tester) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (name: '', password: 'secret123')
      ..verifiedEmails.add('test@example.com');
    await auth.signIn(email: 'test@example.com', password: 'secret123');
    await pumpApp(tester, _phone, auth: auth);

    expect(
      find.textContaining(RegExp(r'^(صباح الخير|نهارك سعيد|مساء الخير)$')),
      findsOneWidget,
    );
  });

  testWidgets('Home has no overflow on a small screen and tabs switch', (
    tester,
  ) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (
        name: 'Test User',
        password: 'secret123',
      )
      ..verifiedEmails.add('test@example.com');
    await auth.signIn(email: 'test@example.com', password: 'secret123');
    await pumpApp(tester, _small, auth: auth);

    // بننزل لآخر الصفحة عشان كل البطاقات تنبني
    await tester.dragUntilVisible(
      find.text('متابعة الكورس'),
      find.byType(ListView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();

    // كل تاب بيفتح صفحته، وشارة الرسائل بتختفي بعد فتحها
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    // لكل تاب: نص مميز بأول الصفحة ونص بآخرها (بننزل لعنده عشان كل
    // المحتوى ينبني وأي overflow يبيّن)
    const tabs = {
      'تعلّم': ('تعلّم لغة الإشارة', 'نصيحة تدريب لولي الأمر'),
      'جلساتي': ('أخصائية آدم', 'أخصائية آدم'),
      'التقارير': ('أحدث تقرير', '31 آب – 6 أيلول 2026'),
      'حسابي': ('حساب ولي الأمر', 'المساعدة والدعم'),
    };
    for (final MapEntry(key: tab, value: (top, bottom)) in tabs.entries) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      expect(find.text(top), findsOneWidget);
      expect(find.byType(GuardianHomeScreen), findsNothing);
      if (bottom != top) {
        await tester.dragUntilVisible(
          find.text(bottom),
          find.byType(ListView),
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();
      }
    }

    // تاب Reports: التبديل بين Overview و Weekly Reports
    await tester.tap(find.text('التقارير'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('نظرة عامة'));
    await tester.pumpAndSettle();
    expect(find.text('تقدّم خطة الرعاية'), findsOneWidget);
    expect(find.text('أحدث تقرير'), findsNothing);

    // بننزل لآخر الـ Overview (عشان كل البطاقات تنبني) وبنرجع منه لـ Weekly
    await tester.dragUntilVisible(
      find.text('عرض التقرير الأسبوعي'),
      find.byType(ListView),
      const Offset(0, -300),
    );
    await tester.ensureVisible(find.text('عرض التقرير الأسبوعي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عرض التقرير الأسبوعي'));
    await tester.pumpAndSettle();
    expect(find.text('تقدّم خطة الرعاية'), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(find.text('أحدث تقرير'), findsOneWidget);
    expect(find.text('2'), findsNothing);
    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.byType(GuardianHomeScreen), findsOneWidget);
  });

  testWidgets('Messages opens a chat and sends text (no video sharing)', (
    tester,
  ) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (
        name: 'Test User',
        password: 'secret123',
      )
      ..verifiedEmails.add('test@example.com');
    await auth.signIn(email: 'test@example.com', password: 'secret123');
    await pumpApp(tester, _small, auth: auth);

    await tester.tap(find.byTooltip('الرسائل'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('د. ملك المسلاتي'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.text('متصل الآن'), findsOneWidget);
    // شاشة المحادثة بتغطي البوتم ناف
    expect(find.text('التقارير'), findsNothing);

    // الكيبورد مفتوح: لازم ما يصير overflow
    tester.view.viewInsets = const FakeViewPadding(bottom: 250);
    await tester.pumpAndSettle();

    // زر الإرسال مطفي لحد ما ينكتب نص
    final sendButton = find.widgetWithIcon(IconButton, Icons.send_rounded);
    expect(tester.widget<IconButton>(sendButton).onPressed, isNull);
    await tester.enterText(find.byType(TextField), '  Thank you!  ');
    await tester.pump();
    await tester.tap(sendButton);
    await tester.pumpAndSettle();
    expect(find.text('Thank you!'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();

    // ما في مشاركة فيديو بالمحادثة، بس زر مكالمة الفيديو فوق
    expect(find.byIcon(Icons.video_call_outlined), findsNothing);
    expect(find.text('Adam practicing "water"'), findsNothing);
    expect(find.byIcon(Icons.videocam_outlined), findsOneWidget);
    // الفيديو بس بجلسة محجوزة: بيشرح متى الجلسة الجاية
    await tester.tap(find.byIcon(Icons.videocam_outlined));
    await tester.pumpAndSettle();
    expect(
      find.text('مكالمات الفيديو تتم في الجلسات المحجوزة'),
      findsOneWidget,
    );
    await tester.tap(find.text('حسناً'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsNothing);
    expect(find.text('المحادثات'), findsOneWidget);
  });

  testWidgets('Profile opens Settings, Edit Profile and Contact Support', (
    tester,
  ) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (
        name: 'Test User',
        password: 'secret123',
      )
      ..verifiedEmails.add('test@example.com');
    await auth.signIn(email: 'test@example.com', password: 'secret123');
    await pumpApp(tester, _small, auth: auth);
    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();

    // بننزل بالليست المفتوحة لحد ما يبيّن الويدجت وبنكبسه
    Future<void> scrollAndTap(Finder finder) async {
      await tester.dragUntilVisible(
        finder,
        find.byType(ListView).last,
        const Offset(0, -150),
      );
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> back() async {
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new).last);
      await tester.pumpAndSettle();
    }

    // ---- Edit Profile: بيانات المستخدم الحقيقية ----
    await tester.tap(find.text('حساب ولي الأمر'));
    await tester.pumpAndSettle();
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Test User'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'test@example.com'), findsOneWidget);
    await tester.dragUntilVisible(
      find.textContaining('تُستخدم هذه المعلومات'),
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.byType(EditProfileScreen), findsNothing);
    expect(find.text('تم تحديث الملف الشخصي'), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.byType(ProfileScreen)))
        .clearSnackBars();
    await tester.pumpAndSettle();

    // ---- Settings ----
    await scrollAndTap(find.text('الإعدادات'));
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('التقارير'), findsNothing); // بتغطي البوتم ناف

    // التطبيق عربي بس: ما في اختيار لغة. الوضع الليلي باقي
    expect(find.text('اللغة'), findsNothing);
    // الوضع الليلي: الألوان بتتبدّل والواجهة بترجع على Settings
    expect(tester.widget<Switch>(find.byType(Switch).last).value, isFalse);
    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(appDarkMode, isTrue);
    expect(AppColors.background.toARGB32(), 0xFF121212);
    expect(AppColors.textDark.toARGB32(), 0xFFE0E0E0);
    expect(tester.widget<Switch>(find.byType(Switch).last).value, isTrue);
    expect(
      (await SharedPreferences.getInstance()).getBool('dark_mode'),
      isTrue,
    );
    // نرجع للنهاري ونكمّل
    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();
    expect(appDarkMode, isFalse);
    expect(AppColors.background.toARGB32(), 0xFFF8FCFC);

    await scrollAndTap(find.text('عن عَبِّر'));
    expect(find.byType(AboutScreen), findsOneWidget);
    await tester.dragUntilVisible(
      find.textContaining('جميع الحقوق محفوظة'),
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    await back();
    await back();
    expect(find.byType(SettingsScreen), findsNothing);

    // ---- Contact Support ----
    await scrollAndTap(find.text('المساعدة والدعم'));
    expect(find.byType(ContactSupportScreen), findsOneWidget);
    await tester.tap(find.text('إرسال الطلب'));
    await tester.pumpAndSettle();
    expect(find.text('يرجى تعبئة الفئة والموضوع والرسالة'), findsOneWidget);
    expect(find.byType(ContactSupportScreen), findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.text('إرسال الطلب')))
        .clearSnackBars();
    await tester.pumpAndSettle();

    // نص الـ hint نفسه ما بيستقبل لمس، فبنكبس على القائمة كلها
    await scrollAndTap(find.byType(DropdownButtonFormField<String>));
    await tester.tap(find.text('مشكلة تقنية').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'صف المشكلة باختصار'),
      'App issue',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'أخبرنا بما حدث وكيف يمكننا المساعدة...'),
      'Something went wrong',
    );
    await scrollAndTap(find.text('أرفق لقطة شاشة'));
    expect(find.text('تم إرفاق الصورة · اضغط للإزالة'), findsOneWidget);

    // الكيبورد مفتوح: لازم ما يصير overflow
    tester.view.viewInsets = const FakeViewPadding(bottom: 250);
    await tester.pumpAndSettle();
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();

    // نافذة "تم إرسال الطلب" برقم الطلب، وبعد ما تتسكّر بنرجع عالـ Profile
    await tester.tap(find.text('إرسال الطلب'));
    await tester.pumpAndSettle();
    expect(find.text('تم إرسال الطلب'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^#ABR-\d{4}$')), findsOneWidget);
    expect(find.byType(ContactSupportScreen), findsOneWidget);
    await tester.tapAt(const Offset(5, 5)); // الضغط برا النافذة
    await tester.pumpAndSettle();
    expect(find.text('تم إرسال الطلب'), findsNothing);
    expect(find.byType(ContactSupportScreen), findsNothing);
    expect(find.byType(ProfileScreen), findsOneWidget);

    // Message Therapist: بيسكّر الدعم وبيفتح تاب الرسائل
    await scrollAndTap(find.text('المساعدة والدعم'));
    await scrollAndTap(find.text('مراسلة الأخصائي'));
    expect(find.byType(ContactSupportScreen), findsNothing);
    expect(find.text('المحادثات'), findsOneWidget);
  });

  for (final size in [_small, _phone]) {
    testWidgets(
      'Billing and Change Password screens work at ${size.width.toInt()}px',
      (tester) async {
        final auth = FakeAuthService()
          ..accounts['test@example.com'] = (
            name: 'Test User',
            password: 'secret123',
          )
          ..verifiedEmails.add('test@example.com');
        await auth.signIn(email: 'test@example.com', password: 'secret123');
        await pumpApp(tester, size, auth: auth);
        await tester.tap(find.text('حسابي'));
        await tester.pumpAndSettle();

        Future<void> scrollAndTap(Finder finder) async {
          await tester.dragUntilVisible(
            finder,
            find.byType(ListView).last,
            const Offset(0, -150),
          );
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        // بننزل لآخر الصفحة المفتوحة عشان كل المحتوى ينبني وأي overflow يبيّن
        Future<void> scrollToEnd() async {
          await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
          await tester.pumpAndSettle();
        }

        Future<void> back() async {
          await tester.tap(find.byIcon(Icons.arrow_back_ios_new).last);
          await tester.pumpAndSettle();
        }

        void clearSnacks() {
          ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
              .clearSnackBars();
        }

        // ---- Settings → Change Password ----
        await scrollAndTap(find.text('الإعدادات'));
        await scrollAndTap(find.text('تغيير كلمة المرور'));
        expect(find.byType(ChangePasswordScreen), findsOneWidget);
        await scrollToEnd();

        final update = find.text('تحديث كلمة المرور');
        Future<void> submitExpecting(String message) async {
          await tester.tap(update);
          await tester.pumpAndSettle();
          expect(find.text(message), findsOneWidget);
          clearSnacks();
          await tester.pumpAndSettle();
        }

        await submitExpecting('يرجى إدخال كلمة المرور الحالية');
        await tester.drag(find.byType(ListView).last, const Offset(0, 3000));
        await tester.pumpAndSettle();
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'secret123');
        await tester.enterText(fields.at(1), 'weak');
        await submitExpecting('كلمة المرور الجديدة لا تستوفي الشروط');
        await tester.enterText(fields.at(1), 'Strong123');
        await tester.enterText(fields.at(2), 'Strong124');
        await tester.pumpAndSettle();
        await scrollToEnd();
        // الشروط الأربعة صارت محققة (8 أحرف، حرف كبير، حرف صغير، رقم)
        expect(find.byIcon(Icons.check_circle), findsNWidgets(4));
        await submitExpecting('كلمتا المرور غير متطابقتين');

        // Forgot Password? بيفتح الشاشة الموجودة (الرابط فوق، فبنرجع لأول الصفحة)
        await tester.drag(find.byType(ListView).last, const Offset(0, 3000));
        await tester.pumpAndSettle();
        await scrollAndTap(find.text('نسيت كلمة المرور؟'));
        expect(find.byType(ForgotPasswordScreen), findsOneWidget);
        await back();
        expect(find.byType(ChangePasswordScreen), findsOneWidget);

        // خانة التأكيد هي آخر خانة، وعالشاشة الصغيرة ما بتنبني إلا لما ننزل لعندها
        await tester.drag(find.byType(ListView).last, const Offset(0, 3000));
        await tester.pumpAndSettle();
        await tester.dragUntilVisible(
          find.text('تأكيد كلمة المرور الجديدة'),
          find.byType(ListView).last,
          const Offset(0, -100),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).last, 'Strong123');
        await tester.tap(update);
        await tester.pumpAndSettle();
        expect(find.byType(ChangePasswordScreen), findsNothing);
        expect(find.text('تم تحديث كلمة المرور'), findsOneWidget);
      },
    );
  }

  testWidgets('card texts are not cut off on a Pixel-4-width screen', (
    tester,
  ) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (
        name: 'Test User',
        password: 'secret123',
      )
      ..verifiedEmails.add('test@example.com');
    await auth.signIn(email: 'test@example.com', password: 'secret123');
    // عرض إيموليتر Pixel 4 (393) مع مسافة 24 من الحواف
    await pumpApp(tester, const Size(393, 851), auth: auth);

    // النص كامل (بدون ...) وعلى سطر واحد
    void expectFullSingleLine(String text) {
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text(text).first,
      );
      expect(
        paragraph.didExceedMaxLines,
        isFalse,
        reason: '"$text" is truncated',
      );
      final lineHeight = paragraph.getFullHeightForCaret(
        const TextPosition(offset: 0),
      );
      expect(
        paragraph.size.height,
        lessThan(lineHeight * 1.5),
        reason: '"$text" wraps',
      );
    }

    // Home: بطاقة الطفل
    expectFullSingleLine('آدم حسن');
    expectFullSingleLine('8 سنوات  •  د. ملك المسلاتي');

    // Reports: بطاقة الطفل
    await tester.tap(find.text('التقارير'));
    await tester.pumpAndSettle();
    expectFullSingleLine('آدم حسن');
    expectFullSingleLine('الأخصائية: د. ملك المسلاتي');
    // بالعربي (من اليمين لليسار) زر التبديل على يسار النص
    final subtitleLeft = tester
        .getTopLeft(find.text('الأخصائية: د. ملك المسلاتي').first)
        .dx;
    final switchRight = tester
        .getTopRight(find.widgetWithText(OutlinedButton, 'تبديل'))
        .dx;
    expect(subtitleLeft - switchRight, greaterThanOrEqualTo(6));

    // Profile: النص ما بيلزق بالشارة
    await tester.tap(find.text('حسابي'));
    await tester.pumpAndSettle();
    expectFullSingleLine('إدارة ملفات الأطفال والتبديل بينها');
    final textLeft = tester
        .getTopLeft(find.text('إدارة ملفات الأطفال والتبديل بينها'))
        .dx;
    final badgeRight = tester.getTopRight(find.text('2 نشط')).dx;
    expect(textLeft - badgeRight, greaterThanOrEqualTo(8));
  });

  testWidgets(
    'Terms: accepting from Signup ticks the checkbox; Settings is read-only',
    (tester) async {
      await pumpApp(tester, _small);
      await tester.tap(find.text('إنشاء حساب'));
      await tester.pumpAndSettle();

      // بنشيل الموافقة الافتراضية أول، وبعدين بنوافق من شاشة الشروط
      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      await tester.pumpAndSettle();
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      expect(tester.widget<Checkbox>(checkbox).value, isFalse);

      await tester.tap(find.text('الشروط والأحكام'));
      await tester.pumpAndSettle();
      expect(find.byType(TermsScreen), findsOneWidget);
      expect(find.text('1. قبول الشروط'), findsOneWidget);
      final accept = find.widgetWithText(ElevatedButton, 'موافقة ومتابعة');
      expect(
        tester.widget<ElevatedButton>(accept).onPressed,
        isNull,
      ); // قبل الموافقة
      await tester.tap(find.textContaining('قرأتُ شروط الخدمة'));
      await tester.pumpAndSettle();
      expect(tester.widget<ElevatedButton>(accept).onPressed, isNotNull);
      await tester.tap(accept);
      await tester.pumpAndSettle();
      expect(find.byType(TermsScreen), findsNothing);
      expect(tester.widget<Checkbox>(checkbox).value, isTrue);

      // الرجوع بدون موافقة ما بيغيّر شي
      await tester.tap(checkbox);
      await tester.pumpAndSettle();
      await tester.tap(find.text('الشروط والأحكام'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new).last);
      await tester.pumpAndSettle();
      expect(tester.widget<Checkbox>(checkbox).value, isFalse);
    },
  );

  testWidgets('Terms from Settings has no accept button', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('الشروط وسياسة الخصوصية'),
      find.byType(ListView),
      const Offset(0, -150),
    );
    await tester.ensureVisible(find.text('الشروط وسياسة الخصوصية'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الشروط وسياسة الخصوصية'));
    await tester.pumpAndSettle();
    expect(find.byType(TermsScreen), findsOneWidget);
    expect(find.text('موافقة ومتابعة'), findsNothing);
    // ثلاث أقسام مرتبة: الخدمة، الدفع، الخصوصية
    expect(find.text('شروط الخدمة'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('الدفع والاشتراكات'),
      find.byType(ListView).last,
      const Offset(0, -300),
    );
    expect(find.text('1. كيف يتم الدفع'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('سياسة الخصوصية'),
      find.byType(ListView).last,
      const Offset(0, -300),
    );
    await tester.dragUntilVisible(
      find.text('2. بصمة الوجه والكاميرا'),
      find.byType(ListView).last,
      const Offset(0, -300),
    );
    expect(find.textContaining('تُحفظ على جهازك فقط'), findsOneWidget);
  });

  testWidgets('Signup spacing matches the design', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 24); // شريط الساعة
    await pumpApp(tester, const Size(393, 851));
    await tester.tap(find.text('إنشاء حساب'));
    await tester.pumpAndSettle();

    double top(Finder f) => tester.getTopLeft(f).dy;
    double bottom(Finder f) => tester.getBottomLeft(f).dy;

    // الشعار على بعد 66 من أعلى الشاشة
    expect(top(find.byType(AbberLogo)), moreOrLessEquals(66, epsilon: 0.5));

    // 16 بين الخانات
    final fields = find.byType(AuthInputField);
    for (var i = 0; i < 3; i++) {
      expect(
        top(fields.at(i + 1)) - bottom(fields.at(i)),
        moreOrLessEquals(16, epsilon: 0.5),
      );
    }

    // 24 بين آخر خانة وسطر الموافقة، و24 بينه وبين زر Signup
    final agreeRow = find
        .ancestor(of: find.byType(Checkbox), matching: find.byType(Row))
        .first;
    expect(
      top(agreeRow) - bottom(fields.at(3)),
      moreOrLessEquals(24, epsilon: 0.5),
    );
    final button = find.widgetWithText(ElevatedButton, 'إنشاء حساب');
    expect(top(button) - bottom(agreeRow), moreOrLessEquals(24, epsilon: 0.5));

    // 24 بين الزر وسطر Already have an account
    expect(
      top(find.text('لديك حساب؟ ')) - bottom(button),
      moreOrLessEquals(24, epsilon: 0.5),
    );
  });

  // ===================== Link Therapist =====================

  Future<void> pumpSignedIn(WidgetTester tester, Size size) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (
        name: 'Test User',
        password: 'secret123',
      )
      ..verifiedEmails.add('test@example.com');
    await auth.signIn(email: 'test@example.com', password: 'secret123');
    await pumpApp(tester, size, auth: auth);
  }

  // المحتوى بالـ ListView بيتبنى بس لما ينزل لعنده، فبنمرّر لحد ما يبيّن
  Future<void> reveal(WidgetTester tester, Finder f) async {
    await tester.dragUntilVisible(
      f,
      find.byType(ListView).last,
      const Offset(0, -150),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapShown(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  // ===================== حجز أول جلسة (طلب ← موافقة ← دفع ← تأكيد) =====================

  for (final size in [_small, _phone]) {
    final w = size.width.toInt();

    testWidgets(
      'Browse therapists → filters → book the first session → request sent (${w}px)',
      (tester) async {
        currentChildIndex.value = 1; // مايا: بدون أخصائي
        await pumpSignedIn(tester, size);
        // الرئيسية: بطاقة الخطة بتدل على التصفّح
        await tapShown(tester, find.text('ابحث عن أخصائي لـ مايا'));
        expect(find.byType(TherapistsBrowseScreen), findsOneWidget);
        expect(find.text('3 أخصائيين متاحين'), findsOneWidget);

        // البحث بالاسم
        final search = find.descendant(
          of: find.byType(TherapistsBrowseScreen),
          matching: find.byType(TextField),
        );
        await tester.enterText(search, 'سارة');
        await tester.pumpAndSettle();
        expect(find.text('1 أخصائيين متاحين'), findsOneWidget);
        await tester.enterText(search, '');
        await tester.pumpAndSettle();

        // الفلاتر: ذكر ← محمد بس، وبعدين مسح الكل
        await tester.tap(find.bySemanticsLabel('الفلاتر'));
        await tester.pumpAndSettle();
        expect(find.byType(TherapistFiltersScreen), findsOneWidget);
        await tapShown(tester, find.widgetWithText(AbberChip, 'ذكر'));
        await tester.tap(find.text('عرض النتائج'));
        await tester.pumpAndSettle();
        expect(find.text('1 أخصائيين متاحين'), findsOneWidget);
        expect(find.text('أ. محمد العلي'), findsOneWidget);
        await tester.tap(find.text('مسح الكل'));
        await tester.pumpAndSettle();
        expect(find.text('3 أخصائيين متاحين'), findsOneWidget);

        // احجز الآن ← أول جلسة (اليوم خميس 15 تشرين الأول ← الإثنين 19 متاح)
        await tapShown(tester, find.text('احجز الآن').first);
        expect(find.byType(SelectDateTimeScreen), findsOneWidget);
        expect(find.text('● أول جلسة'), findsOneWidget);
        await reveal(tester, find.byKey(const ValueKey('day-10-19')));
        await tapShown(tester, find.byKey(const ValueKey('day-10-19')));
        await reveal(tester, find.byKey(const ValueKey('slot-4:00 م')));
        await tapShown(tester, find.byKey(const ValueKey('slot-4:00 م')));
        await tester.tap(find.text('مراجعة الحجز'));
        await tester.pumpAndSettle();
        expect(find.byType(ReviewBookingScreen), findsOneWidget);
        await reveal(tester, find.text('أذونات المشاركة'));
        await tester.tap(find.text('إرسال طلب الحجز'));
        await tester.pump();
        expect(find.text('تم إرسال طلب الحجز بنجاح'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 1500));
        await tester.pumpAndSettle();

        // طلب الحجز قيد المراجعة
        expect(find.byType(LinkRequestScreen), findsOneWidget);
        expect(find.text('طلب الحجز قيد المراجعة'), findsOneWidget);
        final maya = demoChildren[1];
        expect(linkStatusOf(maya), LinkStatus.pending);
        expect(
          linkRequests.value[maya.name]!.firstSession,
          DateTime(2026, 10, 19, 16),
        );
        expect(
          find.textContaining(
            RegExp(r'^أُرسل اليوم الساعة \d{1,2}:\d{2} (ص|م)$'),
          ),
          findsOneWidget,
        );

        // إلغاء الطلب
        await reveal(tester, find.text('إلغاء الطلب'));
        await tester.tap(find.text('إلغاء الطلب'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('إلغاء الطلب').last);
        await tester.pumpAndSettle();
        expect(linkStatusOf(maya), LinkStatus.none);
        expect(find.byType(LinkRequestScreen), findsNothing);
      },
    );

    testWidgets(
      'Approved → transfer to the therapist + receipt → therapist confirms (${w}px)',
      (tester) async {
        await pumpSignedIn(tester, size);
        final maya = demoChildren[1];
        final malak = demoTherapists.first;
        sendLinkRequest(maya, malak, firstSession: DateTime(2026, 10, 19, 16));
        final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
        nav.push(
          MaterialPageRoute(builder: (_) => LinkRequestScreen(child: maya)),
        );
        await tester.pumpAndSettle();
        expect(find.text('طلب الحجز قيد المراجعة'), findsOneWidget);

        // الأخصائية وافقت ← فاتورة، والتحويل لها مباشرة خلال 24 ساعة
        respondToLinkRequest(maya.name, accept: true);
        await tester.pumpAndSettle();
        expect(find.text('دفع الخطة الشهرية'), findsOneWidget);
        expect(find.text('وافقت ${malak.name} على الموعد'), findsOneWidget);
        expect(
          find.textContaining(
            RegExp(r'^متبقٍ 23 ساعة و5\d دقيقة$|^متبقٍ 24 ساعة$'),
          ),
          findsOneWidget,
        );
        expect(bookingDbStatus(linkStatusOf(maya)), 'WAITING_PAYMENT');
        // بيانات حساب الأخصائية (بتظهر بس بعد القبول) + تغيير الطريقة
        await reveal(tester, find.byKey(const ValueKey('payee-details')));
        expect(find.text('0599 123 456'), findsOneWidget);
        await reveal(tester, find.text('بنك فلسطين'));
        await tester.tap(find.text('بنك فلسطين'));
        await tester.pumpAndSettle();
        expect(find.text('PS92 PALS 0000 0000 0400 1234 5678'), findsOneWidget);
        expect(find.text('\$36'), findsWidgets);

        // «أرسلت الدفعة» مقفول لحد ما يرفع الإيصال
        final sent = find.text('أرسلت الدفعة');
        expect(
          tester
              .widget<ElevatedButton>(
                find.ancestor(of: sent, matching: find.byType(ElevatedButton)),
              )
              .onPressed,
          isNull,
        );
        await reveal(tester, find.byKey(const ValueKey('receipt-upload')));
        await tester.tap(find.byKey(const ValueKey('receipt-upload')));
        await tester.pumpAndSettle();
        expect(find.text('تم إرفاق الإيصال'), findsOneWidget);
        await tester.tap(sent);
        await tester.pumpAndSettle();
        await tester.drag(
          find.byType(ListView).last,
          const Offset(0, 3000),
        ); // لفوق
        await tester.pumpAndSettle();
        expect(linkStatusOf(maya), LinkStatus.paymentReview);
        expect(find.text('بانتظار تأكيد الأخصائية'), findsOneWidget);
        expect(
          find.text('حوّلت المبلغ عبر بنك فلسطين وأرفقت الإيصال.'),
          findsOneWidget,
        );

        // الأخصائية قالت «لم تصلني» ← 18.7، وبعدين أكّدت ← PAID
        reportPaymentMissing(maya.name);
        await tester.pumpAndSettle();
        expect(find.text('لم تؤكد الأخصائية وصول الدفعة'), findsOneWidget);
        expect(find.text('إعادة إرسال الإيصال'), findsOneWidget);
        resendReceipt(maya.name, 'IMG_2042.jpg');
        await tester.pumpAndSettle();
        expect(find.text('بانتظار تأكيد الأخصائية'), findsOneWidget);
        confirmPaymentReceived(maya.name);
        await tester.pumpAndSettle();
        expect(payments.value.single.status, 'تم السداد');
        expect(payments.value.single.method, 'بنك فلسطين');
        expect(bookingDbStatus(linkStatusOf(maya)), 'PAID');
        expect(linkStatusOf(maya), LinkStatus.linked);
        expect(subscriptionOf(currentChildFor(maya)), isNotNull);
        expect(
          nextBookingOf(currentChildFor(maya))!.start,
          DateTime(2026, 10, 19, 16),
        );
        expect(find.text('تم حجز جلستك!'), findsOneWidget);
      },
    );
  }

  testWidgets('Declined → choose another time for the same therapist', (
    tester,
  ) async {
    await pumpSignedIn(tester, _phone);
    final maya = demoChildren[1];
    sendLinkRequest(
      maya,
      demoTherapists.first,
      firstSession: DateTime(2026, 10, 19, 16),
    );
    respondToLinkRequest(maya.name, accept: false);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => LinkRequestScreen(child: maya)));
    await tester.pumpAndSettle();
    expect(find.text('لم يتم تأكيد الحجز'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'^رُفض اليوم الساعة \d{1,2}:\d{2} (ص|م)$')),
      findsOneWidget,
    );
    await tester.tap(find.text('اختيار موعد آخر'));
    await tester.pumpAndSettle();
    expect(find.byType(SelectDateTimeScreen), findsOneWidget);
    expect(linkStatusOf(maya), LinkStatus.none);
  });

  testWidgets('Payment deadline passes → the approval is dropped', (
    tester,
  ) async {
    final maya = demoChildren[1];
    sendLinkRequest(
      maya,
      demoTherapists.first,
      firstSession: DateTime(2026, 10, 19, 16),
    );
    linkRequests.value = {
      maya.name: linkRequests.value[maya.name]!.copyWith(
        status: LinkStatus.accepted,
        respondedAt: DateTime.now().subtract(const Duration(hours: 25)),
      ),
    };
    expect(linkStatusOf(maya), LinkStatus.none);
  });

  testWidgets(
    'Sessions tab: no therapist → browse and top rated; with therapist → plan and next session',
    (tester) async {
      await pumpSignedIn(tester, _phone);
      await tester.tap(find.text('جلساتي').last);
      await tester.pumpAndSettle();
      // آدم: أخصائيته وخطته المفعّلة وجلسته الجاية
      expect(find.text('أخصائية آدم'), findsOneWidget);
      expect(find.text('مفعّلة'), findsOneWidget);
      expect(find.text('حجزت جلسة واحدة من جلستين هذا الشهر'), findsOneWidget);
      expect(find.text('الجلسة القادمة'), findsWidgets);

      // مايا: ما إلها أخصائي
      currentChildIndex.value = 1;
      await tester.pumpAndSettle();
      expect(find.text('لا يوجد أخصائي لـ مايا بعد'), findsOneWidget);
      expect(find.text('الأعلى تقييمًا'), findsOneWidget);
      await tapShown(tester, find.text('تصفّح الأخصائيين'));
      expect(find.byType(TherapistsBrowseScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Plan ending soon → transfer + receipt → therapist confirms → renewed',
    (tester) async {
      final adam = demoChildren.first;
      final s = subscriptions.value[adam.name]!;
      final now = DateTime(2026, 10, 15);
      subscriptions.value = {
        adam.name: CareSubscription(
          childName: adam.name,
          therapist: s.therapist,
          start: now.subtract(const Duration(days: 28)),
          ends: now.add(const Duration(days: 2)),
        ),
      };
      await pumpSignedIn(tester, _phone);
      expect(planStageOf(adam), PlanStage.renewal);
      await tapShown(tester, find.text('تجديد'));
      expect(find.byType(PlanRenewalScreen), findsOneWidget);
      expect(find.text('حان موعد تجديد خطة آدم'), findsOneWidget);
      // بيانات حساب الأخصائية + «أرسلت الدفعة» مقفول لحد الإيصال
      await reveal(tester, find.byKey(const ValueKey('payee-details')));
      expect(find.text('0599 123 456'), findsOneWidget);
      final sent = find.text('أرسلت الدفعة');
      expect(
        tester
            .widget<ElevatedButton>(
              find.ancestor(of: sent, matching: find.byType(ElevatedButton)),
            )
            .onPressed,
        isNull,
      );
      await reveal(tester, find.byKey(const ValueKey('receipt-upload')));
      await tester.tap(find.byKey(const ValueKey('receipt-upload')));
      await tester.pumpAndSettle();
      await tester.tap(sent);
      await tester.pumpAndSettle();
      expect(find.text('بانتظار تأكيد الأخصائية'), findsOneWidget);
      expect(renewalPayments.value[adam.name]!.receipt, 'IMG_2041.jpg');
      expect(payments.value, isEmpty); // ما بيتجدد إشي قبل تأكيد الأخصائية

      // الأخصائية: «لم تصلني» ← ولي الأمر بيعيد الإيصال
      reportRenewalMissing(adam.name);
      await tester.pumpAndSettle();
      expect(find.text('لم تؤكد الأخصائية وصول دفعة التجديد'), findsOneWidget);
      resendRenewalReceipt(adam.name, 'IMG_2042.jpg');
      await tester.pumpAndSettle();
      expect(find.text('بانتظار تأكيد الأخصائية'), findsOneWidget);

      // الأخصائية أكّدت الاستلام ← الخطة تجدّدت شهر
      confirmPaymentReceived(adam.name);
      await tester.pumpAndSettle();
      expect(payments.value.single.renewal, isTrue);
      expect(find.text('تم تجديد الخطة'), findsOneWidget);
      expect(subscriptions.value[adam.name]!.ends, DateTime(2026, 11, 17));
      expect(planStageOf(adam), PlanStage.active);
    },
  );

  testWidgets(
    'Child switcher changes the child on Home, Reports and the link button',
    (tester) async {
      final auth = FakeAuthService()
        ..accounts['test@example.com'] = (
          name: 'Test User',
          password: 'secret123',
        )
        ..verifiedEmails.add('test@example.com');
      await auth.signIn(email: 'test@example.com', password: 'secret123');
      await pumpApp(tester, _small, auth: auth);

      // آدم (إله أخصائي) هو الافتراضي
      expect(find.text('آدم حسن'), findsOneWidget);
      expect(find.textContaining('مفعّلة'), findsOneWidget);

      // Switch بالـ Home ← نختار مايا
      await tester.tap(find.widgetWithText(OutlinedButton, 'تبديل'));
      await tester.pumpAndSettle();
      expect(find.text('أطفالي'), findsOneWidget);
      expect(find.text('الحالي'), findsOneWidget);
      expect(find.text('بانتظار أخصائي'), findsOneWidget);
      await tester.tap(find.text('مايا حسن'));
      await tester.pumpAndSettle();
      expect(currentChildIndex.value, 1);
      expect(find.text('مايا حسن'), findsOneWidget);
      expect(find.text('آدم حسن'), findsNothing);
      expect(find.text('6 سنوات  •  لا يوجد أخصائي بعد'), findsOneWidget);
      expect(find.text('ابحث عن أخصائي لـ مايا'), findsOneWidget);

      // Reports بيعرض نفس الطفل، والـ Switch هناك بيرجّع آدم
      await tester.tap(find.text('التقارير'));
      await tester.pumpAndSettle();
      expect(find.text('مايا حسن'), findsOneWidget);
      expect(find.text('لا يوجد أخصائي بعد'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'تبديل'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('آدم حسن').last);
      await tester.pumpAndSettle();
      expect(find.text('الأخصائية: د. ملك المسلاتي'), findsWidgets);

      // إغلاق النافذة بدون اختيار ما بيغيّر شي
      await tester.tap(find.text('الرئيسية'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'تبديل'));
      await tester.pumpAndSettle();
      expect(find.text('اختر طفلاً لعرض لوحته.'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(currentChildIndex.value, 0);

      // Manage Children Profiles ← شاشة My Children
      await tester.tap(find.widgetWithText(OutlinedButton, 'تبديل'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إدارة ملفات الأطفال'));
      await tester.pumpAndSettle();
      expect(find.byType(MyChildrenScreen), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new).last);
      await tester.pumpAndSettle();

      // Add New Child ← خطوة 1 من Add Child
      await tester.tap(find.widgetWithText(OutlinedButton, 'تبديل'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إضافة طفل جديد'));
      await tester.pumpAndSettle();
      expect(find.byType(AddChildBasicInfoScreen), findsOneWidget);
    },
  );

  testWidgets('Screen titles are centered and 66 from the top of the screen', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 24); // شريط الساعة
    await pumpSignedIn(tester, const Size(393, 851));
    const width = 393.0;

    void expectTitle(String title) {
      final f = find.descendant(
        of: find.byType(ScreenHeader),
        matching: find.text(title),
      );
      expect(f, findsOneWidget, reason: title);
      final rect = tester.getRect(f);
      expect(
        rect.top,
        moreOrLessEquals(66, epsilon: 0.5),
        reason: '$title top',
      );
      expect(
        rect.center.dx,
        moreOrLessEquals(width / 2, epsilon: 0.5),
        reason: '$title centered',
      );
    }

    Future<void> openFromProfile(String row) async {
      await tester.dragUntilVisible(
        find.text(row),
        find.byType(ListView).last,
        const Offset(0, -150),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(row));
      await tester.pumpAndSettle();
    }

    Future<void> back() async {
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new).last);
      await tester.pumpAndSettle();
    }

    for (final tab in ['تعلّم', 'جلساتي', 'التقارير', 'حسابي']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expectTitle(tab);
    }

    // شاشات من Profile
    await openFromProfile('الإعدادات');
    expectTitle('الإعدادات');
    await tester.tap(find.text('تغيير كلمة المرور'));
    await tester.pumpAndSettle();
    expectTitle('تغيير كلمة المرور');
    await back();
    await tester.dragUntilVisible(
      find.text('الشروط وسياسة الخصوصية'),
      find.byType(ListView).last,
      const Offset(0, -150),
    );
    await tester.tap(find.text('الشروط وسياسة الخصوصية'));
    await tester.pumpAndSettle();
    expectTitle('الشروط والأحكام');
    await back();
    await back();
    await openFromProfile('خطتي');
    expectTitle('خطتي');
    await back();

    // Link Therapist (مايا) و Forgot Password
    currentChildIndex.value = 1;
    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('ابحث عن أخصائي لـ مايا'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ابحث عن أخصائي لـ مايا'));
    await tester.pumpAndSettle();
    expectTitle('تصفّح الأخصائيين');
    await back();
  });

  // ===================== Therapist Profile =====================

  Future<void> pumpProfile(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // شجرة جديدة كل مرة (MaterialApp القديم بيحتفظ بالشاشات اللي انفتحت)
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        home: TherapistProfileScreen(therapist: demoTherapists.first),
      ),
    );
    await tester.pumpAndSettle();
  }

  ElevatedButton bottomButton(WidgetTester tester) =>
      tester.widget<ElevatedButton>(
        find
            .descendant(
              of: find.byType(TherapistProfileScreen),
              matching: find.byType(ElevatedButton),
            )
            .last,
      );

  for (final size in [_small, _phone]) {
    final w = size.width.toInt();

    testWidgets('Therapist profile opens from browsing and renders (${w}px)', (
      tester,
    ) async {
      currentChildIndex.value = 1;
      await pumpSignedIn(tester, size);
      await tapShown(tester, find.text('ابحث عن أخصائي لـ مايا'));
      await tapShown(tester, find.text('د. ملك المسلاتي'));
      expect(find.byType(TherapistProfileScreen), findsOneWidget);

      expect(find.text('ملف الأخصائي'), findsOneWidget);
      expect(find.text('● يستقبل أطفالاً جدداً'), findsOneWidget);
      expect(find.text('د. ملك المسلاتي'), findsOneWidget);
      expect(find.text('MSc, SLP-CCC'), findsOneWidget);
      expect(find.text('128 تقييم'), findsOneWidget);
      expect(find.text('8 سنوات'), findsOneWidget);
      await reveal(tester, find.text('مايا حسن'));
      await reveal(tester, find.text('عن ملك'));
      await reveal(tester, find.text('بناءً على 128 تقييماً من أولياء الأمور'));
      await reveal(tester, find.text('لينا أ.'));
      await reveal(tester, find.text('\$36'));
      expect(find.text('خطة من إعداد ملك'), findsOneWidget);
      await reveal(
        tester,
        find.text('جلستان فيديو مباشرة فردية شهرياً (45 دقيقة لكل جلسة)'),
      );
      await reveal(tester, find.text('مراسلة آمنة ومباشرة مع ملك'));
      await reveal(
        tester,
        find.textContaining(
          'يُؤكَّد الموعد بعد موافقة الأخصائية ودفعك لها مباشرة',
        ),
      );
      await reveal(tester, find.text('الثلاثاء، 29 أيلول'));
      expect(find.text('4:30 م (45 دقيقة)'), findsOneWidget);
      await reveal(
        tester,
        find.text('سجلات مشفّرة يتحكّم ولي الأمر بالوصول إليها'),
      );
      expect(bottomButton(tester).onPressed, isNotNull);

      // الرجوع بيرجّع للتصفّح
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new).last);
      await tester.pumpAndSettle();
      expect(find.byType(TherapistsBrowseScreen), findsOneWidget);
    });
  }

  testWidgets('Profile: Read More toggles the about text', (tester) async {
    currentChildIndex.value = 1;
    await pumpProfile(tester, _small);
    await reveal(tester, find.text('اقرأ المزيد'));
    final about = find.text(demoTherapists.first.about);
    expect(
      tester.renderObject<RenderParagraph>(about).didExceedMaxLines,
      isTrue,
    );
    await tester.tap(find.text('اقرأ المزيد'));
    await tester.pumpAndSettle();
    expect(find.text('عرض أقل'), findsOneWidget);
    expect(
      tester.renderObject<RenderParagraph>(about).didExceedMaxLines,
      isFalse,
    );
    await tester.tap(find.text('عرض أقل'));
    await tester.pumpAndSettle();
    expect(find.text('اقرأ المزيد'), findsOneWidget);
  });

  testWidgets(
    'Profile: Change opens the switcher and updates the child + button',
    (tester) async {
      currentChildIndex.value = 1;
      await pumpProfile(tester, _phone);
      await reveal(tester, find.text('مايا حسن'));
      expect(find.text('احجز الآن'), findsOneWidget);

      await tester.tap(find.text('تغيير'));
      await tester.pumpAndSettle();
      expect(find.text('أطفالي'), findsOneWidget);
      await tester.tap(find.text('آدم حسن').last);
      await tester.pumpAndSettle();
      expect(currentChildIndex.value, 0);
      expect(find.text('آدم حسن'), findsOneWidget);
      // آدم مربوط بنفس الأخصائي ← الزر مطفي
      expect(find.text('الأخصائي مرتبط'), findsOneWidget);
      expect(bottomButton(tester).onPressed, isNull);
    },
  );

  testWidgets(
    'Profile: Book now → first-session time; disabled while the request is pending',
    (tester) async {
      currentChildIndex.value = 1;
      await pumpProfile(tester, _phone);
      await tester.tap(find.text('احجز الآن'));
      await tester.pumpAndSettle();
      expect(find.byType(SelectDateTimeScreen), findsOneWidget);
      expect(find.text('● أول جلسة'), findsOneWidget);

      // بعد ما ينبعت الطلب: ملف جديد لنفس الطفل ← الزر مطفي
      sendLinkRequest(
        demoChildren[1],
        demoTherapists.first,
        firstSession: DateTime(2026, 10, 19, 16),
      );
      await pumpProfile(tester, _phone);
      expect(find.text('طلب الحجز قيد المراجعة'), findsOneWidget);
      expect(bottomButton(tester).onPressed, isNull);
    },
  );

  testWidgets('Care plan comes from the therapist (1 session / \$9)', (
    tester,
  ) async {
    demoTherapists[0] = demoTherapists[0].copyWith(
      carePlan: const CarePlan(
        sessionsPerMonth: 1,
        sessionMinutes: 30,
        priceUsd: 9,
      ),
    );
    currentChildIndex.value = 1;

    // ملف الأخصائي
    await pumpProfile(tester, _phone);
    await reveal(tester, find.text('\$9'));
    await reveal(
      tester,
      find.text('جلسة واحدة فيديو مباشرة فردية شهرياً (30 دقيقة لكل جلسة)'),
    );

    // الطلب ← وافق: نفس السعر بفاتورة الدفع
    sendLinkRequest(
      demoChildren[1],
      demoTherapists.first,
      firstSession: DateTime(2026, 10, 19, 16),
    );
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute(
        builder: (_) => LinkRequestScreen(child: demoChildren[1]),
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.text('طلب الحجز قيد المراجعة'));
    await tester.pumpAndSettle();
    expect(find.text('دفع الخطة الشهرية'), findsOneWidget);
    await reveal(tester, find.text('\$9'));
  });

  // ===================== My Children / Add Child =====================

  Future<void> pumpScreen(WidgetTester tester, Widget screen, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(home: screen));
    await tester.pumpAndSettle();
  }

  for (final size in [_small, _phone]) {
    final w = size.width.toInt();

    testWidgets('My Children: list, search, select (${w}px)', (tester) async {
      await pumpSignedIn(tester, size);
      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('أطفالي'));
      await tester.pumpAndSettle();
      expect(find.byType(MyChildrenScreen), findsOneWidget);
      expect(find.text('جلسة نشطة'), findsOneWidget);
      expect(find.text('بانتظار أخصائي'), findsOneWidget);

      final search = find.widgetWithText(TextField, 'ابحث عن طفل...');
      await tester.enterText(search, 'مايا');
      await tester.pumpAndSettle();
      expect(find.text('مايا حسن'), findsOneWidget);
      expect(find.text('آدم حسن'), findsNothing);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('لا توجد نتائج'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();

      // الكبس على مايا بيختارها وبيرجّع عالـ Home
      await tester.tap(find.text('مايا حسن'));
      await tester.pumpAndSettle();
      expect(currentChildIndex.value, 1);
      expect(find.byType(MyChildrenScreen), findsNothing);
      expect(find.byType(GuardianHomeScreen), findsOneWidget);
      expect(find.text('مايا حسن'), findsOneWidget);
    });
  }

  testWidgets('Add Child step 1: Continue needs name + date of birth', (
    tester,
  ) async {
    await pumpScreen(tester, const AddChildBasicInfoScreen(), _small);
    final next = find.widgetWithText(ElevatedButton, 'متابعة');
    expect(tester.widget<ElevatedButton>(next).onPressed, isNull);

    await tester.enterText(
      find.widgetWithText(TextField, "اسم الطفل الكامل"),
      'Lina Hassan',
    );
    await tester.pump();
    expect(
      tester.widget<ElevatedButton>(next).onPressed,
      isNull,
    ); // لسا بدون تاريخ

    await tester.dragUntilVisible(
      find.text('اختر التاريخ'),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.ensureVisible(find.text('اختر التاريخ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اختر التاريخ'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byType(TextButton).last,
    ); // زر الموافقة بمنتقي التاريخ
    await tester.pumpAndSettle();
    expect(find.text('5 سنوات'), findsOneWidget);
    // صلة القرابة مطلوبة
    expect(tester.widget<ElevatedButton>(next).onPressed, isNull);

    for (final f in [find.text('بنت'), find.text('وصيّ قانوني')]) {
      await tester.dragUntilVisible(
        f,
        find.byType(ListView),
        const Offset(0, -100),
      );
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pump();
    }
    expect(tester.widget<ElevatedButton>(next).onPressed, isNotNull);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.byType(SetUpLearningScreen), findsOneWidget);
    expect(find.text('خصّص طريقة تواصل Lina ومسار تعلّمها.'), findsOneWidget);
  });

  const lina = ChildProfile(
    name: 'Lina Hassan',
    age: 5,
    program: '',
    gender: 'بنت',
  );

  // بنعبّي الخطوة 2 كاملة (بتمرير لكل عنصر قبل الكبس)
  Future<void> fillStep2(
    WidgetTester tester, {
    bool consent = true,
    String level = 'جديدة على الإشارات',
  }) async {
    Future<void> tapItem(Finder f) async {
      await tester.dragUntilVisible(
        f,
        find.byType(ListView).last,
        const Offset(0, -120),
      );
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tapItem(find.text(pslLong));
    await tapItem(find.text(level));
    await tapItem(find.text('أطلب ما أحتاجه'));
    if (consent) await tapItem(find.textContaining('أؤكّد أنني مخوّل'));
  }

  ElevatedButton createButton(WidgetTester tester) =>
      tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'إنشاء الملف وبدء التعلّم'),
      );

  testWidgets(
    'Add Child step 2: button disabled until required answers; privacy policy opens',
    (tester) async {
      await pumpScreen(tester, const SetUpLearningScreen(draft: lina), _small);
      expect(find.text('كيف تتواصل Lina عادةً؟'), findsOneWidget);
      expect(createButton(tester).onPressed, isNull);

      await fillStep2(tester, consent: false);
      expect(createButton(tester).onPressed, isNull); // ناقص الموافقة

      final consent = find.textContaining('أؤكّد أنني مخوّل');
      await tester.dragUntilVisible(
        consent,
        find.byType(ListView).last,
        const Offset(0, -120),
      );
      await tester.ensureVisible(consent);
      await tester.pumpAndSettle();
      await tester.tap(consent);
      await tester.pumpAndSettle();
      expect(createButton(tester).onPressed, isNotNull);

      // مستوى أعلى من "جديدة" ← بنخبّر إنه في تحديد مستوى قصير
      await tester.dragUntilVisible(
        find.text('مبتدئة'),
        find.byType(ListView).last,
        const Offset(0, 120),
      );
      await tester.ensureVisible(find.text('مبتدئة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('مبتدئة'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.textContaining('حوالي 3 دقائق'));
      expect(find.textContaining('حوالي 3 دقائق'), findsOneWidget);

      await tester.dragUntilVisible(
        find.text('سياسة الخصوصية.'),
        find.byType(ListView).last,
        const Offset(0, -120),
      );
      await tester.ensureVisible(find.text('سياسة الخصوصية.'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('سياسة الخصوصية.'));
      await tester.pumpAndSettle();
      expect(find.byType(TermsScreen), findsOneWidget);
      expect(find.text('موافقة ومتابعة'), findsNothing);
    },
  );
  testWidgets('Create child → added + selected; success buttons navigate', (
    tester,
  ) async {
    await pumpSignedIn(tester, _phone);
    // من الـ Home: Switch ← Add New Child ← الخطوة 1
    await tester.tap(find.widgetWithText(OutlinedButton, 'تبديل'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة طفل جديد'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, "اسم الطفل الكامل"),
      'Lina Hassan',
    );
    await tester.tap(find.text('اختر التاريخ'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byType(TextButton).last,
    ); // زر الموافقة بمنتقي التاريخ
    await tester.pumpAndSettle();
    await tester.tap(find.text('بنت'));
    await tester.dragUntilVisible(
      find.text('الأم'),
      find.byType(ListView),
      const Offset(0, -100),
    );
    await tester.tap(find.text('الأم'));
    await tester.pump();
    await tester.tap(find.widgetWithText(ElevatedButton, 'متابعة'));
    await tester.pumpAndSettle();

    await fillStep2(tester);
    await tester.tap(
      find.widgetWithText(ElevatedButton, 'إنشاء الملف وبدء التعلّم'),
    );
    await tester.pumpAndSettle();

    expect(demoChildren.length, 3);
    expect(demoChildren.last.name, 'Lina Hassan');
    expect(demoChildren.last.program, 'أطلب ما أحتاجه');
    expect(demoChildren.last.level, 'جديدة على الإشارات');
    expect(demoChildren.last.relationship, 'الأم');
    expect(demoChildren.last.stage, 1);
    expect(currentChildIndex.value, 2);
    expect(find.byType(ChildCreatedScreen), findsOneWidget);
    expect(find.text('تم إنشاء ملف الطفل!'), findsOneWidget);
    expect(find.text(pslLong), findsOneWidget);
    expect(find.text('جديدة على الإشارات'), findsOneWidget);
    expect(find.text('أطلب ما أحتاجه'), findsOneWidget);
    expect(find.textContaining('من ملفها'), findsOneWidget);

    // الرجوع (أندرويد) من شاشة النجاح بيودّي عالـ Home، مش عالفورم
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SetUpLearningScreen), findsNothing);
    expect(find.byType(GuardianHomeScreen), findsOneWidget);
    expect(find.text('Lina Hassan'), findsOneWidget);
  });

  testWidgets('Success screen: Find a Therapist and Do It Later', (
    tester,
  ) async {
    await pumpSignedIn(tester, _phone);
    addChild(
      const ChildProfile(
        name: 'Lina Hassan',
        age: 5,
        program: 'إشارات يومية',
        gender: 'بنت',
        level: 'مبتدئ',
        methods: [liuLong],
      ),
    );
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute(
        builder: (_) => ChildCreatedScreen(child: demoChildren.last),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('ابحث عن أخصائي'));
    await tester.pumpAndSettle();
    expect(find.byType(TherapistsBrowseScreen), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new).last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('لاحقًا'));
    await tester.tap(find.text('لاحقًا'));
    await tester.pumpAndSettle();
    expect(find.byType(ChildCreatedScreen), findsNothing);
    expect(find.byType(GuardianHomeScreen), findsOneWidget);
    expect(find.text('Lina Hassan'), findsOneWidget);
  });

  for (final size in [_small, _phone]) {
    testWidgets(
      'Face scan demo reaches the PIN step and PIN completes (${size.width.toInt()}px)',
      (tester) async {
        const maya = ChildProfile(
          name: 'مايا حسن',
          age: 6,
          program: 'التعلّم المبكر',
          gender: 'بنت',
        );
        await pumpScreen(tester, const FaceLoginScreen(child: maya), size);
        expect(find.text('لنسجّل وجه مايا'), findsOneWidget);
        expect(find.textContaining('ستستخدم مايا وجهها'), findsOneWidget);
        await tester.dragUntilVisible(
          find.text('● مايا حسن • ${yearsLabel(6)}'),
          find.byType(ListView),
          const Offset(0, -100),
        );
        await tester.drag(find.byType(ListView), const Offset(0, 3000));
        await tester.pumpAndSettle();

        await tester.tap(find.text('ابدأ مسح الوجه'));
        await tester.pump();
        expect(find.text('جارٍ المسح…'), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
        await tester.pump();
        expect(find.text('تم تسجيل الوجه ✓'), findsOneWidget);
        await tester.tap(find.text('متابعة'));
        await tester.pumpAndSettle();
        expect(find.byType(GuardianPinScreen), findsOneWidget);
        expect(find.text('تم تسجيل وجه مايا'), findsOneWidget);
        expect(find.text('أنشئ الرمز السري لولي الأمر'), findsOneWidget);

        // PIN غلط بالتأكيد ← رسالة، وبعدين صح
        Future<void> enter(String pin) async {
          for (final d in pin.split('')) {
            await tester.ensureVisible(find.text(d));
            await tester.tap(find.text(d));
            await tester.pump();
          }
          await tester.pumpAndSettle();
          // عالشاشة الصغيرة العنوان بيطلع برّا القائمة، فبنرجع لفوق
          await tester.drag(find.byType(ListView).last, const Offset(0, 1000));
          await tester.pumpAndSettle();
        }

        await enter('1234');
        expect(find.text('أكّد الرمز السري'), findsOneWidget);
        await enter('1111');
        expect(
          find.text("الرمزان غير متطابقين. حاول مرة أخرى."),
          findsOneWidget,
        );
        await enter('1234');
        await enter('1234');
        expect(checkGuardianPin('1234'), PinCheck.ok);
        expect(childModeSetup['مايا حسن'], isTrue);
        expect(find.byType(ChildModeReadyScreen), findsOneWidget);
        expect(find.text('وضع الطفل جاهز!'), findsOneWidget);
        expect(find.textContaining('بوجهه'), findsOneWidget);
        expect(find.text('● فعّال'), findsOneWidget);
        expect(find.text('● تم الإعداد'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'Face login: skip goes straight to the PIN step; pronouns fall back to "their"',
    (tester) async {
      const sam = ChildProfile(name: 'Sam Lee', age: 7, program: '');
      await pumpScreen(tester, const FaceLoginScreen(child: sam), _phone);
      expect(find.textContaining('سيستخدم Sam وجهه'), findsOneWidget);
      expect(find.textContaining('بيانات الوجه مشفّرة'), findsOneWidget);
      await tester.tap(find.text('تخطٍّ الآن — استخدام الرمز السري فقط'));
      await tester.pumpAndSettle();
      expect(find.byType(GuardianPinScreen), findsOneWidget);
    },
  );

  testWidgets('Existing Guardian PIN skips the PIN step (face skipped)', (
    tester,
  ) async {
    setGuardianPin('0000', persist: false);
    const sam = ChildProfile(
      name: 'Sam Lee',
      age: 7,
      program: '',
      gender: 'ولد',
    );
    await pumpScreen(tester, const FaceLoginScreen(child: sam), _small);
    await tester.tap(find.text('تخطٍّ الآن — استخدام الرمز السري فقط'));
    await tester.pumpAndSettle();
    expect(find.byType(GuardianPinScreen), findsNothing);
    expect(find.byType(ChildModeReadyScreen), findsOneWidget);
    expect(childModeSetup['Sam Lee'], isFalse);
    expect(
      find.text('يمكن لSam الآن فتح رحلة التعلّم بمساعدة ولي الأمر.'),
      findsOneWidget,
    );
    await reveal(tester, find.text('تم التخطي'));
    expect(find.text('تم التخطي'), findsOneWidget);
    expect(find.text('● تم الإعداد'), findsOneWidget);

    await tester.ensureVisible(find.text('إعدادات وضع الطفل'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إعدادات وضع الطفل'));
    await tester.pumpAndSettle();
    expect(find.byType(ChildModeSettingsScreen), findsOneWidget);
  });

  // بندخل PIN على اللوحة (بالـ semantics label تبع كل زر)
  Future<void> enterPin(
    WidgetTester tester,
    String pin, {
    bool scrollUp = false,
  }) async {
    for (final d in pin.split('')) {
      final key = find.bySemanticsLabel(d).last;
      await tester.ensureVisible(key);
      await tester.tap(key);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    // شاشة الـ PIN عالشاشة الصغيرة: بنرجع لفوق عشان العنوان يتبنى
    if (scrollUp) {
      await tester.drag(find.byType(ListView).last, const Offset(0, 1000));
      await tester.pumpAndSettle();
    }
  }

  testWidgets(
    'Enter Child Mode: setup first, then Child Mode; exit needs the PIN',
    (tester) async {
      await pumpSignedIn(tester, _phone);
      setGuardianPin('1234', persist: false);
      // Adam مش مجهّز ← بيبلّش Set Up Child Mode
      await tester.tap(find.text('الدخول إلى وضع الطفل'));
      await tester.pumpAndSettle();
      expect(find.byType(FaceLoginScreen), findsOneWidget);
      await tester.tap(find.text('تخطٍّ الآن — استخدام الرمز السري فقط'));
      await tester.pumpAndSettle();
      expect(find.byType(ChildModeReadyScreen), findsOneWidget);

      await tester.ensureVisible(find.text('افتح وضع الطفل الآن'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('افتح وضع الطفل الآن'));
      await tester.pumpAndSettle();
      // الوجه ما تسجّل ← صورة الطفل + تحية، وبعدها عالخريطة لحالها
      expect(find.byType(ChildFaceLoginScreen), findsOneWidget);
      expect(find.text('مرحبًا يا آدم!'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(ChildJourneyScreen), findsOneWidget);
      await tester.tap(find.text('لاحقًا'));
      await tester.pumpAndSettle();
      expect(find.text('مرحبًا يا آدم!'), findsOneWidget);

      // زر الرجوع ما بيطلّع من Child Mode، بيطلب الـ PIN
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      // شاشة الـ PIN فوق الخريطة (الخريطة لسا تحتها)
      expect(
        find.byType(ChildJourneyScreen, skipOffstage: false),
        findsOneWidget,
      );
      expect(find.text('أدخل الرمز السري'), findsOneWidget);
      await enterPin(tester, '1111');
      expect(find.text('الرمز غير صحيح. حاول مرة أخرى.'), findsOneWidget);
      await enterPin(tester, '1234');
      expect(find.byType(ChildJourneyScreen), findsNothing);
      expect(find.byType(GuardianHomeScreen), findsOneWidget);

      // هلق مجهّز ← بيفتح Child Mode مباشرة
      await tester.tap(find.text('الدخول إلى وضع الطفل'));
      await tester.pumpAndSettle();
      expect(find.byType(ChildFaceLoginScreen), findsOneWidget);
      expect(find.byType(FaceLoginScreen), findsNothing);
    },
  );
  testWidgets(
    'Child Mode Ready: Back to Home selects the child; back never returns to the PIN pad',
    (tester) async {
      await pumpSignedIn(tester, _small);
      final maya = demoChildren[1];
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.push(MaterialPageRoute(builder: (_) => FaceLoginScreen(child: maya)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تخطٍّ الآن — استخدام الرمز السري فقط'));
      await tester.pumpAndSettle();
      expect(find.text('أنشئ الرمز السري لولي الأمر'), findsOneWidget);
      expect(find.textContaining('تم تسجيل وجه'), findsNothing);
      await enterPin(tester, '2468');
      // التعليمة ظاهرة فوق اللوحة حتى لو العنوان طالع برّا الشاشة
      expect(find.text('أدخل الرمز نفسه مرة أخرى'), findsOneWidget);
      await enterPin(tester, '2468');
      expect(checkGuardianPin('2468'), PinCheck.ok);
      expect(find.byType(ChildModeReadyScreen), findsOneWidget);

      // رجوع أندرويد ← Home (مش لوحة الـ PIN)
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(GuardianPinScreen), findsNothing);
      expect(find.byType(GuardianHomeScreen), findsOneWidget);

      nav.push(
        MaterialPageRoute(builder: (_) => ChildModeReadyScreen(child: maya)),
      );
      await tester.pumpAndSettle();
      await reveal(tester, find.text('العودة للرئيسية'));
      await tester.ensureVisible(find.text('العودة للرئيسية'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('العودة للرئيسية'));
      await tester.pumpAndSettle();
      expect(find.byType(GuardianHomeScreen), findsOneWidget);
      expect(currentChildIndex.value, 1);
    },
  );

  // ===== Quick Level Check =====

  test('Level check score → starting stage', () {
    expect([for (var s = 0; s <= 5; s++) stageForScore(s)], [1, 1, 2, 2, 3, 4]);
  });

  testWidgets('Missing sign video falls back to the placeholder', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      Scaffold(body: SignVideoPlayer(assetPath: signVideo('does_not_exist'))),
      _phone,
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('sign-video-placeholder')),
      findsOneWidget,
    );
    expect(
      tester
          .state<SignVideoPlayerState>(find.byType(SignVideoPlayer))
          .showingPlaceholder,
      isTrue,
    );
    // الكبس بيعمل تشغيل وهمي وما بيكرش
    await tester.tap(find.byType(SignVideoPlayer));
    await tester.pump();
    expect(find.text('عم يشتغل…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('عم يشتغل…'), findsNothing);
  });

  Future<void> tapKey(WidgetTester tester, String key) async {
    final f = find.byKey(ValueKey(key));
    await tester.dragUntilVisible(
      f,
      find.byType(ListView).last,
      const Offset(0, -80),
    );
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Finder lcButton(String text) => find.widgetWithText(ElevatedButton, text);
  bool enabled(WidgetTester tester, String text) =>
      tester.widget<ElevatedButton>(lcButton(text)).onPressed != null;

  Future<void> check(WidgetTester tester) async {
    expect(enabled(tester, 'تأكّد من الجواب'), isTrue);
    await tester.tap(lcButton('تأكّد من الجواب'));
    await tester.pumpAndSettle();
  }

  for (final size in [_small, _phone]) {
    testWidgets(
      'Quick Level Check full run → Stage 3 → Child Profile Created (${size.width.toInt()}px)',
      (tester) async {
        await pumpSignedIn(tester, size);
        addChild(
          const ChildProfile(
            name: 'Lina Hassan',
            age: 5,
            program: 'إشارات يومية',
            gender: 'بنت',
          ),
        );
        final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
        nav.push(
          MaterialPageRoute(
            builder: (_) =>
                LevelCheckIntroScreen(child: demoChildren.last, seed: 7),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('يلا نلاقي من وين تبلّش'), findsOneWidget);
        await tester.dragUntilVisible(
          find.text('ستبدأ رحلة Lina من المرحلة 1.'),
          find.byType(ListView).last,
          const Offset(0, -100),
        );
        await tester.ensureVisible(find.text('ابدأ تحديد المستوى'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('ابدأ تحديد المستوى'));
        await tester.pumpAndSettle();

        // 1) معنى الإشارة: Help صح
        expect(find.text('1 من 5'), findsOneWidget);
        expect(find.text('شو معنى هالإشارة؟'), findsOneWidget);
        expect(enabled(tester, 'تأكّد من الجواب'), isFalse);
        // Slow بيتفعّل وبيتطفى
        await tester.tap(find.text('🐢 بطيء (0.5x)'));
        await tester.pump();
        expect(find.text('0.5x'), findsOneWidget);
        await tester.tap(find.text('🐢 بطيء (0.5x)'));
        await tester.pump();
        expect(find.text('0.5x'), findsNothing);
        await tapKey(tester, 'option-help');
        await check(tester);
        expect(find.text('برافو عليك! 🎉'), findsOneWidget);
        await tester.tap(lcButton('التالي'));
        await tester.pumpAndSettle();

        // 2) أي إشارة Water: بنختار غلط
        expect(find.text('2 من 5'), findsOneWidget);
        expect(enabled(tester, 'تأكّد من الجواب'), isFalse);
        await tapKey(tester, 'option-hello');
        await check(tester);
        expect(
          find.textContaining('محاولة حلوة! الجواب: الإشارة '),
          findsOneWidget,
        );
        await tester.tap(lcButton('التالي'));
        await tester.pumpAndSettle();

        // 3) التوصيل: لازم الثلاثة يتوصلوا، والكبسة التانية بتتراجع
        expect(find.text('وصّل الإشارة بالصورة'), findsOneWidget);
        await tapKey(tester, 'sign-eat');
        await tapKey(tester, 'picture-eat');
        await tapKey(tester, 'sign-sleep');
        await tapKey(tester, 'picture-sleep');
        expect(enabled(tester, 'تأكّد من الجواب'), isFalse);
        await tapKey(tester, 'picture-sleep'); // تراجع
        await tapKey(tester, 'sign-play');
        await tapKey(tester, 'picture-play');
        expect(
          enabled(tester, 'تأكّد من الجواب'),
          isFalse,
        ); // Sleep لسا مش موصول
        await tapKey(tester, 'sign-sleep');
        await tapKey(tester, 'picture-sleep');
        await check(tester);
        expect(find.text('برافو عليك! 🎉'), findsOneWidget);
        await tester.tap(lcButton('التالي'));
        await tester.pumpAndSettle();

        // 4) الشعور: Happy
        expect(find.text('كيف حاسس هالولد؟'), findsOneWidget);
        await tapKey(tester, 'option-sad');
        await tapKey(tester, 'option-happy'); // تغيير الاختيار قبل الفحص
        await check(tester);
        expect(find.text('برافو عليك! 🎉'), findsOneWidget);
        await tester.tap(lcButton('التالي'));
        await tester.pumpAndSettle();

        // 5) الحرف: ب
        expect(find.text('أي حرف هاد؟'), findsOneWidget);
        await tapKey(tester, 'option-ba');
        await check(tester);
        expect(find.text('برافو عليك! 🎉'), findsOneWidget);
        await tester.tap(lcButton('شوف النتيجة'));
        await tester.pumpAndSettle();

        expect(find.byType(LevelCheckResultsScreen), findsOneWidget);
        expect(find.text('شغل رهيب يا Lina! 🎉'), findsOneWidget);
        expect(find.text('4 من 5 صح'), findsOneWidget);
        expect(find.text('المرحلة 3 · إشارات يومية'), findsOneWidget);
        await tester.dragUntilVisible(
          find.text('يلا نتعلّم'),
          find.byType(ListView).last,
          const Offset(0, -100),
        );
        expect(
          find.text('التعرّف على الإشارة'),
          findsOneWidget,
        ); // Let's practice more
        expect(find.text('تهجئة الأصابع'), findsOneWidget); // What you did well
        await tester.ensureVisible(find.text('يلا نتعلّم'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('يلا نتعلّم'));
        await tester.pumpAndSettle();

        expect(demoChildren.last.stage, 3);
        expect(find.byType(ChildCreatedScreen), findsOneWidget);
      },
    );
  }

  testWidgets(
    'Wrong answer shows the right one; Need a hint replays slowly; X asks before leaving',
    (tester) async {
      const lina = ChildProfile(
        name: 'Lina Hassan',
        age: 5,
        program: '',
        gender: 'بنت',
      );
      await pumpScreen(
        tester,
        const LevelCheckScreen(child: lina, seed: 7),
        _phone,
      );
      await tester.tap(find.text('بدك مساعدة؟'));
      await tester.pump();
      expect(find.text('0.5x'), findsOneWidget);
      expect(find.text('عم يشتغل…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));

      await tapKey(tester, 'option-water');
      await check(tester);
      expect(find.text('محاولة حلوة! الجواب: مساعدة.'), findsOneWidget);
      expect(find.text('التالي'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('إغلاق تحديد المستوى'));
      await tester.pumpAndSettle();
      expect(find.text('بدك تطلع من تحديد المستوى؟'), findsOneWidget);
      expect(find.text('التقدّم ما رح ينحفظ.'), findsOneWidget);
      await tester.tap(find.text('كمّل'));
      await tester.pumpAndSettle();
      expect(find.byType(LevelCheckScreen), findsOneWidget);
    },
  );

  testWidgets('Leaving the level check (X) starts a new child at Stage 1', (
    tester,
  ) async {
    await pumpSignedIn(tester, _phone);
    addChild(
      const ChildProfile(
        name: 'Lina Hassan',
        age: 5,
        program: 'إشارات يومية',
        gender: 'بنت',
      ),
    );
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(
      MaterialPageRoute(
        builder: (_) => LevelCheckScreen(child: demoChildren.last, seed: 7),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('إغلاق تحديد المستوى'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اطلع'));
    await tester.pumpAndSettle();
    expect(demoChildren.last.stage, 1);
    expect(find.byType(ChildCreatedScreen), findsOneWidget);
  });

  testWidgets('Matching counts as correct with 2 of 3 right', (tester) async {
    const lina = ChildProfile(
      name: 'Lina Hassan',
      age: 5,
      program: '',
      gender: 'بنت',
    );
    await pumpScreen(
      tester,
      const LevelCheckScreen(child: lina, seed: 3),
      _phone,
    );
    // بنتخطى أول نشاطين
    for (final key in ['option-help', 'option-water']) {
      await tapKey(tester, key);
      await check(tester);
      await tester.tap(lcButton('التالي'));
      await tester.pumpAndSettle();
    }
    // Eat صح، Sleep و Play متبادلين ← 1 من 3 = غلط
    await tapKey(tester, 'sign-eat');
    await tapKey(tester, 'picture-eat');
    await tapKey(tester, 'sign-sleep');
    await tapKey(tester, 'picture-play');
    await tapKey(tester, 'sign-play');
    await tapKey(tester, 'picture-sleep');
    await check(tester);
    expect(find.text('محاولة حلوة! وصّلت 1 من 3.'), findsOneWidget);
  });

  testWidgets(
    'Results: Try Again restarts; X goes Home; existing child saves stage and goes Home',
    (tester) async {
      await pumpSignedIn(tester, _phone);
      final maya = demoChildren[1];
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      LevelCheckResultsScreen results() => LevelCheckResultsScreen(
        child: maya,
        results: const [true, true, false, true, false],
        isNewChild: false,
        seed: 7,
      );

      nav.push(MaterialPageRoute(builder: (_) => results()));
      await tester.pumpAndSettle();
      expect(find.text('3 من 5 صح'), findsOneWidget);
      expect(find.text('المرحلة 2 · التحيات'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new), findsNothing);
      await tester.dragUntilVisible(
        find.text('حاول كمان مرة'),
        find.byType(ListView).last,
        const Offset(0, -100),
      );
      await tester.ensureVisible(find.text('حاول كمان مرة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حاول كمان مرة'));
      await tester.pumpAndSettle();
      expect(find.byType(LevelCheckScreen), findsOneWidget);
      expect(find.text('1 من 5'), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();

      nav.push(MaterialPageRoute(builder: (_) => results()));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.byType(GuardianHomeScreen), findsOneWidget);
      expect(currentChildIndex.value, 1);
      expect(demoChildren[1].stage, isNull);

      currentChildIndex.value = 0;
      nav.push(MaterialPageRoute(builder: (_) => results()));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.text('يلا نتعلّم'),
        find.byType(ListView).last,
        const Offset(0, -100),
      );
      await tester.ensureVisible(find.text('يلا نتعلّم'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('يلا نتعلّم'));
      await tester.pumpAndSettle();
      expect(demoChildren[1].stage, 2);
      expect(find.byType(GuardianHomeScreen), findsOneWidget);
      expect(currentChildIndex.value, 1);
    },
  );

  testWidgets(
    'Create Profile at a known level opens the level check; Start from the Beginning → Stage 1',
    (tester) async {
      await pumpSignedIn(tester, _small);
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.push(
        MaterialPageRoute(
          builder: (_) => const SetUpLearningScreen(draft: lina),
        ),
      );
      await tester.pumpAndSettle();
      await fillStep2(tester, level: 'مبتدئة');
      final create = find.widgetWithText(
        ElevatedButton,
        'إنشاء الملف وبدء التعلّم',
      );
      await tester.ensureVisible(create);
      await tester.tap(create);
      await tester.pumpAndSettle();

      expect(find.byType(LevelCheckIntroScreen), findsOneWidget);
      expect(demoChildren.last.name, 'Lina Hassan');
      expect(demoChildren.last.stage, isNull);
      await tester.dragUntilVisible(
        find.text('البدء من الأول'),
        find.byType(ListView).last,
        const Offset(0, -100),
      );
      await tester.ensureVisible(find.text('البدء من الأول'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('البدء من الأول'));
      await tester.pumpAndSettle();
      expect(demoChildren.last.stage, 1);
      expect(find.byType(ChildCreatedScreen), findsOneWidget);
    },
  );

  // ===== Child Mode =====

  // بنفتح شاشة من Child Mode فوق الـ Home (عشان الطلعة بالـ PIN ترجع عليه)
  /// Adam بأول الرحلة (حرفين، بدون مراجعات): للاختبارات اللي بتجرّب أول وحدة.
  /// حساب الديمو نفسه فيه Adam أبعد (شوف 'Demo account shows everything').
  ChildProgress adamAtStart() {
    final p = progressOf(demoChildren[0])
      ..completedLetters = 2
      ..points = 120
      ..perfectQuizzes = 0
      ..signsShared = 0
      ..reviewsDone.clear();
    final monday = DateTime(
      _today.year,
      _today.month,
      _today.day - (_today.weekday - 1),
    );
    p.checkIns.removeWhere((c) => c.time.isBefore(monday));
    return p;
  }

  Future<NavigatorState> openKid(
    WidgetTester tester,
    Widget screen,
    Size size,
  ) async {
    await pumpSignedIn(tester, size);
    setGuardianPin('1234', persist: false);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => screen));
    await tester.pumpAndSettle();
    return nav;
  }

  Future<void> tapKid(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Child face login without a camera → greeting, then the map (no tap-to-start button)',
    (tester) async {
      adamAtStart();
      childModeSetup['آدم حسن'] = true;
      debugFakeFaceCamera = false; // الكاميرا مش متاحة (ما في plugin بالاختبار)
      await openKid(
        tester,
        ChildFaceLoginScreen(child: demoChildren[0]),
        _phone,
      );
      for (
        var i = 0;
        i < 10 && find.text('هيا نبدأ!').evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump();
      }
      expect(find.text('مرحبًا يا آدم!'), findsOneWidget);
      expect(find.text('هيا نبدأ!'), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(ChildJourneyScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Child face login identifies which child of the account is in front of the camera',
    (tester) async {
      adamAtStart();
      childModeSetup['آدم حسن'] = true;
      childModeSetup['مايا حسن'] = true;
      faceId = _AlwaysIdentifies('مايا حسن');
      // وضع الطفل انفتح لآدم، بس مايا هي اللي قدّام الكاميرا
      await openKid(
        tester,
        ChildFaceLoginScreen(child: demoChildren[0]),
        _phone,
      );
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump();
      expect(find.text('مرحبًا يا مايا!'), findsOneWidget);
      expect(find.text('عرفناك! هيا نبدأ'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();
      final journey = tester.widget<ChildJourneyScreen>(
        find.byType(ChildJourneyScreen),
      );
      expect(journey.child.name, 'مايا حسن');
      expect(demoChildren[currentChildIndex.value].name, 'مايا حسن');
    },
  );

  testWidgets(
    'Face login set to "the chosen child only" does not open a sibling’s profile',
    (tester) async {
      adamAtStart();
      childModeSetup['آدم حسن'] = true;
      childModeSetup['مايا حسن'] = true;
      faceLoginAnyChild = false;
      faceId = _AlwaysIdentifies('مايا حسن');
      await openKid(
        tester,
        ChildFaceLoginScreen(child: demoChildren[0]),
        _phone,
      );
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 1200));
      }
      expect(find.text('مرحبًا!'), findsOneWidget);
      expect(find.byType(ChildJourneyScreen), findsNothing);
    },
  );

  testWidgets('Child Mode settings: choose who can enter by face', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    setGuardianPin('1234', persist: false);
    await tester.pumpWidget(const MaterialApp(home: ChildModeSettingsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('الدخول بالوجه'), findsOneWidget);
    await tester.tap(find.text('الطفل اللي اخترته بس'));
    await tester.pumpAndSettle();
    expect(faceLoginAnyChild, isFalse);
    await tester.tap(find.text('أي طفل من العائلة'));
    await tester.pumpAndSettle();
    expect(faceLoginAnyChild, isTrue);
  });

  testWidgets(
    'Child face login keeps scanning when the face does not match, and hints to come closer',
    (tester) async {
      adamAtStart();
      childModeSetup['آدم حسن'] = true;
      faceId = _NeverMatches();
      await openKid(
        tester,
        ChildFaceLoginScreen(child: demoChildren[0]),
        _phone,
      );
      for (var i = 0; i < 9; i++) {
        await tester.pump(const Duration(milliseconds: 1200));
      }
      expect(
        find.text('قرّب وجهك من الشاشة، واجعل الضوء أمامك'),
        findsOneWidget,
      );
      expect(
        find.byType(ChildJourneyScreen),
        findsNothing,
      ); // ما بيدخل بدون ما يعرفه
      expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);
    },
  );

  for (final size in [_small, _phone]) {
    testWidgets(
      'Child face login demo → map + feelings sheet (${size.width.toInt()}px)',
      (tester) async {
        adamAtStart();
        childModeSetup['آدم حسن'] = true; // الوجه متسجّل
        await openKid(
          tester,
          ChildFaceLoginScreen(child: demoChildren[0]),
          size,
        );
        expect(find.text('مرحبًا!'), findsOneWidget);
        expect(find.text('انظر إلى الشاشة لنكمل'), findsOneWidget);
        expect(find.text('وضع الأمان لمنطقة الأطفال'), findsOneWidget);
        expect(find.byIcon(Icons.play_arrow_rounded), findsNothing);

        await tester.pump(const Duration(milliseconds: 2600));
        expect(find.text('مرحبًا يا آدم!'), findsOneWidget);
        expect(find.text('عرفناك! هيا نبدأ'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 1300));
        await tester.pumpAndSettle();

        expect(find.byType(ChildJourneyScreen), findsOneWidget);
        expect(find.text('كيف حالك اليوم يا آدم؟'), findsOneWidget);
        // Done مطفي لحد ما يختار
        await tapKid(tester, find.text('انتهيت'));
        expect(find.text('كيف حالك اليوم يا آدم؟'), findsOneWidget);
        await tapKid(tester, find.byKey(const ValueKey('feeling-happy')));
        await tapKid(tester, find.text('انتهيت'));
        expect(find.text('كيف حالك اليوم يا آدم؟'), findsNothing);
        expect(find.text('شكرًا لأنك أخبرتني 💙'), findsNothing);
        expect(
          progressOf(demoChildren[0]).todayCheckIn?.feeling,
          Feeling.happy,
        );
        // الرئيسية (حكايات، يلا نلعب، رحلتي) ← رحلتي بتفتح الخريطة
        expect(find.text('مرحبًا يا آدم!'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('رحلتي'),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        await tapKid(tester, find.text('رحلتي'));
        expect(find.text('هيا نتعلّم إشارة جديدة! 👋'), findsOneWidget);
        await tapKid(tester, find.bySemanticsLabel('رجوع للرئيسية'));
        expect(find.text('حكايات'), findsOneWidget);
      },
    );
  }

  testWidgets('Feelings sheet shows once per day; "بعدين" asks again', (
    tester,
  ) async {
    final adam = demoChildren[0];
    final nav = await openKid(
      tester,
      ChildJourneyScreen(child: adam, openMap: true),
      _phone,
    );
    expect(find.text('كيف حالك اليوم يا آدم؟'), findsOneWidget);
    await tapKid(tester, find.text('لاحقًا'));
    expect(progressOf(adam).todayCheckIn, isNull);

    // فتحة تانية نفس اليوم: بيسأل كمان مرة (لأنه ما جاوب)
    nav.pushReplacement(
      MaterialPageRoute(
        builder: (_) => ChildJourneyScreen(child: adam, openMap: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('كيف حالك اليوم يا آدم؟'), findsOneWidget);
    await tapKid(tester, find.byKey(const ValueKey('feeling-calm')));
    await tapKid(tester, find.text('انتهيت'));

    // جاوب ← ما بيسأل لبكرة
    nav.pushReplacement(
      MaterialPageRoute(
        builder: (_) => ChildJourneyScreen(child: adam, openMap: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('كيف حالك اليوم يا آدم؟'), findsNothing);

    childModeClock = () => _today.add(const Duration(days: 1));
    nav.pushReplacement(
      MaterialPageRoute(
        builder: (_) => ChildJourneyScreen(child: adam, openMap: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('كيف حالك اليوم يا آدم؟'), findsOneWidget);
  });

  /// الطفل طلع من التطبيق (أو راح لتطبيق تاني) ورجع
  Future<void> leaveAndReturn(WidgetTester tester) async {
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
  }

  for (final size in [_small, _phone]) {
    testWidgets(
      'Leaving the app in Child Mode → sleep; tapping Abber → face scan (${size.width.toInt()}px)',
      (tester) async {
        childModeSetup['آدم حسن'] = true;
        final adam = demoChildren[0];
        await openKid(
          tester,
          ChildJourneyScreen(child: adam, openMap: true),
          size,
        );
        await tapKid(tester, find.text('لاحقًا'));

        // نافذة فوق التطبيق (إذن، إشعارات) ← ما بينام
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(find.byType(ChildSleepScreen), findsNothing);

        await leaveAndReturn(tester);
        expect(find.text('عبّر نائم…'), findsOneWidget);
        expect(find.byType(ChildJourneyScreen), findsNothing);
        // عبر نايم على غيمته (الغيمة جزء من الحركة بـ Unity)
        expect(abber.cue.value.gesture, AbberGesture.sleepCloud);

        // الرجوع ما بيطلّع من Child Mode
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(ChildSleepScreen), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('أيقظ عبّر'));
        await tester.pump();
        expect(find.text('أيقظتني!'), findsOneWidget);
        // حركة الصحيان عالغيمة (SleepCloud ← WakeUp ← SitCloud)
        await tester.pump(const Duration(milliseconds: 2800));
        await tester.pumpAndSettle();
        expect(find.byType(ChildFaceLoginScreen), findsOneWidget);
        expect(find.byType(ChildSleepScreen), findsNothing);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.byType(ChildJourneyScreen), findsOneWidget);
      },
    );
  }

  for (final size in [_small, _phone]) {
    testWidgets(
      'Kid tips: first letter must be tapped; then lesson tips show once (${size.width.toInt()}px)',
      (tester) async {
        kidTipsEnabled = true;
        final maya = demoChildren[1]; // لسا ما بلّشت
        await openKid(
          tester,
          ChildJourneyScreen(child: maya, openMap: true),
          size,
        );
        await tapKid(tester, find.text('لاحقًا'));
        expect(find.text('هذا أول حرف لك! اضغط عليه لتبدأ 👆'), findsOneWidget);
        expect(find.text('فهمت 👍'), findsNothing);

        // الكبس برّا ما بيسكّر (لازم يكبس الحرف)
        await tester.tapAt(const Offset(4, 4));
        await tester.pumpAndSettle();
        expect(find.text('هذا أول حرف لك! اضغط عليه لتبدأ 👆'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('kid-tip-target')));
        await tester.pumpAndSettle();
        expect(find.byType(LessonScreen), findsOneWidget);
        expect(find.text('شاهد الإشارة، ثم اصنعها بيدك 👀'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tapKid(tester, find.text('فهمت 👍'));
        expect(find.text('شاهد الإشارة، ثم اصنعها بيدك 👀'), findsNothing);

        await tester.scrollUntilVisible(
          find.text('جرّبها أنت'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tapKid(tester, find.text('جرّبها أنت'));
        expect(
          find.text('دورك! اصنع الإشارة أمام الكاميرا 📷'),
          findsOneWidget,
        );
        await tapKid(tester, find.text('فهمت 👍'));
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // مرة وحدة بس
        expect(kidTipSeen(maya.name, 'map'), isTrue);
        expect(kidTipSeen(maya.name, 'lesson-camera'), isTrue);
      },
    );
  }

  testWidgets('Kid tips: each tab explains itself the first time only', (
    tester,
  ) async {
    kidTipsEnabled = true;
    final adam = demoChildren[0];
    kidTipsSeen[adam.name] = {'map', 'map-review'};
    // المحادثة للأطفال من 10 سنين
    final teen = updateChild(adam.copyWith(age: 11));
    await openKid(
      tester,
      ChildJourneyScreen(child: teen, openMap: true),
      _small,
    );
    await tapKid(tester, find.text('لاحقًا'));
    expect(find.byKey(const ValueKey('kid-tip-target')), findsNothing);

    await tapKid(tester, find.bySemanticsLabel('جوائزي'));
    expect(find.textContaining('هنا نجومك وأوسمتك!'), findsOneWidget);
    // الكبس على أي مكان بيسكّره
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.textContaining('هنا نجومك وأوسمتك!'), findsNothing);

    // المحادثة من أيقونة فوق بالرئيسية
    await tapKid(tester, find.bySemanticsLabel('الرئيسية'));
    await tapKid(tester, find.byKey(const ValueKey('kid-chat-button')));
    expect(
      find.textContaining('تحدّث مع صديقك المساعد من هنا!'),
      findsOneWidget,
    );
    await tapKid(tester, find.text('فهمت 👍'));
    await tapKid(tester, find.bySemanticsLabel('رجوع'));

    await tapKid(tester, find.bySemanticsLabel('جوائزي'));
    expect(find.textContaining('هنا نجومك وأوسمتك!'), findsNothing);
  });
  testWidgets(
    'Sleep screen: the grown-ups icon asks for the PIN and opens the guardian side',
    (tester) async {
      await openKid(
        tester,
        ChildJourneyScreen(child: demoChildren[1], openMap: true),
        _small,
      );
      await tapKid(tester, find.text('لاحقًا'));
      await leaveAndReturn(tester);

      await tapKid(tester, find.bySemanticsLabel('للكبار: أدخلوا الرمز السري'));
      expect(find.text('أدخل الرمز السري'), findsOneWidget);
      // رجوع من الـ PIN ← لسا نايم
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ChildSleepScreen), findsOneWidget);

      await tapKid(tester, find.bySemanticsLabel('للكبار: أدخلوا الرمز السري'));
      await enterPin(tester, '1234');
      await tester.pumpAndSettle();
      expect(find.byType(ChildSleepScreen), findsNothing);
      expect(find.byType(GuardianHomeScreen), findsOneWidget);
      expect(currentChildIndex.value, 1);
    },
  );
  testWidgets(
    'Sleep screen: Abber is animated (sleeping → sitting on the cloud)',
    (tester) async {
      await pumpSignedIn(tester, _small);
      MascotView.animationsEnabled = true;
      addTearDown(() => MascotView.animationsEnabled = false);
      // الحركة ما بتوقف ← بلا pumpAndSettle
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .push(
            MaterialPageRoute(
              builder: (_) => ChildSleepScreen(child: demoChildren[1]),
            ),
          );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      String anim() => tester
          .widget<MascotGif>(
            find
                .descendant(
                  of: find.byKey(const ValueKey('sleep-abber')),
                  matching: find.byType(MascotGif),
                )
                .last,
          )
          .name;
      expect(anim(), 'sleep_cloud');
      await tester.tap(find.byKey(const ValueKey('sleep-abber')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(anim(), 'sit_cloud');
      await tester.pump(const Duration(seconds: 3));
    },
  );
  testWidgets(
    'Negative feeling → topic sheet; no "Talk to Dr." without a therapist',
    (tester) async {
      final maya = demoChildren[1]; // ما إلها أخصائي
      await openKid(
        tester,
        ChildJourneyScreen(child: maya, openMap: true),
        _small,
      );
      await tapKid(tester, find.byKey(const ValueKey('feeling-sad')));
      // رفيقي فوق النافذة بيعيش الشعور مع الطفل
      final mascot = tester.widget<FeelingMascot>(
        find.byKey(const ValueKey('feelings-mascot')),
      );
      expect(mascot.feeling, 'sad');
      await tapKid(tester, find.text('انتهيت'));
      expect(find.text('شكرًا لأنك أخبرتني 💙'), findsOneWidget);
      expect(find.text('عن ماذا؟'), findsOneWidget);
      expect(find.textContaining('تحدّث مع د.'), findsNothing);

      await tapKid(tester, find.byKey(const ValueKey('topic-المدرسة')));
      await tester.ensureVisible(find.text('انتهيت'));
      await tester.tap(find.text('انتهيت'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('أنا هنا معك 💙'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('أنا هنا معك 💙'), findsNothing);
      expect(find.byType(ChildJourneyScreen), findsOneWidget);
      final c = progressOf(maya).todayCheckIn!;
      expect(c.feeling, Feeling.sad);
      expect(c.topic, 'المدرسة');
      expect(c.needsAttention, isFalse);
    },
  );

  testWidgets(
    '"Talk to Malak" opens the helper-friend chat (age 10+ can type)',
    (tester) async {
      adamAtStart();
      final adam = updateChild(demoChildren[0].copyWith(age: 11));
      await openKid(
        tester,
        ChildJourneyScreen(child: adam, openMap: true),
        _phone,
      );
      await tapKid(tester, find.byKey(const ValueKey('feeling-worried')));
      await tapKid(tester, find.text('انتهيت'));
      await tapKid(tester, find.text('تحدّث مع ملك'));
      // "رفيقي" مش "Dr." ولا "الأخصائي"، وما في بار تحتاني (المحادثة شاشة كاملة)
      expect(find.text('ملك'), findsWidgets);
      expect(find.text('رفيقي'), findsOneWidget);
      expect(find.textContaining('Dr.'), findsNothing);
      expect(find.bySemanticsLabel('جوائزي'), findsNothing);
      // الكاميرا مخفية لحد ما الصديق يشغّلها (وولي الأمر لسا ما وافق)
      expect(find.bySemanticsLabel('ادخل مكالمة فيديو مع ملك'), findsNothing);

      // + ← جمل جاهزة
      await tapKid(tester, find.bySemanticsLabel('جمل وملصقات'));
      await tapKid(tester, find.bySemanticsLabel('أرسل أحتاج إلى مساعدة 🙋'));
      expect(find.text('أحتاج إلى مساعدة 🙋'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'I have a test tomorrow.');
      await tapKid(tester, find.bySemanticsLabel('أرسل الملاحظة'));
      expect(find.text('I have a test tomorrow.'), findsOneWidget);
      expect(progressOf(adam).signsShared, 2);
      // ملاحظات زي واتساب: 3 بس كل 24 ساعة (ملاحظة الديمو + الثنتين) ← خانة الكتابة بتتسكّر
      expect(childNotesLeft(adam), 0);
      expect(find.byKey(const ValueKey('notes-locked')), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('تقدر ترسل ملاحظة جديدة'), findsOneWidget);
      expect(sendChildMessage(adam, 'رابعة'), isFalse);
      expect(chatOf(adam).last.text, 'I have a test tomorrow.');
      // سهم الرجوع ← الرئيسية (والبار التحتاني رجع)
      await tapKid(tester, find.bySemanticsLabel('رجوع'));
      expect(find.bySemanticsLabel('جوائزي'), findsOneWidget);
    },
  );

  testWidgets(
    'Teen home: chat opens from the top icon; the therapist\'s activity card opens the cloud',
    (tester) async {
      adamAtStart();
      final adam = updateChild(demoChildren[0].copyWith(age: 12));
      await openKid(tester, ChildJourneyScreen(child: adam), _phone);
      await tapKid(tester, find.text('لاحقًا'));
      // 3 تابات بس تحت، والمحادثة أيقونة فوق
      expect(find.bySemanticsLabel('المحادثة'), findsOneWidget);
      await tapKid(tester, find.byKey(const ValueKey('kid-chat-button')));
      expect(find.text('رفيقي'), findsOneWidget);
      // بطاقة النشاط من ملك ← لعبة الغيمة
      await tester.dragUntilVisible(
        find.byKey(const ValueKey('chat-activity-cloud')),
        find.byType(ListView).first,
        const Offset(0, -100),
      );
      await tapKid(tester, find.byKey(const ValueKey('chat-activity-cloud')));
      expect(find.byType(CloudBreathingScreen), findsOneWidget);
    },
  );

  testWidgets('Under 10: chat is stickers only (no typing, no phrases)', (
    tester,
  ) async {
    const sami = ChildProfile(
      name: 'Sami Hassan',
      age: 8,
      program: '',
      gender: 'ولد',
      therapist: 'د. ملك المسلاتي',
    );
    expect(childCanType(sami.age), isFalse);
    await pumpScreen(
      tester,
      const Scaffold(body: ChildChatView(child: sami)),
      _small,
    );
    expect(find.text('اكتب ملاحظة لـملك! 👋'), findsOneWidget);
    expect(find.text('باقي 3 من 3'), findsOneWidget);
    expect(find.byKey(const ValueKey('chat-stickers-only')), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.bySemanticsLabel('أرسل مرحبًا! 👋'), findsNothing);
    expect(find.bySemanticsLabel('جمل وملصقات'), findsNothing);
    await tapKid(tester, find.bySemanticsLabel('أرسل ملصق سعيد'));
    expect(chatOf(sami).last.image, 'assets/images/stickers/happy.png');
    expect(find.text('باقي 2 من 3'), findsOneWidget);
  });

  test('Notes: 3 per rolling 24h for the child, 60 chars, and they vanish after 24h', () {
    resetHelperData();
    const kid = ChildProfile(
      name: 'Note Kid',
      age: 12,
      program: '',
      gender: 'ولد',
      therapist: 'د. ملك المسلاتي',
    );
    final now = childModeClock();
    // ملاحظة عمرها 25 ساعة: مخفية وما بتنحسب
    applyRemoteChat(kid.name, [
      ChatMsg(
        fromChild: true,
        text: 'قديمة',
        time: now.subtract(const Duration(hours: 25)),
      ),
      ChatMsg(
        fromChild: true,
        text: 'من 23 ساعة',
        time: now.subtract(const Duration(hours: 23)),
      ),
    ]);
    expect([for (final m in notesOf(kid)) m.text], ['من 23 ساعة']);
    expect(childNotesLeft(kid), 2);
    expect(sendChildMessage(kid, 'ب' * 80), isTrue);
    expect(chatOf(kid).last.text.length, noteMaxLength);
    expect(sendChildMessage(kid, 'ثالثة'), isTrue);
    expect(childNotesLeft(kid), 0);
    expect(sendChildMessage(kid, 'رابعة'), isFalse);
    // أول خانة بترجع بعد 24 ساعة من أقدم ملاحظة بالنافذة (يعني بعد ساعة)
    expect(
      nextChildNoteAt(kid),
      now.subtract(const Duration(hours: 23)).add(noteLifetime),
    );
    // الأخصائي بلا حد
    for (var i = 0; i < 5; i++) {
      sendTherapistMessage(kid, 'ملاحظة $i');
    }
    expect(notesOf(kid).where((m) => !m.fromChild).length, 5);
    resetHelperData();
  });

  testWidgets(
    'Video notes: round video, counts toward the 3, and only with the guardian\'s permission',
    (tester) async {
      const sami = ChildProfile(
        name: 'Sami Hassan',
        age: 8,
        program: '',
        gender: 'ولد',
        therapist: 'د. ملك المسلاتي',
      );
      // الديمو بلا طلب ربط: مسموحة (عشان تنعرض الميزة)
      expect(videoNotesAllowed(sami), isTrue);
      // ملاحظة فيديو على الجهاز ← دائرة بتتشغّل بالضغط (ما بتحمّل شي قبل)، وبتنحسب من الثلاثة
      expect(
        sendChildMessage(
          sami,
          'ملاحظة فيديو',
          video: 'file:/tmp/note.mp4',
          secs: 12,
        ),
        isTrue,
      );
      expect(childNotesLeft(sami), 2);
      await pumpScreen(
        tester,
        const Scaffold(body: ChildChatView(child: sami)),
        _small,
      );
      expect(find.byType(VideoNoteCircle), findsOneWidget);
      await tester.ensureVisible(find.byType(VideoNoteCircle));
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('شغّل ملاحظة الفيديو، 12 ثانية'),
        findsOneWidget,
      );
      expect(find.text('0:12'), findsOneWidget);
      // زر التسجيل موجود (تحت 10 سنين كمان، أول صف الملصقات)
      expect(find.byKey(const ValueKey('video-note-button')), findsOneWidget);

      // طلب ربط: مطفية لحد ما يوافق ولي الأمر صراحة
      final adam = demoChildren[0];
      sendLinkRequest(adam, demoTherapists.first);
      expect(linkRequests.value[adam.name]!.allowVideoNotes, isFalse);
      expect(videoNotesAllowed(adam), isFalse);
      await pumpScreen(
        tester,
        Scaffold(body: ChildChatView(child: adam)),
        _small,
      );
      expect(find.byKey(const ValueKey('video-note-button')), findsNothing);
      updateLinkPermissions(adam, allowVideoNotes: true);
      expect(videoNotesAllowed(adam), isTrue);
      await pumpScreen(
        tester,
        Scaffold(body: ChildChatView(child: adam)),
        _small,
      );
      expect(find.byKey(const ValueKey('video-note-button')), findsOneWidget);
    },
  );

  testWidgets(
    'Chat is on for every age: a 6-year-old has the chat in Child Mode',
    (tester) async {
      adamAtStart();
      final adam = updateChild(demoChildren[0].copyWith(age: 6));
      await openKid(tester, ChildJourneyScreen(child: adam), _phone);
      await tapKid(tester, find.text('لاحقًا'));
      await tapKid(tester, find.byKey(const ValueKey('kid-chat-button')));
      expect(find.text('رفيقي'), findsOneWidget);
      expect(find.byKey(const ValueKey('chat-stickers-only')), findsOneWidget);
    },
  );

  testWidgets('Therapist ↔ child under 10: ready-made praise only, no typing', (
    tester,
  ) async {
    final adam = updateChild(demoChildren[0].copyWith(age: 7));
    expect(childChatAllowed(adam.age), isTrue);
    await pumpScreen(tester, TherapistChatScreen(name: adam.name), _phone);
    expect(find.byKey(const ValueKey('therapist-praise-bar')), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('برافو! 👏'));
    await tester.pumpAndSettle();
    expect(chatOf(adam).last.text, 'برافو! 👏');
    expect(chatOf(adam).last.fromChild, isFalse);
    // من 10 سنين: كتابة عادية
    final older = updateChild(adam.copyWith(age: 12));
    await pumpScreen(tester, TherapistChatScreen(name: older.name), _phone);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('No helper linked → chat and profile say "coming soon"', (
    tester,
  ) async {
    await openKid(
      tester,
      ChildJourneyScreen(child: updateChild(demoChildren[1].copyWith(age: 11))),
      _small,
    );
    await tapKid(tester, find.text('لاحقًا'));
    await tapKid(tester, find.byKey(const ValueKey('kid-chat-button')));
    expect(find.text('صديقك المساعد قادم قريبًا 💙'), findsOneWidget);
  });

  testWidgets(
    'Camera session: guardian must allow; only then the helper can start it',
    (tester) async {
      final adam = demoChildren[0];
      // بدون موافقة: الأخصائي ما بيقدر يشغّل الكاميرا
      expect(startCameraSession(adam), isFalse);

      await pumpSignedIn(tester, _small);
      await tester.dragUntilVisible(
        find.text('طلب جلسة فيديو'),
        find.byType(ListView).last,
        const Offset(0, -100),
      );
      expect(find.textContaining('ولا يتم تسجيل أي شيء'), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('سماح'),
        find.byType(ListView).last,
        const Offset(0, -100),
      );
      await tester.ensureVisible(find.text('سماح'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('سماح'));
      await tester.pumpAndSettle();
      expect(cameraSessionOf(adam)!.status, CameraStatus.approved);
      await tester.dragUntilVisible(
        find.text('تمت الموافقة على جلسة الفيديو'),
        find.byType(ListView).last,
        const Offset(0, 80),
      );

      // عند الطفل: ملاحظة "Video time"، والكاميرا لسا مطفية
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.push(
        MaterialPageRoute(
          builder: (_) => Scaffold(body: ChildChatView(child: adam)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('وافق الكبار!'), findsOneWidget);
      expect(find.bySemanticsLabel('ادخل مكالمة فيديو مع ملك'), findsNothing);

      // الصديق شغّل الجلسة ← زر الفيديو بيبيّن
      expect(startCameraSession(adam), isTrue);
      await tester.pumpAndSettle();
      await tapKid(tester, find.bySemanticsLabel('ادخل مكالمة فيديو مع ملك'));
      expect(find.byType(ChildVideoCallScreen), findsOneWidget);
      expect(find.text('● الكاميرا تعمل · لا يوجد تسجيل'), findsOneWidget);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tapKid(tester, find.bySemanticsLabel('اخرج من المكالمة'));
      expect(find.byType(ChildVideoCallScreen), findsNothing);
    },
  );

  testWidgets('Guardian can decline the camera session', (tester) async {
    await pumpSignedIn(tester, _phone);
    await tester.dragUntilVisible(
      find.text('رفض'),
      find.byType(ListView).last,
      const Offset(0, -100),
    );
    await tester.ensureVisible(find.text('رفض'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('رفض'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('تم رفض جلسة الفيديو'),
      find.byType(ListView).last,
      const Offset(0, 80),
    );
    expect(startCameraSession(demoChildren[0]), isFalse);
  });

  testWidgets(
    'Profile: helper friend card + Message; Rewards: level and badges',
    (tester) async {
      adamAtStart();
      await openKid(
        tester,
        ChildJourneyScreen(child: demoChildren[0], openMap: true),
        _small,
      );
      await tapKid(tester, find.text('لاحقًا'));

      await tapKid(tester, find.bySemanticsLabel('جوائزي'));
      expect(find.text('جوائزي'), findsWidgets);
      expect(find.text('المستوى 2 · مستكشف'), findsOneWidget);
      expect(find.text('120 / 250 نقطة'), findsOneWidget);
      await tester.dragUntilVisible(
        find.byKey(const ValueKey('badge-أول إشارة')),
        find.byType(ListView).last,
        const Offset(0, -60),
      );
      String label(String key) =>
          tester.getSemantics(find.byKey(ValueKey(key))).label.trim();
      expect(label('badge-أول إشارة'), contains('أخدته'));
      await tester.dragUntilVisible(
        find.byKey(const ValueKey('badge-7 أيام')),
        find.byType(ListView).last,
        const Offset(0, -60),
      );
      expect(label('badge-7 أيام'), contains('مقفل'));
      expect(label('badge-أول لعبة'), contains('أخدته'));

      await tapKid(tester, find.bySemanticsLabel('ملفي'));
      expect(find.text('ملفي'), findsWidgets);
      await tester.dragUntilVisible(
        find.text('صديقي المساعد'),
        find.byType(ListView).last,
        const Offset(0, -100),
      );
      expect(find.text('ملك'), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('2 من 49 إشارة'), // حرفين بس
        find.byType(ListView).last,
        const Offset(0, -100),
      );
      expect(find.text('مشاعري'), findsOneWidget);
      // المحادثة لكل الأعمار ← زر رسالة لصديقه المساعد (حتى لو 8 سنين: ملصقات بس)
      expect(find.text('رسالة'), findsOneWidget);
    },
  );

  test('Same hard feeling 3 days in a row → needs attention', () {
    final maya = demoChildren[1];
    final p = progressOf(maya);
    for (var d = 2; d >= 1; d--) {
      childModeClock = () => _today.subtract(Duration(days: d));
      expect(p.addCheckIn(maya.name, Feeling.worried).needsAttention, isFalse);
    }
    childModeClock = () => _today;
    expect(p.addCheckIn(maya.name, Feeling.worried).needsAttention, isTrue);
    // شعور مريح ما بيعمل تنبيه
    expect(p.addCheckIn(maya.name, Feeling.happy).needsAttention, isFalse);
  });

  for (final size in [_small, _phone]) {
    testWidgets(
      'Lesson: Learn → Camera → Quiz → Well done → next letter unlocked (${size.width.toInt()}px)',
      (tester) async {
        adamAtStart();
        final adam = demoChildren[0];
        await openKid(
          tester,
          ChildJourneyScreen(child: adam, openMap: true),
          size,
        );
        await tapKid(tester, find.text('لاحقًا'));
        expect(progressOf(adam).completedLetters, 2);
        // عبر الحي فوق جنب الترحيب، واللي عالمحطة صورة ثابتة
        expect(
          find.byWidgetPredicate(
            (w) => w is MascotView && w.size == 124 && w.live,
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is MascotView && w.size == 88 && !w.live,
          ),
          findsOneWidget,
        );

        // حرف مقفول ← رسالة
        await tapKid(tester, find.byKey(const ValueKey('letter-node-5')));
        expect(find.textContaining('ليُفتح'), findsOneWidget);
        ScaffoldMessenger.of(tester.element(find.byType(ChildJourneyScreen)))
            .clearSnackBars();
        await tester.pumpAndSettle();

        // الحرف الحالي: ت
        await tapKid(tester, find.byKey(const ValueKey('letter-node-2')));
        expect(find.byType(LessonScreen), findsOneWidget);
        expect(find.text('الخطوة 1 من 3'), findsOneWidget);
        expect(find.text('هيا نتعلّم حرف ت'), findsOneWidget);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('جرّبها أنت'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tapKid(tester, find.text('جرّبها أنت'));

        expect(find.text('الخطوة 2 من 3'), findsOneWidget);
        expect(find.text('جرّب الإشارة بالكاميرا'), findsOneWidget);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('الخطوة التالية'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('ممتاز! 🎉'), findsOneWidget);
        await tapKid(tester, find.text('الخطوة التالية'));

        expect(find.text('الخطوة 3 من 3'), findsOneWidget);
        expect(find.text('ما الحرف الذي تمثّله هذه الإشارة؟'), findsOneWidget);
        // غلط أول ← أحمر + الصح بيبيّن، وبيقدر يجرّب
        final wrong = arabicLetters[quizOptions(2).firstWhere((i) => i != 2)];
        await tester.scrollUntilVisible(
          find.byKey(ValueKey('quiz-${wrong.id}')),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tapKid(tester, find.byKey(ValueKey('quiz-${wrong.id}')));
        expect(find.byType(LessonScreen), findsOneWidget);
        expect(find.text('الخطوة 3 من 3'), findsOneWidget);
        await tapKid(tester, find.byKey(const ValueKey('quiz-ta')));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        expect(find.text('أحسنت!'), findsOneWidget);
        expect(find.text('+20 نقطة'), findsOneWidget);
        expect(find.text('4 أيام'), findsOneWidget); // آخر درس كان مبارح
        expect(progressOf(adam).completedLetters, 3);
        expect(progressOf(adam).points, 140);
        await tester.scrollUntilVisible(
          find.text('3/4'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.scrollUntilVisible(
          find.text('عُد إلى الرحلة'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        // بعد 3 حروف: مراجعة قبل الحرف الجاي
        expect(find.text('الحرف التالي'), findsNothing);
        expect(find.text('ابدأ المراجعة ⭐'), findsOneWidget);
        await tapKid(tester, find.text('عُد إلى الرحلة'));

        expect(find.byType(LessonScreen), findsNothing);
        expect(
          find.bySemanticsLabel('مراجعة أ ب ت، ابدأ المراجعة'),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('حرف ت، انتهى'), findsOneWidget);
        expect(find.bySemanticsLabel('حرف ث، مقفل'), findsOneWidget);

        // عبر نطّ من فوق (جنب الترحيب) وقعد عالمحطة الجاية، وبيحكي بالفقاعة
        Finder mascot(double size) =>
            find.byWidgetPredicate((w) => w is MascotView && w.size == size);
        expect(mascot(124), findsNothing);
        expect(
          find.byWidgetPredicate(
            (w) => w is MascotView && w.size == 88 && w.live,
          ),
          findsOneWidget,
        );
        expect(find.text('وقت المراجعة! ⭐'), findsOneWidget);
      },
    );
  }

  testWidgets('Well done → Next letter starts the next lesson', (tester) async {
    final maya = demoChildren[1];
    await openKid(tester, LessonScreen(child: maya, letterIndex: 0), _phone);
    await tapKid(tester, find.text('جرّبها أنت'));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('الخطوة التالية'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapKid(tester, find.text('الخطوة التالية'));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('quiz-alif')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapKid(tester, find.byKey(const ValueKey('quiz-alif')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(progressOf(maya).streak, 1);
    await tester.scrollUntilVisible(
      find.text('الحرف التالي'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapKid(tester, find.text('الحرف التالي'));
    expect(find.text('هيا نتعلّم حرف ب'), findsOneWidget);
    expect(find.text('الخطوة 1 من 3'), findsOneWidget);
  });

  testWidgets(
    'Guardian lock on the map: a tap does nothing, press-and-hold asks for the PIN',
    (tester) async {
      await openKid(
        tester,
        ChildJourneyScreen(child: demoChildren[1], openMap: true),
        _small,
      );
      await tapKid(tester, find.text('لاحقًا'));
      final lock = find.byType(GuardianLock);

      // الطفل بيكبس كبسة عادية ← تلميح بس، لسا جوّا Child Mode
      await tapKid(tester, lock);
      expect(find.text('أدخل الرمز السري'), findsNothing);
      expect(find.text('للكبار: اضغطوا مطوّلاً على القفل 🔒'), findsOneWidget);

      Future<void> holdLock() async {
        final g = await tester.startGesture(tester.getCenter(lock));
        await tester.pump(
          const Duration(milliseconds: 150),
        ); // بلّش الضغط (tap down)
        await tester.pump(
          GuardianLock.hold + const Duration(milliseconds: 100),
        );
        await g.up();
        await tester.pumpAndSettle();
      }

      await holdLock();
      expect(find.text('أدخل الرمز السري'), findsOneWidget);
      // رجوع بدون PIN ← لسا جوّا Child Mode
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ChildJourneyScreen), findsOneWidget);
      await holdLock();
      await enterPin(tester, '1234');
      expect(find.byType(ChildJourneyScreen), findsNothing);
      expect(find.byType(GuardianHomeScreen), findsOneWidget);
      expect(currentChildIndex.value, 1);
    },
  );

  testWidgets('Reports read the real check-ins', (tester) async {
    final adam = demoChildren[0];
    progressOf(adam).addCheckIn(adam.name, Feeling.happy);
    final week = progressOf(adam).thisWeek();
    final n = week.whereType<CheckIn>().length;
    await pumpSignedIn(tester, _phone);
    await tester.tap(find.text('التقارير'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('نظرة عامة'));
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text(n == 1 ? 'مرة واحدة هذا الأسبوع' : '$n مرات هذا الأسبوع'),
      find.byType(Scrollable).last,
      const Offset(0, -150),
    );
    expect(
      find.text(n == 1 ? 'مرة واحدة هذا الأسبوع' : '$n مرات هذا الأسبوع'),
      findsOneWidget,
    );
  });

  // ===== حساب جديد بدون أطفال =====

  for (final size in [_small, _phone]) {
    testWidgets(
      'New account with no children shows empty states (${size.width.toInt()}px)',
      (tester) async {
        demoChildren.clear();
        await pumpSignedIn(tester, size);

        // Home: بطاقة "أضف أول طفل" بس، بدون بطاقة الطفل وأزراره
        expect(find.text("لنُضِف طفلك الأول"), findsOneWidget);
        expect(find.text('الدخول إلى وضع الطفل'), findsNothing);
        expect(find.text('اربط بأخصائي'), findsNothing);
        expect(find.text('طلب جلسة فيديو'), findsNothing);

        // Reports
        await tester.tap(find.text('التقارير'));
        await tester.pumpAndSettle();
        expect(find.text('لا توجد تقارير بعد'), findsOneWidget);

        // Profile ← My Children
        await tester.tap(find.text('حسابي'));
        await tester.pumpAndSettle();
        expect(find.text('إضافة طفل'), findsOneWidget);
        await tester.tap(find.text('أطفالي'));
        await tester.pumpAndSettle();
        expect(find.text('لا يوجد أطفال بعد'), findsOneWidget);
        expect(find.byType(TextField), findsNothing); // ما في بحث
        await tester.ensureVisible(find.text('أضف طفلك'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('أضف طفلك'));
        await tester.pumpAndSettle();
        expect(find.byType(AddChildBasicInfoScreen), findsOneWidget);
      },
    );
  }

  testWidgets('Adding the first child replaces the empty state on Home', (
    tester,
  ) async {
    demoChildren.clear();
    await pumpSignedIn(tester, _phone);
    expect(find.text("لنُضِف طفلك الأول"), findsOneWidget);
    addChild(
      const ChildProfile(
        name: 'Lina Hassan',
        age: 5,
        program: 'إشارات يومية',
        gender: 'بنت',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("لنُضِف طفلك الأول"), findsNothing);
    expect(find.text('Lina Hassan'), findsOneWidget);
    expect(find.text('الدخول إلى وضع الطفل'), findsOneWidget);
  });

  // ===== حساب حقيقي (بدون Demo): كل شي بيبلّش من جديد =====

  testWidgets('New account (no demo) starts empty everywhere', (tester) async {
    demoMode = false;
    demoEverywhere = false;
    resetAccountData();
    expect(demoChildren, isEmpty);
    await pumpSignedIn(tester, _phone);
    expect(find.text("لنُضِف طفلك الأول"), findsOneWidget);
    expect(find.text('جلسة علاج بالفيديو'), findsNothing);

    // Messages: فاضية (21.3) لحد ما ينربط بأخصائي
    await tester.tap(find.byTooltip('الرسائل'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد رسائل بعد'), findsOneWidget);
    expect(find.text('د. ملك المسلاتي'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    // Learn: من الصفر
    await tester.tap(find.text('تعلّم').last);
    await tester.pumpAndSettle();
    expect(find.text('اكتمل 0 من 40 حلقة'), findsOneWidget);

    // أول طفل: ما في مواعيد/تقارير وهمية، وتقدّمه من الصفر
    await tester.tap(find.text('الرئيسية').last);
    await tester.pumpAndSettle();
    addChild(
      const ChildProfile(
        name: 'آدم حسن',
        age: 8,
        program: 'إشارات يومية',
        gender: 'ولد',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('آدم حسن'), findsOneWidget);
    expect(find.text('جلسة علاج بالفيديو'), findsNothing);
    await tester.dragUntilVisible(
      find.text('ابدأ الكورس'),
      find.byType(ListView).last,
      const Offset(0, -150),
    );
    expect(find.text('0 من 4 دروس'), findsOneWidget);
    expect(progressOf(demoChildren.first).points, 0);
    expect(cameraSessionOf(demoChildren.first), isNull);
    expect(chatOf(demoChildren.first), isEmpty);

    await tester.tap(find.text('التقارير').last);
    await tester.pumpAndSettle();
    expect(find.text('لا توجد تقارير أسبوعية بعد'), findsOneWidget);
  });

  test('Signing out clears the account data for the next account', () {
    demoMode = false;
    demoEverywhere = false;
    resetAccountData();
    addChild(
      const ChildProfile(
        name: 'Lina Hassan',
        age: 5,
        program: '',
        gender: 'بنت',
      ),
    );
    setGuardianPin('1234', persist: false);
    childModeSetup['Lina Hassan'] = true;
    progressOf(demoChildren.first).completeLesson(0);

    resetAccountData();
    expect(demoChildren, isEmpty);
    expect(hasGuardianPin, isFalse);
    expect(childModeSetup, isEmpty);
    expect(hasChildren, isFalse);
  });

  // ===== الخطة الشهرية والحجز =====

  Future<void> tapCare(WidgetTester tester, Finder f) async {
    await tester.dragUntilVisible(
      f,
      find.byType(ListView).last,
      const Offset(0, -120),
    );
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  bool btnEnabled(WidgetTester tester, String text) =>
      tester
          .widget<ElevatedButton>(
            find.ancestor(
              of: find.text(text),
              matching: find.byType(ElevatedButton),
            ),
          )
          .onPressed !=
      null;

  for (final size in [_small, _phone]) {
    testWidgets(
      'Accepted → therapist confirms the outside payment → Plan Activated → book → confirmed (${size.width.toInt()}px)',
      (tester) async {
        await pumpSignedIn(tester, size);
        final maya = demoChildren[1];
        final malak = demoTherapists.first;
        sendLinkRequest(maya, malak);
        linkRequests.value = {
          maya.name: linkRequests.value[maya.name]!.copyWith(
            status: LinkStatus.paymentReview,
            payMethod: PayMethod.eWallet,
            paidAt: DateTime.now(),
          ),
        };
        final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
        nav.push(
          MaterialPageRoute(builder: (_) => LinkRequestScreen(child: maya)),
        );
        await tester.pumpAndSettle();
        // ولي الأمر حوّل ورفع الإيصال، وبيستنى تأكيد الأخصائية
        expect(find.text('بانتظار تأكيد الأخصائية'), findsOneWidget);
        expect(subscriptionOf(maya), isNull);

        // الأخصائية أكّدت الاستلام ← الشاشة نفسها بتصير "تم تفعيل الخطة" (طلب بدون موعد)
        confirmPaymentReceived(maya.name);
        await tester.pumpAndSettle();
        expect(find.byType(PlanActivatedScreen), findsOneWidget);
        expect(find.text('خطتك فعّالة!'), findsOneWidget);
        expect(find.text('● تم تأكيد الدفع'), findsOneWidget);
        expect(demoChildren[1].therapist, malak.name);
        expect(subscriptionOf(maya), isNotNull);
        expect(linkStatusOf(maya), LinkStatus.linked);
        await tester.tap(find.text('احجز الجلسة الأولى'));
        await tester.pumpAndSettle();

        // Select Date & Time (اليوم خميس 15 أكتوبر ← أول يوم متاح الإثنين 19)
        expect(find.text('جلستان متاحة'), findsOneWidget);
        expect(btnEnabled(tester, 'مراجعة الحجز'), isFalse);
        await tapCare(tester, find.byKey(const ValueKey('day-10-19')));
        // الجمعة مش متاحة
        expect(
          tester.getSemantics(find.byKey(const ValueKey('day-10-16'))).label,
          contains('غير متاح'),
        );
        await tapCare(tester, find.byKey(const ValueKey('slot-4:00 م')));
        expect(btnEnabled(tester, 'مراجعة الحجز'), isTrue);
        await tester.tap(find.text('مراجعة الحجز'));
        await tester.pumpAndSettle();

        // Review Booking
        expect(find.byType(ReviewBookingScreen), findsOneWidget);
        expect(find.text('الإثنين، 19 تشرين الأول 2026'), findsOneWidget);
        await tester.dragUntilVisible(
          find.text('خطة الرعاية الشهرية · الجلسة 1 من 2 هذا الشهر'),
          find.byType(ListView).last,
          const Offset(0, -120),
        );
        await tester.tap(find.text('تأكيد الحجز'));
        await tester.pumpAndSettle();

        // Booking Confirmed + موافقة الكاميرا عند الطفل بنفس الوقت
        expect(find.text('تم حجز جلستك!'), findsOneWidget);
        await tester.dragUntilVisible(
          find.text('تم حجز 1 من 2 جلسات'),
          find.byType(ListView).last,
          const Offset(0, -120),
        );
        expect(cameraSessionOf(maya)!.status, CameraStatus.approved);
        expect(cameraSessionOf(maya)!.time, DateTime(2026, 10, 19, 16));
        await tapCare(tester, find.text('العودة للرئيسية'));
        expect(find.byType(GuardianHomeScreen), findsOneWidget);
        expect(currentChildIndex.value, 1);
        await tester.dragUntilVisible(
          find.textContaining('الإثنين، 19 تشرين الأول 2026'),
          find.byType(ListView).last,
          const Offset(0, -120),
        );
        expect(find.textContaining('مفعّلة'), findsOneWidget);
      },
    );
  }

  testWidgets('All plan sessions booked → no more booking this period', (
    tester,
  ) async {
    final maya = demoChildren[1];
    final malak = demoTherapists.first;
    activatePlan(maya, malak);
    bookSession(maya, malak, DateTime(2026, 10, 19, 16));
    bookSession(maya, malak, DateTime(2026, 10, 20, 10));
    await pumpScreen(
      tester,
      SelectDateTimeScreen(child: maya, therapist: malak),
      _phone,
    );
    expect(find.text('لا توجد جلسات متبقية هذا الشهر'), findsOneWidget);
    await tapCare(tester, find.byKey(const ValueKey('day-10-21')));
    await tapCare(tester, find.byKey(const ValueKey('slot-10:00 ص')));
    expect(btnEnabled(tester, 'مراجعة الحجز'), isFalse);
  });

  // ===== Child Mode Settings / Manage Subscription / تفاصيل الموعد =====

  testWidgets(
    'Child Mode Settings: change PIN needs the old one; set up a child',
    (tester) async {
      await pumpSignedIn(tester, _phone);
      setGuardianPin('1234', persist: false);
      childModeSetup['آدم حسن'] = true;
      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إعدادات وضع الطفل'));
      await tester.pumpAndSettle();
      expect(find.text('الدخول بالوجه: مفعّل'), findsOneWidget);
      expect(find.text('غير مُعدّ'), findsOneWidget); // Maya

      await tapCare(tester, find.text('تغيير الرمز'));
      expect(find.text('أدخل الرمز السري'), findsOneWidget);
      await enterPin(tester, '1234');
      expect(find.text('تغيير الرمز السري'), findsOneWidget);
      expect(find.text('الخطوة 2 من 2 · الرمز السري'), findsNothing);
      await enterPin(tester, '5678');
      await enterPin(tester, '5678');
      expect(checkGuardianPin('5678'), PinCheck.ok);
      expect(find.byType(ChildModeSettingsScreen), findsOneWidget);
      expect(find.text('تم تحديث الرمز السري'), findsOneWidget);

      await tapCare(tester, find.text('إعداد وضع الطفل'));
      expect(find.byType(FaceLoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'My Plan: active plan books sessions; an expired plan waits for the therapist',
    (tester) async {
      await pumpSignedIn(tester, _phone);
      await tester.tap(find.text('حسابي'));
      await tester.pumpAndSettle();
      expect(find.text('1 فعّال'), findsOneWidget);
      expect(find.text('طرق الدفع'), findsNothing);
      expect(find.text('سجل المدفوعات'), findsOneWidget);
      await tester.tap(find.text('خطتي'));
      await tester.pumpAndSettle();
      expect(find.text('آدم حسن'), findsOneWidget);
      expect(find.text('محجوز 1 من 2'), findsOneWidget);
      expect(find.text('احجز جلسة'), findsOneWidget);
      expect(find.text('إلغاء الخطة'), findsNothing);

      // الخطة خلصت (الدفع ما تجدّد برّا) ← ما في حجز، والأخصائي هو اللي بيجدّد
      final s = subscriptions.value['آدم حسن']!;
      subscriptions.value = {
        'آدم حسن': CareSubscription(
          childName: s.childName,
          therapist: s.therapist,
          start: s.start.subtract(const Duration(days: 40)),
          ends: s.start.subtract(const Duration(days: 10)),
        ),
      };
      await tester.pumpAndSettle();
      expect(find.text('انتهت'), findsOneWidget);
      expect(find.text('احجز جلسة'), findsNothing);
      expect(subscriptionOf(demoChildren.first), isNull);
    },
  );

  testWidgets(
    'Therapist child file: plan activates only after the therapist confirms a receipt',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final omar = therapistChildren.value.firstWhere(
        (c) => c.name == 'عمر خليل',
      );
      expect(omar.planActive, isFalse);
      await tester.pumpWidget(
        MaterialApp(home: TherapistChildFileScreen(child: omar)),
      );
      await tester.pumpAndSettle();
      expect(find.text('بانتظار الدفع'), findsOneWidget);
      expect(find.text('مراجعة الدفعة'), findsNothing); // ما في إيصال لسا
      expect(
        find.textContaining('وتتفعّل الخطة بعد تأكيدك للاستلام'),
        findsOneWidget,
      );
      // تأكيد بدون دفعة مرسلة ما بيفعّل إشي
      confirmPaymentReceived(omar.name);
      expect(
        therapistChildren.value
            .firstWhere((c) => c.name == 'عمر خليل')
            .planActive,
        isFalse,
      );
    },
  );

  testWidgets(
    'Therapist 11.1: confirm the receipt → the child is linked; receipt chat shows the transfer',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final maya = demoChildren[1];
      sendLinkRequest(
        maya,
        demoTherapists.first,
        firstSession: DateTime(2026, 10, 19, 16),
      );
      respondToLinkRequest(maya.name, accept: true);
      payForPlan(maya, PayMethod.jawwalPay, receipt: 'IMG_2041.jpg');
      await tester.pumpWidget(
        MaterialApp(
          home: ReceiptChatScreen(childName: maya.name, therapistSide: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('لإرسال صورة التحويل فقط · لا يمكن كتابة رسائل'),
        findsOneWidget,
      );
      expect(find.text('صورة إيصال التحويل · \$36'), findsOneWidget);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) => TextButton(
              onPressed: () => Navigator.push(
                c,
                MaterialPageRoute(
                  builder: (_) =>
                      TherapistConfirmPaymentScreen(childName: maya.name),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('سارة حسن أرسلت دفعة'), findsOneWidget);
      expect(find.text('0599 123 456'), findsOneWidget);
      await tester.tap(find.text('تأكيد استلام الدفعة'));
      await tester.pumpAndSettle();
      expect(linkStatusOf(maya), LinkStatus.linked);
      expect(payments.value.last.method, 'جوال باي');
    },
  );

  test(
    'Admin data: month keys, monthly payment totals, and config defaults',
    () {
      expect(monthKey(DateTime(2027, 6)), '2027-06');
      final list = [
        BookingPayment(
          id: 'first',
          bookingId: 'b',
          kind: PaymentKind.plan,
          amountUsd: 36,
          payMethod: 'jawwalPay',
          invoice: '#1',
          confirmedAt: DateTime(2027, 6, 3),
        ),
        BookingPayment(
          id: 'r20270801',
          bookingId: 'b',
          kind: PaymentKind.renewal,
          amountUsd: 36,
          payMethod: 'jawwalPay',
          invoice: '#2',
          confirmedAt: DateTime(2027, 6, 30),
        ),
        BookingPayment(
          id: 'first',
          bookingId: 'c',
          kind: PaymentKind.single,
          amountUsd: 24,
          payMethod: 'eWallet',
          invoice: '#3',
          confirmedAt: DateTime(2027, 7, 1),
        ),
      ];
      expect(PaymentsData.monthTotal(list, DateTime(2027, 6)), 72);
      expect(PaymentsData.monthCount(list, DateTime(2027, 6)), 2);
      const cfg = AppConfig();
      expect(AppConfig.fromMap(null).commission, cfg.commission);
      expect(
        AppConfig.fromMap({'commission': 0.1, 'freeTrialMonths': 3})
            .freeTrialMonths,
        3,
      );
      expect(AppConfig.fromMap(cfg.toMap()).sessionPriceMaxUsd, 40);
    },
  );

  test('Needs-attention flags come from the real feelings and activity', () {
    final now = DateTime(2026, 11, 18, 12);
    CheckIn sad(int d, {bool flag = false, String? topic}) => CheckIn(
      childName: 'لينا عودة',
      feeling: Feeling.sad,
      time: DateTime(2026, 11, d, 16, 5),
      needsAttention: flag,
      topic: topic,
    );
    final p = ChildProgress(
      checkIns: [
        sad(16),
        sad(17),
        sad(18, flag: true, topic: 'العائلة'),
      ],
    );
    final flags = flagsFromProgress('لينا عودة', p, now: now, girl: true);
    expect(flags.single.protection, isTrue);
    expect(flags.single.kind, FlagKind.sad);
    expect(
      flags.single.title,
      'سجّلت لينا أنها حزينة 3 أيام هذا الأسبوع. السبب: العائلة.',
    );
    expect(flags.single.tag, 'حزينة · العائلة');
    expect(flags.single.detail, 'آخر تسجيل: اليوم، 4:05 م');

    // ما فتح عبّر من 5 أيام ← تنبيه غياب
    final idle = flagsFromProgress(
      'عمر خليل',
      ChildProgress(activeDays: {DateTime(2026, 11, 13)}),
      now: now,
    );
    expect(idle.single.kind, FlagKind.inactive);
    expect(idle.single.title, 'لم يفتح عمر عبّر منذ 5 أيام.');

    // التنبيه اللي انراجع بيضل مراجَع
    reviewedFlagKeys.add(flagKey(idle.single));
    expect(
      flagsFromProgress(
        'عمر خليل',
        ChildProgress(activeDays: {DateTime(2026, 11, 13)}),
        now: now,
      ).single.reviewed,
      isTrue,
    );
    reviewedFlagKeys.clear();
    expect(flagsFromProgress('آدم', ChildProgress(), now: now), isEmpty);
  });

  test('Child Mode list is saved per account by child id, kept on sign-out, cleared on delete', () async {
    SharedPreferences.setMockInitialValues({});
    final saved = [...demoChildren];
    addTearDown(() {
      stopChildModeStore();
      childModeSetup.clear();
      demoChildren
        ..clear()
        ..addAll(saved);
    });
    demoChildren
      ..clear()
      ..addAll(const [
        ChildProfile(id: 'k1', name: 'ليان', age: 5, program: 'x'),
        ChildProfile(id: 'k2', name: 'سيف', age: 7, program: 'x'),
      ]);
    childModeSetup.clear();
    await startChildModeStore('uidA');
    childModeSetup['ليان'] = true;
    childModeSetup['سيف'] = false;
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    final prefs = await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString('child_mode_setup_uidA')!), {
      'k1': true,
      'k2': false,
    });

    // الطفل اللي انحذف بينشال
    demoChildren.removeWhere((c) => c.id == 'k2');
    childModeSetup.remove('سيف');
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(jsonDecode(prefs.getString('child_mode_setup_uidA')!), {'k1': true});

    // فتح التطبيق من جديد ← القائمة بترجع (بالاسم الحالي للطفل)
    stopChildModeStore();
    childModeSetup.clear();
    await startChildModeStore('uidA');
    expect(childModeSetup['ليان'], isTrue);

    // حساب تاني على نفس الجوال ما بيشوف قائمته
    stopChildModeStore();
    childModeSetup.clear();
    await startChildModeStore('uidB');
    expect(childModeSetup.isEmpty, isTrue);

    // الخروج من الحساب ← بتضل (البصمة مرة وحدة، الطفل بيدخل بوجهه لما يرجع الحساب)
    stopChildModeStore();
    await startChildModeStore('uidA');
    clearAccount();
    await Future<void>.delayed(Duration.zero);
    expect(jsonDecode(prefs.getString('child_mode_setup_uidA')!), {'k1': true});

    // حذف الحساب ← بتنمسح
    await startChildModeStore('uidA');
    await clearChildModeStore();
    expect(prefs.getString('child_mode_setup_uidA'), isNull);
  });

  test('Guardian PIN: hashed, locks after repeated wrong tries, cleared on sign-out', () {
    addTearDown(forgetGuardianPinInMemory);
    setGuardianPin('2468', persist: false);
    expect(hasGuardianPin, isTrue);
    expect(checkGuardianPin('2468'), PinCheck.ok);
    for (var i = 1; i < pinMaxAttempts; i++) {
      expect(checkGuardianPin('0000'), PinCheck.wrong);
    }
    expect(pinAttemptsLeft, 1);
    expect(checkGuardianPin('0000'), PinCheck.locked); // الخامسة ← وقف
    expect(pinLockRemaining, greaterThan(const Duration(seconds: 25)));
    // وهو موقوف حتى الرمز الصح ما بيفتح
    expect(checkGuardianPin('2468'), PinCheck.locked);
    // نسي الرمز ← رمز جديد بعد تأكيد الهوية بيلغي الوقف
    setGuardianPin('1357', persist: false);
    expect(pinLockRemaining, Duration.zero);
    expect(checkGuardianPin('2468'), PinCheck.wrong);
    expect(checkGuardianPin('1357'), PinCheck.ok);
    clearGuardianPin();
    expect(hasGuardianPin, isFalse);
    expect(checkGuardianPin('1357'), PinCheck.wrong);
  });

  test('Therapist workspace (goals, private notes, AAC) round-trips through Firestore', () {
    addTearDown(resetTherapistWorkspace);
    addGoal('مايا حسن', 'التدرّب على «ماء»');
    toggleGoal('مايا حسن', 0);
    saveSessionNote('مايا حسن', 'خجولة بأول الجلسة');
    addAacTile('🎨', 'رسم', 'المدرسة');
    final saved = workspaceToMap();
    applyWorkspace(null); // جهاز جديد / أول مرة
    expect(sessionGoals.value, isEmpty);
    expect(aacTiles.value.any((a) => a.label == 'رسم'), isFalse);
    applyWorkspace(saved);
    expect(sessionGoals.value['مايا حسن'], [('التدرّب على «ماء»', true)]);
    expect(sessionNotes['مايا حسن'], 'خجولة بأول الجلسة');
    expect(aacTiles.value.last, (
      emoji: '🎨',
      label: 'رسم',
      category: 'المدرسة',
      visible: true,
    ));
    expect(
      sessionGoals.value['آدم حسن']!.length,
      3,
    ); // الأهداف التجريبية انحفظت كمان
  });

  test(
    'Ratings: average from the stars total, and the short reviewer name',
    () {
      final t = Therapist.fromPublicMap('u1', {
        'name': 'د. ملك',
        'ratingSum': 23,
        'ratingCount': 5,
      });
      expect((t.rating, t.reviewCount), (4.6, 5));
      expect(Therapist.fromPublicMap('u2', {'name': 'x'}).rating, 0);
      expect(shortReviewerName('سارة حسن'), 'سارة ح.');
      expect(shortReviewerName('سارة'), 'سارة');
      expect(shortReviewerName(''), 'وليّ أمر');
    },
  );

  test('Therapist sees the real progress: week feelings, last mood, lessons, inactivity', () {
    const base = TherapistChild(
      name: 'مايا حسن',
      age: 7,
      level: 'مبتدئ',
      guardian: 'سارة حسن',
    );
    final now = DateTime(2026, 11, 18, 12); // أربعاء
    final p = ChildProgress(
      completedLetters: 5,
      streak: 2,
      activeDays: {
        DateTime(2026, 11, 15),
        DateTime(2026, 11, 17),
        DateTime(2026, 11, 10),
      },
      checkIns: [
        CheckIn(
          childName: 'مايا حسن',
          feeling: Feeling.happy,
          time: DateTime(2026, 11, 16, 9),
        ),
        CheckIn(
          childName: 'مايا حسن',
          feeling: Feeling.sad,
          time: DateTime(2026, 11, 17, 9),
          needsAttention: true,
        ),
        CheckIn(
          childName: 'مايا حسن',
          feeling: Feeling.calm,
          time: DateTime(2026, 11, 17, 18),
        ),
      ],
    );
    final c = childWithProgress(base, p, now: now);
    expect(c.week, [
      null,
      Feeling.happy,
      Feeling.calm,
      null,
      null,
      null,
      null,
    ]); // الأحد 15
    expect(c.mood, Feeling.calm);
    expect(c.checkInsThisWeek, 2);
    expect(c.lessonsThisWeek, 2);
    expect(c.signsDone, 5);
    expect(c.streak, 2);
    expect(c.needsAttention, isTrue);
    expect(c.lastActive, 'نشط أمس');
    expect(c.inactiveDays, 0);
    expect(
      childWithProgress(
        base,
        ChildProgress(activeDays: {DateTime(2026, 11, 12)}),
        now: now,
      ).inactiveDays,
      6,
    );
  });

  test(
    'Reopening the app restores a paid booking once: no notice, no new session',
    () {
      final maya = demoChildren[1];
      final malak = demoTherapists.first;
      final r = LinkRequest(
        child: maya,
        therapist: malak,
        sentAt: DateTime(2026, 11, 1),
        shareReports: true,
        allowMessaging: true,
        status: LinkStatus.paymentReview,
        firstSession: DateTime(2030, 1, 1, 16),
        payMethod: PayMethod.jawwalPay,
      );
      final noticesBefore = notices.value.length;
      final sessionsBefore = bookings.value.length;
      restorePaidLink(r, confirmedAt: DateTime(2026, 11, 2));
      restorePaidLink(r, confirmedAt: DateTime(2026, 11, 2));
      expect(linkStatusOf(maya), LinkStatus.linked);
      expect(payments.value.where((p) => p.childName == maya.name).length, 1);
      expect(payments.value.last.paidAt, DateTime(2026, 11, 2));
      expect(notices.value.length, noticesBefore);
      expect(bookings.value.length, sessionsBefore);
    },
  );

  testWidgets(
    'Therapist: renewal payment → notice → confirm extends the plan',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final adam = demoChildren.first;
      final malak = demoTherapists.first;
      final endsBefore = subscriptions.value[adam.name]!.ends;
      payRenewal(adam, PayMethod.jawwalPay, receipt: 'IMG_2041.jpg');
      final notice = therapistNotices(malak)
          .firstWhere((n) => n.title == 'دفعة تجديد بانتظار تأكيدك');
      expect(notice.body, 'أُرسلت \$36 · تجديد خطة آدم');
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) => TextButton(
              onPressed: () => Navigator.push(
                c,
                MaterialPageRoute(builder: (_) => notice.open()),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('تجديد الخطة الشهرية · آدم'), findsOneWidget);
      expect(find.text('\$36'), findsOneWidget);
      await tester.tap(find.text('تأكيد استلام الدفعة'));
      await tester.pumpAndSettle();
      expect(renewalPayments.value, isEmpty);
      final ends = subscriptions.value[adam.name]!.ends;
      expect(
        ends,
        DateTime(endsBefore.year, endsBefore.month + 1, endsBefore.day),
      );
    },
  );

  testWidgets(
    'Therapist 26: payout methods need at least one complete method',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final malak = demoTherapists.first;
      therapistPayouts.value = {malak.email: const PayoutMethods()};
      addTearDown(resetPayouts);
      await tester.pumpWidget(
        MaterialApp(
          home: PayoutMethodsScreen(therapist: malak, onboarding: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('مطلوبة قبل قبول أي حجز'), findsOneWidget);
      bool enabled() =>
          tester
              .widget<ElevatedButton>(
                find.ancestor(
                  of: find.text('متابعة'),
                  matching: find.byType(ElevatedButton),
                ),
              )
              .onPressed !=
          null;
      expect(enabled(), isFalse);
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('payout-jawwal')),
          matching: find.byType(Switch),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), '0599 111 222');
      await tester.enterText(find.byType(TextField).at(1), 'ملك المسلاتي');
      await tester.pumpAndSettle();
      expect(enabled(), isTrue);
      await tester.tap(find.text('متابعة'));
      await tester.pumpAndSettle();
      expect(payoutsOf(malak).jawwal.number, '0599 111 222');
    },
  );

  test('Intro chat filter blocks phone numbers (Latin and Arabic digits)', () {
    expect(containsPhoneNumber('رقمي 0599123456'), isTrue);
    expect(containsPhoneNumber('0599 123 456'), isTrue);
    expect(containsPhoneNumber('٠٥٩٩-١٢٣-٤٥٦'), isTrue);
    expect(containsPhoneNumber('+970.59.912'), isTrue);
    expect(containsPhoneNumber('مرحبًا، عمر مايا 6 سنوات'), isFalse);
    expect(containsPhoneNumber('الجلسة الساعة 4:00'), isFalse);
  });

  testWidgets(
    'Intro chat: numbers are blocked and the chat closes after 10 minutes',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final malak = demoTherapists.first;
      await tester.pumpWidget(
        MaterialApp(
          home: ChatScreen(
            conversation: conversationFor(malak),
            introClosesAt: DateTime.now().add(const Duration(minutes: 10)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('لا يُسمح بإرسال الأرقام'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'كلّميني على 0599123456');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump();
      expect(
        find.textContaining('لا يُسمح بإرسال الأرقام في محادثة التعارف'),
        findsOneWidget,
      );
      expect(
        find.text('كلّميني على 0599123456'),
        findsOneWidget,
      ); // لسا بالحقل، ما انبعتت

      await tester.pumpWidget(
        MaterialApp(
          home: ChatScreen(
            key: UniqueKey(),
            conversation: conversationFor(malak),
            introClosesAt: DateTime.now().subtract(const Duration(minutes: 1)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('انتهت محادثة التعارف. تُفتح المراسلة بعد تأكيد الدفع.'),
        findsOneWidget,
      );
      expect(find.byType(TextField), findsNothing);
    },
  );

  testWidgets(
    'No payment within 24 hours → the booking is cancelled automatically',
    (tester) async {
      await pumpSignedIn(tester, _phone);
      final maya = demoChildren[1];
      sendLinkRequest(
        maya,
        demoTherapists.first,
        firstSession: DateTime(2026, 10, 19, 16),
      );
      linkRequests.value = {
        maya.name: linkRequests.value[maya.name]!.copyWith(
          status: LinkStatus.accepted,
          respondedAt: DateTime.now().subtract(const Duration(hours: 25)),
        ),
      };
      expect(linkStatusOf(maya), LinkStatus.none);
      payForPlan(maya, PayMethod.jawwalPay); // متأخر: ما بيقبل الدفع
      expect(linkRequests.value[maya.name]!.status, LinkStatus.accepted);
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.push(
        MaterialPageRoute(builder: (_) => LinkRequestScreen(child: maya)),
      );
      await tester.pumpAndSettle();
      expect(find.text('انتهت مهلة الدفع'), findsOneWidget);
      expect(find.text('أرسلت الدفعة'), findsNothing);
      await tester.tap(find.text('اختيار موعد آخر'));
      await tester.pumpAndSettle();
      expect(find.byType(SelectDateTimeScreen), findsOneWidget);
    },
  );

  test('Child video call: opens for a booked video session now, even booked on another phone', () {
    final adam = demoChildren.first;
    final malak = demoTherapists.first;
    final now = childModeClock();
    // جلسة بعد 5 دقايق (بتنفتح قبل بـ 10)
    final b = bookSession(adam, malak, now.add(const Duration(minutes: 5)));
    expect(childCallOpen(adam), isTrue);
    expect(childCallBooking(adam)!.start, b.start);
    // انحجزت من جوال تاني: ما في "وقت فيديو" محلي، بس الحجز وصل
    clearCameraSession(adam);
    expect(cameraSessionOf(adam), isNull);
    expect(childCallOpen(adam), isTrue);
    expect(childCallBooking(adam)!.start, b.start);
    // "جاية بعد شوي": اسم الأخصائي من الحجز، مش ثابت
    final helper = helperOf(adam)!;
    expect(
      childCallComingText(childCallBooking(adam), helper),
      startsWith('د. ملك المسلاتي جاية'),
    );
    final mohammad = demoTherapists.firstWhere((t) => !t.isFemale);
    final other = SessionBooking(
      childName: adam.name,
      therapist: mohammad,
      start: b.start,
      minutes: 45,
    );
    expect(
      childCallComingText(other, helper),
      startsWith('أ. محمد العلي جاي '),
    );
    expect(childCallComingText(null, helper), startsWith('${helper.name} جاي'));
    // الجلسة الحضورية ما إلها مكالمة
    cancelBooking(adam, b);
    bookSession(
      adam,
      malak,
      now.add(const Duration(minutes: 5)),
      inPerson: true,
    );
    clearCameraSession(adam);
    expect(childCallOpen(adam), isFalse);
    expect(childCallBooking(adam), isNull);
  });

  test('Session marked done → the full session price to the therapist (no commission)', () {
    final adam = demoChildren.first;
    final malak = demoTherapists.first;
    final b = bookSession(adam, malak, DateTime(2026, 10, 12, 10)); // خلصت
    final upcoming = bookings.value.firstWhere(
      (x) => x.start.isAfter(DateTime(2026, 10, 15)),
    );
    markSessionCompleted(upcoming); // لسا ما صارت ← ما بتنحسب
    expect(payouts.value, isEmpty);
    markSessionCompleted(b);
    expect(
      bookings.value.firstWhere((x) => x.start == b.start).completed,
      isTrue,
    );
    final p = payouts.value.single;
    expect(p.gross, 18); // $36 ÷ جلستين
    expect(p.toTherapist, 18);
    expect(p.commission, 0);
    expect(therapistPayoutTotal(malak), 18);
    markSessionCompleted(
      bookings.value.firstWhere((x) => x.start == b.start),
    ); // مرة وحدة بس
    expect(payouts.value.length, 1);
  });

  test('Therapist subscription: 6 free months, then a monthly invoice of 15% of confirmed payments', () {
    final malak = demoTherapists.first;
    var sub = subscriptionOfTherapist(malak);
    // الديمو (زي التصميم): الشهر 2 من 6
    expect(
      sub.trialEndsAt,
      DateTime(sub.joinedAt.year, sub.joinedAt.month + 6, sub.joinedAt.day),
    );
    expect(sub.tier, TherapistTier.trial);
    expect(sub.trialMonth, 2);
    expect(sub.trialMonthsLeft, 4);
    expect(sub.trialEndingSoon, isFalse);
    expect(commissionFor(malak), 0);
    expect(sub.invoiceOpen, isFalse);

    // آخر أسبوعين من الفترة المجانية ← تذكير
    childModeClock = () => sub.trialEndsAt.subtract(const Duration(days: 10));
    expect(subscriptionOfTherapist(malak).trialEndingSoon, isTrue);

    // أول فاتورة: الشهر اللي بعد نهاية الفترة المجانية، آخر موعد يوم 7
    final due = DateTime(sub.trialEndsAt.year, sub.trialEndsAt.month + 1, 7);
    expect(sub.nextDueAt, due);
    childModeClock = () => due.subtract(const Duration(days: 3));
    sub = subscriptionOfTherapist(malak);
    expect(sub.tier, TherapistTier.active);
    expect(sub.invoiceOpen, isTrue);
    expect(commissionFor(malak), 0.15);

    // فات الموعد ← مخفي من البحث، وبعد 30 يوم معلّق
    childModeClock = () => due.add(const Duration(days: 2));
    expect(subscriptionOfTherapist(malak).tier, TherapistTier.expired);
    expect(subscriptionOfTherapist(malak).canTakeNewChildren, isFalse);
    expect(subscriptionOfTherapist(malak).suspended, isFalse);
    childModeClock = () => due.add(const Duration(days: 31));
    expect(subscriptionOfTherapist(malak).suspended, isTrue);

    // أرسل الإيصال ← قيد المراجعة (ملفه بيرجع يظهر)، وعبّر أكّد ← الفاتورة الجاية الشهر الجاي
    sendSubscriptionPayment(malak, 'IMG_1.jpg');
    expect(subscriptionOfTherapist(malak).underReview, isTrue);
    expect(subscriptionOfTherapist(malak).canTakeNewChildren, isTrue);
    onTherapistSubscriptionWebhook(malak);
    sub = subscriptionOfTherapist(malak);
    expect(sub.underReview, isFalse);
    expect(sub.nextDueAt, DateTime(due.year, due.month + 1, 7));
  });

  testWidgets(
    'Therapist subscription: free 6 months, invoice = 15% of the month, receipt → under review',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final malak = demoTherapists.first;
      await tester.pumpWidget(
        MaterialApp(home: TherapistSubscriptionScreen(therapist: malak)),
      );
      await tester.pumpAndSettle();
      expect(find.text('اشتراك الأخصائي'), findsOneWidget);
      expect(find.text('مجاناً'), findsOneWidget);
      expect(find.text('بعدها 15% من أرباحك الشهرية'), findsOneWidget);
      expect(find.text('2 من 6'), findsOneWidget);
      expect(find.text('بوابات دفع خارجية'), findsOneWidget);
      expect(find.text('استقبال طلبات الحجز من الأهالي'), findsOneWidget);

      // بالفترة المجانية: ما في فاتورة
      final manage = find.text('إدارة الاشتراك والدفع');
      await tester.ensureVisible(manage);
      await tester.tap(manage);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('لا توجد مستحقات خلال الفترة المجانية'),
        findsOneWidget,
      );

      // بعد الفترة المجانية: فاتورة الشهر = 15% من دفعاته (11 × 36 = 396 ← 59.40)
      final sub = subscriptionOfTherapist(malak);
      final issued = sub.invoiceIssuedAt;
      childModeClock = () => issued.add(const Duration(days: 2, hours: 9));
      therapistLedger.value = [
        for (var i = 0; i < 11; i++)
          EarningTxn(
            title: 'اشتراك آدم حسن',
            date: DateTime(issued.year, issued.month - 1, 2 + i),
            amount: 36,
          ),
      ];
      await tester.pumpWidget(
        MaterialApp(home: TherapistInvoiceScreen(therapist: malak)),
      );
      await tester.pumpAndSettle();
      expect(find.text('\$59.40'), findsWidgets);
      expect(find.text('11 دفعة'), findsOneWidget);
      expect(find.text('\$396.00'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('receipt-upload')));
      await tester.pumpAndSettle();
      expect(find.text('0599565836'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('receipt-upload')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('أرسلت الدفعة'));
      await tester.pumpAndSettle();
      expect(find.text('جارٍ مراجعة دفعة الاشتراك'), findsOneWidget);
      expect(subscriptionOfTherapist(malak).underReview, isTrue);
    },
  );
  testWidgets(
    'New account: Manage Subscription is empty; Learn starts at the first module',
    (tester) async {
      demoMode = false;
      demoEverywhere = false;
      resetAccountData();
      await pumpSignedIn(tester, _phone);
      await tester.tap(find.text('تعلّم').last);
      await tester.pumpAndSettle();
      expect(find.text('اكتمل 0 من 40 حلقة'), findsOneWidget);
      expect(moduleState(0), ModuleState.available);
      expect(
        moduleState(1),
        ModuleState.available,
      ); // مواضيع مستقلة، ولا وحدة مقفلة
      await tester.tap(find.text('حسابي').last);
      await tester.pumpAndSettle();
      expect(find.text('1 فعّال'), findsNothing);
      await tester.tap(find.text('خطتي'));
      await tester.pumpAndSettle();
      expect(find.text('لا توجد خطط فعّالة'), findsOneWidget);
    },
  );

  testWidgets('Home appointment → details → cancel returns the session', (
    tester,
  ) async {
    await pumpSignedIn(tester, _phone);
    final adam = demoChildren.first;
    expect(sessionsBooked(adam), 1);
    await tapCare(tester, find.text('عرض تفاصيل الموعد'));
    expect(find.byType(SessionDetailsScreen), findsOneWidget);
    expect(find.text('آدم حسن · 8 سنوات'), findsOneWidget);
    await tapCare(tester, find.text('إلغاء الجلسة'));
    await tester.tap(find.text('إلغاء الجلسة').last);
    await tester.pumpAndSettle();
    expect(sessionsBooked(adam), 0);
    expect(find.text('عرض تفاصيل الموعد'), findsNothing);
  });

  // ===== الشاشات الجديدة: Forgot PIN، تعديل/حذف طفل، إشعارات، دروس، تقارير، إعادة جدولة، خصوصية، فيديو =====

  Future<NavigatorState> pushOnHome(
    WidgetTester tester,
    Widget screen,
    Size size,
  ) async {
    await pumpSignedIn(tester, size);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => screen));
    await tester.pumpAndSettle();
    return nav;
  }

  testWidgets(
    'Forgot Guardian PIN: confirm password → new PIN, asked only once',
    (tester) async {
      setGuardianPin('1234', persist: false);
      await pushOnHome(tester, const ChildModeSettingsScreen(), _small);
      await tapCare(tester, find.text('تغيير الرمز'));
      await tapCare(tester, find.text('نسيت الرمز؟'));
      expect(find.byType(ForgotPinScreen), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'wrong');
      await tapCare(tester, find.text('تأكيد وإنشاء رمز جديد'));
      expect(
        find.text('البريد الإلكتروني أو كلمة المرور غير صحيحة.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), 'secret123');
      await tapCare(tester, find.text('تأكيد وإنشاء رمز جديد'));
      expect(find.text('تغيير الرمز السري'), findsOneWidget);
      await enterPin(tester, '9999');
      await enterPin(tester, '9999');
      expect(checkGuardianPin('9999'), PinCheck.ok);
      // رجع مباشرة على الإعدادات (ما طلب PIN جديد مرة تانية)
      expect(find.byType(ChildModeSettingsScreen), findsOneWidget);
      expect(find.byType(GuardianPinScreen), findsNothing);
    },
  );

  for (final size in [_small, _phone]) {
    testWidgets(
      'Edit child: rename keeps all data; delete removes the child (${size.width.toInt()}px)',
      (tester) async {
        adamAtStart();
        await pushOnHome(tester, const MyChildrenScreen(), size);
        await tester.tap(find.byTooltip('تعديل آدم'));
        await tester.pumpAndSettle();
        expect(find.byType(EditChildScreen), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Adam Ali');
        await tester.tap(find.text('حفظ التغييرات'));
        await tester.pumpAndSettle();

        final adam = demoChildren.first;
        expect(adam.name, 'Adam Ali');
        expect(progressOf(adam).points, 120);
        expect(subscriptionOf(adam), isNotNull);
        expect(bookingsOf(adam), hasLength(1));
        expect(find.text('Adam Ali'), findsOneWidget);

        await tester.tap(find.byTooltip('تعديل مايا'));
        await tester.pumpAndSettle();
        await tapCare(tester, find.text('حذف ملف الطفل'));
        await tester.tap(find.text('حذف').last);
        await tester.pumpAndSettle();
        expect(demoChildren, hasLength(1));
        expect(find.text('مايا حسن'), findsNothing);
      },
    );
  }

  testWidgets('Edit child: name can’t be empty or duplicated', (tester) async {
    await pushOnHome(
      tester,
      EditChildScreen(child: demoChildren.first),
      _phone,
    );
    await tester.enterText(find.byType(TextField), '  ');
    await tester.tap(find.text('حفظ التغييرات'));
    await tester.pump();
    expect(find.text('يرجى إدخال اسم طفلك'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'مايا حسن');
    await tester.tap(find.text('حفظ التغييرات'));
    await tester.pump();
    expect(find.text('لديك طفل بهذا الاسم مسبقاً'), findsOneWidget);
  });

  testWidgets(
    'Notifications: bell opens the list; events add notices; read all',
    (tester) async {
      await pumpSignedIn(tester, _small);
      bookSession(
        demoChildren[1],
        demoTherapists.first,
        DateTime(2026, 10, 21, 10),
      );
      await tester.tap(find.byTooltip('الإشعارات'));
      await tester.pumpAndSettle();
      expect(find.text('تم حجز الجلسة'), findsOneWidget);
      expect(unreadNotices, greaterThan(0));
      await tester.tap(find.text('تحديد الكل كمقروء'));
      await tester.pumpAndSettle();
      expect(unreadNotices, 0);
      expect(find.text('تحديد الكل كمقروء'), findsNothing);
    },
  );

  testWidgets(
    'Learn: Atfaluna courses → unit → continue episode → finish → assessment',
    (tester) async {
      await pumpSignedIn(tester, _small);
      await tester.tap(find.text('تعلّم').last);
      await tester.pumpAndSettle();
      // مبتدئين 4 + أساسيات تواصل 3 + كلمات وجمل 11 + طوارئ 4 + حماية 17 + سمع 1 + مدرسة آدم (الصف الثالث) 4
      expect(guardianCourse.map((m) => m.title), [
        'لغة الإشارة للمبتدئين',
        'أساسيات الإشارة الفلسطينية',
        'كلمات وجمل يومية',
        'الطوارئ والمستشفى',
        'حماية الطفل',
        'صحة السمع',
        'دروس الصف الثالث بلغة الإشارة',
      ]);
      expect(find.text('اكتمل 2 من 44 حلقة'), findsOneWidget);
      await reveal(tester, find.text('50% مكتمل'));

      // تفاصيل كورس المبتدئين: حلقتين مكتملتين، الثالثة الجاية
      await tapCare(tester, find.text('لغة الإشارة للمبتدئين'));
      expect(find.byType(UnitDetailsScreen), findsOneWidget);
      expect(find.text('اكتمل 2 من 4 حلقات'), findsOneWidget);
      expect(
        [for (var i = 0; i < 4; i++) lessonState(0, i)],
        [
          LessonState.done,
          LessonState.done,
          LessonState.current,
          LessonState.locked,
        ],
      );

      await tapCare(tester, find.text('تابع المشاهدة'));
      expect(find.byType(LessonPlayerScreen), findsOneWidget);
      expect(find.text('الحلقة 3 من 4'), findsOneWidget);
      expect(find.text('حلقة الطعام'), findsOneWidget);
      expect(find.byType(SignEpisodePlayer), findsOneWidget);
      await tapCare(tester, find.text('أكملت الحلقة'));
      expect(learnedLessons.value, contains('1Q0w4nDAQBg'));
      await tapCare(tester, find.text('أكملت الحلقة'));
      expect(find.byType(LessonPlayerScreen), findsNothing);
      expect(moduleState(0), ModuleState.completed);

      // التقييم: أي حلقة بتعلّم الإشارة؟
      await reveal(tester, find.text('اختبر ما تعلّمته في هذه الوحدة'));
      await tapCare(tester, find.text('اختبر ما تعلّمته في هذه الوحدة'));
      expect(find.byType(UnitAssessmentScreen), findsOneWidget);
      for (final title in ['الحلقة الأولى', 'حلقة التعارف', 'حلقة الطعام']) {
        await tapCare(tester, find.text(title));
        await tapCare(tester, find.text('التالي'));
      }
      expect(find.text('أحسنت! اجتزت التقييم'), findsOneWidget);
      expect(passedAssessments.value, contains(0));
    },
  );

  testWidgets(
    'Learn: awareness units have no assessment; school unit follows the child grade',
    (tester) async {
      expect(guardianCourse[4].hasAssessment, isFalse); // حماية الطفل
      expect(schoolModuleFor('الصف الخامس')!.lessons.length, 5);
      expect(schoolModuleFor('الروضة'), isNull);
      currentChildIndex.value = 1; // مايا بالروضة ← ما في كورس مدرسة
      expect(guardianCourse.length, 6);
    },
  );
  testWidgets(
    'Reports: full weekly report, check-in history, learning progress, goals',
    (tester) async {
      adamAtStart();
      await pumpSignedIn(tester, _phone);
      await tester.tap(find.text('التقارير').last);
      await tester.pumpAndSettle();
      await tapCare(tester, find.text('عرض التقرير العلاجي الكامل'));
      expect(find.byType(WeeklyReportScreen), findsOneWidget);
      expect(find.text('التقرير العلاجي'), findsOneWidget);
      expect(find.text('نظرة الأخصائية'), findsOneWidget);
      expect(
        find.text('أعدّته د. ملك المسلاتي · آدم حسن، 8 سنوات'),
        findsOneWidget,
      );
      await reveal(tester, find.text('مبسوط · 3'));
      expect(find.text('التقدّم في الأهداف'), findsOneWidget);
      expect(find.text('تحميل التقرير PDF'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView).last, const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tester.tap(find.text('نظرة عامة'));
      await tester.pumpAndSettle();
      await tapCare(tester, find.text('عرض تقدّم التعلّم ↖'));
      expect(
        find.text('تعلّم 2 من 49 إشارة: الحروف ثم الألوان ثم الأرقام ثم الجمل'),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapCare(tester, find.text('عرض كل الأهداف'));
      expect(find.text('استخدام الإشارات اليومية باستقلالية'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapCare(tester, find.text('عرض سجل المشاعر'));
      expect(find.byType(CheckInHistoryScreen), findsOneWidget);
    },
  );

  test('Phase 1: child progress + feelings survive a Firestore round trip', () {
    final adam = demoChildren.first;
    final p = progressOf(adam);
    p.completeLesson(p.completedLetters);
    p.addCheckIn(adam.name, Feeling.sad).topic = 'المدرسة';
    final back = progressFromMap(adam.name, progressToMap(p));
    expect(back.points, p.points);
    expect(back.completedLetters, p.completedLetters);
    expect(back.streak, p.streak);
    expect(back.reviewsDone, p.reviewsDone);
    expect(back.storiesDone, p.storiesDone);
    expect(back.activeDays.length, p.activeDays.length);
    expect(back.checkIns.length, p.checkIns.length);
    expect(back.checkIns.last.feeling, Feeling.sad);
    expect(back.checkIns.last.topic, 'المدرسة');
    expect(back.todayCheckIn?.feeling, Feeling.sad);
    expect(progressToMap(back), progressToMap(p));
  });

  testWidgets(
    'Payment history: past payments, a new paid plan, and a pending renewal',
    (tester) async {
      await pumpSignedIn(tester, _phone);
      await tester.tap(find.text('حسابي').last);
      await tester.pumpAndSettle();
      await tapCare(tester, find.text('سجل المدفوعات'));
      expect(find.byType(PaymentHistoryScreen), findsOneWidget);
      // DEMO: 3 دفعات لآدم (آب، أيلول، تشرين الأول) بـ $15
      expect(find.text('\$108.00'), findsOneWidget);
      expect(find.text('3 دفعات · خطة آدم الشهرية'), findsOneWidget);
      expect(find.text('مدفوع'), findsNWidgets(3));

      // تجديد بانتظار الـ Webhook ← "قيد التأكيد" وما بينحسب بالإجمالي
      renewalPayments.value = {
        'آدم حسن': RenewalPayment(
          method: PayMethod.jawwalPay,
          at: DateTime(2026, 11, 6),
        ),
      };
      await tester.pumpAndSettle();
      expect(find.text('قيد التأكيد'), findsOneWidget);
      expect(find.text('تجديد تشرين الثاني · آدم'), findsOneWidget);
      expect(find.text('\$108.00'), findsOneWidget);
    },
  );
  testWidgets(
    'Leaving at the end of the session shows Call Ended with a rating',
    (tester) async {
      childModeClock = () => DateTime(2026, 10, 20, 16, 42);
      await pumpSignedIn(tester, _phone);
      final b = bookingsOf(demoChildren.first).single;
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.push(
        MaterialPageRoute(
          builder: (_) =>
              VideoSessionScreen(booking: b, child: demoChildren.first),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.tap(find.bySemanticsLabel('مغادرة الجلسة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('مغادرة'));
      await tester.pumpAndSettle();
      expect(find.byType(CallEndedScreen), findsOneWidget);
      expect(find.text('انتهت جلسة آدم'), findsOneWidget);
      await tester.tap(find.byTooltip('4 من 5'));
      await tester.pump();
      expect(find.text('شكرًا لتقييمك!'), findsOneWidget);
    },
  );
  testWidgets('Story: Layla scenes → end question → proud box game', (
    tester,
  ) async {
    final adam = demoChildren.first;
    await pumpScreen(
      tester,
      StoryPlayerScreen(child: adam, storyId: 'layla'),
      const Size(852, 393),
    );
    expect(find.text('المشهد 1 من 5'), findsOneWidget);
    expect(find.text('ليلى'), findsOneWidget); // أول كلمة بالجملة بتنكبس
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.bySemanticsLabel('المشهد التالي'));
      await tester.pumpAndSettle();
    }
    expect(find.text('سؤال النهاية'), findsOneWidget);
    expect(find.text('ما الشيء الذي تفخر به في نفسك؟'), findsOneWidget);
    // سؤال النهاية ما إله فيديو راوي
    expect(find.bySemanticsLabel('إعادة الإشارة'), findsNothing);
    await tester.tap(find.bySemanticsLabel('سمّاعتي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('هيا نلعب: صندوق الأشياء التي أحبها في نفسي'));
    await tester.pumpAndSettle();
    expect(find.byType(ProudBoxGameScreen), findsOneWidget);
    // اللعبة طولية: بنرجّع الشاشة لحجم جوال
    tester.view.physicalSize = _phone;
    await tester.pumpAndSettle();
    expect(find.text('اخترت 1 من 3'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('إشاراتي'));
    await tester.pumpAndSettle();
    expect(find.text('اخترت 2 من 3'), findsOneWidget);
    await tester.tap(find.text('ضعها في الصندوق'));
    await tester.pumpAndSettle();
    expect(find.text('صندوقك جاهز! 🎁'), findsOneWidget);
    expect(proudBoxes.value[adam.name], ['سمّاعتي', 'إشاراتي']);
  });

  testWidgets(
    'Game: know the feeling — 2 rounds guess Rafiqi’s feeling, round 3 the child tells theirs',
    (tester) async {
      await pumpScreen(
        tester,
        KnowFeelingGameScreen(child: demoChildren.first, seed: 7),
        _phone,
      );
      const names = ['سعيد', 'حزين', 'غاضب', 'قلق', 'خائف', 'هادئ'];

      // الجولتين الأولى والتانية: رفيقي بيتحرك بشعور، والطفل بيعرفه
      for (final round in [1, 2]) {
        expect(find.text('الجولة $round من 3'), findsOneWidget);
        expect(find.text('بماذا يشعر رفيقي؟'), findsOneWidget);
        expect(find.byKey(const ValueKey('game-mascot')), findsOneWidget);
        var wrongSeen = false;
        for (final n in names) {
          final opt = find.bySemanticsLabel(n);
          if (opt.evaluate().isEmpty) continue;
          await tester.tap(opt);
          await tester.pumpAndSettle();
          if (find.textContaining('أحسنت! رفيقي').evaluate().isNotEmpty) break;
          expect(find.text('اقتربت! حاول مرة أخرى 💙'), findsOneWidget);
          wrongSeen = true;
        }
        expect(find.textContaining('أحسنت! رفيقي'), findsOneWidget);
        expect(wrongSeen || round > 0, isTrue);
        await tester.tap(find.text('الجولة التالية'));
        await tester.pumpAndSettle();
      }

      // الجولة الثالثة: موقف ← الطفل بيخبر بشو بيشعر (كل الأجوبة مقبولة)
      expect(find.text('الجولة 3 من 3'), findsOneWidget);
      expect(find.text('وأنت، بماذا تشعر؟'), findsOneWidget);
      expect(find.byKey(const ValueKey('feeling-scenario')), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('غاضب'));
      await tester.pumpAndSettle();
      expect(find.textContaining('لنتنفّس معًا ببطء'), findsOneWidget);
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'إنهاء'),
            )
            .onPressed,
        isNotNull,
      );
    },
  );

  testWidgets(
    'Game: cloud — hold to inhale (grows), release to exhale (shrinks), color lightens',
    (tester) async {
      final adam = demoChildren.first;
      final before = progressOf(adam).breathingDone;
      await pumpScreen(tester, CloudBreathingScreen(child: adam), _phone);
      expect(find.text('اضغط على الغيمة واستمر بالضغط'), findsOneWidget);
      expect(find.text('النفَس 1 من 5'), findsOneWidget);
      final cloud = find.byKey(const ValueKey('breath-cloud'));
      // عرض الغيمة الحقيقي عالشاشة (بعد التكبير)
      double scale() => tester
          .getRect(
            find.descendant(
              of: find.byKey(const ValueKey('cloud-scale')),
              matching: find.byType(SvgPicture),
            ),
          )
          .width;
      final small = scale();

      // ضغطة قصيرة ما بتنحسب
      var g = await tester.startGesture(tester.getCenter(cloud));
      await tester.pump(); // أول فريم بيشغّل الحركة
      await tester.pump(const Duration(seconds: 1));
      await g.up();
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.text('استمر بالضغط مدة أطول قليلًا 😊'), findsOneWidget);
      expect(find.text('النفَس 1 من 5'), findsOneWidget);

      Future<void> breathe() async {
        g = await tester.startGesture(tester.getCenter(cloud));
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        expect(find.text('شهيق… أدخل الهواء من أنفك'), findsOneWidget);
        await tester.pump(const Duration(seconds: 2));
        expect(scale(), greaterThan(small)); // كبرت
        await g.up();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('زفير… أخرج الهواء ببطء'), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await tester.pump();
      }

      await breathe();
      expect(find.text('النفَس 2 من 5'), findsOneWidget);
      expect(scale(), closeTo(small, 0.001)); // رجعت صغرت
      for (var i = 0; i < 4; i++) {
        await breathe();
      }
      await tester.pumpAndSettle();
      expect(find.text('أحسنت! صارت الغيمة بيضاء ☀️'), findsOneWidget);
      expect(progressOf(adam).breathingDone, before + 1);
    },
  );
  testWidgets('Reschedule a booked session from the appointment details', (
    tester,
  ) async {
    await pumpSignedIn(tester, _phone);
    final adam = demoChildren.first;
    await tapCare(tester, find.text('عرض تفاصيل الموعد'));
    await tapCare(tester, find.text('تغيير الموعد'));
    expect(find.text('تغيير موعد الجلسة'), findsOneWidget);
    await tapCare(tester, find.byKey(const ValueKey('day-10-21')));
    await tapCare(tester, find.byKey(const ValueKey('slot-10:00 ص')));
    await tapCare(tester, find.text('مراجعة الحجز'));
    await tester.tap(find.text('تأكيد الحجز'));
    await tester.pumpAndSettle();
    expect(find.text('تم نقل جلستك!'), findsOneWidget);
    expect(sessionsBooked(adam), 1);
    expect(bookingsOf(adam).single.start, DateTime(2026, 10, 21, 10));
    expect(cameraSessionOf(adam)!.time, DateTime(2026, 10, 21, 10));
  });

  testWidgets('Join the video session when it’s time', (tester) async {
    // جلسة Adam التجريبية الثلاثاء 20 أكتوبر الساعة 4: هلق قبلها بـ 5 دقايق
    expect(
      bookingsOf(demoChildren.first).single.start,
      DateTime(2026, 10, 20, 16),
    );
    childModeClock = () => DateTime(2026, 10, 20, 15, 55);
    await pumpSignedIn(tester, _small);
    await tapCare(tester, find.text('عرض تفاصيل الموعد'));
    await tapCare(tester, find.text('انضم إلى الجلسة'));
    // شاشة الانتظار: الكاميرا والميكروفون قبل الدخول
    expect(find.byType(SessionLobbyScreen), findsOneWidget);
    await tapCare(tester, find.byIcon(Icons.mic_none));
    expect(find.byIcon(Icons.mic_off_outlined), findsOneWidget);
    await tapCare(tester, find.text('انضم الآن'));
    expect(find.byType(VideoSessionScreen), findsOneWidget);
    expect(find.text('● مباشر • غير مسجّل'), findsOneWidget);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.tap(find.bySemanticsLabel('مغادرة الجلسة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مغادرة'));
    await tester.pumpAndSettle();
    expect(find.byType(VideoSessionScreen), findsNothing);
  });

  testWidgets('Privacy & Security: therapist permissions and delete account', (
    tester,
  ) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (
        name: 'Test User',
        password: 'secret123',
      )
      ..verifiedEmails.add('test@example.com');
    await auth.signIn(email: 'test@example.com', password: 'secret123');
    await pumpApp(tester, _phone, auth: auth);
    sendLinkRequest(demoChildren[1], demoTherapists.first);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => const PrivacySecurityScreen()));
    await tester.pumpAndSettle();
    expect(find.text('بيانات الوجه تبقى على هذا الجهاز'), findsOneWidget);

    // المفتاح التاني = Allow messaging
    await tapCare(tester, find.byType(Switch).at(1));
    expect(linkRequests.value['مايا حسن']!.allowMessaging, isFalse);

    // زر الحذف بيفتح شاشة حذف الحساب
    await tapCare(tester, find.text('حذف الحساب'));
    expect(find.byType(DeleteAccountScreen), findsOneWidget);
  });

  testWidgets(
    'Delete account (guardian): from Settings, explains, needs "I understand" + password, wipes data',
    (tester) async {
      final auth = FakeAuthService()
        ..accounts['test@example.com'] = (
          name: 'Test User',
          password: 'secret123',
        )
        ..verifiedEmails.add('test@example.com');
      await auth.signIn(email: 'test@example.com', password: 'secret123');
      await pumpApp(tester, _phone, auth: auth);
      setGuardianPin('1234', persist: false);
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.push(
        MaterialPageRoute(
          builder: (_) =>
              SettingsScreen(onSignOut: () => nav.popUntil((r) => r.isFirst)),
        ),
      );
      await tester.pumpAndSettle();

      // من الإعدادات مباشرة
      await tapCare(tester, find.text('حذف الحساب'));
      expect(find.byType(DeleteAccountScreen), findsOneWidget);
      expect(find.textContaining('حذف الحساب نهائي'), findsOneWidget);
      expect(find.textContaining('ملفات أطفالك (آدم، مايا)'), findsOneWidget);
      // خطة آدم الفعّالة بتنلغى
      expect(
        find.textContaining('خطة آدم مع د. ملك المسلاتي فعّالة'),
        findsOneWidget,
      );

      // الزر مطفي لحد "أفهم"
      final confirm = find.byKey(const ValueKey('delete-account-confirm'));
      expect(tester.widget<ElevatedButton>(confirm).onPressed, isNull);
      await tapCare(tester, find.text('مخاوف بخصوص الخصوصية'));
      await tapCare(
        tester,
        find.text('أفهم أن حذف حسابي نهائي وأن كل بياناتي ستُحذف.'),
      );
      expect(tester.widget<ElevatedButton>(confirm).onPressed, isNotNull);

      // كلمة سر غلط ← ما بينحذف
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'wrong');
      await tester.tap(find.text('تأكيد'));
      await tester.pumpAndSettle();
      expect(auth.deleted, isFalse);
      expect(
        find.text('البريد الإلكتروني أو كلمة المرور غير صحيحة.'),
        findsOneWidget,
      );

      // صح ← انحذف والبيانات انمسحت
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'secret123');
      await tester.tap(find.text('تأكيد'));
      await tester.pumpAndSettle();
      expect(auth.deleted, isTrue);
      expect(auth.currentUser, isNull);
      expect(hasGuardianPin, isFalse);
      expect(childModeSetup, isEmpty);
      expect(find.byType(DeleteAccountScreen), findsNothing);
    },
  );

  testWidgets(
    'Delete account (therapist): from the profile, warns about linked children',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final auth = FakeAuthService()
        ..accounts['malak.masalaty@alamal.ps'] = (
          name: 'د. ملك المسلاتي',
          password: 'Clinic2026',
        );
      await auth.signIn(
        email: 'malak.masalaty@alamal.ps',
        password: 'Clinic2026',
      );
      AuthService.current = auth;
      var signedOut = false;
      await tester.pumpWidget(
        MaterialApp(
          home: TherapistShell(
            auth: auth,
            therapist: demoTherapists.first,
            onSignedOut: () => signedOut = true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      // حسابي ← الإعدادات ← الخصوصية والأمان ← حذف الحساب
      await tester.tap(find.text('حسابي').last);
      await tester.pumpAndSettle();
      await tapCare(tester, find.text('الإعدادات'));
      await tapCare(tester, find.text('الخصوصية والأمان'));
      await tapCare(tester, find.text('حذف الحساب'));
      expect(find.textContaining('أطفال مرتبطون بك'), findsOneWidget);
      expect(
        find.textContaining('لن يظهر ملفك لأولياء الأمور'),
        findsOneWidget,
      );
      await tapCare(
        tester,
        find.text('أفهم أن حذف حسابي نهائي وأن كل بياناتي ستُحذف.'),
      );
      await tapCare(
        tester,
        find.byKey(const ValueKey('delete-account-confirm')),
      );
      await tester.enterText(find.byType(TextField).last, 'Clinic2026');
      await tester.tap(find.text('تأكيد'));
      await tester.pumpAndSettle();
      expect(auth.deleted, isTrue);
      expect(signedOut, isTrue);
    },
  );

  testWidgets(
    'In-person session: therapist offering both lets the family pick "حضوري", the address shows and no video join',
    (tester) async {
      final maya = demoChildren[1];
      final mohammad = demoTherapists.firstWhere(
        (t) => t.name == 'أ. محمد العلي',
      );
      expect(mohammad.offersInPerson, isTrue);
      expect(mohammad.offersVideo, isTrue);
      final start = DateTime.now().add(const Duration(days: 3));
      await pushOnHome(
        tester,
        ReviewBookingScreen(child: maya, therapist: mohammad, start: start),
        _phone,
      );
      // فيديو افتراضيًا، والعائلة بتختار حضوري
      await tapCare(tester, find.byKey(const ValueKey('mode-inperson')));
      expect(find.text(mohammad.inPersonAddress), findsOneWidget);
      await tapCare(tester, find.text('تأكيد الحجز'));
      final b = bookings.value.lastWhere((x) => x.childName == maya.name);
      expect(b.inPerson, isTrue);
      expect(b.modeLabel, 'جلسة حضورية');
      expect(isJoinable(b), isFalse); // ما في مكالمة
      expect(find.text('حضوري'), findsWidgets);
      expect(find.textContaining('تم تأكيد جلسة حضورية'), findsOneWidget);
    },
  );

  test('Therapist with only video never shows the in-person choice', () {
    final malak = demoTherapists.first;
    expect(malak.offersInPerson, isFalse);
    expect(malak.offersVideo, isTrue);
    // حضوري بلا عنوان ← ما بينعرض
    expect(malak.copyWith(sessionTypes: ['حضوري']).offersInPerson, isFalse);
    expect(
      malak
          .copyWith(
            sessionTypes: ['حضوري'],
            inPersonAddress: 'غزة – الرمال، مركز الأمل',
          )
          .offersInPerson,
      isTrue,
    );
  });

  testWidgets(
    'First session "pay per session": \$24 invoice, no monthly plan, payout from the session price',
    (tester) async {
      final maya = demoChildren[1];
      final malak = demoTherapists.first;
      expect(
        malak.carePlan.singleSessionUsd,
        24,
      ); // $36 لجلستين ← $18 بالخطة، و$24 لحالها
      expect(malak.carePlan.perSessionInPlan, '18');

      // مراجعة الحجز: خيارين، والشهرية مختارة افتراضيًا
      final first = DateTime(2026, 10, 20, 16);
      await pushOnHome(
        tester,
        ReviewBookingScreen(
          child: maya,
          therapist: malak,
          start: first,
          firstSession: true,
        ),
        _phone,
      );
      expect(find.text('اختر طريقة الدفع'), findsOneWidget);
      await tester.dragUntilVisible(
        find.byKey(const ValueKey('pay-single')),
        find.byType(ListView).last,
        const Offset(0, -100),
      );
      await tester.pumpAndSettle();
      expect(find.text('الأوفر'), findsOneWidget);
      expect(find.text('جلستان شهرياً، يعني 18 دولار للجلسة'), findsOneWidget);
      await tapCare(tester, find.byKey(const ValueKey('pay-single')));
      await tapCare(tester, find.text('إرسال طلب الحجز'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(linkRequests.value[maya.name]!.singleSession, isTrue);

      // الأخصائية وافقت ← "دفع الجلسة" بفاتورة $10
      respondToLinkRequest(maya.name, accept: true);
      await tester.pumpAndSettle();
      expect(find.text('دفع الجلسة'), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('جلسة واحدة · مايا'),
        find.byType(ListView).last,
        const Offset(0, -100),
      );
      expect(find.text('\$24'), findsOneWidget);

      // حوّلت ورفعت الإيصال، والأخصائية أكّدت ← مربوطة بدون خطة شهرية، والجلسة محجوزة بسعرها
      payForPlan(maya, PayMethod.jawwalPay, receipt: 'IMG_1.jpg');
      confirmPaymentReceived(maya.name);
      await tester.pumpAndSettle();
      expect(payments.value.last.amountUsd, 24);
      expect(subscriptions.value[maya.name], isNull);
      final b = bookings.value.firstWhere((x) => x.childName == maya.name);
      expect(b.singlePaidUsd, 24);

      // بعد الجلسة: حصة الأخصائية من $10 (مش من 7.5)
      childModeClock = () => first.add(const Duration(hours: 2));
      markSessionCompleted(b);
      expect(payouts.value.last.gross, 24);
    },
  );

  testWidgets('Therapist reviews and availability', (tester) async {
    await pushOnHome(
      tester,
      TherapistReviewsScreen(therapist: demoTherapists.first),
      _small,
    );
    expect(find.text('— لينا أ.'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(GuardianHomeScreen));
    showAvailability(ctx, demoTherapists.first);
    await tester.pumpAndSettle();
    expect(find.text('مواعيد ملك'), findsOneWidget);
    expect(find.text('احجز جلسة'), findsOneWidget); // Adam عنده خطة معها
  });

  // ===== الوضع الليلي =====

  for (final size in [_small, _phone]) {
    testWidgets(
      'Dark mode renders the main screens without overflow (${size.width.toInt()}px)',
      (tester) async {
        appDarkMode = true;
        darkModeSetting.value = true;
        await pumpSignedIn(tester, size);
        // الخلفية رمادي غامق مش أسود، والكروت أفتح منها
        expect(AppColors.background.toARGB32(), 0xFF121212);
        expect(AppColors.surface.toARGB32(), 0xFF1E1E1E);
        expect(AppColors.surfaceHigh.toARGB32(), 0xFF262626);
        expect(
          Theme.of(tester.element(find.byType(GuardianHomeScreen))).brightness,
          Brightness.dark,
        );
        for (final tab in [
          'تعلّم',
          'جلساتي',
          'التقارير',
          'حسابي',
          'الرئيسية',
        ]) {
          await tester.tap(find.text(tab).last);
          await tester.pumpAndSettle();
        }
        final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
        nav.push(
          MaterialPageRoute(
            builder: (_) =>
                ChildJourneyScreen(child: demoChildren.first, openMap: true),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('كيف حالك اليوم يا آدم؟'), findsOneWidget);
      },
    );
  }

  // ===== مرونة الشاشات: آيفون (نوتش + شريط البيت) وأندرويد (أزرار تحت) =====
  const devices = <String, (Size, FakeViewPadding)>{
    'iPhone SE': (Size(375, 667), FakeViewPadding(top: 20)),
    'iPhone 15': (Size(393, 852), FakeViewPadding(top: 59, bottom: 34)),
    'iPhone Pro Max': (Size(430, 932), FakeViewPadding(top: 59, bottom: 34)),
    'Android 3-button': (Size(360, 640), FakeViewPadding(top: 24, bottom: 48)),
    'Small phone': (Size(320, 568), FakeViewPadding(top: 20, bottom: 34)),
  };
  for (final MapEntry(key: device, value: (size, pad)) in devices.entries) {
    testWidgets('Safe areas + no overflow on $device', (tester) async {
      tester.view.padding = pad;
      await pumpSignedIn(tester, size);
      // كل عناصر الشريط السفلي فوق شريط البيت/أزرار أندرويد
      final safeBottom = size.height - pad.bottom;
      for (final tab in ['تعلّم', 'جلساتي', 'التقارير', 'حسابي', 'الرئيسية']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        expect(
          tester.getBottomLeft(find.text(tab).last).dy,
          lessThanOrEqualTo(safeBottom),
        );
      }
      // وضع الطفل: الشريط السفلي كمان فوق المنطقة الآمنة
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.push(
        MaterialPageRoute(
          builder: (_) =>
              ChildJourneyScreen(child: demoChildren.first, openMap: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.text('ملفي').last).dy,
        lessThanOrEqualTo(safeBottom),
      );
    });
  }

  testWidgets('Dark mode setting is restored on the next launch', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'dark_mode': true});
    await loadDarkMode();
    expect(darkModeSetting.value, isTrue);
    expect(appDarkMode, isTrue);
    expect(AppColors.primaryLight.toARGB32(), 0xFF13302F);
  });

  // ===== مراجعة الربط واليوزر فلوز =====

  testWidgets(
    'A child without a therapist never shows another child’s reports',
    (tester) async {
      await pumpSignedIn(tester, _phone);
      currentChildIndex.value = 1; // Maya (ما إلها أخصائي)
      await tester.pumpAndSettle();
      expect(find.text('أحدث تقرير أسبوعي'), findsNothing);
      expect(find.text('مراسلة الأخصائي'), findsNothing);
      await tester.tap(find.text('التقارير').last);
      await tester.pumpAndSettle();
      expect(find.text('لا توجد تقارير أسبوعية بعد'), findsOneWidget);
    },
  );

  testWidgets(
    'Home has no Message Therapist shortcut; the Messages tab chat keeps sent messages',
    (tester) async {
      await pumpSignedIn(tester, _phone);
      // الرسائل بالبوتم ناف بس
      expect(find.text('مراسلة الأخصائي'), findsNothing);
      Future<void> openMalak() async {
        await tester.tap(find.byTooltip('الرسائل'));
        await tester.pumpAndSettle();
        await tapCare(tester, find.text('د. ملك المسلاتي').first);
      }

      await openMalak();
      expect(find.byType(ChatScreen), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'See you on Tuesday');
      await tester.pump();
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await openMalak();
      expect(find.text('See you on Tuesday'), findsOneWidget);
    },
  );
  testWidgets('Edit Profile saves the name everywhere; email is read-only', (
    tester,
  ) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (
        name: 'Test User',
        password: 'secret123',
      )
      ..verifiedEmails.add('test@example.com');
    await auth.signIn(email: 'test@example.com', password: 'secret123');
    await pumpApp(tester, _phone, auth: auth);
    await tester.tap(find.text('حسابي').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Test User'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    expect(tester.widget<TextField>(fields.at(1)).readOnly, isTrue);
    await tester.enterText(fields.at(0), 'سارة حسن');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(guardianName.value, 'سارة حسن');
    expect(auth.accounts['test@example.com']!.name, 'سارة حسن');
    expect(find.text('سارة حسن'), findsOneWidget);
    await tester.tap(find.text('الرئيسية').last);
    await tester.pumpAndSettle();
    expect(find.textContaining(' يا سارة'), findsOneWidget);
  });

  testWidgets('Google accounts don’t see Change Password', (tester) async {
    final auth = FakeAuthService()
      ..googleAccount = (name: 'Google User', email: 'g@example.com');
    await auth.signInWithGoogle();
    await pumpApp(tester, _phone, auth: auth);
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('تغيير كلمة المرور'), findsNothing);
    expect(find.text('الخصوصية والأمان'), findsOneWidget);
  });

  for (final size in [_small, _phone]) {
    testWidgets(
      'My Sessions lists upcoming and past sessions (${size.width.toInt()}px)',
      (tester) async {
        bookSession(
          demoChildren.first,
          demoTherapists.first,
          DateTime(2026, 10, 12, 10),
        ); // خلصت
        await pumpSignedIn(tester, size);
        await tester.tap(find.text('جلساتي').last);
        await tester.pumpAndSettle();
        expect(find.byType(SessionsScreen), findsOneWidget);
        final list = find
            .descendant(
              of: find.byType(SessionsScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.text('تمت الجلسة'),
          150,
          scrollable: list,
        );
        await tester.drag(list, const Offset(0, -100));
        await tester.pumpAndSettle();
        expect(find.textContaining('• بانتظار تأكيدك'), findsOneWidget);
        await tester.tap(find.text('تمت الجلسة'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('نعم، تمت'));
        await tester.pumpAndSettle();
        expect(find.textContaining('• مكتملة'), findsOneWidget);
        expect(payouts.value.single.toTherapist, 18);

        // الملخّص ← ملخص الجلسة من الأخصائية
        await tester.tap(find.text('الملخّص'));
        await tester.pumpAndSettle();
        expect(find.byType(SessionSummaryScreen), findsOneWidget);
        expect(find.text('ملخص الأخصائية'), findsOneWidget);
        expect(find.text('مزاج آدم خلال الجلسة'), findsOneWidget);
        expect(find.text('مكتملة'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'New account: My Sessions is empty and points to linking a therapist',
    (tester) async {
      demoMode = false;
      demoEverywhere = false;
      resetAccountData();
      addChild(
        const ChildProfile(
          name: 'Lina Hassan',
          age: 5,
          program: '',
          gender: 'بنت',
        ),
      );
      await pushOnHome(tester, const SessionsScreen(), _phone);
      expect(find.text('لا يوجد أخصائي لـ Lina بعد'), findsOneWidget);
      await tapCare(tester, find.text('تصفّح الأخصائيين'));
      expect(find.byType(TherapistsBrowseScreen), findsOneWidget);
    },
  );

  testWidgets('Child sees “Video time” on the map during a booked session', (
    tester,
  ) async {
    final adam = demoChildren.first;
    bookSession(
      adam,
      demoTherapists.first,
      DateTime(2026, 10, 15, 10, 5),
    ); // بعد 5 دقايق
    await openKid(
      tester,
      ChildJourneyScreen(child: adam, openMap: true),
      _small,
    );
    await tapKid(tester, find.text('لاحقًا'));
    expect(find.text('وقت الفيديو مع ملك! 📹'), findsOneWidget);
    await tapKid(tester, find.text('وقت الفيديو مع ملك! 📹'));
    expect(find.byType(ChildVideoCallScreen), findsOneWidget);
  });

  testWidgets('Retake Level Check from Edit Child updates the stage', (
    tester,
  ) async {
    await pushOnHome(tester, EditChildScreen(child: demoChildren[1]), _phone);
    await tapCare(tester, find.text('إعادة تحديد المستوى'));
    expect(find.byType(LevelCheckIntroScreen), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('البدء من الأول'),
      find.byType(ListView).last,
      const Offset(0, -100),
    );
    await tester.tap(find.text('البدء من الأول'));
    await tester.pumpAndSettle();
    expect(demoChildren[1].stage, 1);
    expect(find.byType(GuardianHomeScreen), findsOneWidget);
    expect(currentChildIndex.value, 1);
  });

  // ===== حساب الديمو =====

  testWidgets(
    'No guardian demo account: sign-in has no demo button, and demo@abber.app is a normal account',
    (tester) async {
      demoEverywhere = false;
      demoMode = false;
      resetAccountData();
      markAccountApplied(null);
      await pumpApp(tester, _small);
      await tapVisible(tester, find.text('تسجيل الدخول'));
      expect(find.text('تجربة الحساب التجريبي'), findsNothing);

      applyAccountMode('demo@abber.app');
      expect(demoMode, isFalse);
      expect(demoChildren, isEmpty);
      expect(hasGuardianPin, isFalse);
      demoEverywhere = true;
    },
  );

  // ===== المراجعة كل 3 حروف =====

  test('Journey stages: letters → colors → numbers → sentences', () {
    expect(
      journeyItems.map((l) => l.unit).toSet().toList(),
      JourneyUnit.values,
    );
    expect(unitStart(JourneyUnit.colors), 28);
    expect(unitStart(JourneyUnit.numbers), 28 + signColors.length);
    expect(journeyItems.last.unit, JourneyUnit.sentences);
    // خيارات الاختبار من نفس المرحلة: لون مع ألوان
    final red = unitStart(JourneyUnit.colors);
    expect(quizOptions(red).map((i) => journeyItems[i].unit).toSet(), {
      JourneyUnit.colors,
    });
    // الجمل إلها كلمات
    expect(signSentences.every((s) => s.words.length >= 2), isTrue);
  });

  test(
    'Demo account: every journey stage is open, real progress unchanged',
    () {
      final p = ChildProgress(completedLetters: 6)..reviewsDone.add(0);
      final before = p.currentStep;
      expect(p.letterUnlocked(journeyItems.length - 1), isFalse);
      journeyOpenAll = true;
      addTearDown(() => journeyOpenAll = false);
      expect(p.letterUnlocked(journeyItems.length - 1), isTrue); // آخر جملة
      expect(p.letterUnlocked(unitStart(JourneyUnit.colors)), isTrue);
      expect(p.reviewUnlocked(reviewCount - 1), isTrue);
      // المحطة الحالية والتقدّم زي ما هم
      expect(p.currentStep, before);
      expect(p.completedLetters, 6);
    },
  );

  group('Sign matcher (lesson camera)', () {
    // يد صناعية: رسغ + 5 أصابع؛ [open] لكل إصبع ممدود ولا مسكّر
    HandPose hand(
      List<bool> open, {
      double cx = 0.5,
      double cy = 0.7,
      double s = 0.12,
      bool flip = false,
    }) {
      final pts = <HandPoint>[(x: cx, y: cy, z: 0)];
      const dirs = [-0.9, -0.35, 0.0, 0.35, 0.7]; // إبهام ← خنصر
      for (var f = 0; f < 5; f++) {
        final a = dirs[f] * (flip ? -1 : 1);
        for (var j = 1; j <= 4; j++) {
          final len = open[f]
              ? j * 0.45
              : (j == 1 ? 0.45 : 0.45 + (j - 1) * 0.08);
          final bend = open[f] ? 0.0 : (j - 1) * 0.35;
          pts.add((
            x: cx + s * len * sin(a),
            y: cy - s * len * cos(a) + s * bend,
            z: 0,
          ));
        }
      }
      return pts;
    }

    final fist = [false, false, false, false, false];
    final palm = [true, true, true, true, true];
    final one = [false, true, false, false, false];

    List<(int, HandFrame)> rec(HandPose Function(int i) pose, {int n = 30}) => [
      for (var i = 0; i < n; i++) (i * 66, <HandPose>[pose(i)]),
    ];

    int play(SignMatcher m, HandPose Function(int i) pose, {int n = 30}) {
      var s = 0;
      for (var i = 0; i < n; i++) {
        s = m.add([pose(i)], 10000 + i * 66);
      }
      return s;
    }

    test('same handshape → high, different → low, either hand counts', () {
      final ref = SignReference.fromRecording(
        rec((_) => hand(one)),
        aspect: 0.75,
      )!;
      expect(ref.frames, hasLength(10));
      expect(
        play(SignMatcher(ref, aspect: 0.75), (_) => hand(one)),
        greaterThanOrEqualTo(90),
      );
      // نفس الشكل، أبعد عن الكاميرا وبمكان تاني شوي
      expect(
        play(
          SignMatcher(ref, aspect: 0.75),
          (_) => hand(one, s: 0.08, cx: 0.45),
        ),
        greaterThanOrEqualTo(80),
      );
      // اليد التانية (معكوسة)
      expect(
        play(SignMatcher(ref, aspect: 0.75), (_) => hand(one, flip: true)),
        greaterThanOrEqualTo(80),
      );
      // شكل تاني
      expect(
        play(SignMatcher(ref, aspect: 0.75), (_) => hand(palm)),
        lessThan(50),
      );
      // ما في يد
      final m = SignMatcher(ref, aspect: 0.75);
      for (var i = 0; i < 10; i++) {
        m.add(const [], i * 66);
      }
      expect(scoreFor(m.distance()), 0);
    });

    test(
      'video reference (no position): hand anywhere in the frame still matches',
      () {
        final raw = rec((_) => hand(one, cx: 0.8, cy: 0.4));
        final pos = SignReference.fromRecording(raw, aspect: 0.75)!;
        final r = SignReference.fromRecording(raw, aspect: 0.75)!;
        final video = SignReference(
          frames: r.frames,
          aspect: r.aspect,
          durationMs: r.durationMs,
          usePosition: false,
        );
        // الطفل بنص الشاشة تحت
        int at(SignReference ref) => play(
          SignMatcher(ref, aspect: 0.75),
          (_) => hand(one, cx: 0.3, cy: 0.8),
        );
        expect(at(video), greaterThanOrEqualTo(90));
        expect(at(pos), lessThan(at(video)));
        // بيرجع بعد الحفظ
        expect(
          decodeReferences(encodeReferences({'x': video}))['x']!.usePosition,
          isFalse,
        );
        expect(
          decodeReferences(encodeReferences({'x': pos}))['x']!.usePosition,
          isTrue,
        );
        // وشكل تاني لسا بيطلع غلط
        expect(
          play(SignMatcher(video, aspect: 0.75), (_) => hand(palm)),
          lessThan(50),
        );
      },
    );

    test('bundled references (assets/sign_refs/refs.json): each matches itself; report look-alikes', () {
      final refs = decodeReferences(
        File('assets/sign_refs/refs.json').readAsStringSync(),
      );
      if (refs.isEmpty) return;
      int replay(SignReference src, SignReference ref) {
        final m = SignMatcher(ref, aspect: src.aspect);
        final step = src.durationMs / max(1, src.frames.length - 1);
        var s = 0;
        for (var i = 0; i < src.frames.length; i++) {
          s = m.add(src.frames[i], (i * step).round());
        }
        return s;
      }

      for (final e in refs.entries) {
        expect(
          replay(e.value, e.value),
          greaterThanOrEqualTo(90),
          reason: e.key,
        );
      }
      // إشارات شبه بعض من نفس المرحلة (الكاميرا ممكن تخلط بيناتهم)
      final ids = refs.keys.toList();
      String unit(String id) =>
          id.contains('_') ? id.split('_').first : 'letter';
      final alike = <String>[];
      for (final a in ids) {
        for (final b in ids) {
          if (a == b || unit(a) != unit(b)) continue;
          final s = replay(refs[a]!, refs[b]!);
          if (s >= 80) alike.add('$a≈$b ($s%)');
        }
      }
      // ignore: avoid_print
      print(
        'refs: ${refs.length} · look-alikes ≥80%: ${alike.isEmpty ? 'none' : alike.join(', ')}',
      );
    });

    test('moving sign: right order matches, reversed order does not', () {
      // من قبضة ← كف مفتوح
      HandPose move(int i) => hand(i < 15 ? fist : palm);
      final ref = SignReference.fromRecording(rec(move), aspect: 0.75)!;
      expect(
        play(SignMatcher(ref, aspect: 0.75), move),
        greaterThanOrEqualTo(85),
      );
      // الطفل أبطأ (ضعف المدة)
      expect(
        play(
          SignMatcher(ref, aspect: 0.75),
          (i) => hand(i < 30 ? fist : palm),
          n: 60,
        ),
        greaterThanOrEqualTo(80),
      );
      // بالعكس: كف ← قبضة
      final rev = play(
        SignMatcher(ref, aspect: 0.75),
        (i) => hand(i < 15 ? palm : fist),
      );
      expect(rev, lessThan(60));
    });

    test(
      'recording: empty edges trimmed, too little hand → null, JSON round trip',
      () {
        final raw = [
          (0, <HandPose>[]),
          ...rec((_) => hand(palm), n: 5).map((r) => (r.$1 + 100, r.$2)),
          (900, <HandPose>[]),
        ];
        final ref = SignReference.fromRecording(raw, aspect: 0.75)!;
        expect(ref.durationMs, 4 * 66);
        expect(ref.frames.every((f) => f.length == 1), isTrue);
        expect(
          SignReference.fromRecording([
            (0, <HandPose>[]),
            (50, [hand(palm)]),
          ], aspect: 0.75),
          isNull,
        );

        final back = decodeReferences(encodeReferences({'alif': ref}))['alif']!;
        expect(back.frames.length, ref.frames.length);
        expect(back.durationMs, ref.durationMs);
        expect(
          back.frames.first.first[8].x,
          closeTo(ref.frames.first.first[8].x, 0.001),
        );
        expect(
          play(SignMatcher(back, aspect: 0.75), (_) => hand(palm)),
          greaterThanOrEqualTo(90),
        );
      },
    );

    test('several references per sign: score = closest one; old single JSON still reads', () {
      // شخصين عملوا نفس الإشارة بشكل مختلف شوي: واحد بإصبع، والتاني بكف مفتوح
      final a = SignReference.fromRecording(
        rec((_) => hand(one)),
        aspect: 0.75,
      )!;
      final b = SignReference.fromRecording(
        rec((_) => hand(palm)),
        aspect: 0.75,
      )!;
      final both = SignMatcher.any([a, b], aspect: 0.75);
      expect(play(both, (_) => hand(palm)), greaterThanOrEqualTo(90));
      expect(
        play(SignMatcher.any([a, b], aspect: 0.75), (_) => hand(one)),
        greaterThanOrEqualTo(90),
      );
      // شكل مش موجود بأي مرجع لسا غلط
      expect(
        play(SignMatcher.any([a, b], aspect: 0.75), (_) => hand(fist)),
        lessThan(50),
      );
      // مرجع واحد بس ← الكف ما بيطابق
      expect(
        play(SignMatcher(a, aspect: 0.75), (_) => hand(palm)),
        lessThan(50),
      );

      // JSON: مرجع واحد بينكتب {..} متل قبل، وأكتر من واحد [..]
      final json = encodeReferenceSets({
        'x': [a, b],
        'y': [a],
      });
      final sets = decodeReferenceSets(json);
      expect(sets['x'], hasLength(2));
      expect(sets['y'], hasLength(1));
      expect(jsonDecode(json)['y'], isA<Map>());
      // الملف القديم (مرجع واحد لكل إشارة) بينقرأ
      expect(
        decodeReferenceSets(encodeReferences({'z': a}))['z'],
        hasLength(1),
      );
      // والكود القديم بياخد أول مرجع
      expect(
        decodeReferences(json)['x']!.frames.first.first[8].x,
        closeTo(a.frames.first.first[8].x, 0.001),
      );
    });

    test(
      'reference store: recordings add up (max 5), delete removes the last one',
      () async {
        SharedPreferences.setMockInitialValues({});
        final store = SignReferences.instance..debugReset();
        addTearDown(store.debugReset);
        final r = SignReference.fromRecording(
          rec((_) => hand(one)),
          aspect: 0.75,
        )!;
        expect(store['alif'], isNull);
        expect(store.matcherFor('alif', aspect: 0.75), isNull);

        await store.save('alif', r);
        await store.save('alif', r);
        expect(store.referenceCount('alif'), 2);
        expect(store.count, 1); // إشارة وحدة، تسجيلين
        expect(
          store.matcherFor('alif', aspect: 0.75)!.references,
          hasLength(2),
        );

        for (var i = 0; i < 5; i++) {
          await store.save('alif', r);
        }
        expect(store.referenceCount('alif'), maxReferencesPerSign);
        expect(store.isFull('alif'), isTrue);

        await store.removeLast('alif');
        expect(store.referenceCount('alif'), maxReferencesPerSign - 1);
        // التصدير فيه كل التسجيلات
        expect(
          decodeReferenceSets(store.export())['alif'],
          hasLength(maxReferencesPerSign - 1),
        );

        await store.remove('alif');
        expect(store['alif'], isNull);
      },
    );
  });

  test('Sign clips: every letter, color and number has a YouTube clip', () {
    for (final l in journeyItems.where(
      (l) => l.unit != JourneyUnit.sentences,
    )) {
      final c = signClipFor(signKey(l));
      expect(c, isNotNull, reason: l.id);
      expect(c!.start, lessThan(c.end), reason: l.id);
      expect(c.end - c.start, inInclusiveRange(1.5, 6), reason: l.id);
    }
    // كلمات الجمل اللي لقينالها مقطع
    for (final w in [
      'أنا',
      'أنت',
      'سعيد',
      'أين',
      'بخير',
      'جائع',
      'ماء',
      'أمي',
      'عائلتي',
    ]) {
      expect(signClipFor(wordSignKey(w)), isNotNull, reason: w);
    }
  });

  testWidgets('Sentence lesson: learn word by word, then the whole sentence', (
    tester,
  ) async {
    adamAtStart();
    final adam = demoChildren.first;
    final i = unitStart(JourneyUnit.sentences); // «أنا سعيد»
    await openKid(tester, LessonScreen(child: adam, letterIndex: i), _phone);
    expect(find.text('هيا نتعلّم جملة: أنا سعيد'), findsOneWidget);
    expect(find.text('الكلمة 1 من 2: تعلّم إشارة «أنا»'), findsOneWidget);
    await tapKid(tester, find.text('الكلمة التالية'));
    expect(find.text('الكلمة 2 من 2: تعلّم إشارة «سعيد»'), findsOneWidget);
    await tapKid(tester, find.text('الجملة كاملة'));
    expect(find.text('الآن الجملة كاملة!'), findsOneWidget);
    expect(find.text('جرّبها أنت'), findsOneWidget);
  });

  test('Journey has a review after every 3 letters', () {
    // الحروف 9 (آخرها 4: ن هـ و ي) + الألوان 2 + الأرقام 3 + الجمل 2
    expect(journeySteps.where((s) => s.review), hasLength(16));
    expect(reviewLetters(8), [24, 25, 26, 27]);
    // المراجعة ما بتخلط مرحلتين: أول مراجعة ألوان من الألوان بس
    expect(reviewLetters(9).map((i) => journeyItems[i].unit).toSet(), {
      JourneyUnit.colors,
    });
    expect(reviewBefore(unitStart(JourneyUnit.colors)), 8);
    expect(journeySteps[3], (review: true, index: 0)); // بعد أ ب ت
    expect(reviewLetters(1), [3, 4, 5]);
    final p = ChildProgress(completedLetters: 3);
    expect(p.letterUnlocked(3), isFalse); // لازم المراجعة
    expect(p.reviewUnlocked(0), isTrue);
    expect(p.currentStep, (review: true, index: 0));
    p.completeReview(0, perfect: 3);
    expect(p.letterUnlocked(3), isTrue);
    expect(p.currentStep, (review: false, index: 3));
    expect(p.points, 30);
    expect(p.perfectQuizzes, 1);
  });

  for (final size in [_small, _phone]) {
    testWidgets(
      'Review: wrong answer shows the right one; finishing unlocks the next letter (${size.width.toInt()}px)',
      (tester) async {
        adamAtStart();
        final adam = demoChildren.first;
        progressOf(adam).completedLetters = 3; // خلص أ ب ت
        await openKid(
          tester,
          ChildJourneyScreen(child: adam, openMap: true),
          size,
        );
        await tapKid(tester, find.text('لاحقًا'));

        // الحرف ث مقفول لحد المراجعة
        await tapKid(tester, find.byKey(const ValueKey('letter-node-3')));
        expect(find.textContaining('أنهِ المراجعة أولًا'), findsOneWidget);
        ScaffoldMessenger.of(tester.element(find.byType(ChildJourneyScreen)))
            .clearSnackBars();
        await tester.pumpAndSettle();

        await tapKid(tester, find.byKey(const ValueKey('review-node-0')));
        expect(find.text('وقت المراجعة! ⭐'), findsOneWidget);
        await tapKid(tester, find.text('ابدأ المراجعة'));

        var first = true;
        for (var q = 0; q < 3; q++) {
          expect(find.text('مراجعة • سؤال ${q + 1} من 3'), findsOneWidget);
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          // السؤال الأول: جواب غلط أول
          final answers = [
            for (final i in reviewLetters(0)) arabicLetters[i].id,
          ];
          final options = find.byWidgetPredicate(
            (w) =>
                w is Semantics &&
                w.key is ValueKey<String> &&
                (w.key as ValueKey<String>).value.startsWith('review-'),
          );
          final keys = [
            for (final e in options.evaluate())
              ((e.widget as Semantics).key as ValueKey<String>).value.substring(
                7,
              ),
          ];
          final right = keys.firstWhere(answers.contains);
          if (first) {
            final wrong = keys.firstWhere((k) => k != right);
            await tapKid(tester, find.byKey(ValueKey('review-$wrong')));
            expect(
              find.text('محاولة جميلة! اضغط على الأخضر 💚'),
              findsOneWidget,
            );
            first = false;
          }
          await tapKid(tester, find.byKey(ValueKey('review-$right')));
          await tester.pump(const Duration(seconds: 1));
          await tester.pumpAndSettle();
        }

        expect(find.text('انتهت المراجعة!'), findsOneWidget);
        expect(find.bySemanticsLabel('2 من 3 نجوم'), findsOneWidget);
        expect(progressOf(adam).reviewsDone, contains(0));
        await tester.scrollUntilVisible(
          find.text('الحرف التالي: ث'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tapKid(tester, find.text('الحرف التالي: ث'));
        expect(find.bySemanticsLabel('مراجعة أ ب ت، انتهت'), findsOneWidget);
        expect(find.bySemanticsLabel('حرف ث، ابدأ الدرس'), findsOneWidget);
      },
    );
  }

  testWidgets('Well done → Start Review opens the review right away', (
    tester,
  ) async {
    adamAtStart();
    final adam = demoChildren.first;
    await openKid(tester, LessonScreen(child: adam, letterIndex: 2), _phone);
    await tapKid(tester, find.text('جرّبها أنت'));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('الخطوة التالية'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapKid(tester, find.text('الخطوة التالية'));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('quiz-ta')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapKid(tester, find.byKey(const ValueKey('quiz-ta')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('ابدأ المراجعة ⭐'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapKid(tester, find.text('ابدأ المراجعة ⭐'));
    // الدرس كان مفتوح لحاله (مش من الخريطة) فبيرجع بالنتيجة؛ بنتأكد إنه طلع
    expect(find.byType(LessonScreen), findsNothing);
  });

  // ===== Rewards التفاعلية =====

  for (final size in [_small, _phone]) {
    testWidgets(
      'Rewards: badges, level and stickers open and explain themselves (${size.width.toInt()}px)',
      (tester) async {
        adamAtStart();
        final adam = demoChildren.first;
        await openKid(
          tester,
          ChildJourneyScreen(child: adam, openMap: true),
          size,
        );
        await tapKid(tester, find.text('لاحقًا'));
        await tapKid(tester, find.bySemanticsLabel('جوائزي'));
        expect(find.text('جوائزي'), findsWidgets);
        expect(
          find.bySemanticsLabel(RegExp(r'^الوسام التالي: ')),
          findsOneWidget,
        );

        // المستوى ← كل المستويات وكيف بتنكسب النقاط
        await tapKid(tester, find.text('المستوى 2 · مستكشف'));
        expect(find.text('المستويات'), findsOneWidget);
        expect(find.text('بقي لك 130 نقطة للمستوى 3!'), findsOneWidget);
        expect(find.text('+20 نقطة'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        // شارة مقفولة ← التقدّم وكيف بتنكسب
        await tester.dragUntilVisible(
          find.byKey(const ValueKey('badge-7 أيام')),
          find.byType(ListView).last,
          const Offset(0, -80),
        );
        await tapKid(tester, find.byKey(const ValueKey('badge-7 أيام')));
        expect(find.text('3 من 7'), findsOneWidget);
        expect(
          find.text(
            'عُد إلى عبّر 7 أيام. أي نشاط يُحسب، ولا يلزم أن تكون الأيام متتالية.',
          ),
          findsOneWidget,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        // شارة مكسوبة ← احتفال
        await tester.dragUntilVisible(
          find.byKey(const ValueKey('badge-أول إشارة')),
          find.byType(ListView).last,
          const Offset(0, 80),
        );
        await tapKid(tester, find.byKey(const ValueKey('badge-أول إشارة')));
        expect(find.text('حصلت على هذا الوسام! 🎉'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        // الفلاتر: القصص بس
        await tester.dragUntilVisible(
          find.text('القصص'),
          find.byType(ListView).last,
          const Offset(0, 80),
        );
        await tapKid(tester, find.text('القصص'));
        expect(find.byKey(const ValueKey('badge-أول قصة')), findsOneWidget);
        expect(find.byKey(const ValueKey('badge-أول إشارة')), findsNothing);
        await tapKid(tester, find.text('الكل'));

        // ملصق مقفول ← شو لازم يعمل (آدم خلّص 7 أنشطة ← 7 ملصقات)
        await tester.dragUntilVisible(
          find.byKey(const ValueKey('sticker-stars')),
          find.byType(ListView).last,
          const Offset(0, -80),
        );
        await tapKid(tester, find.byKey(const ValueKey('sticker-stars')));
        expect(find.textContaining('أنهِ نشاطًا آخر'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        // ملصق مفتوح ← بيبعته لملك
        await tapKid(tester, find.byKey(const ValueKey('sticker-happy')));
        expect(find.text('ملصق جديد لك!'), findsOneWidget);
        final shared = progressOf(adam).signsShared;
        await tapKid(tester, find.text('أرسله إلى ملك'));
        expect(progressOf(adam).signsShared, shared + 1);
        expect(find.text('أرسلت الملصق إلى ملك'), findsOneWidget);
      },
    );
  }

  testWidgets(
    'Therapist gives "وسام من رفيقي"; the child\'s sticker reaches the therapist chat',
    (tester) async {
      tester.view.physicalSize = _phone;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final adam = demoChildren.first;
      final p = progressOf(adam);
      bool earned() =>
          badgesOf(p).firstWhere((b) => b.title == 'وسام من رفيقي').earned;
      expect(earned(), isFalse);

      // الأخصائي: ملف آدم ← أعطِ وسام ← السبب
      await tester.pumpWidget(
        MaterialApp(
          home: TherapistChildFileScreen(
            child: therapistChildren.value.firstWhere(
              (c) => c.name == adam.name,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('أعطِ وسام'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('لأنك جرّبت إشي جديد'));
      await tester.pumpAndSettle();
      expect(earned(), isTrue);
      expect(
        chatOf(adam).last.text,
        '🏅 أعطيتك وسام من رفيقك لأنك جرّبت إشي جديد!',
      );
      expect(chatOf(adam).last.fromChild, isFalse);

      // الطفل بعت ملصق ← بيبيّن بمحادثة الأخصائي كصورة
      sendChildMessage(
        adam,
        'ملصق عبر',
        image: 'assets/images/stickers/happy.png',
      );
      await tester.pumpWidget(
        MaterialApp(home: TherapistChatScreen(name: adam.name)),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('ملصق عبر من آدم'), findsOneWidget);
      expect(
        find.text('🏅 أعطيتك وسام من رفيقك لأنك جرّبت إشي جديد!'),
        findsOneWidget,
      );
      // رد الأخصائي بيوصل لمحادثة الطفل
      // سناك "وصل الوسام" بيروح لحاله
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      // آدم أصغر من 10: الرد تشجيع جاهز
      expect(childCanType(adam.age), isFalse);
      await tester.tap(find.text('أحسنت! ⭐'));
      await tester.pumpAndSettle();
      expect(chatOf(adam).last.text, 'أحسنت! ⭐');
      expect(find.text('أحسنت! ⭐'), findsNWidgets(2)); // الزر + الرسالة
    },
  );

  testWidgets(
    'School lessons follow the selected child and the grade can be edited',
    (tester) async {
      currentChildIndex.value = 0; // آدم: الصف الثالث
      await pumpScreen(tester, const Scaffold(body: LearnScreen()), _phone);
      await tester.scrollUntilVisible(
        find.text('دروس الصف الثالث بلغة الإشارة'),
        200,
        scrollable: find.byType(Scrollable).last,
      );

      // تعديل الصف (نجح للرابع) ← الوحدة بتتغيّر فورًا
      final adam = demoChildren[0];
      saveChildEdits(adam, adam.copyWith(grade: 'الصف الرابع'));
      await tester.pumpAndSettle();
      expect(find.text('دروس الصف الثالث بلغة الإشارة'), findsNothing);
      expect(currentChild.grade, 'الصف الرابع');
      expect(guardianCourse.last.title, 'دروس الصف الرابع بلغة الإشارة');

      // مايا (الروضة) ← ما في دروس صف
      currentChildIndex.value = 1;
      await tester.pumpAndSettle();
      expect(find.textContaining('بلغة الإشارة»'), findsNothing);
      expect(
        guardianCourse.where((m) => m.title.startsWith('دروس الصف')),
        isEmpty,
      );
      expect(guardianCourse, hasLength(6));
      currentChildIndex.value = 0;
    },
  );

  testWidgets('Edit child: grade dropdown saves and clears', (tester) async {
    final adam = demoChildren[0];
    await pumpScreen(tester, EditChildScreen(child: adam), _phone);
    expect(find.text('الصف الثالث'), findsOneWidget);
    expect(
      find.text('ستظهر «دروس الصف الثالث بلغة الإشارة» في قسم تعلّم.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('edit-grade')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الصف الخامس').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ التغييرات'));
    await tester.pumpAndSettle();
    expect(
      demoChildren.firstWhere((c) => c.name == adam.name).grade,
      'الصف الخامس',
    );
  });

  test('Badges track progress toward their goal', () {
    final p = ChildProgress(completedLetters: 2, streak: 3, points: 120);
    final b = {for (final x in badgesOf(p, companion: 'ملك')) x.title: x};
    expect(b, hasLength(12));
    expect(b['أول إشارة']!.earned, isTrue);
    expect(b['نصف الطريق']!.current, 2);
    expect(b['وسام من رفيقي']!.sub, 'من ملك عندما تكون شجاعًا');
    expect(stickersUnlocked(p), 2);
    // 7 أيام: أي نشاط، مش لازم ورا بعض
    for (final d in [1, 3, 6]) {
      childModeClock = () => _today.subtract(Duration(days: d));
      p.finishStory();
    }
    childModeClock = () => _today;
    p.finishGame();
    p.finishBreathing();
    p.correctFeelingAnswer();
    final after = {for (final x in badgesOf(p)) x.title: x};
    expect(after['7 أيام']!.current, 4);
    expect(after['أول قصة']!.earned, isTrue);
    expect(after['قارئ صغير']!.ratio, closeTo(3 / 5, 0.001));
    expect(after['أول لعبة']!.earned, isTrue);
    expect(after['نفَس هادئ']!.current, 1);
    expect(after['أعرف الشعور']!.current, 1);
    expect(stickersUnlocked(p), 2 + 3 + 1 + 1);
  });

  testWidgets('Home shortcuts switch tabs', (tester) async {
    final auth = FakeAuthService()
      ..accounts['test@example.com'] = (
        name: 'Test User',
        password: 'secret123',
      )
      ..verifiedEmails.add('test@example.com');
    await auth.signIn(email: 'test@example.com', password: 'secret123');
    await pumpApp(tester, _phone, auth: auth);

    // بنرجع عالـ Home وبنتأكد إن التاب المفتوح هو المطلوب (عنوانه ظاهر مرتين:
    // بالبوتم ناف وبأعلى صفحة التاب)
    Future<void> expectTab(String title) async {
      await tester.pumpAndSettle();
      expect(find.byType(GuardianHomeScreen), findsNothing);
      expect(find.text(title), findsNWidgets(2));
      await tester.tap(find.text('الرئيسية'));
      await tester.pumpAndSettle();
    }

    // البطاقات تحت بالـ ListView، فبننزل لكل زر قبل الضغط
    Future<void> scrollAndTap(Finder finder) async {
      await tester.dragUntilVisible(
        finder,
        find.byType(ListView),
        const Offset(0, -200),
      );
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
    }

    await scrollAndTap(find.text('عرض التقرير'));
    await expectTab('التقارير');

    await scrollAndTap(find.text('متابعة الكورس'));
    await expectTab('تعلّم');

    // جلساتي صارت تاب بالبوتم ناف، و"عرض كل الجلسات" بتروح عليه
    await tester.tap(find.text('جلساتي').last);
    await tester.pumpAndSettle();
    expect(find.byType(SessionsScreen), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);

    // أيقونة الرسائل فوق بالرئيسية (بدل صورة الحساب) بعدد غير المقروء
    await tester.tap(find.text('الرئيسية').last);
    await tester.pumpAndSettle();
    expect(find.byType(GuardianAvatar), findsNothing);
    expect(find.text('2'), findsWidgets);
    await tester.tap(find.byTooltip('الرسائل'));
    await tester.pumpAndSettle();
    expect(find.byType(MessagesScreen), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();

    // الجرس لسا مش مربوط: رسالة مؤقتة
    // الجرس بيفتح الإشعارات
    await tester.tap(find.byIcon(Icons.notifications_none));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.text('طلب جلسة فيديو'), findsOneWidget);
  });

  testWidgets('Forgot password sends the reset link and returns to SignIn', (
    tester,
  ) async {
    final auth = await pumpApp(tester, _small);
    await tester.tap(find.text('تسجيل الدخول'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('هل نسيت كلمة المرور؟'));
    expect(find.byType(ForgotPasswordScreen), findsOneWidget);

    // التدرّج لازم يغطي الشاشة كلها
    final container = find
        .descendant(
          of: find.byType(ForgotPasswordScreen),
          matching: find.byType(Container),
        )
        .first;
    expect(tester.getSize(container), _small);

    final sendButton = find.widgetWithText(
      ElevatedButton,
      'إرسال رابط إعادة التعيين',
    );
    Future<void> submitExpecting(String message) async {
      ScaffoldMessenger.of(tester.element(sendButton)).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(sendButton);
      await tester.pump();
      await tester.pump();
      expect(find.text(message), findsOneWidget);
    }

    await submitExpecting('يرجى إدخال بريدك الإلكتروني');
    await tester.enterText(find.byType(TextField), 'not-an-email');
    await submitExpecting('يرجى إدخال بريد إلكتروني صحيح');
    expect(auth.resetEmails, isEmpty);

    await tester.enterText(find.byType(TextField), 'test@example.com');
    await submitExpecting('تم إرسال رابط إعادة التعيين! تحقق من بريدك.');
    expect(auth.resetEmails, ['test@example.com']);

    // محاكاة الكيبورد مفتوح: لازم ما يصير overflow
    tester.view.viewInsets = const FakeViewPadding(bottom: 250);
    await tester.pumpAndSettle();
    tester.view.resetViewInsets();
    ScaffoldMessenger.of(tester.element(sendButton)).clearSnackBars();
    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('تسجيل الدخول'));
    expect(find.byType(ForgotPasswordScreen), findsNothing);
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  testWidgets(
    'Demo account shows everything: reviews, badges, feelings week, next step is a review',
    (tester) async {
      final adam = demoChildren[0];
      final p = progressOf(adam);
      expect(p.completedLetters, 6);
      expect(p.reviewsDone, {0});
      expect(p.currentStep, (review: true, index: 1)); // الجاي مراجعة ⭐
      final badges = badgesOf(p);
      expect(badges.where((b) => b.earned).length, greaterThanOrEqualTo(6));
      expect(
        badges.where((b) => !b.earned && b.current > 0),
        isNotEmpty,
      ); // شارات بالطريق
      expect(p.checkIns.length, 6);

      await openKid(
        tester,
        ChildJourneyScreen(child: adam, openMap: true),
        _phone,
      );
      await tapKid(tester, find.text('لاحقًا'));
      expect(
        find.bySemanticsLabel('مراجعة ث ج ح، ابدأ المراجعة'),
        findsOneWidget,
      );
    },
  );
  test('Demo mode opens Child Mode with the face scan; a new account sets it up first', () {
    markAccountApplied(null);
    applyAccountMode('demo.mode@example.com');
    expect(hasGuardianPin, isTrue);
    expect(demoChildren, isNotEmpty);
    expect(demoChildren.every(isChildModeReady), isTrue);

    demoEverywhere = false;
    applyAccountMode('new.parent@example.com');
    expect(hasGuardianPin, isFalse);
    expect(childModeSetup, isEmpty);
    demoEverywhere = true;
  });

  group('شخصية عَبِّر', () {
    Widget host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );

    /// عبر الثابت: صورة PNG بهالاسم
    Finder pose(String name) =>
        find.byWidgetPredicate((w) => w is MascotImage && w.name == name);

    testWidgets(
      'With animations on, the live mascot plays its GIF (balloons for celebrations)',
      (tester) async {
        MascotView.animationsEnabled = true;
        addTearDown(() => MascotView.animationsEnabled = false);
        Finder gif(String name) =>
            find.byWidgetPredicate((w) => w is MascotGif && w.name == name);
        await tester.pumpWidget(
          host(
            const MascotView(
              size: 140,
              mood: MascotMood.cheer,
              live: true,
              gif: 'balloons',
            ),
          ),
        );
        await tester.pump();
        expect(gif('balloons'), findsOneWidget);
        // بدون gif محدد ← حسب المزاج
        await tester.pumpWidget(
          host(
            const MascotView(size: 140, mood: MascotMood.trophy, live: true),
          ),
        );
        await tester.pump();
        expect(gif('trophy'), findsOneWidget);
        // مش live (أو صغير) ← صورة ثابتة
        await tester.pumpWidget(
          host(const MascotView(size: 140, mood: MascotMood.cheer)),
        );
        await tester.pump();
        expect(find.byType(MascotGif), findsNothing);
        expect(pose('pose_celebrate'), findsOneWidget);
        // نشيل الـ GIF قبل ما الاختبار يخلص (فريماته بتضل شغالة)
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets('The live mascot reacts to commands', (tester) async {
      await tester.pumpWidget(
        host(const MascotView(size: 100, mood: MascotMood.gentle, live: true)),
      );
      expect(pose('bust_wink_thumbs'), findsOneWidget);

      // play ← ردّة فعل قصيرة وبيرجع
      await abber.play(AbberGesture.cheer);
      await tester.pump();
      expect(pose('pose_celebrate'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(pose('bust_wink_thumbs'), findsOneWidget);

      // hold ← بيضل لحد الأمر الجاي
      await abber.hold(AbberGesture.think);
      await tester.pump(const Duration(seconds: 3));
      expect(pose('face_idea'), findsOneWidget);
      await abber.stop();
      await tester.pump();
      expect(pose('bust_wink_thumbs'), findsOneWidget);
    });

    testWidgets('A plain mascot ignores commands', (tester) async {
      await tester.pumpWidget(
        host(const MascotView(size: 100, mood: MascotMood.gentle)),
      );
      await abber.play(AbberGesture.cheer);
      await tester.pump();
      expect(pose('pose_celebrate'), findsNothing);
    });

    testWidgets('Quiz answers make Abber cheer or encourage', (tester) async {
      await tester.pumpWidget(host(const MascotView(size: 64, live: true)));
      final seen = <AbberGesture?>[];
      void listen() => seen.add(abber.cue.value.gesture);
      abber.cue.addListener(listen);
      addTearDown(() => abber.cue.removeListener(listen));
      await abber.sequence([AbberGesture.encourage, AbberGesture.nod]);
      await abber.sequence([AbberGesture.cheer, AbberGesture.thumbsUp]);
      expect(seen, [AbberGesture.encourage, AbberGesture.cheer]);
      await tester.pump(const Duration(seconds: 2));
    });
  });

  // ===== لقطات للمراجعة مع التصميم (مش جزء من الاختبارات العادية) =====
  // flutter test --dart-define=CAPTURE=true --update-goldens --plain-name capture
  group('capture', skip: !const bool.fromEnvironment('CAPTURE'), () {
    // --dart-define=DARK=true ← نفس اللقطات بالوضع الليلي (goldens/dark/)
    setUp(() {
      if (_darkShots) {
        appDarkMode = true;
        darkModeSetting.value = true;
      }
      // --dart-define=SCAN=true ← نفس الشاشات بخط الجهاز الكبير (×1.5)، بلا لقطات:
      // أي overflow بيفشّل الاختبار باسم الشاشة
      if (_scanText) {
        TestWidgetsFlutterBinding
                .instance
                .platformDispatcher
                .textScaleFactorTestValue =
            1.5;
        addTearDown(
          TestWidgetsFlutterBinding
              .instance
              .platformDispatcher
              .clearTextScaleFactorTestValue,
        );
      }
    });
    Future<void> shot(WidgetTester tester, String name) async {
      // الصور (assets) بتتحمّل برّا الوقت الوهمي
      await tester.runAsync(() async {
        for (final e in find.byType(Image).evaluate()) {
          await precacheImage((e.widget as Image).image, e);
        }
      });
      await tester.pumpAndSettle();
      if (_scanText) return;
      await expectLater(
        find.byType(MaterialApp).first,
        matchesGoldenFile('goldens/$_shotDir$name.png'),
      );
    }

    const size = Size(393, 1900);
    for (final tab in ['الرئيسية', 'تعلّم', 'جلساتي', 'التقارير', 'حسابي']) {
      testWidgets('capture guardian $tab', (tester) async {
        await pumpSignedIn(tester, size);
        if (tab != 'الرئيسية') {
          await tester.tap(find.text(tab).last);
          await tester.pumpAndSettle();
        }
        await shot(tester, 'g_$tab');
      });
    }

    final auth = <String, Widget Function()>{
      'a_signin': () => SignInScreen(auth: FakeAuthService()),
      'a_signup': () => SignUpScreen(auth: FakeAuthService()),
      'a_forgot': () => ForgotPasswordScreen(auth: FakeAuthService()),
      'a_verify': () =>
          VerifyEmailScreen(auth: FakeAuthService(), email: 'sarah@email.com'),
      'a_terms': () => const TermsScreen(),
    };
    // وضع الطفل (القسم 3 بالتصميم)
    final maya = sampleChildren[1];
    final childSetup = <String, Widget Function()>{
      'c_face': () => FaceLoginScreen(child: maya),
      'c_pin': () => GuardianPinScreen(child: maya, faceRegistered: true),
      'c_ready': () => ChildModeReadyScreen(child: maya),
      'c_settings': () => const ChildModeSettingsScreen(),
      'k_face': () => ChildFaceLoginScreen(child: maya),
      'k_sleep': () => ChildSleepScreen(child: maya),
      'k_cloud': () => CloudBreathingScreen(child: maya),
      'k_feel_game': () => KnowFeelingGameScreen(child: maya, seed: 3),
      'g_delete': () => const DeleteAccountScreen(),
      'k_teen_home': () =>
          ChildJourneyScreen(child: sampleChildren[0].copyWith(age: 12)),
      'k_teen_chat': () => Scaffold(
        body: SafeArea(
          child: ChildChatView(child: sampleChildren[0].copyWith(age: 12)),
        ),
      ),
      'k_rewards': () => Scaffold(
        body: SafeArea(child: RewardsTab(child: sampleChildren[0])),
      ),
      'c_exit': () => Builder(
        builder: (context) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => askGuardianPin(context),
          );
          return const Scaffold();
        },
      ),
    };
    for (final MapEntry(key: name, value: build) in childSetup.entries) {
      testWidgets('capture $name', (tester) async {
        setGuardianPin('1234', persist: false);
        await pumpSignedIn(
          tester,
          name == 'k_rewards' || name == 'g_delete'
              ? const Size(393, 1950)
              : const Size(393, 852),
        );
        final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
        nav.push(MaterialPageRoute(builder: (_) => build()));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        await tester.runAsync(() async {
          for (final e in find.byType(Image).evaluate()) {
            await precacheImage((e.widget as Image).image, e);
          }
        });
        await tester.pump(const Duration(milliseconds: 500));
        if (_scanText) return;
        await expectLater(
          find.byType(MaterialApp).first,
          matchesGoldenFile('goldens/$_shotDir$name.png'),
        );
      });
    }

    for (final (name, tab) in [
      ('t_home', 'الرئيسية'),
      ('t_children', 'أطفالي'),
      ('t_schedule', 'الجدول'),
      ('t_messages', 'الرسائل'),
      ('t_earnings', 'الأرباح'),
      ('t_profile', 'حسابي'),
    ]) {
      testWidgets('capture $name', (tester) async {
        tester.view.physicalSize = const Size(393, 1250);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: buildAppTheme(),
            home: TherapistShell(
              auth: FakeAuthService(),
              therapist: demoTherapists.first,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          name == 't_messages'
              ? find.byTooltip(tab)
              : find.bySemanticsLabel(tab),
        );
        await tester.pumpAndSettle();
        await shot(tester, name);
      });
    }

    // شاشات الأخصائي الفرعية
    final therapistPages = <String, Widget Function()>{
      't_childfile': () =>
          TherapistChildFileScreen(child: therapistChildren.value.first),
      't_requests': () {
        seedDemoTherapistRequests(demoTherapists.first);
        return TherapistLinkRequestsScreen(therapist: demoTherapists.first);
      },
      't_request': () {
        seedDemoTherapistRequests(demoTherapists.first);
        return TherapistRequestReviewScreen(
          request: requestsFor(demoTherapists.first, LinkStatus.pending).first,
          therapist: demoTherapists.first,
        );
      },
      't_attention': () => const TherapistNeedsAttentionScreen(),
      't_protect': () =>
          ChildProtectionRequestScreen(flag: attentionFlags.value.first),
      't_appointment': () => TherapistAppointmentScreen(
        child: therapistChildren.value.first,
        start: atClock(DateTime.now(), '12:30 م'),
        kind: 'مراجعة التقدّم',
        confirmed: true,
        therapist: demoTherapists.first,
      ),
      't_session_report': () => TherapistSessionReportScreen(
        child: therapistChildren.value.first,
        start: atClock(DateTime.now(), '12:30 م'),
        kind: 'مراجعة التقدّم',
        minutes: 45,
      ),
      't_notifications': () {
        seedDemoTherapistRequests(demoTherapists.first);
        return TherapistNotificationsScreen(therapist: demoTherapists.first);
      },
      't_call': () => TherapistVideoCallScreen(
        child: therapistChildren.value.first,
        therapist: demoTherapists.first,
        start: DateTime.now(),
      ),
      't_join': () => const TherapistJoinScreen(),
      't_join_status': () {
        resetTherapistApplications();
        final a = submitTherapistApplication(
          TherapistApplication(
            id: 0,
            name: 'ملك المسلاتي',
            email: 'dr.malak@abberhealth.com',
            phone: '+970 599 000 000',
            country: 'فلسطين',
            city: 'غزة',
            title: 'أخصائي نطق ولغة',
            years: '6 – 10 سنوات',
            specialties: ['العزلة والتواصل'],
            signLevel: 'متقن',
            licenseNo: 'PS-1',
            issuer: 'وزارة الصحة',
            documents: {'صورة الهوية الشخصية': 'id.jpg'},
            sentAt: DateTime(2026, 9, 3, 11, 30),
          ),
        );
        advanceTherapistApplication(a.id, ApplicationStage.documentsReviewed);
        return TherapistApplicationStatusScreen(id: a.id);
      },
      't_plan_setup': () =>
          TherapistPlanSetupScreen(therapist: demoTherapists.first),
      't_profile_setup': () =>
          TherapistProfileSetupScreen(therapist: demoTherapists.first),
      't_weekly_report': () => TherapistWeeklyReportScreen(
        child: therapistChildren.value.first,
        therapist: demoTherapists.first,
      ),
      't_protect_status': () {
        resetProtectionRequests();
        final r = sendProtectionRequest(
          child: 'لينا عودة',
          reasons: ['توتر داخل الأسرة', 'حزن متكرر'],
          details: 'تفاصيل',
          asks: [0, 1],
          urgent: true,
          slot: DateTime.now().add(const Duration(hours: 3)),
        );
        return ProtectionRequestStatusScreen(id: r.id);
      },
    };
    for (final MapEntry(key: name, value: build) in therapistPages.entries) {
      testWidgets('capture $name', (tester) async {
        tester.view.physicalSize = const Size(393, 1250);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: buildAppTheme(),
            home: build(),
          ),
        );
        await tester.pumpAndSettle();
        await shot(tester, name);
      });
    }

    for (final MapEntry(key: name, value: build) in auth.entries) {
      testWidgets('capture $name', (tester) async {
        // نفس إعدادات التطبيق: الخط، العربي، الاتجاه
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: buildAppTheme(),
            home: build(),
          ),
        );
        await tester.pumpAndSettle();
        await shot(tester, name);
      });
    }
  });
}

const _darkShots = bool.fromEnvironment('DARK');
const _scanText = bool.fromEnvironment('SCAN');
const _shotDir = _darkShots ? 'dark/' : '';

/// محرّك وجه ما بيعرف حدا (عشان نجرّب لما الوجه مش مطابق)
class _NeverMatches extends DemoFaceIdEngine {
  @override
  Future<bool> matches(String child, String imagePath) async => false;

  @override
  Future<String?> identify(
    String imagePath,
    List<String> children, {
    String? preferred,
  }) async => null;
}

/// محرّك بيعرف دايمًا طفل معيّن (لما الأخ بيطلع قدّام الكاميرا)
class _AlwaysIdentifies extends DemoFaceIdEngine {
  _AlwaysIdentifies(this.who);
  final String who;

  @override
  Future<String?> identify(
    String imagePath,
    List<String> children, {
    String? preferred,
  }) async => children.contains(who) ? who : null;
}

/// مخزن أطفال بالذاكرة (بدل Firestore بالاختبارات)
class _MemoryChildrenStore implements ChildrenStore {
  final docs = <String, ChildProfile>{};
  final created = <String>{};

  @override
  Future<List<ChildProfile>> load() async => docs.values.toList();

  @override
  Future<void> save(ChildProfile child, {bool isNew = false}) async {
    docs[child.id] = child;
    if (isNew) created.add(child.id);
  }

  @override
  Future<void> delete(String childId) async => docs.remove(childId);
}
