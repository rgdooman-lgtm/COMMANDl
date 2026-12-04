import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:command_app/core/app_user.dart';
import 'package:command_app/core/theme.dart';

class AdminUsersScreen extends StatelessWidget {
  final String title;
  final bool pendingOnly;
  const AdminUsersScreen(
      {super.key, required this.title, this.pendingOnly = false});

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
    Query<Map<String, dynamic>> query =
        FirebaseFirestore.instance.collection('users');
    if (pendingOnly) {
      query = query.where('status', isEqualTo: 'pending');
    }
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: query.snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('تعذر التحميل: ${snap.error}'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snap.data!.docs;
          if (docs.isEmpty) {
            return Center(
                child: Text('لا يوجد مستخدمون هنا',
                    style: TextStyle(color: mutedOf(context))));
          }
          return ListView(
            children: [
              for (final d in docs)
                Builder(builder: (context) {
                  final u = AppUser.fromMap(d.id, d.data());
                  return ListTile(
                    leading: const CircleAvatar(
                        backgroundColor: AppColors.olive,
                        child: Icon(Icons.person, color: Colors.white)),
                    title: Text(u.displayName),
                    subtitle: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                          '${u.email} · ${statusLabel(u.status)} · ${u.role}',
                          style: TextStyle(color: mutedOf(context))),
                    ),
                    trailing: d.id == myUid
                        ? null
                        : PopupMenuButton<String>(
                            tooltip: 'إجراءات',
                            onSelected: (v) async {
                              await d.reference.update({'status': v});
                              if (v == 'suspended') {
                                try {
                                  await FirebaseFirestore.instance
                                      .collection('directory')
                                      .doc(d.id)
                                      .delete();
                                } catch (_) {}
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                  value: 'active', child: Text('تفعيل / قبول')),
                              PopupMenuItem(
                                  value: 'suspended', child: Text('إيقاف')),
                            ],
                          ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}
