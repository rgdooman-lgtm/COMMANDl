import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:command_app/core/app_user.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/core/widgets.dart';

class ProfileScreen extends StatefulWidget {
  final AppUser user;
  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final DocumentReference<Map<String, dynamic>> _ref;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _stream;

  @override
  void initState() {
    super.initState();
    _ref = FirebaseFirestore.instance.collection('users').doc(widget.user.uid);
    _stream = _ref.snapshots();
  }

  Future<void> _editName(String current) async {
    final controller = TextEditingController(text: current);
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
    if (result == null || result.isEmpty) return;
    try {
      await _ref.update({'name': result});
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('تعذر الحفظ (${e.code})')));
    }
  }

  Future<void> _pickPhoto() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 60,
      );
      if (file == null) return;
      final b64 = base64Encode(await file.readAsBytes());
      if (b64.length > 60000) {
        messenger.showSnackBar(
            const SnackBar(content: Text('الصورة كبيرة، اختر صورة أصغر')));
        return;
      }
      await _ref.update({'avatar': b64});
      await FirebaseFirestore.instance
          .collection('directory')
          .doc(widget.user.uid)
          .set({'avatar': b64}, SetOptions(merge: true));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('تعذر تغيير الصورة: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snap) {
        final data = snap.data?.data();
        final user =
            data == null ? widget.user : AppUser.fromMap(widget.user.uid, data);
        return Scaffold(
          appBar: AppBar(title: const Text('الملف الشخصي')),
          body: ListView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            children: [
              Center(child: AvatarCircle(avatar: user.avatar, radius: 48)),
              const SizedBox(height: 12),
              Center(
                child: Text(user.displayName,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 4),
              Center(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(user.email,
                      style: TextStyle(color: mutedOf(context))),
                ),
              ),
              const SizedBox(height: 24),
              ListTile(
                leading: Icon(Icons.edit, color: accentOf(context)),
                title: const Text('تعديل الاسم'),
                onTap: () => _editName(user.name),
              ),
              ListTile(
                leading: Icon(Icons.photo_camera, color: accentOf(context)),
                title: const Text('تغيير الصورة'),
                onTap: _pickPhoto,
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
                onTap: () => signOutAndReset(context),
              ),
            ],
          ),
        );
      },
    );
  }
}
