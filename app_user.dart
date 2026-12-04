import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// بيانات المستخدم المخزنة في Firestore (مجموعة users).
class AppUser {
  final String uid;
  final String email;
  final String name;
  final String role; // admin | member
  final String status; // active | pending | suspended

  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    required this.status,
  });

  factory AppUser.fromMap(String uid, Map<String, dynamic> d) {
    return AppUser(
      uid: uid,
      email: (d['email'] ?? '') as String,
      name: (d['name'] ?? '') as String,
      role: (d['role'] ?? 'member') as String,
      status: (d['status'] ?? 'pending') as String,
    );
  }

  bool get isAdmin => role == 'admin';
  String get displayName => name.isEmpty ? 'مستخدم' : name;
}

String statusLabel(String s) {
  switch (s) {
    case 'active':
      return 'مفعّل';
    case 'pending':
      return 'بانتظار الموافقة';
    case 'suspended':
      return 'موقوف';
    default:
      return s;
  }
}

Future<void> signOutAndReset(BuildContext context) async {
  final nav = Navigator.of(context);
  await FirebaseAuth.instance.signOut();
  nav.popUntil((r) => r.isFirst);
}
