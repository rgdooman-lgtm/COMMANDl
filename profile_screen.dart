import 'package:flutter/material.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/core/widgets.dart';
import 'package:command_app/features/auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _name = 'اسم المستخدم';

  Future<void> _editName() async {
    final controller = TextEditingController(text: _name);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل الاسم'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
              child: const Text('حفظ')),
        ],
      ),
    );
    controller.dispose();
    if (result != null && result.isNotEmpty) {
      setState(() => _name = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الملف الشخصي')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 24),
        children: [
          const Center(
            child: CircleAvatar(
              radius: 48,
              backgroundColor: AppColors.olive,
              child: Icon(Icons.person, size: 56, color: Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(_name,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 24),
          ListTile(
            leading: Icon(Icons.edit, color: accentOf(context)),
            title: const Text('تعديل الاسم'),
            onTap: _editName,
          ),
          ListTile(
            leading: Icon(Icons.photo_camera, color: accentOf(context)),
            title: const Text('تغيير الصورة'),
            onTap: () => showSoon(context),
          ),
          ListTile(
            leading: Icon(Icons.privacy_tip, color: accentOf(context)),
            title: const Text('إعدادات الخصوصية'),
            onTap: () => showSoon(context),
          ),
          ListTile(
            leading: Icon(Icons.devices, color: accentOf(context)),
            title: const Text('الأجهزة المرتبطة'),
            onTap: () => showSoon(context),
          ),
          ListTile(
            leading: Icon(Icons.logout, color: accentOf(context)),
            title: const Text('تسجيل الخروج'),
            onTap: () => Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false),
          ),
        ],
      ),
    );
  }
}
