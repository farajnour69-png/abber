import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

// ===================================================================
// تنزيل ملف من المتصفح (لوحة الإدارة على الويب بس): «تصدير Excel» كـ CSV
// ===================================================================

void downloadTextFile(String fileName, String text, {String mime = 'text/plain;charset=utf-8'}) {
  final bytes = utf8.encode(text);
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mime));
  final url = web.URL.createObjectURL(blob);
  final a = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName;
  web.document.body?.append(a);
  a.click();
  a.remove();
  web.URL.revokeObjectURL(url);
}
