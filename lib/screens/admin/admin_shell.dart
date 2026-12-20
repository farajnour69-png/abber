import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/admin_accounts.dart' show adminIsOwner, adminIsSupervisor;
import '../../services/admin_data.dart';
import '../../services/admin_directory.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import 'admin_account.dart';
import 'admin_home.dart';
import 'admin_payments.dart';
import 'admin_requests.dart';
import 'admin_ui.dart';
import 'admin_users.dart';

// ===================================================================
// تطبيق الأدمن (Figma: الأدمن 01–06): الرئيسية، المستخدمين، الطلبات،
// المدفوعات، حسابي. بنفس التطبيق على الجوال (بلا لوحة ويب).
// ===================================================================

/// اللي بتحتاجه شاشات الأدمن: البيانات، التحديث، الحساب، والتنقل بين التابات
class AdminContext {
  AdminContext({required this.auth, required this.reload, required this.go, required this.signOut});

  final AuthService auth;
  final Future<void> Function() reload;
  final ValueChanged<int> go;
  final Future<void> Function() signOut;

  /// آخر بيانات انحمّلت (null = لسا)
  AdminDirectory? dir;
  Object? error;

  /// الطلبات مباشرة (للعدّاد على تاب الطلبات)
  List<TherapistApplicationData> applications = const [];
  List<ProtectionRequestData> protection = const [];

  String get uid => auth.currentUser?.uid ?? '';
  String get name => auth.currentUser?.name?.trim().isNotEmpty == true ? auth.currentUser!.name!.trim() : 'الأدمن';
  String get email => auth.currentUser?.email ?? '';

  /// دوري بفريق الإدارة (من users/{uid}.adminRole). لسا ما انحمّل / بلا دور = support
  String get adminRole => dir?.user(uid)?.adminRole ?? 'support';
  bool get isOwner => adminIsOwner(adminRole);
  bool get isSupervisor => adminIsSupervisor(adminRole);

  int get pendingApplications => applications.where((a) => a.status == ApplicationStatus.received).length;
  int get openProtection => protection.where((p) => p.status == ProtectionState.review).length;
  int get urgentProtection => protection.where((p) => p.status == ProtectionState.review && p.urgent).length;
  int get requestsBadge => pendingApplications + openProtection;
}

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, required this.auth, required this.onSignedOut});
  final AuthService auth;
  final VoidCallback onSignedOut;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  late final AdminContext _ctx = AdminContext(auth: widget.auth, reload: _reload, go: _go, signOut: _signOut);
  int _tab = 0;
  StreamSubscription<List<TherapistApplicationData>>? _apps;
  StreamSubscription<List<ProtectionRequestData>>? _prot;

  @override
  void initState() {
    super.initState();
    _reload();
    try {
      _apps = ApplicationsData.watchAll().listen((v) => setState(() => _ctx.applications = v), onError: (_) {});
      _prot = ProtectionData.watchAll().listen((v) => setState(() => _ctx.protection = v), onError: (_) {});
    } catch (_) {
      // بلا Firebase (الاختبارات)
    }
  }

  @override
  void dispose() {
    _apps?.cancel();
    _prot?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    try {
      final d = await loadAdminDirectory();
      if (!mounted) return;
      setState(() {
        _ctx.dir = d;
        _ctx.error = null;
      });
    } catch (e) {
      debugPrint('[admin] load failed: $e');
      if (mounted) setState(() => _ctx.error = e);
    }
  }

  void _go(int i) => setState(() => _tab = i);

  Future<void> _signOut() async {
    await _apps?.cancel();
    await _prot?.cancel();
    await widget.auth.signOut();
    if (mounted) widget.onSignedOut();
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_tab) {
      0 => AdminHomeTab(ctx: _ctx),
      1 => AdminUsersTab(ctx: _ctx),
      2 => AdminRequestsTab(ctx: _ctx),
      3 => AdminPaymentsTab(ctx: _ctx),
      _ => AdminAccountTab(ctx: _ctx),
    };
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(0);
      },
      child: Scaffold(
        backgroundColor: aBg,
        body: SafeArea(bottom: false, child: body),
        bottomNavigationBar: _nav(),
      ),
    );
  }

  Widget _nav() {
    final items = [
      (Icons.home_outlined, 'الرئيسية', 0),
      (Icons.people_outline_rounded, 'المستخدمين', 0),
      (Icons.description_outlined, 'الطلبات', _ctx.requestsBadge),
      (Icons.account_balance_wallet_outlined, 'المدفوعات', 0),
      (Icons.person_outline_rounded, 'حسابي', 0),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
        border: Border(top: BorderSide(color: Color(0x3316B8B2))),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: _tab == i,
                  label: items[i].$2,
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _go(i),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Stack(clipBehavior: Clip.none, children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 48,
                          height: 32,
                          decoration: BoxDecoration(
                            color: _tab == i ? aTeal : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Icon(items[i].$1, color: _tab == i ? Colors.white : aTeal),
                        ),
                        if (items[i].$3 > 0)
                          PositionedDirectional(
                            top: -3,
                            end: 4,
                            child: Container(
                              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.error,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: Text('${items[i].$3}',
                                  style: const TextStyle(fontSize: 10, color: Colors.white, height: 1.2)),
                            ),
                          ),
                      ]),
                      const SizedBox(height: 4),
                      FittedBox(
                        child: Text(items[i].$2,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: _tab == i ? FontWeight.w700 : FontWeight.w400,
                                color: aTeal)),
                      ),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// جسم التاب: بيستنى البيانات، وبيبيّن خطأ مع إعادة المحاولة، و«اسحب للتحديث»
class AdminBody extends StatelessWidget {
  const AdminBody({super.key, required this.ctx, required this.builder});
  final AdminContext ctx;
  final List<Widget> Function(AdminDirectory dir) builder;

  @override
  Widget build(BuildContext context) {
    final dir = ctx.dir;
    return RefreshIndicator(
      color: aTeal,
      onRefresh: ctx.reload,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        physics: const AlwaysScrollableScrollPhysics(),
        children: dir == null
            ? [ctx.error != null ? AStateView.error(onRetry: ctx.reload) : const AStateView.loading()]
            : [
                for (final w in builder(dir)) ...[w, const SizedBox(height: 16)],
              ],
      ),
    );
  }
}
