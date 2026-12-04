import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/core/widgets.dart';

enum _Mode { login, signup }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  _Mode _mode = _Mode.login;
  bool _loading = false;
  bool _hide = true;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool _validEmail(String v) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);

  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'البريد الإلكتروني غير صحيح';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'البريد أو كلمة المرور غير صحيحة';
      case 'email-already-in-use':
        return 'هذا البريد مسجل مسبقاً، سجّل الدخول بدلاً من ذلك';
      case 'weak-password':
        return 'كلمة المرور ضعيفة';
      case 'too-many-requests':
        return 'محاولات كثيرة، حاول لاحقاً';
      case 'network-request-failed':
        return 'لا يوجد اتصال بالإنترنت';
      case 'operation-not-allowed':
        return 'تسجيل الدخول بالبريد غير مفعّل في Firebase';
      default:
        return 'تعذر العملية (${e.code})\n${e.message ?? ''}';
    }
  }

  Future<void> _submit() async {
    final email = _email.text.trim().toLowerCase();
    final pass = _password.text;
    if (!_validEmail(email)) {
      setState(() {
        _error = 'اكتب بريداً إلكترونياً صحيحاً';
        _info = null;
      });
      return;
    }
    if (pass.length < 8) {
      setState(() {
        _error = 'كلمة المرور يجب ألا تقل عن 8 أحرف';
        _info = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      if (_mode == _Mode.signup) {
        final cred = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: pass);
        await cred.user?.sendEmailVerification();
      } else {
        await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: email, password: pass);
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _error = _message(e));
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _reset() async {
    final email = _email.text.trim().toLowerCase();
    if (!_validEmail(email)) {
      setState(() {
        _error = 'اكتب بريدك في الخانة أولاً';
        _info = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        setState(() => _info =
            'إن كان البريد مسجلاً فقد أُرسل إليه رابط إعادة تعيين كلمة المرور');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = _message(e));
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final signup = _mode == _Mode.signup;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Logo(size: 140),
                const SizedBox(height: 16),
                Text('الدخول متاح للبريد المدعو فقط',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: mutedOf(context))),
                const SizedBox(height: 28),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  autocorrect: false,
                  decoration: const InputDecoration(
                      labelText: 'البريد الإلكتروني',
                      hintText: 'name@example.com'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  obscureText: _hide,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: 'كلمة المرور',
                    suffixIcon: IconButton(
                      tooltip: 'إظهار/إخفاء',
                      icon: Icon(
                          _hide ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _hide = !_hide),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                ],
                if (_info != null) ...[
                  const SizedBox(height: 12),
                  Text(_info!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: accentOf(context))),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(signup ? 'إنشاء حساب' : 'تسجيل الدخول'),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                            _mode = signup ? _Mode.login : _Mode.signup;
                            _error = null;
                            _info = null;
                          }),
                  child: Text(signup
                      ? 'لدي حساب، تسجيل الدخول'
                      : 'أول مرة؟ إنشاء حساب بدعوة'),
                ),
                if (!signup)
                  TextButton(
                    onPressed: _loading ? null : _reset,
                    child: const Text('نسيت كلمة المرور؟'),
                  ),
                const SizedBox(height: 12),
                Text('للتواصل الإداري والعام غير الحساس فقط',
                    style: TextStyle(fontSize: 12, color: mutedOf(context))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
