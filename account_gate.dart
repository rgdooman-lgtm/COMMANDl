import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:command_app/core/app_user.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/features/auth/login_screen.dart';
import 'package:command_app/features/home/home_screen.dart';

/// يقرر أي شاشة تظهر: الدخول، التحقق من البريد، التسجيل، الانتظار، أو الرئيسية.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const _Loading();
        }
        final stale = snap.data;
        if (stale == null) return const LoginScreen();
        final user = FirebaseAuth.instance.currentUser ?? stale;
        if (!user.emailVerified) {
          return VerifyEmailScreen(
            user: user,
            onVerified: () => setState(() {}),
          );
        }
        return AccountGate(key: ValueKey(user.uid), firebaseUser: user);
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

/// شاشة طلب التحقق من البريد الإلكتروني.
class VerifyEmailScreen extends StatefulWidget {
  final User user;
  final VoidCallback onVerified;
  const VerifyEmailScreen(
      {super.key, required this.user, required this.onVerified});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _busy = false;
  String? _info;

  Future<void> _check() async {
    setState(() {
      _busy = true;
      _info = null;
    });
    try {
      await widget.user.reload();
      final cur = FirebaseAuth.instance.currentUser;
      if (cur != null && cur.emailVerified) {
        await cur.getIdToken(true);
        widget.onVerified();
        return;
      }
      if (mounted) {
        setState(() =>
            _info = 'لم يتم التحقق بعد. افتح الرابط في بريدك ثم أعد المحاولة.');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _info = 'تعذر التحقق (${e.code})');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _resend() async {
    setState(() {
      _busy = true;
      _info = null;
    });
    try {
      await widget.user.sendEmailVerification();
      if (mounted) setState(() => _info = 'أُعيد إرسال رسالة التحقق');
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _info = e.code == 'too-many-requests'
            ? 'محاولات كثيرة، انتظر قليلاً'
            : 'تعذر الإرسال (${e.code})');
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Icon(Icons.mark_email_unread,
                    size: 64, color: accentOf(context)),
                const SizedBox(height: 16),
                const Text('تحقق من بريدك الإلكتروني',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('أرسلنا رابط التحقق إلى:',
                    style: TextStyle(color: mutedOf(context))),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(widget.user.email ?? ''),
                ),
                const SizedBox(height: 8),
                Text('افتح الرابط من بريدك (وتفقّد البريد غير الهام)، ثم اضغط الزر.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: mutedOf(context))),
                if (_info != null) ...[
                  const SizedBox(height: 12),
                  Text(_info!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: accentOf(context))),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _busy ? null : _check,
                    child: const Text('تحققتُ من بريدي'),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _busy ? null : _resend,
                  child: const Text('إعادة إرسال الرسالة'),
                ),
                TextButton(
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

/// ينشئ سجل المستخدم عند أول دخول، بشرط وجود دعوة لبريده.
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
    final email = fu.email?.toLowerCase();
    if (email == null) {
      setState(() => _notInvited = true);
      return;
    }
    try {
      final db = FirebaseFirestore.instance;
      final invite = await db.collection('invites').doc(email).get();
      if (!invite.exists) {
        if (mounted) setState(() => _notInvited = true);
        return;
      }
      final role = (invite.data()?['role'] ?? 'member') as String;
      await db.collection('users').doc(fu.uid).set({
        'email': email,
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
        title: 'هذا البريد غير مدعو',
        detail: widget.firebaseUser.email,
      );
    }
    return const _Loading();
  }
}
