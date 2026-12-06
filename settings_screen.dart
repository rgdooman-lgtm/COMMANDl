import 'package:cloud_firestore/cloud_firestore.dart';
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
  Widget _option(String title, String sub, bool selected) {
    return Row(children: [
      Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
          color: accentOf(context)),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(sub, style: TextStyle(fontSize: 12, color: mutedOf(context))),
          ],
        ),
      ),
    ]);
  }

  Future<void> _chooseMode() async {
    final current = widget.user.screenshotMode;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('حماية الشاشة'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop('block'),
            child: _option('منع اللقطات والتسجيل',
                'شاشة سوداء عند محاولة التصوير', current == 'block'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop('notify'),
            child: _option('السماح مع إشعار الطرف الآخر',
                'يظهر للطرف الآخر أنك أخذت لقطة (أندرويد 14 فأعلى)',
                current == 'notify'),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: Text(
                'الحماية لا تمنع تصوير الشاشة بكاميرا أخرى، ولا تؤثر على جهاز الطرف الآخر.',
                style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
    if (choice == null || choice == current || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (choice == 'notify' && !await ScreenGuard.supportsDetection()) {
      messenger.showSnackBar(const SnackBar(
          content: Text(
              'جهازك لا يدعم كشف لقطات الشاشة (يتطلب أندرويد 14)، فبقيت الحماية على المنع')));
      return;
    }
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .update({'screenshotMode': choice});
    } on FirebaseException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('تعذر الحفظ (${e.code})')));
    }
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
              : (widget.user.screenshotMode == 'notify'
                  ? 'السماح مع إشعار الطرف الآخر'
                  : 'منع اللقطات والتسجيل')),
          onTap: _chooseMode,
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
        if (widget.user.isStaff)
          ListTile(
            leading:
                Icon(Icons.admin_panel_settings, color: accentOf(context)),
            title: const Text('لوحة الإدارة'),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(
                    builder: (_) => AdminScreen(user: widget.user))),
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
