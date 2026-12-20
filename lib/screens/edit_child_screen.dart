import 'level_check_screens.dart';
import 'package:flutter/material.dart';
import '../models/care_plan_data.dart';
import '../models/guardian_course.dart' show schoolModuleFor;
import 'add_child_screens.dart' show childGrades;
import '../services/account_data.dart';
import '../theme/app_colors.dart';
import '../widgets/app_ui.dart';
import '../widgets/child_avatar.dart';
import '../widgets/photo.dart';
import 'child_switcher_sheet.dart';

/// تعديل ملف الطفل (الصورة، الاسم، العمر، الجنس، وقت التدريب) أو حذفه
class EditChildScreen extends StatefulWidget {
  const EditChildScreen({super.key, required this.child});
  final ChildProfile child;

  @override
  State<EditChildScreen> createState() => _EditChildScreenState();
}

class _EditChildScreenState extends State<EditChildScreen> {
  late final _name = TextEditingController(text: widget.child.name);
  late int _age = widget.child.age;
  late String? _gender = widget.child.gender;
  late int _minutes = widget.child.practiceMinutes ?? 10;
  late String? _photo = widget.child.photo;

  /// الصف (لما ينجح بيتغيّر، ومعه "دروس الصف" بقسم تعلّم)
  late String? _grade = childGrades.contains(widget.child.grade) ? widget.child.grade : null;
  String? _error;

  ChildProfile get _c => widget.child;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'يرجى إدخال اسم طفلك');
      return;
    }
    final taken = demoChildren.any(
        (c) => c.name != _c.name && c.name.toLowerCase() == name.toLowerCase());
    if (taken) {
      setState(() => _error = 'لديك طفل بهذا الاسم مسبقاً');
      return;
    }
    saveChildEdits(
      _c,
      _c.copyWith(
        name: name,
        age: _age,
        gender: _gender,
        photo: _photo,
        clearPhoto: _photo == null,
        practiceMinutes: _minutes,
        grade: _grade,
        clearGrade: _grade == null,
      ),
    );
    showAppSnack(context, 'تم تحديث ملف الطفل');
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final plan = subscriptionOf(_c);
    final ok = await confirmDialog(
      context,
      title: 'حذف ملف ${_c.firstName}؟',
      message: [
        'سيؤدي هذا إلى حذف تقدّم ${_c.firstName} في التعلّم وسجل مشاعره وإعدادات وضع الطفل من هذا الحساب.',
        if (plan != null) 'سيتم إلغاء الخطة الشهرية مع ${plan.therapist.name} وحذف الجلسات القادمة.',
        'لا يمكن التراجع عن ذلك.',
      ].join('\n\n'),
      confirm: 'حذف',
      destructive: true,
    );
    if (!ok || !mounted) return;
    deleteChild(_c);
    showAppSnack(context, 'تم حذف ملف ${_c.firstName}');
    Navigator.pop(context);
  }

  // Figma تعديل ملف الطفل: Segment من الديزاين سيستم
  Widget _choice(String label, bool on, VoidCallback onTap) =>
      Expanded(child: AbberSegment(label, selected: on, onTap: onTap));

  Widget _stepper() => Row(
        children: [
          IconButton.outlined(
            tooltip: 'أصغر',
            onPressed: _age > 1 ? () => setState(() => _age--) : null,
            icon: const Icon(Icons.remove),
          ),
          Expanded(
            child: Text('$_age سنوات',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
          IconButton.outlined(
            tooltip: 'أكبر',
            onPressed: _age < 17 ? () => setState(() => _age++) : null,
            icon: const Icon(Icons.add),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final methods = _c.methods.map(shortMethodLabel).join(', ');
    return AppPage(
      title: 'تعديل ملف الطفل',
      action: TextButton(
        onPressed: _save,
        child: const Text('حفظ', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      bottom: PrimaryButton('حفظ التغييرات', onTap: _save),
      children: [
        Center(
          child: Column(
            children: [
              GestureDetector(
                onTap: () async {
                  final p = await pickPhoto(context);
                  if (p != null) setState(() => _photo = p);
                },
                child: Stack(
                  children: [
                    ChildAvatar(radius: 46, name: _name.text, photo: _photo),
                    const Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 15,
                        backgroundColor: uiTeal,
                        child: Icon(Icons.photo_camera_outlined, size: 16, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              if (_photo != null)
                TextButton(
                  onPressed: () => setState(() => _photo = null),
                  child: const Text('إزالة الصورة', style: TextStyle(color: uiGrey)),
                ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionLabel('المعلومات الأساسية'),
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() => _error = null),
                decoration: InputDecoration(
                  labelText: 'اسم الطفل الكامل',
                  errorText: _error,
                  filled: true,
                  fillColor: AppColors.primaryLight,
                  border: AppInputBorders.idle(),
                  enabledBorder: AppInputBorders.idle(),
                  focusedBorder: AppInputBorders.focused(),
                ),
              ),
              const SizedBox(height: 16),
              const Text('العمر', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              _stepper(),
              const SizedBox(height: 16),
              const Text('الجنس', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              Row(
                children: [
                  _choice('بنت', _gender == 'بنت', () => setState(() => _gender = 'بنت')),
                  const SizedBox(width: 10),
                  _choice('ولد', _gender == 'ولد', () => setState(() => _gender = 'ولد')),
                ],
              ),
              const SizedBox(height: 16),
              const Text('الصف الدراسي', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                key: const ValueKey('edit-grade'),
                initialValue: _grade,
                isExpanded: true,
                hint: const Text('اختر الصف'),
                icon: const Icon(Icons.keyboard_arrow_down, color: uiTeal),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.primaryLight,
                  border: AppInputBorders.idle(),
                  enabledBorder: AppInputBorders.idle(),
                  focusedBorder: AppInputBorders.focused(),
                ),
                items: [for (final g in childGrades) DropdownMenuItem(value: g, child: Text(g))],
                onChanged: (v) => setState(() => _grade = v),
              ),
              if (schoolModuleFor(_grade) != null) ...[
                const SizedBox(height: 6),
                Text('ستظهر «دروس $_grade بلغة الإشارة» في قسم تعلّم.',
                    style: const TextStyle(fontSize: 12, color: uiGrey)),
              ],
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionLabel('التدريب اليومي'),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final m in [5, 10, 15]) ...[
                    if (m != 5) const SizedBox(width: 10),
                    _choice('$m دقيقة', _minutes == m, () => setState(() => _minutes = m)),
                  ],
                ],
              ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionLabel('التعلّم'),
              const SizedBox(height: 6),
              if (_c.program.isNotEmpty) KeyValueRow('التركيز', _c.program),
              if (_c.level != null) KeyValueRow('المستوى', _c.level!),
              KeyValueRow('مرحلة البداية', 'المرحلة ${_c.stage ?? 1}'),
              if (methods.isNotEmpty) KeyValueRow('التواصل', methods),
              const SizedBox(height: 6),
              const InfoNote('يمكن لأخصائيك تعديل مستوى التعلّم والمرحلة في أي وقت.'),
              const SizedBox(height: 12),
              // اختبار المستوى مرة تانية (النتيجة بتحدّث مرحلة البداية)
              SecondaryButton('إعادة تحديد المستوى',
                  icon: Icons.quiz_outlined,
                  onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => LevelCheckIntroScreen(child: _c, isNewChild: false)),
                      )),
            ],
          ),
        ),
        SecondaryButton('حذف ملف الطفل',
            onTap: _delete, icon: Icons.delete_outline, color: AppColors.errorDark),
      ],
    );
  }
}
