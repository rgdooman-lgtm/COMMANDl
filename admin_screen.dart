import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:command_app/core/widgets.dart';
import 'package:command_app/features/admin/admin_users_screen.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  Future<void> _createInvite(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = TextEditingController();
    final input = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إنشاء دعوة'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(
              labelText: 'رقم الهاتف', hintText: '+963 ...'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text),
              child: const Text('إنشاء')),
        ],
      ),
    );
    controller.dispose();
    if (input == null) return;
    final phone = input.replaceAll(RegExp(r'[\s\-]'), '');
    if (!phone.startsWith('+') || phone.length < 8) {
      messenger.showSnackBar(const SnackBar(
          content: Text('اكتب الرقم مع رمز الدولة، مثل +963...')));
      return;
    }
    try {
      await FirebaseFirestore.instance.collection('invites').doc(phone).set({
        'role': 'member',
        'createdBy': FirebaseAuth.instance.currentUser?.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      messenger.showSnackBar(const SnackBar(content: Text('تم إنشاء الدعوة')));
    } on FirebaseException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('تعذر الإنشاء (${e.code})')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('لوحة الإدارة')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person_add),
            title: const Text('إنشاء دعوة'),
            onTap: () => _createInvite(context),
          ),
          ListTile(
            leading: const Icon(Icons.how_to_reg),
            title: const Text('الحسابات بانتظار الموافقة'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const AdminUsersScreen(
                    title: 'بانتظار الموافقة', pendingOnly: true))),
          ),
          ListTile(
            leading: const Icon(Icons.people),
            title: const Text('إدارة المستخدمين'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const AdminUsersScreen(title: 'المستخدمون'))),
          ),
          for (final t in [
            'إدارة المجموعات',
            'الصلاحيات والمشرفون',
            'سجل الإجراءات الإدارية',
            'الأعطال التقنية',
          ])
            ListTile(
              title: Text(t),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => showSoon(context),
            ),
        ],
      ),
    );
  }
}
