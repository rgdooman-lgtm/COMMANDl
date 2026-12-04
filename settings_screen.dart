import 'package:flutter/material.dart';
import 'package:command_app/core/app_user.dart';
import 'package:command_app/core/screen_guard.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/core/widgets.dart';
import 'package:command_app/features/admin/admin_screen.dart';
import 'package:command_app/features/profile/profile_screen.dart';

class SettingsTab extends StatefulWidget {
  final AppUser user;
  const SettingsTab({super.key, required this.user});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  void _screenInfo() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حماية الشاشة'),
        content: const Text(
            'منع لقطات الشاشة وتسجيل الشاشة مفعّل على جهازك.\n\n'
            'خيار «السماح مع إشعار الطرف الآخر» سيُضاف مع المحادثات في الدفعة القادمة.\n\n'
            'الحماية لا تمنع تصوير الشاشة بكاميرا أخرى.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('حسناً')),
        ],
      ),
    );
  }

  void _togglePause(bool paused) {
    ScreenGuard.paused.value = paused;
    ScreenGuard.setSecure(!paused && widget.user.screenshotMode != 'notify');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = themeMode.value == ThemeMode.dark;
    final paused = ScreenGuard.paused.value;
    return ListView(
      children: [
        ListTile(
          leading: Icon(Icons.account_circle, color: accentOf(context)),
          title: const Text('الملف الشخصي'),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ProfileScreen(user: widget.user))),
        ),
        SwitchListTile(
          secondary: Icon(Icons.dark_mode, color: accentOf(context)),
          title: const Text('الوضع الليلي'),
          value: isDark,
          onChanged: (v) => setState(
              () => themeMode.value = v ? ThemeMode.dark : ThemeMode.light),
        ),
        ListTile(
          leading: Icon(Icons.screen_lock_portrait, color: accentOf(context)),
          title: const Text('حماية الشاشة'),
          subtitle: Text(paused
              ? 'موقوفة مؤقتاً (للاختبار)'
              : 'منع لقطات الشاشة وتسجيلها (مفعّل)'),
          onTap: _screenInfo,
        ),
        SwitchListTile(
          secondary: Icon(Icons.bug_report_outlined, color: accentOf(context)),
          title: const Text('إيقاف الحماية مؤقتاً للاختبار'),
          subtitle: const Text('تعود الحماية عند إعادة تشغيل التطبيق'),
          value: paused,
          onChanged: _togglePause,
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
        if (widget.user.isAdmin)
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
          onTap: () => signOutAndReset(context),
        ),
      ],
    );
  }
}
