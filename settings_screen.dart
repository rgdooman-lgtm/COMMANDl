import 'package:flutter/material.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/core/widgets.dart';
import 'package:command_app/features/admin/admin_screen.dart';
import 'package:command_app/features/auth/login_screen.dart';
import 'package:command_app/features/profile/profile_screen.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  @override
  Widget build(BuildContext context) {
    final isDark = themeMode.value == ThemeMode.dark;
    return ListView(
      children: [
        ListTile(
          leading: Icon(Icons.account_circle, color: accentOf(context)),
          title: const Text('الملف الشخصي'),
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
        ),
        SwitchListTile(
          secondary: Icon(Icons.dark_mode, color: accentOf(context)),
          title: const Text('الوضع الليلي'),
          value: isDark,
          onChanged: (v) =>
              setState(() => themeMode.value = v ? ThemeMode.dark : ThemeMode.light),
        ),
        ListTile(
          leading: Icon(Icons.notifications, color: accentOf(context)),
          title: const Text('الإشعارات'),
          onTap: () => showSoon(context),
        ),
        ListTile(
          leading: Icon(Icons.language, color: accentOf(context)),
          title: const Text('اللغة'),
          subtitle: const Text('العربية'),
          onTap: () => showSoon(context),
        ),
        ListTile(
          leading:
              Icon(Icons.admin_panel_settings, color: accentOf(context)),
          title: const Text('لوحة الإدارة'),
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const AdminScreen())),
        ),
        ListTile(
          leading: Icon(Icons.logout, color: accentOf(context)),
          title: const Text('تسجيل الخروج'),
          onTap: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false),
        ),
      ],
    );
  }
}
