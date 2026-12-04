import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// حماية الشاشة على أندرويد: منع اللقطات (FLAG_SECURE) أو كشفها (أندرويد 14+).
class ScreenGuard {
  static const _channel = MethodChannel('command/screen');

  /// إيقاف مؤقت للحماية أثناء الاختبار فقط. يعود إلى false عند إعادة تشغيل التطبيق.
  static final ValueNotifier<bool> paused = ValueNotifier(false);

  /// يُستدعى عند كشف لقطة شاشة (في وضع «السماح مع إشعار»).
  static VoidCallback? onScreenshot;

  static void init() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onScreenshot') {
        onScreenshot?.call();
      }
    });
  }

  static Future<void> setSecure(bool secure) async {
    try {
      await _channel.invokeMethod('setSecure', {'secure': secure});
    } on PlatformException {
      // تجاهل
    } on MissingPluginException {
      // تجاهل
    }
  }

  static Future<bool> supportsDetection() async {
    try {
      return (await _channel.invokeMethod<bool>('supportsDetection')) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> watch(bool on) async {
    try {
      await _channel.invokeMethod('watchScreenshots', {'on': on});
    } catch (_) {}
  }
}
