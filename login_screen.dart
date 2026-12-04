import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/core/widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  String? _verificationId;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-phone-number':
        return 'رقم الهاتف غير صحيح';
      case 'invalid-verification-code':
        return 'رمز التحقق غير صحيح';
      case 'too-many-requests':
        return 'محاولات كثيرة، حاول لاحقاً';
      case 'network-request-failed':
        return 'لا يوجد اتصال بالإنترنت';
      default:
        return 'تعذر تسجيل الدخول (${e.code})\n${e.message ?? ''}';
    }
  }

  Future<void> _sendCode() async {
    final phone = _phone.text.replaceAll(RegExp(r'[\s\-]'), '');
    if (!phone.startsWith('+') || phone.length < 8) {
      setState(() => _error = 'اكتب الرقم مع رمز الدولة، مثل +963...');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: phone,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (cred) async {
        try {
          await FirebaseAuth.instance.signInWithCredential(cred);
        } catch (_) {}
      },
      verificationFailed: (e) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = _message(e);
        });
      },
      codeSent: (id, token) {
        if (!mounted) return;
        setState(() {
          _verificationId = id;
          _loading = false;
        });
      },
      codeAutoRetrievalTimeout: (id) {
        _verificationId = id;
      },
    );
  }

  Future<void> _confirm() async {
    final id = _verificationId;
    if (id == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final cred = PhoneAuthProvider.credential(
          verificationId: id, smsCode: _code.text.trim());
      await FirebaseAuth.instance.signInWithCredential(cred);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _message(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final codeStage = _verificationId != null;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Logo(size: 140),
                const SizedBox(height: 16),
                Text('الدخول متاح للأرقام المدعوة فقط',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: mutedOf(context))),
                const SizedBox(height: 28),
                if (!codeStage)
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                        labelText: 'رقم الهاتف', hintText: '+963 ...'),
                  )
                else
                  TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    maxLength: 6,
                    decoration: const InputDecoration(
                        labelText: 'رمز التحقق', counterText: ''),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _loading
                        ? null
                        : (codeStage ? _confirm : _sendCode),
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(codeStage ? 'تأكيد' : 'إرسال رمز التحقق'),
                  ),
                ),
                if (codeStage)
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => setState(() {
                              _verificationId = null;
                              _code.clear();
                              _error = null;
                            }),
                    child: const Text('تغيير الرقم'),
                  ),
                const SizedBox(height: 20),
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
