import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:command_app/core/app_user.dart';
import 'package:command_app/core/diagnostics.dart';
import 'package:command_app/core/group_service.dart';
import 'package:command_app/core/theme.dart';

String _fmt(Timestamp? t) {
  if (t == null) return '';
  final d = t.toDate();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
}

List<String> _strings(dynamic v) => ((v ?? []) as List).cast<String>();

/// الصلاحيات والمشرفون: تعيين الأدوار (مدير / مشرف / عضو).
class PermissionsScreen extends StatelessWidget {
  const PermissionsScreen({super.key});

  Widget _legend(BuildContext context, IconData icon, String title, String text) {
    return ListTile(
      dense: true,
      leading: Icon(icon, color: accentOf(context)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('الصلاحيات والمشرفون')),
      body: Column(
        children: [
          _legend(context, Icons.shield, 'مدير',
              'كل الصلاحيات: الأدوار والمجموعات والسجلات والأعطال.'),
          _legend(context, Icons.verified_user, 'مشرف',
              'إنشاء دعوات للأعضاء، وقبول أو إيقاف حسابات الأعضاء فقط.'),
          _legend(context, Icons.person, 'عضو',
              'المحادثات والمجموعات فقط، دون أي صلاحية إدارية.'),
          const Divider(),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text('تعذر التحميل: ${snap.error}'));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return ListView(
                  children: [
                    for (final d in snap.data!.docs)
                      Builder(builder: (context) {
                        final u = AppUser.fromMap(d.id, d.data());
                        return ListTile(
                          leading: const CircleAvatar(
                              backgroundColor: AppColors.olive,
                              child: Icon(Icons.person, color: Colors.white)),
                          title: Text(u.displayName),
                          subtitle: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(u.email,
                                style: TextStyle(color: mutedOf(context))),
                          ),
                          trailing: d.id == myUid
                              ? Text(roleLabel(u.role))
                              : PopupMenuButton<String>(
                                  tooltip: 'تغيير الدور',
                                  child: Chip(label: Text(roleLabel(u.role))),
                                  onSelected: (role) async {
                                    if (role == u.role) return;
                                    try {
                                      await d.reference.update({'role': role});
                                      await AdminLog.write('set_role',
                                          target: u.email,
                                          details:
                                              '${roleLabel(u.role)} ← ${roleLabel(role)}');
                                    } on FirebaseException catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(SnackBar(
                                                content: Text(
                                                    'تعذر التغيير (${e.code})')));
                                      }
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                        value: 'admin', child: Text('مدير')),
                                    PopupMenuItem(
                                        value: 'moderator', child: Text('مشرف')),
                                    PopupMenuItem(
                                        value: 'member', child: Text('عضو')),
                                  ],
                                ),
                        );
                      }),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// إدارة المجموعات: عرض جميع المجموعات وتعطيلها أو تفعيلها.
/// لا يستطيع المدير قراءة محتوى المجموعات لأنه مشفر.
class AdminGroupsScreen extends StatelessWidget {
  const AdminGroupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إدارة المجموعات')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('groups').snapshots(),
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
                child: Text('لا توجد مجموعات',
                    style: TextStyle(color: mutedOf(context))));
          }
          return ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                    'محتوى المجموعات مشفر ولا يمكنك قراءته. يمكنك فقط تعطيل مجموعة أو إعادة تفعيلها.',
                    style: TextStyle(fontSize: 12, color: mutedOf(context))),
              ),
              for (final d in docs)
                Builder(builder: (context) {
                  final data = d.data();
                  final name = (data['name'] ?? '') as String;
                  final disabled = data['disabled'] == true;
                  return ListTile(
                    leading: Icon(disabled ? Icons.block : Icons.groups,
                        color: disabled ? Colors.redAccent : accentOf(context)),
                    title: Text(name),
                    subtitle: Text(
                        '${_strings(data['members']).length} عضو · ${_strings(data['admins']).length} مشرف'
                        '${disabled ? ' · معطّلة' : ''}',
                        style: TextStyle(color: mutedOf(context))),
                    trailing: TextButton(
                      onPressed: () async {
                        try {
                          await d.reference.update({
                            'disabled': !disabled,
                            'updatedAt': FieldValue.serverTimestamp(),
                          });
                          await AdminLog.write(
                              disabled ? 'enable_group' : 'disable_group',
                              target: name);
                        } on FirebaseException catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text('تعذرت العملية (${e.code})')));
                          }
                        }
                      },
                      child: Text(disabled ? 'تفعيل' : 'تعطيل'),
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

/// سجل الإجراءات الإدارية.
class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  Map<String, String> _names = {};

  static const _labels = {
    'create_invite': 'إنشاء دعوة',
    'approve_user': 'قبول / تفعيل حساب',
    'suspend_user': 'إيقاف حساب',
    'set_role': 'تغيير دور',
    'disable_group': 'تعطيل مجموعة',
    'enable_group': 'تفعيل مجموعة',
  };

  @override
  void initState() {
    super.initState();
    GroupService.directoryNames().then((n) {
      if (mounted) setState(() => _names = n);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سجل الإجراءات الإدارية')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('adminLogs')
            .orderBy('createdAt', descending: true)
            .limit(100)
            .snapshots(),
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
                child: Text('لا توجد إجراءات مسجلة بعد',
                    style: TextStyle(color: mutedOf(context))));
          }
          return ListView(
            children: [
              for (final d in docs)
                Builder(builder: (context) {
                  final x = d.data();
                  final actor = _names[x['actorUid']] ?? '';
                  final action = (x['action'] ?? '') as String;
                  final target = (x['target'] ?? '') as String;
                  final details = (x['details'] ?? '') as String;
                  return ListTile(
                    leading: Icon(Icons.history, color: accentOf(context)),
                    title: Text(_labels[action] ?? action),
                    subtitle: Text(
                        '${actor.isEmpty ? 'مسؤول' : actor} · ${_fmt(x['createdAt'] as Timestamp?)}'
                        '${target.isEmpty ? '' : '\n$target'}'
                        '${details.isEmpty ? '' : ' ($details)'}',
                        style: TextStyle(color: mutedOf(context))),
                    isThreeLine: target.isNotEmpty,
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

/// الأعطال التقنية المبلَّغ عنها تلقائياً من الأجهزة.
class ErrorReportsScreen extends StatelessWidget {
  const ErrorReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الأعطال التقنية')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('errorReports')
            .orderBy('createdAt', descending: true)
            .limit(100)
            .snapshots(),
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
                child: Text('لا توجد أعطال مسجلة',
                    style: TextStyle(color: mutedOf(context))));
          }
          return ListView(
            children: [
              for (final d in docs)
                Builder(builder: (context) {
                  final x = d.data();
                  final resolved = x['resolved'] == true;
                  return ListTile(
                    leading: Icon(
                        resolved ? Icons.check_circle : Icons.error_outline,
                        color: resolved ? Colors.green : Colors.orangeAccent),
                    title: Text((x['message'] ?? '') as String,
                        maxLines: 3, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                        '${x['area'] ?? ''} · ${_fmt(x['createdAt'] as Timestamp?)}',
                        style: TextStyle(color: mutedOf(context))),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'resolve') {
                          d.reference.update({'resolved': true});
                        } else {
                          d.reference.delete();
                        }
                      },
                      itemBuilder: (_) => [
                        if (!resolved)
                          const PopupMenuItem(
                              value: 'resolve', child: Text('تم الحل')),
                        const PopupMenuItem(value: 'delete', child: Text('حذف')),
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
