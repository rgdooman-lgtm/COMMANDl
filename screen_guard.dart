import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// حماية الشاشة على أندرويد (FLAG_SECURE): تمنع لقطات الشاشة وتسجيلها.
class ScreenGuard {
  static const _channel = MethodChannel('command/screen');

  /// إيقاف مؤقت للحماية أثناء الاختبار فقط. يعود إلى false عند إعادة تشغيل التطبيق.
  static final ValueNotifier<bool> paused = ValueNotifier(false);

  static Future<void> setSecure(bool secure) async {
    try {
      await _channel.invokeMethod('setSecure', {'secure': secure});
    } on PlatformException {
      // تجاهل: الحماية غير متاحة
    } on MissingPluginException {
      // تجاهل
    }
  }
}
