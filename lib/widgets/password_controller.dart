import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;

// ===================================================================
// خانة كلمة السر اللي بتقبل عربي وإنجليزي وأرقام
//
// obscureText بيخلّي أندرويد يطلب كيبورد "كلمة سر"، وكتير كيبوردات (سامسونج،
// وأحيانًا Gboard) بتقلب لإنجليزي إجباري. فبنخلّي الخانة نص عادي، والكونترولر
// هون بيرسم الحروف نقاط (•). والاقتراحات والتعلّم من الكتابة والنسخ مطفيين.
// ===================================================================

class PasswordController extends TextEditingController {
  PasswordController({super.text});

  /// مخفية؟ (زر العين بيقلبها)
  bool obscure = true;

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    if (!obscure) return super.buildTextSpan(context: context, style: style, withComposing: withComposing);
    // نفس عدد الوحدات عشان المؤشر والتحديد يضلّوا بمكانهم
    return TextSpan(text: '•' * text.length, style: style);
  }
}

/// TextField لكلمة السر: كيبورد عادي (عربي وإنجليزي وأرقام)، والحروف نقاط
/// لما [obscure]. بديل TextField(obscureText: ...) بكل الشاشات.
class PasswordTextField extends StatelessWidget {
  const PasswordTextField({
    super.key,
    required this.controller,
    required this.obscure,
    this.decoration = const InputDecoration(),
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.autofocus = false,
    this.style,
    this.autofillHints,
  });

  final PasswordController controller;
  final bool obscure;
  final InputDecoration decoration;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final bool autofocus;
  final TextStyle? style;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    controller.obscure = obscure;
    return TextField(
      controller: controller,
      // إنجليزي بس: كيبورد كلمة سر (إنجليزي) واتجاه من اليسار
      keyboardType: TextInputType.visiblePassword,
      inputFormatters: [englishOnly],
      textDirection: TextDirection.ltr,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      enableInteractiveSelection: !obscure,
      textInputAction: textInputAction,
      autofocus: autofocus,
      autofillHints: autofillHints,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: style,
      decoration: decoration,
    );
  }
}

/// شروط كلمة السر الجديدة (زي التصميم): 8 أحرف، حرف كبير، حرف صغير، رقم — إنجليزي
class PasswordRules {
  const PasswordRules(this.password);
  final String password;

  bool get length => password.length >= 8;

  /// حرف إنجليزي كبير واحد على الأقل
  bool get upper => password.contains(RegExp(r'[A-Z]'));

  /// حرف إنجليزي صغير واحد على الأقل
  bool get lower => password.contains(RegExp(r'[a-z]'));

  /// رقم واحد على الأقل
  bool get digit => password.contains(RegExp(r'[0-9]'));

  bool get ok => length && upper && lower && digit;
}

/// خانات الدخول (الإيميل وكلمة السر): إنجليزي بس (حروف وأرقام ورموز ASCII)
final englishOnly = FilteringTextInputFormatter.allow(RegExp(r'[\x21-\x7E]'));
