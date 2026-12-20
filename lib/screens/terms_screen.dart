import 'package:flutter/material.dart';
import '../widgets/abber_button.dart';
import '../theme/app_colors.dart';
import '../widgets/screen_header.dart';

const _teal = AppColors.primary;
const _boxBg = AppColors.primaryLight;
const _ink = AppColors.textDark;

// الشروط والخصوصية: ثلاث أقسام مرتبة (الخدمة، الدفع، الخصوصية). كل بند عنوان ونقاط.
// لازم تضل مطابقة لطريقة عمل التطبيق (الدفع المباشر للأخصائي، Firestore، بصمة الوجه على الجهاز).
const _terms = [
  ('قبول الشروط', [
    'باستخدامك تطبيق عبّر أو إنشاء حساب فيه، فإنك توافق على هذه الشروط وعلى سياسة الخصوصية.',
    'إذا كنت لا توافق على أي بند، يرجى عدم استخدام التطبيق.',
  ]),
  ('عن الخدمة', [
    'عبّر منصة تربط أولياء أمور الأطفال الصم وضعاف السمع بأخصائيين، وتقدّم دروسًا في لغة الإشارة وأدوات لمتابعة المشاعر.',
    'عبّر ليس خدمة طبية أو طارئة، ولا يغني عن التشخيص المهني. في حالات الطوارئ اتصل بخدمات الطوارئ المحلية.',
    'الأخصائيون مسؤولون عن جلساتهم وتقاريرهم المهنية.',
  ]),
  ('الحساب وأمانه', [
    'حساب وليّ الأمر لشخص بالغ (18 عامًا فأكثر) هو الوالد أو الوصي القانوني.',
    'يستخدم الطفل التطبيق من وضع الطفل فقط، بإشراف وليّ الأمر.',
    'أنت مسؤول عن سرية كلمة المرور والرمز السري لوضع الطفل، وعن كل نشاط يتم من حسابك.',
  ]),
  ('الاستخدام المقبول', [
    'التواصل مع الأخصائي يتم داخل التطبيق فقط، ولا يُسمح بمشاركة أرقام الهواتف أو وسائل تواصل خارجية.',
    'يُمنع نشر محتوى مسيء أو انتحال شخصية أحد أو محاولة الوصول إلى حسابات الآخرين.',
  ]),
  ('إيقاف الحساب', [
    'قد نوقف أي حساب يخالف هذه الشروط أو يعرّض سلامة طفل للخطر.',
    'يمكنك حذف حسابك في أي وقت من الإعدادات.',
  ]),
  ('تعديل الشروط', [
    'قد نحدّث هذه الشروط، وسنُعلمك داخل التطبيق قبل أي تغيير مهم. أحدث نسخة متاحة دائمًا في الإعدادات.',
  ]),
];

const _payments = [
  ('كيف يتم الدفع', [
    'يدفع وليّ الأمر للأخصائي مباشرة عبر جوال باي أو حساب بنكي أو محفظة إلكترونية، ولا يستلم عبّر أي مبالغ من أولياء الأمور.',
    'تظهر بيانات حساب الأخصائي لوليّ الأمر فقط بعد أن يقبل الأخصائي طلب الحجز.',
    'لا يطلب عبّر بيانات بطاقتك البنكية ولا يخزّنها.',
  ]),
  ('مهلة الدفع والإيصال', [
    'بعد قبول الحجز، لديك 24 ساعة لتحويل المبلغ ورفع صورة إيصال التحويل، وإلا يُلغى الحجز ويعود الموعد متاحًا.',
    'يُرسل الإيصال إلى الأخصائي فقط، ويُستخدم لتأكيد الدفعة.',
  ]),
  ('تأكيد الدفعة', [
    'يتأكد الحجز ويُفتح التواصل بعد أن يؤكد الأخصائي استلام المبلغ.',
    'إذا أبلغ الأخصائي أن المبلغ لم يصل، تأكد من الرقم والمبلغ وأعد إرسال الإيصال، ويبقى موعدك محجوزًا 24 ساعة إضافية. إن استمرت المشكلة تواصل مع دعم عبّر.',
  ]),
  ('الخطة الشهرية والجلسات', [
    'الخطة الشهرية تشمل عدد الجلسات الذي حدّده الأخصائي، والمراسلة الآمنة، والتقارير الأسبوعية، وتبقى فعّالة لمدة شهر من تأكيد الدفعة.',
    'يمكن تغيير موعد الجلسة أو إلغاؤه مجانًا حتى 12 ساعة قبل بدئها، وتعود الجلسة إلى رصيد الخطة.',
    'تتجدّد الخطة بدفع الشهر الجديد، وإذا انتهت دون تجديد يتوقف حجز الجلسات الجديدة.',
  ]),
  ('الاسترجاع والخلافات', [
    'لأن الدفع يتم مباشرة للأخصائي، تُطلب أي استعادة للمبلغ من الأخصائي. يساعد دعم عبّر في حل الخلافات بين الطرفين.',
  ]),
  ('رسوم الأخصائيين', [
    'الانضمام للأخصائيين مجاني أول 6 أشهر، وبعدها يدفع الأخصائي لعبّر 15% من الدفعات التي أكّد استلامها كل شهر.',
    'إذا تأخر الأخصائي عن دفع الرسوم، يُخفى ملفه من البحث، وتستمر جلساته الحالية مع العائلات.',
  ]),
];

const _privacy = [
  ('البيانات التي نجمعها', [
    'بيانات وليّ الأمر: الاسم والبريد الإلكتروني.',
    'ملف الطفل: الاسم والعمر والصف وطريقة التواصل ومستواه في لغة الإشارة.',
    'تقدّم الطفل في الدروس وتسجيل مشاعره اليومي، والرسائل مع الأخصائي، والتقارير، وإيصالات الدفع.',
  ]),
  ('بصمة الوجه والكاميرا', [
    'بصمة وجه الطفل لفتح وضع الطفل تُحفظ على جهازك فقط ولا تُرفع إلى أي خادم.',
    'الكاميرا في الدروس تتعرّف على حركة اليد على الجهاز نفسه، ولا يُسجَّل أو يُرسل أي فيديو.',
  ]),
  ('من يرى بيانات طفلك', [
    'أنت فقط، والأخصائي المرتبط بطفلك بعد تأكيد الدفعة، وفقط إذا سمحت بمشاركة التقارير.',
    'يمكنك تغيير أذونات المشاركة في أي وقت من إعدادات الطفل.',
    'لا نبيع البيانات الشخصية، ولا نعرض إعلانات للأطفال، ولا نستخدم بيانات الطفل للتسويق.',
  ]),
  ('أين تُحفظ البيانات', [
    'تُحفظ البيانات على خوادم Google Firebase باتصالات مشفّرة، وبقواعد وصول تسمح لكل حساب برؤية ما يخصّه فقط.',
  ]),
  ('الإشعارات', [
    'نرسل إشعارات عن الحجوزات والدفعات والرسائل وتذكيرات الجلسات، ويمكنك إيقافها من إعدادات الجهاز.',
  ]),
  ('حقوقك وحذف الحساب', [
    'يمكنك عرض بياناتك وبيانات طفلك وتعديلها في أي وقت.',
    'عند حذف الحساب تُحذف بياناتك وبيانات أطفالك وتقدّمهم وإشعاراتك.',
    'لأي سؤال عن الخصوصية، تواصل مع دعم عبّر من داخل التطبيق.',
  ]),
];

/// شاشة الشروط والخصوصية
/// [requireAccept] = true  ← بتطلع الموافقة تحت وبترجع true لما يوافق
/// [requireAccept] = false ← للقراءة بس (من Settings)
class TermsScreen extends StatefulWidget {
  const TermsScreen({super.key, this.requireAccept = true});
  final bool requireAccept;

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  bool _agreed = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      // العنوان بالنص وعلى بعد 66 من أعلى الشاشة (ScreenHeader بدل AppBar)
      body: Column(
        children: [
          ScreenHeader(
            title: 'الشروط والأحكام',
            showBack: true,
            onBack: () => Navigator.pop(context, false),
            titleStyle: const TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700, color: _ink),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen, 4, AppSpacing.screen, 24),
              children: const [
                _Heading('شروط الخدمة', Icons.description_outlined),
                _Box(items: _terms),
                SizedBox(height: 18),
                _Heading('الدفع والاشتراكات', Icons.account_balance_wallet_outlined),
                _Box(items: _payments),
                SizedBox(height: 18),
                _Heading('سياسة الخصوصية', Icons.shield_outlined),
                _Box(items: _privacy),
                SizedBox(height: 12),
                Center(
                  child: Text('آخر تحديث: تشرين الثاني 2026',
                      style: TextStyle(fontSize: 12, color: AppColors.neutralDark)),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: widget.requireAccept ? _acceptBar() : null,
    );
  }

  Widget _acceptBar() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.neutralLightActive)),
      ),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen, 14, AppSpacing.screen, 12),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _agreed = !_agreed),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: _agreed ? _teal : AppColors.surface,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: _teal, width: 2),
                    ),
                    // علامة صغيرة جوّا مربع 26 (استثناء من مقاس 24)
                    child: _agreed
                        ? const Icon(Icons.check, size: 18, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('قرأتُ شروط الخدمة وسياسة الخصوصية وأوافق عليهما.',
                        style: TextStyle(fontSize: 13, color: _ink)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Figma 10: Large 56، وقبل الموافقة بحالة Disabled
            AbberButton('موافقة ومتابعة',
                onTap: _agreed ? () => Navigator.pop(context, true) : null),
          ],
        ),
      ),
    );
  }
}

/// عنوان القسم مع أيقونة
class _Heading extends StatelessWidget {
  const _Heading(this.text, this.icon);
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(bottom: 10, start: 2),
        child: Row(
          children: [
            Icon(icon, size: 22, color: _teal),
            const SizedBox(width: 8),
            Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _ink)),
          ],
        ),
      );
}

/// صندوق البنود: "1. العنوان" وتحته نقاط
class _Box extends StatelessWidget {
  const _Box({required this.items});
  final List<(String, List<String>)> items;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _boxBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _teal),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              Text('${i + 1}. ${items[i].$1}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _ink)),
              const SizedBox(height: 4),
              for (final point in items[i].$2)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 4, bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: CircleAvatar(radius: 2.5, backgroundColor: _teal),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(point, style: const TextStyle(fontSize: 14, height: 1.5, color: _ink)),
                      ),
                    ],
                  ),
                ),
              if (i != items.length - 1)
                const Divider(height: 20, color: AppColors.primaryLightActive),
            ],
          ],
        ),
      );
}
