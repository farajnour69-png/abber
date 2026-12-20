// مقاطع إشارات بلغة الإشارة الفلسطينية من يوتيوب (بالمشغّل الرسمي، بدون تنزيل).
//
// المصدر المعتمد: قناة جمعية أطفالنا للصم (غزة)
// https://www.youtube.com/@atfalunasocietyfordeafchil9617
// سلسلة "دليل المتدرب للغة الإشارة". الفيديوهات ملكهم، فبنعرضها بالمشغّل الرسمي بس.
// TODO: إذن مكتوب من الجمعية ← بننزّل المقاطع لـ assets/videos/signs/<key>.mp4
// (المحلي دايماً بيغلب بـ SignVideoPlayer).
//
// لكل إشارة: رقم الفيديو + أول ثانية وآخر ثانية فيه. بلا قيمة = ما في مقطع لسا.
library;

/// مقطع من فيديو يوتيوب
typedef SignClip = ({String videoId, double start, double end});

/// رابط القناة (للإسناد بالتطبيق وبالشروط)
const atfalunaChannelUrl = 'https://www.youtube.com/@atfalunasocietyfordeafchil9617';
const atfalunaName = 'جمعية أطفالنا للصم';

/// مصدر تاني بلغة الإشارة الفلسطينية: قناة "Communication تواصل"
/// (الألوان، كلمات يومية، وكورسات ولي الأمر).
const tawasulChannelUrl = 'https://www.youtube.com/@Pce.9';
const tawasulName = 'قناة تواصل';

/// "حلقة التعارف - دليل المتدرب للغة الإشارة"
const atfalunaIntroVideo = 'bVfjeL1QXX0';

/// "الألوان" من قناة تواصل
const tawasulColorsVideo = '7QQDS03gDcs';

/// مقاطع الحروف والأرقام المعتمدة: قناة Hamod Tv لمحمد مشتهى، وبإذنه.
/// "تعليم الاحرف باللغة العربية بلغة الاشارة" و"تعليم الارقام من 0 الى 100 بالاشارة للصم"
const hamodChannelUrl = 'https://www.youtube.com/@hamodtv9776';
const hamodName = 'محمد مشتهى (Hamod Tv)';
const hamodLettersVideo = 'QRGuMSPSGi8';
const hamodNumbersVideo = '41w0tM97ax4';

// الأوقات متحقَّق منها على فريمات الفيديو الحقيقية (كل 0.1 ث):
// - الحروف: بطاقة الحرف بتطلع يسار الشاشة والمؤدّي بيعمل الإشارة ← من ظهور
//   البطاقة لاختفائها + 0.4 ث (الإيد بتتأخر شوي). 28 حرف بالترتيب.
// - الأرقام: الرقم بمربع رمادي يسار الشاشة ← وقت ظهور المربع.
// - الألوان والكلمات: اللون/الكلمة مكتوبة على الشاشة.

/// أوقات كل حرف (المفتاح نفسه id تبع SignLetter) من [hamodLettersVideo]
const Map<String, (String, double, double)> _letterClips = {
  'alif': (hamodLettersVideo, 10.0, 12.3), // أ
  'ba': (hamodLettersVideo, 13.2, 15.0), // ب
  'ta': (hamodLettersVideo, 16.0, 18.0), // ت
  'tha': (hamodLettersVideo, 18.8, 20.8), // ث
  'jim': (hamodLettersVideo, 21.6, 23.7), // ج
  'hha': (hamodLettersVideo, 24.8, 27.1), // ح
  'kha': (hamodLettersVideo, 27.9, 29.8), // خ
  'dal': (hamodLettersVideo, 30.9, 32.9), // د
  'dhal': (hamodLettersVideo, 33.7, 35.7), // ذ
  'ra': (hamodLettersVideo, 36.9, 39.0), // ر
  'zay': (hamodLettersVideo, 40.0, 42.0), // ز
  'sin': (hamodLettersVideo, 43.2, 45.2), // س
  'shin': (hamodLettersVideo, 46.3, 48.4), // ش
  'sad': (hamodLettersVideo, 48.9, 50.8), // ص
  'dad': (hamodLettersVideo, 51.9, 53.8), // ض
  'tta': (hamodLettersVideo, 54.8, 56.9), // ط
  'dha': (hamodLettersVideo, 58.2, 60.7), // ظ
  'ain': (hamodLettersVideo, 61.7, 64.0), // ع
  'ghain': (hamodLettersVideo, 64.9, 67.1), // غ
  'fa': (hamodLettersVideo, 67.8, 70.3), // ف
  'qaf': (hamodLettersVideo, 71.1, 73.6), // ق
  'kaf': (hamodLettersVideo, 74.5, 76.9), // ك
  'lam': (hamodLettersVideo, 77.9, 80.0), // ل
  'mim': (hamodLettersVideo, 81.2, 83.5), // م
  'nun': (hamodLettersVideo, 84.6, 86.5), // ن
  'heh': (hamodLettersVideo, 87.4, 89.4), // هـ
  'waw': (hamodLettersVideo, 90.1, 92.0), // و
  'ya': (hamodLettersVideo, 92.7, 94.8), // ي
};

/// الألوان والأرقام وكلمات الجمل (المفتاح id العنصر، أو 'word_<الكلمة>')
const Map<String, (String, double, double)> _wordClips = {
  // الألوان
  // (الإشارة بأول 3 ث من ظهور اللون، وبعدها الإيدين بترتاح)
  'color_red': (tawasulColorsVideo, 21.8, 25.0),
  'color_yellow': (tawasulColorsVideo, 31.8, 35.0),
  'color_green': (tawasulColorsVideo, 36.8, 40.0),
  'color_blue': (tawasulColorsVideo, 41.8, 45.0),
  'color_black': (tawasulColorsVideo, 51.8, 55.0),
  'color_white': (tawasulColorsVideo, 56.8, 60.0),
  // الأرقام (Hamod Tv)
  'num_1': (hamodNumbersVideo, 22.8, 25.7),
  'num_2': (hamodNumbersVideo, 27.8, 30.8),
  'num_3': (hamodNumbersVideo, 33.2, 36.3),
  'num_4': (hamodNumbersVideo, 37.9, 41.0),
  'num_5': (hamodNumbersVideo, 42.9, 45.5),
  'num_6': (hamodNumbersVideo, 46.9, 50.1),
  'num_7': (hamodNumbersVideo, 51.1, 53.7),
  'num_8': (hamodNumbersVideo, 54.7, 57.3),
  'num_9': (hamodNumbersVideo, 58.5, 61.9),
  // كلمات الجمل (قناة تواصل)
  'word_أنا': ('TSRJ0msMQvc', 16.3, 18.3), // أول "أنا أكل"
  'word_أنت': ('eeWe6lT6Ga0', 8.6, 11.8), // "أنت" لحالها
  'word_سعيد': ('eeWe6lT6Ga0', 30.5, 33.9), // من "أنت سعيد"
  'word_أين': ('cmfQ7qSySG0', 8.9, 14.3), // "أين" لحالها
  'word_بخير': ('23M3e5tPC80', 16.8, 18.7), // من "هل أنت بخير"
  // كلمات الجمل (جمعية أطفالنا: حلقة الطعام وحلقة العائلة)
  'word_جائع': ('1Q0w4nDAQBg', 174.5, 179.5), // "جوعان"
  'word_ماء': ('1Q0w4nDAQBg', 148.5, 152.5),
  'word_أمي': ('flm34I4wiDg', 19.5, 22.5), // "أم"
  'word_عائلتي': ('flm34I4wiDg', 89.5, 94.5), // "العائلة"
  // الجملة كاملة
  'sent_ok': ('23M3e5tPC80', 16.0, 18.9), // هل أنت بخير؟
  // ما لقينا مقطع لسا: هل، أريد، أحب، وباقي الجمل كاملة ← بتظهر الصورة
};

/// المقطع حسب اسم الإشارة بالـ assets (`letter_<id>` أو كلمة)، null = ما في
SignClip? signClipFor(String key) {
  final c = key.startsWith('letter_') ? _letterClips[key.substring('letter_'.length)] : _wordClips[key];
  if (c == null || c.$1.isEmpty) return null;
  return (videoId: c.$1, start: c.$2, end: c.$3);
}
