import 'package:flutter/material.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/core/widgets.dart';
import 'package:command_app/features/home/home_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Logo(size: 140),
                const SizedBox(height: 16),
                Text('منصة تواصل احترافية — الدخول بدعوة فقط',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: mutedOf(context))),
                const SizedBox(height: 32),
                const TextField(
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                      labelText: 'رقم الهاتف', hintText: '+963 ...'),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                            builder: (_) => const HomeScreen())),
                    child: const Text('إرسال رمز التحقق'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => showSoon(context),
                    child: const Text('لدي رمز دعوة'),
                  ),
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
