import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/empty_state.dart';

// ===================================================================
// حالة الاتصال (Figma: 50 Offline – No Connection · Therapist 27 – بدون اتصال)
// بنفحص كل 20 ثانية (ولما التطبيق يرجع للواجهة) إذا في إنترنت فعلًا،
// مش بس شبكة: DNS لخوادم Firebase. البيانات المحفوظة بتضل محفوظة.
// ===================================================================

final isOnline = ValueNotifier<bool>(true);

Timer? _timer;
_Lifecycle? _observer;

/// الاختبارات ما بتشغّل الفحص (ما في شبكة، والمؤقّت بيضل معلّق)
bool get _underTest => Platform.environment.containsKey('FLUTTER_TEST');

Future<bool> checkConnection() async {
  try {
    final r = await InternetAddress.lookup('firestore.googleapis.com').timeout(const Duration(seconds: 5));
    isOnline.value = r.isNotEmpty && r.first.rawAddress.isNotEmpty;
  } on Object {
    isOnline.value = false;
  }
  return isOnline.value;
}

/// بيبلّش المراقبة (مرة وحدة من main)
void startConnectivityWatch() {
  if (_underTest || _timer != null) return;
  checkConnection();
  _timer = Timer.periodic(const Duration(seconds: 20), (_) => checkConnection());
  _observer = _Lifecycle();
  WidgetsBinding.instance.addObserver(_observer!);
}

class _Lifecycle with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) checkConnection();
  }
}

/// بيعرض [child]، وإذا ما في إنترنت بيعرض شاشة «لا يوجد اتصال» مكانه
/// (البار التحتاني والهيدر بيضلوا زي ما هم).
class OfflineGate extends StatelessWidget {
  const OfflineGate({super.key, required this.child, this.therapist = false});
  final Widget child;

  /// تطبيق الأخصائي (Therapist 27): نص التقارير غير المرسلة
  final bool therapist;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: isOnline,
        builder: (context, online, _) => online ? child : OfflineView(therapist: therapist),
      );
}

class OfflineView extends StatefulWidget {
  const OfflineView({super.key, this.therapist = false});
  final bool therapist;

  @override
  State<OfflineView> createState() => _OfflineViewState();
}

class _OfflineViewState extends State<OfflineView> {
  bool _busy = false;

  Future<void> _retry() async {
    setState(() => _busy = true);
    final ok = await checkConnection();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(content: Text('ما زال الاتصال غير متاح')));
    }
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: AppColors.background,
        child: SafeArea(
          child: EmptyState(
            key: const ValueKey('offline'),
            icon: Icons.wifi_off_rounded,
            title: 'لا يوجد اتصال بالإنترنت',
            text: widget.therapist
                ? 'تحقّق من اتصالك ثم حاول مرة أخرى. تقاريرك غير المرسلة محفوظة على جهازك.'
                : 'تحقّق من اتصالك ثم حاول مرة أخرى. بياناتك محفوظة ولن تضيع.',
            action: _busy ? '...' : 'إعادة المحاولة',
            onAction: _busy ? null : _retry,
          ),
        ),
      );
}
