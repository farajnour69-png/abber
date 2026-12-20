import 'package:flutter/material.dart';

import '../../demo.dart' show demoEverywhere;
import '../../models/care_plan_data.dart' show arabicMonths, payments;
import '../../models/child_progress.dart' show childModeClock;
import '../add_child_screens.dart' show yearsLabel;
import '../notifications_screen.dart' show timeAgo;
import 'therapist_notifications.dart';
import '../../models/therapist.dart';
import '../../models/therapist_subscription.dart';
import '../../models/therapist_workspace.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_sync.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_ui.dart' show ArrowLink;
import '../../widgets/empty_state.dart';
import '../link_therapist_screens.dart';
import '../therapist_portal_screens.dart';
import 'therapist_details.dart';
import 'therapist_earnings.dart';
import 'therapist_more.dart';
import 'therapist_subscription_screen.dart';
import 'therapist_widgets.dart';

/// تطبيق الأخصائي: Home / Children / Schedule / Messages / Profile
class TherapistShell extends StatefulWidget {
  const TherapistShell({super.key, required this.auth, required this.therapist, this.onSignedOut});
  final AuthService auth;
  final Therapist therapist;

  /// بعد الخروج (null = بيرجع لأول شاشة)
  final VoidCallback? onSignedOut;

  @override
  State<TherapistShell> createState() => _TherapistShellState();
}

class _TherapistShellState extends State<TherapistShell> {
  int _tab = 0;

  /// الأخصائي ممكن يعدّل خطته من Profile ← بنقرا آخر نسخة
  Therapist get _t => therapistByEmail(widget.therapist.email) ?? widget.therapist;

  @override
  void initState() {
    super.initState();
    final t = _t;
    // وضع العرض (DEMO=true): بيانات تجريبية بس، ولا كتابة على Firestore
    if (t.uid.isNotEmpty && !demoEverywhere) {
      // حساب أخصائي حقيقي: الحجوزات والدفعات من Firestore، وملفه منشور للأهالي
      BookingSync.startTherapist(t).ignore();
      if (!t.planIsDraft && !t.profileIsDraft) publishTherapist(t).ignore();
    } else {
      seedDemoTherapistRequests(t);
    }
  }

  void _go(int tab) => setState(() => _tab = tab);

  void _open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  /// تعديل الخطة والأيام والساعات (نفس شاشة Set Up Your Plan)
  Future<void> _editPlan() async {
    final saved = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => TherapistPlanSetupScreen(therapist: _t)));
    if (saved != true || !mounted) return;
    setState(() {});
    tSnack(context, 'تم تحديث الخطة. ستظهر الخطة الجديدة للعائلات');
  }

  Future<void> _signOut() async {
    await widget.auth.signOut();
    resetTherapistWorkspace();
    if (!mounted) return;
    final done = widget.onSignedOut;
    if (done != null) return done();
    // الخروج ← شاشة دخول الأخصائي (مش دخول ولي الأمر)، والرجوع منها لشاشة البداية
    final nav = Navigator.of(context);
    nav.popUntil((r) => r.isFirst);
    nav.push(therapistSignInRoute(widget.auth));
  }

  @override
  Widget build(BuildContext context) {
    final body = switch (_tab) {
      0 => _Home(therapist: _t, go: _go, open: _open),
      1 => _Children(therapist: _t, open: _open),
      2 => TherapistScheduleView(therapist: _t, open: _open, onEditPlan: _editPlan),
      // الأرباح صارت تاب، والرسائل أيقونة بالرئيسية (Figma: Therapist 09 / 20)
      3 => TherapistEarningsView(therapist: _t, onEditPlan: _editPlan),
      _ => TherapistProfileView(
          therapist: _t,
          auth: widget.auth,
          onEditPlan: _editPlan,
          onSignOut: _signOut,
          open: _open,
        ),
    };
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: tBg,
        drawer: TherapistDrawer(therapist: _t, currentTab: _tab, go: _go, open: _open, onSignOut: _signOut),
        body: SafeArea(bottom: false, child: body),
        bottomNavigationBar: _nav(),
      ),
    );
  }

  Widget _nav() {
    const items = [
      (Icons.home_outlined, 'الرئيسية'),
      (Icons.people_outline_rounded, 'أطفالي'),
      (Icons.calendar_month_outlined, 'الجدول'),
      (Icons.account_balance_wallet_outlined, 'الأرباح'),
      (Icons.person_outline_rounded, 'حسابي'),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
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
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: _tab == i ? tTeal : Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(items[i].$1, color: _tab == i ? Colors.white : tTealDark),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            child: Text(items[i].$2,
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: _tab == i ? FontWeight.w800 : FontWeight.w500,
                                    color: tTealDark)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

TherapistChild? _childNamed(String name) {
  for (final c in therapistChildren.value) {
    if (c.name == name) return c;
  }
  return null;
}

// ===================================================================
// Home
// ===================================================================

class _Home extends StatelessWidget {
  const _Home({required this.therapist, required this.go, required this.open});
  final Therapist therapist;
  final ValueChanged<int> go;
  final ValueChanged<Widget> open;

  String get _greeting {
    final h = DateTime.now().hour;
    return h < 12 ? 'صباح الخير' : h < 18 ? 'نهارك سعيد' : 'مساء الخير';
  }

  Widget _stat(IconData icon, Color color, String n, String label, VoidCallback onTap) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.primaryLightActive),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                      child: Icon(icon, size: 18, color: color),
                    ),
                    const SizedBox(height: 6),
                    Text(n, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: tInk)),
                    Text(label, style: const TextStyle(fontSize: 12, color: tMuted)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge(
            [linkRequests, attentionFlags, therapistChildren, therapistSubscriptions, therapistNoticesRead]),
        builder: (context, _) {
          final pending = requestsFor(therapist, LinkStatus.pending);
          final flags = attentionFlags.value.where((f) => !f.reviewed).toList();
          final sub = subscriptionOfTherapist(therapist);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Row(
                children: [
                  // Therapist 09: الرسائل مكان القائمة (مش تاب)، بتفتح شاشة الرسائل بسهم رجوع
                  IconButton(
                    tooltip: 'الرسائل',
                    onPressed: () => open(const TherapistMessagesScreen()),
                    icon: Badge(
                      isLabelVisible: therapistChatList().any((c) => c.unread > 0),
                      backgroundColor: tTeal,
                      smallSize: 9,
                      child: const Icon(Icons.chat_bubble_outline_rounded, color: tInk),
                    ),
                  ),
                  const Spacer(),
                  // Therapist 23: الإشعارات
                  IconButton(
                    tooltip: 'الإشعارات',
                    onPressed: () => open(TherapistNotificationsScreen(therapist: therapist)),
                    icon: Badge(
                      isLabelVisible: therapistNotices(therapist).any(isNoticeUnread),
                      backgroundColor: tTeal,
                      smallSize: 9,
                      child: const Icon(Icons.notifications_none_rounded, color: tInk),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  TAvatar(therapist.name, photo: therapist.photo, radius: 26, dot: AppColors.success),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$_greeting، د. ${therapist.firstName}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tInk)),
                        const Text('إليك جدولك لهذا اليوم.', style: TextStyle(color: tMuted)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // تذكير قبل نهاية الفترة المجانية بأسبوعين
              if (sub.trialEndingSoon)
                TCard(
                  bar: AppColors.warning,
                  onTap: () => open(TherapistSubscriptionScreen(therapist: therapist)),
                  child: Row(
                    children: [
                      const Icon(Icons.card_membership_rounded, color: AppColors.warningDark),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('باقي ${sub.trialDaysLeft} يومًا من الفترة المجانية',
                                style: const TextStyle(fontWeight: FontWeight.w800, color: tInk)),
                            Text(
                                'بعدها تدفع لعبّر $commissionPercent من أرباحك الشهرية.',
                                style: const TextStyle(fontSize: 12, color: tMuted)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: tMuted),
                    ],
                  ),
                ),
              Row(
                children: [
                  _stat(Icons.calendar_today_rounded, tTeal, '${todaySessions.length}', 'جلسات', () => go(2)),
                  _stat(Icons.groups_rounded, tPurple, '${therapistChildren.value.length}', 'الأطفال',
                      () => go(1)),
                  _stat(Icons.person_add_alt_1_rounded, AppColors.warningDark, '${pending.length}', 'طلبات',
                      () => open(TherapistLinkRequestsScreen(therapist: therapist))),
                ],
              ),
              const SizedBox(height: 16),
              TCard(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text('جلسات اليوم  •  ${sessionsCount(todaySessions.length)}',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tInk)),
                          ),
                          const Icon(Icons.view_agenda_outlined, size: 20, color: tInk),
                        ],
                      ),
                    ),
                    // لون شريط كل جلسة (تيل، بنفسجي، أصفر) زي التصميم
                    for (final (i, s) in todaySessions.indexed)
                      _SessionRow(s, open: open, color: const [tTeal, tPurple, AppColors.warning][i % 3]),
                    TextButton(
                      onPressed: () => go(2),
                      child: const ArrowLink('عرض الجدول كاملاً',
                          style: TextStyle(fontWeight: FontWeight.w700, color: tInk)),
                    ),
                  ],
                ),
              ),
              if (pending.isNotEmpty)
                TCard(
                  child: Column(
                    children: [
                      tSection('طلبات حجز جديدة',
                          trailing: TChip('${pending.length} جديد', fg: Colors.white, bg: tPurple)),
                      for (final r in pending)
                        Row(
                          children: [
                            TAvatar(r.child.name, photo: r.child.photo, radius: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${r.child.name} · ${yearsLabel(r.child.age)}',
                                      style: const TextStyle(fontWeight: FontWeight.w700, color: tInk)),
                                  Text('من سارة حسن · ${timeAgo(r.sentAt)}',
                                      style: const TextStyle(fontSize: 12, color: tMuted)),
                                ],
                              ),
                            ),
                            tButton('مراجعة',
                                () => open(TherapistRequestReviewScreen(request: r, therapist: therapist)),
                                height: 42),
                          ],
                        ),
                    ],
                  ),
                ),
              if (flags.isNotEmpty)
                TCard(
                  child: Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            Text('تحتاج إلى متابعة',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tInk)),
                            SizedBox(width: 8),
                            Icon(Icons.warning_amber_rounded, size: 22, color: AppColors.error),
                          ],
                        ),
                      ),
                      for (final f in flags.take(3))
                        InkWell(
                          onTap: () => open(const TherapistNeedsAttentionScreen()),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              children: [
                                Icon(Icons.circle,
                                    size: 10,
                                    color: f.severity == 'high' ? AppColors.error : tTeal),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text('${f.child.split(' ').first}: ${f.title}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: tInk)),
                                ),
                                const Icon(Icons.chevron_right_rounded, color: tMuted),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              TCard(
                child: Column(
                  children: [
                    // صافي أرباح الشهر من دفتر الأخصائي (نفس رقم شاشة الأرباح)
                    ListenableBuilder(
                      listenable: Listenable.merge([payments, therapistLedger]),
                      builder: (context, _) {
                        final now = childModeClock();
                        final net = monthIncome(therapist, now.year, now.month);
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                children: [
                                  const Expanded(
                                    child: Text('هذا الشهر',
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: tInk)),
                                  ),
                                  Text('${arabicMonths[now.month - 1]} ${now.year}',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: tInk)),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                _month(money(net), 'الأرباح', extra: '+${therapistMonth.change}%'),
                                const SizedBox(width: 10),
                                _month('${therapistMonth.completed}', 'جلسة مكتملة'),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      );

  Widget _month(String big, String label, {String? extra}) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.primaryLightActive, borderRadius: BorderRadius.circular(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  // الرقم بيصغر لحاله إذا ما وسع (مثلاً $156.75 + النسبة على جوال ضيق)
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(big, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: tInk)),
                    ),
                  ),
                  if (extra != null) ...[
                    const SizedBox(width: 6),
                    Text(extra, style: const TextStyle(fontSize: 12, color: tPurple)),
                  ],
                ],
              ),
              Text(label, style: const TextStyle(fontSize: 12, color: tInk)),
            ],
          ),
        ),
      );
}

class _SessionRow extends StatelessWidget {
  const _SessionRow(this.s, {required this.open, this.color = tTeal});
  final TherapistSession s;
  final ValueChanged<Widget> open;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = _childNamed(s.child);
    return InkWell(
      onTap: c == null ? null : () => open(TherapistChildFileScreen(child: c)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Container(width: 4, height: 40, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${s.time}  •  ${s.child}',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: tInk)),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(s.kind, style: const TextStyle(fontSize: 12, color: tMuted)),
                      const SizedBox(width: 8),
                      TChip(s.confirmed ? 'مؤكدة' : 'قيد الانتظار',
                          fg: s.confirmed ? AppColors.successDark : AppColors.warningDarkHover,
                          bg: s.confirmed ? AppColors.successLight : AppColors.warningLight),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: tMuted),
          ],
        ),
      ),
    );
  }
}

// ===================================================================
// Children
// ===================================================================

class _Children extends StatefulWidget {
  const _Children({required this.therapist, required this.open});
  final Therapist therapist;
  final ValueChanged<Widget> open;

  @override
  State<_Children> createState() => _ChildrenState();
}

class _ChildrenState extends State<_Children> {
  String _query = '';
  int _filter = 0; // 0 الكل، 1 يحتاج انتباه، 2 جديد

  bool _matches(String child, String guardian) {
    final q = _query.trim().toLowerCase();
    return q.isEmpty || child.toLowerCase().contains(q) || guardian.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([linkRequests, therapistChildren]),
        builder: (context, _) {
          final all = therapistChildren.value;
          final pending = requestsFor(widget.therapist, LinkStatus.pending);
          final attention = all.where((c) => c.needsAttention || c.inactiveDays > 0).toList();
          final children = switch (_filter) {
            1 => attention,
            2 => <TherapistChild>[],
            _ => all,
          }.where((c) => _matches(c.name, c.guardian)).toList();
          final requests =
              _filter == 1 ? <LinkRequest>[] : pending.where((r) => _matches(r.child.name, 'سارة حسن')).toList();
          // (النص، نقطة اللون) زي التصميم
          final chips = <(String, Color?)>[
            ('الكل (${all.length + pending.length})', null),
            ('يحتاجون إلى متابعة (${attention.length})', AppColors.error),
            ('جدد (${pending.length})', tPurple),
          ];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              const Center(
                child: Text('أطفالي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: tInk)),
              ),
              const SizedBox(height: 14),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم الطفل أو ولي الأمر',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.primaryLightActive)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.primaryLightActive)),
                ),
              ),
              const SizedBox(height: 12),
              // Figma Therapist 12: Chip من الديزاين سيستم (مساحة اللمس 48)
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (var i = 0; i < chips.length; i++)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: AbberChip(chips[i].$1,
                            dot: chips[i].$2,
                            selected: _filter == i,
                            onTap: () => setState(() => _filter = i)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (final c in children) _childCard(c),
              for (final r in requests) _requestCard(r),
              if (children.isEmpty && requests.isEmpty)
                therapistChildren.value.isEmpty && requestsFor(widget.therapist, LinkStatus.pending).isEmpty
                    // Therapist 12.1 أطفالي (فارغ)
                    ? const Padding(
                        padding: EdgeInsets.only(top: 60),
                        child: EmptyState(
                          icon: Icons.people_outline_rounded,
                          title: 'لا يوجد أطفال بعد',
                          text: 'يظهر الأطفال هنا بعد قبولك لأول حجز وتأكيد الدفعة.',
                        ),
                      )
                    : const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('لا توجد نتائج مطابقة', textAlign: TextAlign.center, style: TextStyle(color: tMuted)),
                      ),
            ],
          );
        },
      );

  Widget _childCard(TherapistChild c) => TCard(
        onTap: () => widget.open(TherapistChildFileScreen(child: c)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TAvatar(c.name, photo: c.photo, radius: 26, dot: childDot(c)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: tInk)),
                      Text('${yearsLabel(c.age)} · ${c.level}', style: const TextStyle(fontSize: 13, color: tMuted)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: tMuted),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (c.mood case final m?) moodChip(m) else const TChip('— لم يُسجَّل', fg: tInk, bg: AppColors.neutralLight),
                if (c.needsAttention)
                  const TChip('يحتاج إلى متابعة !', fg: AppColors.errorDark, bg: AppColors.errorLight),
                if (!c.planActive)
                  const TChip('بانتظار الدفع', fg: AppColors.warningDark, bg: AppColors.warningLightHover),
                if (c.inactiveDays > 0)
                  TChip('غائب منذ ${c.inactiveDays} أيام',
                      fg: tInk, bg: AppColors.neutralLight, icon: Icons.warning_amber_rounded),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text('آخر نشاط ${c.lastActive.replaceFirst('قبل ', 'منذ ')}',
                      style: const TextStyle(fontSize: 12, color: tMuted)),
                ),
                Icon(c.nextSession == null ? Icons.calendar_today_outlined : Icons.videocam_outlined,
                    size: 18, color: tInk),
                const SizedBox(width: 4),
                Text(c.nextSession == null ? 'لا توجد جلسة محجوزة' : 'الجلسة القادمة: ${c.nextSession}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tInk)),
              ],
            ),
          ],
        ),
      );

  Widget _requestCard(LinkRequest r) => TCard(
        onTap: () => widget.open(TherapistRequestReviewScreen(request: r, therapist: widget.therapist)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TAvatar(r.child.name, photo: r.child.photo, radius: 26, dot: tTeal),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.child.name,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: tInk)),
                      Text('${yearsLabel(r.child.age)} · ${r.child.level ?? 'مبتدئ'}',
                          style: const TextStyle(fontSize: 13, color: tMuted)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: tMuted),
              ],
            ),
            const SizedBox(height: 10),
            const Wrap(
              spacing: 6,
              children: [
                TChip('جديد', fg: Colors.white, bg: tTeal),
                TChip('من سارة حسن (الأم)', fg: tInk, bg: AppColors.primaryLight),
              ],
            ),
            const SizedBox(height: 10),
            const Row(
              children: [
                Expanded(child: Text('بانتظار مراجعتك', style: TextStyle(fontSize: 12, color: tMuted))),
                Icon(Icons.fact_check_outlined, size: 18, color: tInk),
                SizedBox(width: 4),
                Text('مراجعة الطلب', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: tInk)),
              ],
            ),
          ],
        ),
      );
}

// ===================================================================
// Messages
// ===================================================================

/// الرسائل (Therapist 22): شاشة بتنفتح من أيقونة الرسائل بالرئيسية (مش تاب)
class TherapistMessagesScreen extends StatelessWidget {
  const TherapistMessagesScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: tBg,
        body: SafeArea(
          child: _Messages(
            open: (w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w)),
            onBack: () => Navigator.maybePop(context),
          ),
        ),
      );
}

class _Messages extends StatefulWidget {
  const _Messages({required this.open, this.onBack});
  final ValueChanged<Widget> open;
  final VoidCallback? onBack;

  @override
  State<_Messages> createState() => _MessagesState();
}

/// فلتر الرسائل (Therapist 22): الكل / الأهل / الأطفال 10–16
enum _ChatFilter { all, guardians, children }

class _MessagesState extends State<_Messages> {
  _ChatFilter _filter = _ChatFilter.all;
  final Set<String> _read = {};

  int _unread(TherapistChat c) => _read.contains(c.name) ? 0 : c.unread;

  // عائلة جديدة انربطت (حجز تأكد) ← محادثتها بتنضاف لحالها
  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    therapistChildren.addListener(_changed);
  }

  @override
  void dispose() {
    therapistChildren.removeListener(_changed);
    super.dispose();
  }

  bool _matches(TherapistChat c, _ChatFilter f) => switch (f) {
        _ChatFilter.all => true,
        _ChatFilter.guardians => c.guardian,
        _ChatFilter.children => !c.guardian,
      };

  @override
  Widget build(BuildContext context) {
    final chats = therapistChatList();
    final list = chats.where((c) => _matches(c, _filter)).toList();
    int count(_ChatFilter f) => chats.where((c) => _matches(c, f)).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      children: [
        SizedBox(
          height: 40,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Text('الرسائل', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: tInk)),
              if (widget.onBack != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: IconButton(
                    tooltip: 'رجوع',
                    onPressed: widget.onBack,
                    icon: const Icon(Icons.arrow_back_ios_new, size: AppSpacing.icon, color: tInk),
                  ),
                ),
              // ما في "رسالة جديدة": المحادثة بتنضاف لحالها أول ما يتأكد الحجز
            ],
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _tag('الكل (${count(_ChatFilter.all)})', _ChatFilter.all),
            _tag('الأهل (${count(_ChatFilter.guardians)})', _ChatFilter.guardians),
            _tag('الأطفال 10–16 (${count(_ChatFilter.children)})', _ChatFilter.children),
          ],
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          // Therapist 22.2 الرسائل (فارغ)
          const Padding(
            padding: EdgeInsets.only(top: 80),
            child: EmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'لا توجد رسائل بعد',
              text: 'تظهر هنا محادثاتك مع العائلات بعد تأكيد دفعاتهم.',
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.neutralLight),
              boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 1, offset: Offset(0, 1))],
            ),
            child: Column(
              children: [
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: AppColors.neutralLight),
                  _row(list[i], i),
                ],
              ],
            ),
          ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.neutralLight),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.verified_user_outlined, size: 20, color: tTeal),
              SizedBox(width: 8),
              Expanded(
                child: Text('مع الأطفال: ملاحظات قصيرة تختفي بعد 24 ساعة (3 للطفل كل 24 ساعة)، ويستطيع وليّ الأمر الاطّلاع عليها.',
                    style: TextStyle(fontSize: 13, height: 1.4, color: AppColors.neutralDarkActive)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tag(String text, _ChatFilter f) {
    final on = _filter == f;
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        onTap: () => setState(() => _filter = f),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: on ? AppColors.primaryLight : AppColors.neutralLight,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(text,
              style: TextStyle(
                  fontSize: 11, height: 1.6, fontWeight: FontWeight.w700, color: on ? tTealDark : AppColors.neutralDarkActive)),
        ),
      ),
    );
  }

  /// لون دائرة الحرف الأول (تيل للأهل، بنفسجي للأطفال، وأخضر بالتناوب)
  (Color, Color) _avatarColors(TherapistChat c, int i) => !c.guardian
      ? (AppColors.secondaryLight, tPurple)
      // ترتيب الأهل نفسه بكل الفلاتر: أول وحدة تيل، الجاية أخضر…
      : therapistChatList().where((x) => x.guardian).toList().indexOf(c).isEven
          ? (AppColors.primaryLight, tTeal)
          : (AppColors.successLight, AppColors.success);

  Widget _row(TherapistChat c, int i) {
    final unread = _unread(c);
    final (bg, fg) = _avatarColors(c, i);
    return InkWell(
      onTap: () {
        setState(() => _read.add(c.name));
        widget.open(TherapistChatScreen(name: c.name));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: bg,
              child: Text(c.name.characters.first,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: fg)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.name, style: const TextStyle(fontSize: 15, height: 1.6, fontWeight: FontWeight.w700, color: tInk)),
                  Text(c.about, style: const TextStyle(fontSize: 11, height: 1.5, color: tTeal)),
                  const SizedBox(height: 2),
                  Text(c.last,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: unread > 0 ? tInk : tMuted,
                          fontWeight: unread > 0 ? FontWeight.w600 : FontWeight.w400)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(c.time, style: const TextStyle(fontSize: 11, color: tMuted)),
                const SizedBox(height: 4),
                if (unread > 0)
                  Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: tTeal, borderRadius: BorderRadius.circular(10)),
                    child: Text('$unread',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

}

