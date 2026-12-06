import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:command_app/core/app_user.dart';
import 'package:command_app/core/diagnostics.dart';
import 'package:command_app/features/admin/admin_tools_screens.dart';
import 'package:command_app/features/admin/admin_users_screen.dart';

class AdminScreen extends StatelessWidget {
  final AppUser user;
  const AdminScreen({super.key, required this.user});

  Future<void> _createInvite(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = TextEditingController();
    var role = 'member';
    final input = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('إنشاء دعوة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                    labelText: 'البريد الإلكتروني',
                    hintText: 'name@example.com'),
              ),
              if (user.isAdmin) ...[
                const SizedBox(height: 12),
                DropdownButton<String>(
                  isExpanded: true,
                  value: role,
                  items: const [
                    DropdownMenuItem(value: 'member', child: Text('دور الدعوة: عضو')),
                    DropdownMenuItem(
                        value: 'moderator', child: Text('دور الدعوة: مشرف')),
                    DropdownMenuItem(value: 'admin', child: Text('دور الدعوة: مدير')),
                  ],
                  onChanged: (v) => setLocal(() => role = v ?? 'member'),
                ),
              ],
            ],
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
        'role': user.isAdmin ? role : 'member',
        'createdBy': FirebaseAuth.instance.currentUser?.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await AdminLog.write('create_invite',
          target: email, details: roleLabel(user.isAdmin ? role : 'member'));
      messenger.showSnackBar(const SnackBar(content: Text('تم إنشاء الدعوة')));
    } on FirebaseException catch (e) {
      messenger
          .showSnackBar(SnackBar(content: Text('تعذر الإنشاء (${e.code})')));
    }
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(user.isAdmin ? 'لوحة الإدارة' : 'لوحة الإشراف'),
      ),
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
            onTap: () => _open(
                context,
                AdminUsersScreen(
                    title: 'بانتظار الموافقة',
                    pendingOnly: true,
                    isAdmin: user.isAdmin)),
          ),
          ListTile(
            leading: const Icon(Icons.people),
            title: const Text('إدارة المستخدمين'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => _open(context,
                AdminUsersScreen(title: 'المستخدمون', isAdmin: user.isAdmin)),
          ),
          if (user.isAdmin) ...[
            const Divider(),
            ListTile(
              leading: const Icon(Icons.admin_panel_settings),
              title: const Text('الصلاحيات والمشرفون'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => _open(context, const PermissionsScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.groups),
              title: const Text('إدارة المجموعات'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => _open(context, const AdminGroupsScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('سجل الإجراءات الإدارية'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => _open(context, const AuditLogScreen()),
            ),
            ListTile(
              leading: const Icon(Icons.bug_report),
              title: const Text('الأعطال التقنية'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => _open(context, const ErrorReportsScreen()),
            ),
          ],
        ],
      ),
    );
  }
}
