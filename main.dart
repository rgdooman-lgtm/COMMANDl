import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:command_app/core/diagnostics.dart';
import 'package:command_app/core/screen_guard.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/features/auth/account_gate.dart';
import 'package:command_app/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  ErrorReporter.install();
  ScreenGuard.init();
  await ScreenGuard.setSecure(true);
  runApp(const CommandApp());
}

class CommandApp extends StatelessWidget {
  const CommandApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'COMMAND',
          debugShowCheckedModeBanner: false,
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          themeMode: mode,
          builder: (context, child) =>
              Directionality(textDirection: TextDirection.rtl, child: child!),
          home: const AuthGate(),
        );
      },
    );
  }
}
