import 'package:flutter/material.dart';

import '../../models/child_progress.dart';
import '../../theme/app_colors.dart';
import 'kid_widgets.dart';

// ===================================================================
// عرض محطة من الرحلة حسب مرحلتها: حرف، عيّنة لون، رقم، أو جملة
// ===================================================================

/// اسم فيديو الإشارة بالـ assets (الحروف: `letter_ID`، والباقي: `ID`)
String signKey(SignLetter l) => l.unit == JourneyUnit.letters ? 'letter_${l.id}' : l.id;

/// فيديو إشارة كلمة من جملة
String wordSignKey(String word) => 'word_$word';

/// سؤال الاختبار حسب المرحلة
String quizQuestion(JourneyUnit u) => switch (u) {
      JourneyUnit.letters => 'ما الحرف الذي تمثّله هذه الإشارة؟',
      JourneyUnit.colors => 'ما اللون الذي تمثّله هذه الإشارة؟',
      JourneyUnit.numbers => 'ما الرقم الذي تمثّله هذه الإشارة؟',
      JourneyUnit.sentences => 'ما الجملة التي تمثّلها هذه الإشارات؟',
    };

/// محطات من نفس المرحلة (للخيارات الغلط بالاختبار)
List<int> sameUnit(int index) {
  final u = journeyItems[index].unit;
  return [for (var i = 0; i < journeyItems.length; i++) if (i != index && journeyItems[i].unit == u) i];
}

/// شكل المحطة: [size] = حجم الحرف الأساسي
class SignItemFace extends StatelessWidget {
  const SignItemFace(this.item, {super.key, this.size = 44, this.color = kidTitle});
  final SignLetter item;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => switch (item.unit) {
        JourneyUnit.colors => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: size * 0.9,
                height: size * 0.9,
                decoration: BoxDecoration(
                  color: Color(item.color),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.neutralLightActive, width: 2),
                ),
              ),
              SizedBox(height: size * 0.08),
              Text(item.name,
                  style: TextStyle(fontSize: size * 0.32, fontWeight: FontWeight.w800, color: color)),
            ],
          ),
        JourneyUnit.sentences => Text(item.char,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: size * 0.42, height: 1.3, fontWeight: FontWeight.w900, color: color)),
        _ => Text(item.char, style: TextStyle(fontSize: size, height: 1.2, fontWeight: FontWeight.w900, color: color)),
      };
}
