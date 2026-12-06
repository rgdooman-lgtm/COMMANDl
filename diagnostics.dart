import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// سجل الإجراءات الإدارية (يُكتب من التطبيق، ولا يمكن تعديله أو حذفه بعد كتابته).
class AdminLog {
  static Future<void> write(String action,
      {String target = '', String details = ''}) async {
    try {
      final u = FirebaseAuth.instance.currentUser;
      if (u == null) return;
      await FirebaseFirestore.instance.collection('adminLogs').add({
        'actorUid': u.uid,
        'action': action,
        'target': target,
        'details': details,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}

/// يرسل تقارير الأعطال التقنية إلى المسؤولين (دون أي محتوى رسائل).
class ErrorReporter {
  static int _count = 0;
  static bool _busy = false;
  static final Set<String> _seen = {};

  static void install() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      previous?.call(details);
      report('flutter', details.exceptionAsString());
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      report('platform', error.toString());
      return true;
    };
  }

  static Future<void> report(String area, String message) async {
    if (_busy || _count >= 20) return;
    var m = message.replaceAll(RegExp(r'\s+'), ' ');
    if (m.length > 400) m = m.substring(0, 400);
    if (!_seen.add('$area|$m')) return;
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;
    _busy = true;
    _count++;
    try {
      await FirebaseFirestore.instance.collection('errorReports').add({
        'uid': u.uid,
        'area': area,
        'message': m,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
    } finally {
      _busy = false;
    }
  }
}
