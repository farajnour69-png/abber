import '../theme/app_theme.dart';
import 'settings_screens.dart';
import '../demo.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'guardian_home_screen.dart';
import 'learn_screen.dart';
import 'messages_screen.dart';
import 'profile_screen.dart';
import 'reports_screen.dart';
import 'sessions_screen.dart';

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDark;

/// التاب المفتوح بالـ MainShell (شاشات تانية بتقدر ترجّع عالـ Home)
final mainShellTab = ValueNotifier<int>(0);

/// بيسكّر كل الشاشات فوق الـ MainShell وبيفتح تاب Home
void goToHomeTab(BuildContext context) {
  Navigator.popUntil(context, (route) => route.isFirst);
  mainShellTab.value = 0;
}

/// الهيكل الرئيسي بعد تسجيل الدخول: 5 تابات + البوتم ناف
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    this.parentName = '',
    this.email = '',
    this.onSignOut,
    this.onForgotPassword,
  });

  final String parentName;

  /// إيميل المستخدم الحالي (بيظهر بتاب Profile)
  final String email;

  /// بتنادى لما المستخدم يأكّد Log out بتاب Profile
  final VoidCallback? onSignOut;

  /// بتفتح شاشة Forgot Password (من Profile ← Settings ← Change Password)
  final VoidCallback? onForgotPassword;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // حساب جديد: رسالة الترحيب من الدعم بس. TODO: من Firebase لاحقاً
  int _unreadMessages = demoMode ? 2 : 1;

  int get _tab => mainShellTab.value;

  void _goTo(int i) => mainShellTab.value = i;

  void _onTabChanged() => setState(() {});

  /// الرسائل صارت من أيقونة فوق بالرئيسية (مش تاب)
  void _openMessages() {
    setState(() => _unreadMessages = 0);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const MessagesScreen()));
  }

  @override
  void initState() {
    super.initState();
    mainShellTab.addListener(_onTabChanged);
    // الواجهة انبنت من جديد بعد تبديل الوضع الليلي: بنرجع على Profile ← Settings
    if (reopenSettingsAfterThemeChange) {
      reopenSettingsAfterThemeChange = false;
      mainShellTab.value = 4;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SettingsScreen(
                onForgotPassword: widget.onForgotPassword, onSignOut: widget.onSignOut),
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    mainShellTab.removeListener(_onTabChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      GuardianHomeScreen(
        parentName: widget.parentName,
        unreadMessages: _unreadMessages,
        onOpenMessages: _openMessages,
        onOpenSessions: () => _goTo(2),
        onOpenReports: () => _goTo(3),
        onOpenLearn: () => _goTo(1),
      ),
      const LearnScreen(),
      const SessionsScreen(isTab: true),
      const ReportsScreen(),
      ProfileScreen(
        name: widget.parentName,
        email: widget.email,
        onSignOut: widget.onSignOut,
        onOpenMessages: _openMessages,
        onForgotPassword: widget.onForgotPassword,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      // المحتوى بيوقف فوق البوتم ناف (مسافة أمان، ما في إشي بيختفي وراه)
      extendBody: false,
      // IndexedStack بيحافظ على حالة كل تاب لما تتنقلي
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: _BottomNav(
        index: _tab,
        onTap: _goTo,
      ),
    );
  }
}

/// خلفية البوتم ناف: فيروزي فاتح بالنهار، ورمادي سطح بالليل (متل التصميم)
const _navBg = ThemedColor(0xFFE8F8F7, 0xFF1E1E1E);

/// البوتم ناف (5 تابات)
class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.index,
    required this.onTap,
  });

  final int index;
  final ValueChanged<int> onTap;

  static const _items = [
    (Icons.home_outlined, 'الرئيسية'),
    (Icons.menu_book_outlined, 'تعلّم'),
    (Icons.event_note_outlined, 'جلساتي'),
    (Icons.description_outlined, 'التقارير'),
    (Icons.person_outline, 'حسابي'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _navBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Row(
            children: List.generate(_items.length, (i) {
              final selected = i == index;
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? _teal : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_items[i].$1,
                            color: selected ? Colors.white : _tealDark),
                        const SizedBox(height: 2),
                        Text(
                          _items[i].$2,
                          maxLines: 1,
                          overflow: TextOverflow.fade,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 11,
                            color: selected ? Colors.white : _tealDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
