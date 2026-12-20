import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// بيفتح عنوان الجلسة الحضورية بخرائط جوجل (التطبيق أو المتصفح).
/// ما في مفتاح API: رابط بحث عام بالعنوان كنص.
Future<void> openAddressInMaps(BuildContext context, String address) async {
  final uri = Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': address});
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    ok = false;
  }
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر فتح الخريطة')));
  }
}
