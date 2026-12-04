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
          keyboardType: TextInputType.emailAddress,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(
              labelText: 'البريد الإلكتروني', hintText: 'name@example.com'),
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
    final email = input.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      messenger.showSnackBar(
          const SnackBar(content: Text('البريد الإلكتروني غير صحيح')));
      return;
    }
    try {
      await FirebaseFirestore.instance.collection('invites').doc(email).set({
        'role': 'member',
        'createdBy': FirebaseAuth.instance.currentUser?.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      messenger.showSnackBar(const SnackBar(content: Text('تم إنشاء الدعوة')));
    } on FirebaseException catch (e) {
      messenger
          .showSnackBar(SnackBar(content: Text('تعذر الإنشاء (${e.code})')));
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
