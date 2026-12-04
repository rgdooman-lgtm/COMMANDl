import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:command_app/core/app_user.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/features/auth/login_screen.dart';
import 'package:command_app/features/home/home_screen.dart';

/// يقرر أي شاشة تظهر: الدخول، أو التسجيل، أو الانتظار، أو الرئيسية.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const _Loading();
        }
        final user = snap.data;
        if (user == null) return const LoginScreen();
        return AccountGate(firebaseUser: user);
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _Notice extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? detail;
  const _Notice({required this.icon, required this.title, this.detail});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 64, color: accentOf(context)),
                const SizedBox(height: 16),
                Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
                if (detail != null) ...[
                  const SizedBox(height: 8),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(detail!,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: mutedOf(context))),
                  ),
                ],
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: () => signOutAndReset(context),
                  child: const Text('تسجيل الخروج'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AccountGate extends StatefulWidget {
  final User firebaseUser;
  const AccountGate({super.key, required this.firebaseUser});

  @override
  State<AccountGate> createState() => _AccountGateState();
}

class _AccountGateState extends State<AccountGate> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _stream;

  @override
  void initState() {
    super.initState();
    _stream = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.firebaseUser.uid)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return _Notice(
            icon: Icons.cloud_off,
            title: 'تعذر الاتصال بالخادم',
            detail: '${snap.error}',
          );
        }
        if (!snap.hasData) return const _Loading();
        final doc = snap.data!;
        if (!doc.exists) {
          return _Register(firebaseUser: widget.firebaseUser);
        }
        final user = AppUser.fromMap(doc.id, doc.data() ?? {});
        switch (user.status) {
          case 'active':
            return HomeScreen(user: user);
          case 'pending':
            return const _Notice(
              icon: Icons.hourglass_top,
              title: 'حسابك بانتظار موافقة المسؤول',
              detail: 'سيُفعَّل الحساب بعد الموافقة عليه',
            );
          case 'suspended':
            return const _Notice(
              icon: Icons.block,
              title: 'هذا الحساب موقوف',
            );
          default:
            return _Notice(
                icon: Icons.help_outline,
                title: 'حالة الحساب غير معروفة',
                detail: user.status);
        }
      },
    );
  }
}

/// ينشئ سجل المستخدم عند أول دخول، بشرط وجود دعوة لرقمه.
class _Register extends StatefulWidget {
  final User firebaseUser;
  const _Register({required this.firebaseUser});

  @override
  State<_Register> createState() => _RegisterState();
}

class _RegisterState extends State<_Register> {
  bool _notInvited = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _register();
  }

  Future<void> _register() async {
    final fu = widget.firebaseUser;
    final phone = fu.phoneNumber;
    if (phone == null) {
      setState(() => _notInvited = true);
      return;
    }
    try {
      final db = FirebaseFirestore.instance;
      final invite = await db.collection('invites').doc(phone).get();
      if (!invite.exists) {
        if (mounted) setState(() => _notInvited = true);
        return;
      }
      final role = (invite.data()?['role'] ?? 'member') as String;
      await db.collection('users').doc(fu.uid).set({
        'phone': phone,
        'name': '',
        'role': role,
        'status': role == 'admin' ? 'active' : 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      if (mounted) setState(() => _error = e.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return _Notice(
          icon: Icons.error_outline,
          title: 'تعذر إنشاء الحساب',
          detail: _error);
    }
    if (_notInvited) {
      return _Notice(
        icon: Icons.lock_outline,
        title: 'هذا الرقم غير مدعو',
        detail: widget.firebaseUser.phoneNumber,
      );
    }
    return const _Loading();
  }
}
