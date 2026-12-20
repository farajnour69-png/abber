import '../models/therapist.dart' show therapistByName;
import 'edit_child_screen.dart';
import '../widgets/child_avatar.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/no_child_state.dart';
import '../widgets/screen_header.dart';
import 'add_child_screens.dart';
import 'child_switcher_sheet.dart';
import 'main_shell.dart';

const _teal = AppColors.primary;
const _purple = AppColors.secondary;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;

/// قائمة الأطفال: بحث، اختيار طفل، وإضافة طفل جديد
class MyChildrenScreen extends StatefulWidget {
  const MyChildrenScreen({super.key});

  @override
  State<MyChildrenScreen> createState() => _MyChildrenScreenState();
}

class _MyChildrenScreenState extends State<MyChildrenScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    currentChildIndex.value = index;
    goToHomeTab(context);
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    // الرقم الأصلي لكل طفل محفوظ عشان الاختيار يضل صح بعد الفلترة
    final matches = [
      for (var i = 0; i < demoChildren.length; i++)
        if (q.isEmpty || demoChildren[i].name.toLowerCase().contains(q)) i,
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const ScreenHeader(
            title: 'أطفالي',
            subtitle: 'اختر طفلًا لعرض ملفه، أو للدخول إلى وضع الطفل.',
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen, 8, AppSpacing.screen, 24),
                children: [
                  // ما في أطفال لسا: بطاقة Add Child بدل البحث والقائمة
                  if (demoChildren.isEmpty)
                    const NoChildState(
                      title: 'لا يوجد أطفال بعد',
                      message:
                          'أضف طفلك الأول ليبدأ رحلة التعلّم.',
                    )
                  else ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AddChildBasicInfoScreen()),
                      ),
                      icon: const Icon(Icons.add,
                          size: AppSpacing.icon, color: _purple),
                      label: const Text('إضافة طفل',
                          style: TextStyle(
                              fontWeight: FontWeight.w600, color: _purple)),
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.secondaryLight,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 48,
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'ابحث عن طفل...',
                        hintStyle: const TextStyle(color: _grey, fontSize: 14),
                        prefixIcon: const Icon(Icons.search,
                            color: _teal, size: AppSpacing.icon),
                        filled: true,
                        fillColor: AppColors.primaryLight,
                        contentPadding: EdgeInsets.zero,
                        border: AppInputBorders.idle(color: _teal),
                        enabledBorder: AppInputBorders.idle(color: _teal),
                        focusedBorder: AppInputBorders.focused(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (matches.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Text('لا توجد نتائج',
                            style: TextStyle(color: _grey)),
                      ),
                    ),
                  for (final i in matches) ...[
                    _ChildCard(
                      child: demoChildren[i],
                      onTap: () => _select(i),
                      onEdit: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  EditChildScreen(child: demoChildren[i])),
                        );
                        if (mounted) setState(() {});
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({required this.child, required this.onTap, required this.onEdit});
  final ChildProfile child;
  final VoidCallback onTap, onEdit;

  @override
  Widget build(BuildContext context) {
    // الحالة: جلسة نشطة، بانتظار أخصائي، أو آخر نشاط
    final (status, bg, fg) = child.activeNow
        ? ('جلسة نشطة', AppColors.primaryLight, AppColors.primaryDark)
        : child.therapist == null
            ? ('بانتظار أخصائي', AppColors.warningLight, AppColors.warningDark)
            : (child.lastActive != null ? 'آخر نشاط ${child.lastActive}' : 'لم ينشط بعد', AppColors.neutralLight, _grey);
    final who = therapistByName(child.therapist)?.gender == 'ذكر' ? 'الأخصائي' : 'الأخصائية';

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primaryLightActive),
          ),
          child: Row(
            children: [
              ChildAvatar(radius: 26, name: child.name, photo: child.photo),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(child.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _ink)),
                    Text(child.therapist == null ? '${child.age} سنوات' : '${child.age} سنوات • $who: ${child.therapist}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: _grey)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(radius: 3, backgroundColor: fg),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(status,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'تعديل ${child.firstName}',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined,
                    size: 20, color: AppColors.secondary),
              ),
              const CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.neutralLight,
                child: Icon(Icons.chevron_right, size: AppSpacing.icon, color: _grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
