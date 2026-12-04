import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'features/screens.dart';

void main() => runApp(const CommandApp());

class CommandApp extends StatelessWidget {
  const CommandApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'COMMAND',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const LoginScreen(),
    );
  }
}
