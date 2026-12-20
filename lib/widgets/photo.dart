import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/photo_storage.dart';

// ===================================================================
// الصور (ولي الأمر، الطفل، الأخصائي). أنواع القيمة بالتطبيق:
//   assets/...   صور التطبيق (البيانات التجريبية)
//   sb:{مسار}    على Supabase Storage (services/photo_storage.dart)
//   data:...     صورة قديمة مصغّرة جوّا Firestore (بتضل تنعرض لحد ما تتغيّر)
//   مسار ملف     اختارها المستخدم هلأ ولسا ما انرفعت (بترفع مع حفظ صاحبها)
// ===================================================================

final _memoryCache = <int, MemoryImage>{};

ImageProvider photoProvider(String path) {
  if (path.startsWith('assets/')) return AssetImage(path);
  final stored = storagePathOf(path);
  if (stored != null) return StoragePhotoImage(stored);
  if (path.startsWith('data:')) {
    return _memoryCache.putIfAbsent(
        path.hashCode, () => MemoryImage(base64Decode(path.substring(path.indexOf(',') + 1))));
  }
  return FileImage(File(path));
}

/// الصورة بتنفع على جهاز تاني؟ (مش ملف على هالجوال)
bool isPortablePhoto(String? path) => path != null && !isLocalPhoto(path);

/// صورة ولي الأمر (null = أول حرف من الاسم). على Supabase: {uid}/profile.jpg
final guardianPhoto = ValueNotifier<String?>(null);

/// إعدادات تصغير الصورة قبل الرفع
const photoMaxSize = 512.0;
const photoQuality = 80;

/// رفع الصورة فشل (Supabase موقف، بدون إنترنت، رفض...). بنسأل بدل ما نكمّل
/// كأنه نجح: false = حاول مرة تانية، true = كمّل بلا الصورة، null = سكّر.
Future<bool?> showPhotoUploadFailed(BuildContext context) => showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعذّر رفع الصورة'),
        content: const Text(
            'لم تُحفظ الصورة. تأكد من اتصالك بالإنترنت وحاول مرة أخرى، أو تابع بدون صورة وأضفها لاحقًا.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('المتابعة بدون صورة')),
          FilledButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('حاول مرة أخرى')),
        ],
      ),
    );

/// بيختار صورة من المعرض ← ملف مصغّر على الجهاز (null = سكّر أو صار خطأ).
/// بتنرفع لـ Supabase لما ينحفظ صاحبها.
Future<String?> pickPhoto(BuildContext context) async {
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: photoMaxSize,
      maxHeight: photoMaxSize,
      imageQuality: photoQuality,
    );
    return file?.path;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر فتح الصور. حاول مرة أخرى.')));
    }
    return null;
  }
}
