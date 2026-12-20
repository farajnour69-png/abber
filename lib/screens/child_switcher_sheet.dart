import '../demo.dart';
import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../services/children_store.dart';
import '../services/photo_storage.dart' show storagePathOf, storagePrefix;
import '../theme/app_colors.dart';
import '../widgets/child_avatar.dart';
import 'add_child_screens.dart';
import 'my_children_screen.dart';

const _teal = AppColors.primary;
const _tealDark = AppColors.primaryDark;
const _purple = AppColors.secondary;
const _ink = AppColors.textDark;
const _grey = AppColors.neutralDark;

class ChildProfile {
  const ChildProfile({
    this.id = '',
    required this.name,
    required this.age,
    required this.program,
    this.therapist,
    this.photo,
    this.gender,
    this.activeNow = false,
    this.lastActive,
    this.level,
    this.methods = const [],
    this.practiceMinutes,
    this.interests = const [],
    this.stage,
    this.grade,
    this.relationship,
  });

  /// معرّف ثابت (users/{uid}/children/{id}). ما بيتغيّر لو تغيّر الاسم.
  /// فاضي = لسا ما انحفظ ([addChild] بيعطيه واحد).
  final String id;

  final String name;
  final int age;
  final String program;
  final String? therapist; // null = لسا ما إله أخصائي
  final String? photo; // صورة من الـ assets (null = أول حرف من الاسم)

  /// 'بنت' / 'ولد' / null (بنستعمله للضمائر بس)
  final String? gender;

  /// عم يستعمل Child Mode هلأ؟
  final bool activeNow;

  /// "2 hours ago" / "yesterday" (null = لسا ما فات)
  final String? lastActive;

  // تفضيلات التعلّم (من خطوة Set Up Learning)
  final String? level;
  final List<String> methods;
  final int? practiceMinutes;
  final List<String> interests;

  /// مرحلة البداية بالتعلّم (1..8) من Level Check أو 'Start from the Beginning'
  final int? stage;

  /// الصف الدراسي (اختياري)
  final String? grade;

  /// صلة ولي الأمر بالطفل (الأم، الأب، ...) ← بتحدد الأذونات والإشعارات
  final String? relationship;

  ChildProfile copyWith({
    String? id,
    int? stage,
    String? therapist,
    String? name,
    int? age,
    String? gender,
    String? photo,
    bool clearPhoto = false,
    int? practiceMinutes,
    String? grade,
    bool clearGrade = false,
  }) =>
      ChildProfile(
        id: id ?? this.id,
        name: name ?? this.name,
        age: age ?? this.age,
        program: program,
        therapist: therapist ?? this.therapist,
        photo: clearPhoto ? null : photo ?? this.photo,
        gender: gender ?? this.gender,
        activeNow: activeNow,
        lastActive: lastActive,
        level: level,
        methods: methods,
        practiceMinutes: practiceMinutes ?? this.practiceMinutes,
        interests: interests,
        stage: stage ?? this.stage,
        grade: clearGrade ? null : grade ?? this.grade,
        relationship: relationship,
      );

  String get firstName => name.split(' ').first;

  /// للحفظ بـ Firestore. الصورة على Supabase ← photoPath (المسار بس). القديمة
  /// (data:) أو صور التطبيق (assets) ← photo. ملف على هالجوال ما بينكتب (بينرفع أول).
  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'age': age,
        'program': program,
        'therapist': therapist,
        'photo': photo != null && (photo!.startsWith('assets/') || photo!.startsWith('data:')) ? photo : null,
        'photoPath': storagePathOf(photo),
        'gender': gender,
        'level': level,
        'methods': methods,
        'practiceMinutes': practiceMinutes,
        'interests': interests,
        'stage': stage,
        'grade': grade,
        'relationship': relationship,
      };

  factory ChildProfile.fromMap(String id, Map<String, dynamic> d) => ChildProfile(
        id: id,
        name: d['name'] as String? ?? '',
        age: (d['age'] as num?)?.toInt() ?? 0,
        program: d['program'] as String? ?? '',
        therapist: d['therapist'] as String?,
        // Supabase أول، وإذا ما في: الصورة القديمة (data:) أو صورة التطبيق
        photo: d['photoPath'] is String ? '$storagePrefix${d['photoPath']}' : d['photo'] as String?,
        gender: d['gender'] as String?,
        level: d['level'] as String?,
        methods: [...?(d['methods'] as List?)?.whereType<String>()],
        practiceMinutes: (d['practiceMinutes'] as num?)?.toInt(),
        interests: [...?(d['interests'] as List?)?.whereType<String>()],
        stage: (d['stage'] as num?)?.toInt(),
        grade: d['grade'] as String?,
        relationship: d['relationship'] as String?,
      );

  /// she / he / they
  String get subject => switch (gender) {
        'بنت' => 'she',
        'ولد' => 'he',
        _ => 'they',
      };

  /// her / his / their
  String get possessive => switch (gender) {
        'بنت' => 'her',
        'ولد' => 'his',
        _ => 'their',
      };

  /// Her / His / Their
  String get possessiveCap =>
      possessive[0].toUpperCase() + possessive.substring(1);
}

/// اسم طريقة التواصل الأساسية بالتطبيق (طويل بالخيارات وقصير بالشارات)
/// لغة الإشارة المعتمدة بالتطبيق (الفلسطينية بس)
const liuLong = 'لغة الإشارة الفلسطينية';
const liuShort = 'لغة الإشارة الفلسطينية';

/// طريقة التواصل الأولى بإضافة طفل (من التصميم)
const pslLong = liuLong;

/// الطفل بيتواصل بلغة إشارة (أردنية أو فلسطينية)
bool usesSignLanguage(ChildProfile c) => c.methods.isEmpty || c.methods.contains(liuLong);

/// الاسم القصير لطريقة تواصل (للشارات)
String shortMethodLabel(String method) => method == liuLong ? liuShort : method;

/// أطفال وضع الـ Demo بس (Adam و Maya)
const sampleChildren = <ChildProfile>[
  ChildProfile(
    id: 'demo-adam',
    name: 'آدم حسن',
    age: 8,
    program: 'النطق والتعبير',
    therapist: 'د. ملك المسلاتي',
    photo: 'assets/images/adam.jpg',
    gender: 'ولد',
    activeNow: true,
    grade: 'الصف الثالث',
  ),
  ChildProfile(
    id: 'demo-maya',
    name: 'مايا حسن',
    age: 6,
    program: 'التعلّم المبكر',
    gender: 'بنت',
    lastActive: 'قبل ساعتين',
    grade: 'الروضة',
  ),
];

/// أطفال الحساب. حساب جديد بيبلّش فاضي (إلا بوضع الـ Demo)، وحساب حقيقي
/// بيتحمّلوا من Firestore ([loadAccountChildren]).
final List<ChildProfile> demoChildren = demoMode ? List.of(sampleChildren) : [];

/// مكان الطفل بالقائمة: بالمعرّف إذا إله، وإلا بالاسم
int indexOfChild(ChildProfile child) => child.id.isNotEmpty
    ? demoChildren.indexWhere((c) => c.id == child.id)
    : demoChildren.indexWhere((c) => c.name == child.name);

/// بيبدّل بيانات طفل موجود وبيرجّع النسخة الجديدة (وبتنحفظ بـ Firestore)
ChildProfile updateChild(ChildProfile updated) {
  final i = indexOfChild(updated);
  if (i >= 0) {
    // المعرّف ما بيضيع لو النسخة الجاية بدونه
    if (updated.id.isEmpty) updated = updated.copyWith(id: demoChildren[i].id);
    demoChildren[i] = updated;
    syncChild(updated);
  }
  childrenChanged.value++;
  return updated;
}

/// بيختار طفل (لو موجود)
void selectChild(ChildProfile child) {
  final i = indexOfChild(child);
  if (i >= 0) currentChildIndex.value = i;
}

/// بيضيف طفل جديد بمعرّف ثابت وبيختاره (وبينحفظ بـ Firestore)
ChildProfile addChild(ChildProfile child) {
  final c = child.id.isEmpty ? child.copyWith(id: newChildId()) : child;
  demoChildren.add(c);
  currentChildIndex.value = demoChildren.length - 1;
  childrenChanged.value++;
  syncChild(c, isNew: true);
  return c;
}

/// بيزيد كل ما تتغيّر قائمة الأطفال (إضافة/تعديل)
final childrenChanged = ValueNotifier<int>(0);

/// في أطفال بالحساب؟ (حساب جديد = لا، والشاشات بتعرض حالة فاضية)
bool get hasChildren => demoChildren.isNotEmpty;

/// الشاشات اللي بتعتمد على الطفل بتسمع هاد (تبديل الطفل أو تغيير القائمة)
final childrenListenable = Listenable.merge([currentChildIndex, childrenChanged]);
/// الطفل المختار حالياً (أي شاشة بتسمعه بتتحدّث لحالها)
final currentChildIndex = ValueNotifier<int>(0);

/// الطفل المختار حالياً
/// (لازم يكون في طفل واحد على الأقل: الشاشات بتفحص [hasChildren] قبل)
ChildProfile get currentChild =>
    demoChildren[currentChildIndex.value.clamp(0, demoChildren.length - 1)];

/// بتفتح النافذة. بترجع رقم الطفل اللي انختار، أو null إذا سكّرت.
Future<int?> showChildSwitcherSheet(
  BuildContext context, {
  List<ChildProfile>? children,
  VoidCallback? onManageProfiles,
  VoidCallback? onAddChild,
}) async {
  // كبستين سريعات على Switch ما بيفتحوا نافذتين
  if (!(ModalRoute.of(context)?.isCurrent ?? true)) return null;
  final picked = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceHigh,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => _ChildSwitcher(
      children: children ?? demoChildren,
      current: currentChildIndex.value,
      // افتراضياً: Manage ← شاشة My Children، و Add ← خطوة 1 من Add Child.
      // بنستعمل context الشاشة اللي تحت (النافذة بتكون تسكّرت)
      onManage: onManageProfiles ??
          () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const MyChildrenScreen())),
      onAdd: onAddChild ??
          () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const AddChildBasicInfoScreen())),
    ),
  );
  if (picked != null) currentChildIndex.value = picked;
  return picked;
}

class _ChildSwitcher extends StatelessWidget {
  const _ChildSwitcher({
    required this.children,
    required this.current,
    this.onManage,
    this.onAdd,
  });

  final List<ChildProfile> children;
  final int current;
  final VoidCallback? onManage, onAdd;

  void _soon(BuildContext context, String what) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text('$what قريباً')));

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 5,
            decoration: BoxDecoration(
              color: AppColors.neutralLightActive,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(
                AppSpacing.screen, 18, AppSpacing.screen, 14),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('أطفالي',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: _ink)),
                  SizedBox(height: 4),
                  Text('اختر طفلاً لعرض لوحته.',
                      style: TextStyle(fontSize: 14, color: _grey)),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.neutralLight),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen, 16, AppSpacing.screen, 16),
              itemCount: children.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _ChildTile(
                child: children[i],
                selected: i == current,
                colorIndex: i,
                onTap: () {
                  // كبستين سريعات ما بيسكّروا النافذة والشاشة اللي تحتها
                  if (ModalRoute.of(context)?.isCurrent ?? false) {
                    Navigator.pop(context, i);
                  }
                },
              ),
            ),
          ),
          const Divider(height: 1, color: AppColors.neutralLight),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(context);
              (onManage ?? () => _soon(context, 'إدارة الملفات'))();
            },
            icon: const Icon(Icons.settings_outlined,
                size: AppSpacing.icon, color: _purple),
            label: const Text('إدارة ملفات الأطفال',
                style: TextStyle(
                    color: _purple, fontWeight: FontWeight.w600)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen, 4, AppSpacing.screen, 14),
            child: AbberButton('إضافة طفل جديد',
                icon: Icons.add,
                onTap: () {
                  Navigator.pop(context);
                  (onAdd ?? () => _soon(context, 'إضافة طفل'))();
                }),
          ),
        ],
      ),
    );
  }
}

class _ChildTile extends StatelessWidget {
  const _ChildTile({
    required this.child,
    required this.selected,
    required this.colorIndex,
    required this.onTap,
  });

  final ChildProfile child;
  final bool selected;
  final int colorIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasTherapist = child.therapist != null;
    final avatarColor = colorIndex.isEven ? _teal : AppColors.secondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? _teal : AppColors.neutralLightActive,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // الصورة
            Stack(
              clipBehavior: Clip.none,
              children: [
                ChildAvatar(
                  radius: 26,
                  name: child.name,
                  photo: child.photo,
                  color: avatarColor,
                ),
                if (selected)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.surface, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            // المعلومات
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(child.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: _ink)),
                      ),
                      if (selected) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _teal,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('الحالي',
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(child.program.isEmpty ? '${child.age} سنوات' : '${child.age} سنوات • ${child.program}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: _grey)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        hasTherapist
                            ? Icons.medical_services_outlined
                            : Icons.sentiment_neutral_outlined,
                        size: 14,
                        color: hasTherapist
                            ? _tealDark
                            : AppColors.warningDark,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          hasTherapist ? child.therapist! : 'بانتظار أخصائي',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12,
                              color: hasTherapist ? _tealDark : _grey),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // يمين
            Icon(selected ? Icons.check_rounded : Icons.chevron_right, color: selected ? _tealDark : _grey),
          ],
        ),
      ),
    );
  }
}
