import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cryptography/cryptography.dart' show SecretKey;
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:command_app/core/crypto_service.dart';
import 'package:command_app/core/group_service.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/features/chat/stickers.dart';

List<String> _strings(dynamic v) => ((v ?? []) as List).cast<String>();

void _snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

/// تبويب المجموعات.
class GroupsTab extends StatefulWidget {
  const GroupsTab({super.key});

  @override
  State<GroupsTab> createState() => _GroupsTabState();
}

class _GroupsTabState extends State<GroupsTab> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream;

  @override
  void initState() {
    super.initState();
    final me = FirebaseAuth.instance.currentUser!.uid;
    _stream = FirebaseFirestore.instance
        .collection('groups')
        .where('members', arrayContains: me)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          leading: const CircleAvatar(
              backgroundColor: AppColors.gold,
              child: Icon(Icons.group_add, color: AppColors.charcoal)),
          title: const Text('مجموعة جديدة'),
          onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CreateGroupScreen())),
        ),
        const Divider(height: 1),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(child: Text('تعذر التحميل: ${snap.error}'));
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = List.of(snap.data!.docs);
              docs.sort((a, b) {
                int t(QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                    (d.data()['updatedAt'] as Timestamp?)
                        ?.millisecondsSinceEpoch ??
                    0;
                return t(b).compareTo(t(a));
              });
              if (docs.isEmpty) {
                return Center(
                    child: Text('لا توجد مجموعات بعد',
                        style: TextStyle(color: mutedOf(context))));
              }
              return ListView(
                children: [
                  for (final d in docs)
                    ListTile(
                      leading: const CircleAvatar(
                          backgroundColor: AppColors.olive,
                          child: Icon(Icons.groups, color: Colors.white)),
                      title: Text((d.data()['name'] ?? '') as String),
                      subtitle: Row(children: [
                        Icon(Icons.lock, size: 14, color: mutedOf(context)),
                        const SizedBox(width: 4),
                        Text(
                            'مجموعة مشفرة · ${_strings(d.data()['members']).length} عضو',
                            style: TextStyle(color: mutedOf(context))),
                      ]),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => GroupChatScreen(gid: d.id))),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// إنشاء مجموعة جديدة.
class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _name = TextEditingController();
  final Set<String> _selected = {};
  bool _busy = false;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream;
  late final String _me;

  @override
  void initState() {
    super.initState();
    _me = FirebaseAuth.instance.currentUser!.uid;
    _stream = FirebaseFirestore.instance.collection('directory').snapshots();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      _snack(context, 'اكتب اسم المجموعة');
      return;
    }
    if (_selected.isEmpty) {
      _snack(context, 'اختر عضواً واحداً على الأقل');
      return;
    }
    setState(() => _busy = true);
    try {
      final gid = await GroupService.createGroup(name, _selected.toList());
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => GroupChatScreen(gid: gid)));
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(context, 'تعذر الإنشاء: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مجموعة جديدة')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _name,
              decoration: const InputDecoration(hintText: 'اسم المجموعة'),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _stream,
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snap.data!.docs.where((d) => d.id != _me).toList();
                if (docs.isEmpty) {
                  return Center(
                      child: Text('لا توجد جهات اتصال مفعّلة',
                          style: TextStyle(color: mutedOf(context))));
                }
                return ListView(
                  children: [
                    for (final d in docs)
                      CheckboxListTile(
                        value: _selected.contains(d.id),
                        title: Text(((d.data()['name'] ?? '') as String).isEmpty
                            ? 'مستخدم'
                            : d.data()['name'] as String),
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            _selected.add(d.id);
                          } else {
                            _selected.remove(d.id);
                          }
                        }),
                      ),
                  ],
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _busy ? null : _create,
                  child: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('إنشاء المجموعة'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _GPanel { none, emoji, stickers }

/// محادثة المجموعة المشفرة.
class GroupChatScreen extends StatefulWidget {
  final String gid;
  const GroupChatScreen({super.key, required this.gid});

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final _controller = TextEditingController();
  late final String _me;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _groupStream;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _messagesStream;
  Map<String, String> _names = {};
  final Map<String, Future<String>> _decrypted = {};
  _GPanel _panel = _GPanel.none;
  int _version = 1;
  bool _rotateTried = false;

  @override
  void initState() {
    super.initState();
    _me = FirebaseAuth.instance.currentUser!.uid;
    final ref = FirebaseFirestore.instance.collection('groups').doc(widget.gid);
    _groupStream = ref.snapshots();
    _messagesStream = ref
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots();
    GroupService.directoryNames().then((n) {
      if (mounted) setState(() => _names = n);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _nameOf(String uid) {
    final n = _names[uid] ?? '';
    return n.isEmpty ? 'مستخدم' : n;
  }

  Future<String> _decryptDoc(String id, Map<String, dynamic> d) {
    return _decrypted.putIfAbsent(id, () async {
      try {
        final version = (d['keyVersion'] ?? 1) as int;
        final key = await GroupService.keyFor(widget.gid, version);
        if (key == null) {
          return 'رسالة لا تملك مفتاحها (قبل انضمامك أو بعد تغيّر المفتاح)';
        }
        return await CryptoService.decryptText(
          key: key as SecretKey,
          chatId: widget.gid,
          senderId: (d['senderId'] ?? '') as String,
          data: (d['ciphertext'] ?? '') as String,
        );
      } catch (_) {
        return 'تعذر فك تشفير هذه الرسالة';
      }
    });
  }

  Future<void> _send() => _sendText(_controller.text.trim(), clear: true);

  Future<void> _sendText(String text, {bool clear = false}) async {
    if (text.isEmpty) return;
    if (clear) _controller.clear();
    try {
      await GroupService.sendText(widget.gid, _version, text);
    } catch (e) {
      if (mounted) _snack(context, 'تعذر الإرسال: $e');
    }
  }

  Future<void> _deleteForAll(DocumentReference<Map<String, dynamic>> ref) async {
    try {
      await ref.update({'deleted': true, 'ciphertext': ''});
    } on FirebaseException catch (e) {
      if (mounted) _snack(context, 'تعذر الحذف (${e.code})');
    }
  }

  Future<void> _autoRotate(Map<String, dynamic> g) async {
    if (_rotateTried) return;
    _rotateTried = true;
    try {
      await GroupService.rotate(
          widget.gid, _strings(g['members']), (g['keyVersion'] ?? 1) as int);
    } catch (_) {}
  }

  void _togglePanel() {
    if (_panel == _GPanel.none) {
      FocusScope.of(context).unfocus();
      setState(() => _panel = _GPanel.emoji);
    } else {
      setState(() => _panel = _GPanel.none);
    }
  }

  Widget _panelView() {
    return SizedBox(
      height: 300,
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          TextButton(
            onPressed: () => setState(() => _panel = _GPanel.emoji),
            child: Text('إيموجي',
                style: TextStyle(
                    fontWeight: _panel == _GPanel.emoji
                        ? FontWeight.bold
                        : FontWeight.normal)),
          ),
          TextButton(
            onPressed: () => setState(() => _panel = _GPanel.stickers),
            child: Text('ملصقات COMMAND',
                style: TextStyle(
                    fontWeight: _panel == _GPanel.stickers
                        ? FontWeight.bold
                        : FontWeight.normal)),
          ),
        ]),
        Expanded(
          child: _panel == _GPanel.emoji
              ? EmojiPicker(textEditingController: _controller)
              : StickerPicker(onPick: (s) {
                  setState(() => _panel = _GPanel.none);
                  _sendText('sticker:${s.id}');
                }),
        ),
      ]),
    );
  }

  Widget _bubble(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final sender = (d['senderId'] ?? '') as String;
    final mine = sender == _me;
    final deleted = d['deleted'] == true;
    final ts = d['createdAt'] as Timestamp?;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = mine
        ? AppColors.olive
        : (dark ? AppColors.surface : const Color(0xFFE4E6DC));
    final fg = mine || dark ? Colors.white : const Color(0xFF1F2326);

    Widget content;
    if (deleted) {
      content = Text('تم حذف هذه الرسالة',
          style: TextStyle(fontStyle: FontStyle.italic, color: fg));
    } else {
      content = FutureBuilder<String>(
        future: _decryptDoc(doc.id, d),
        builder: (context, snap) {
          final t = snap.data ?? '...';
          if (t.startsWith('sticker:')) {
            final s = stickerById(t.substring(8));
            if (s != null) return StickerView(sticker: s, size: 120);
          }
          return Text(t, style: TextStyle(color: fg));
        },
      );
    }

    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: GestureDetector(
        onLongPress: (mine && !deleted)
            ? () => showModalBottomSheet<void>(
                  context: context,
                  builder: (ctx) => SafeArea(
                    child: ListTile(
                      leading: const Icon(Icons.delete_outline),
                      title: const Text('حذف عند الجميع'),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _deleteForAll(doc.reference);
                      },
                    ),
                  ),
                )
            : null,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!mine)
                Text(_nameOf(sender),
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.gold)),
              content,
              const SizedBox(height: 4),
              Text(
                  ts == null
                      ? ''
                      : TimeOfDay.fromDateTime(ts.toDate()).format(context),
                  style: TextStyle(
                      fontSize: 11, color: fg.withValues(alpha: 0.75))),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _groupStream,
      builder: (context, gsnap) {
        if (gsnap.hasError) {
          return Scaffold(
              appBar: AppBar(),
              body: Center(child: Text('تعذر التحميل: ${gsnap.error}')));
        }
        if (!gsnap.hasData) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final g = gsnap.data!.data();
        if (g == null || !_strings(g['members']).contains(_me)) {
          return Scaffold(
              appBar: AppBar(),
              body: const Center(child: Text('لم تعد عضواً في هذه المجموعة')));
        }
        _version = (g['keyVersion'] ?? 1) as int;
        final admins = _strings(g['admins']);
        if (g['needsRotation'] == true && admins.contains(_me)) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _autoRotate(g));
        }
        return Scaffold(
          appBar: AppBar(
            title: Row(children: [
              Flexible(child: Text((g['name'] ?? '') as String)),
              const SizedBox(width: 6),
              const Icon(Icons.lock, size: 16, color: AppColors.gold),
            ]),
            actions: [
              IconButton(
                tooltip: 'معلومات المجموعة',
                icon: const Icon(Icons.info_outline),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => GroupInfoScreen(gid: widget.gid))),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _messagesStream,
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
                          child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                            'ابدأ المحادثة. الرسائل مشفرة بمفتاح المجموعة.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: mutedOf(context))),
                      ));
                    }
                    return ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      itemBuilder: (context, i) => _bubble(docs[i]),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'إيموجي وملصقات',
                            icon: Icon(_panel == _GPanel.none
                                ? Icons.emoji_emotions_outlined
                                : Icons.keyboard),
                            onPressed: _togglePanel,
                          ),
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              onTap: () {
                                if (_panel != _GPanel.none) {
                                  setState(() => _panel = _GPanel.none);
                                }
                              },
                              decoration:
                                  const InputDecoration(hintText: 'اكتب رسالة'),
                              onSubmitted: (_) => _send(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            tooltip: 'إرسال',
                            onPressed: _send,
                            icon: const Icon(Icons.send),
                          ),
                        ],
                      ),
                    ),
                    if (_panel != _GPanel.none) _panelView(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// معلومات المجموعة وإدارتها.
class GroupInfoScreen extends StatefulWidget {
  final String gid;
  const GroupInfoScreen({super.key, required this.gid});

  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  late final String _me;
  late final DocumentReference<Map<String, dynamic>> _ref;
  Map<String, String> _names = {};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _me = FirebaseAuth.instance.currentUser!.uid;
    _ref = FirebaseFirestore.instance.collection('groups').doc(widget.gid);
    GroupService.directoryNames().then((n) {
      if (mounted) setState(() => _names = n);
    }).catchError((_) {});
  }

  String _nameOf(String uid) {
    final n = _names[uid] ?? '';
    return uid == _me ? 'أنت' : (n.isEmpty ? 'مستخدم' : n);
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) _snack(context, 'تعذرت العملية: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _rename(String current) async {
    final c = TextEditingController(text: current);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اسم المجموعة'),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(c.text.trim()),
              child: const Text('حفظ')),
        ],
      ),
    );
    c.dispose();
    if (name == null || name.isEmpty) return;
    await _run(() => _ref.update({'name': name}));
  }

  Future<void> _addMember(List<String> members, int version) async {
    final snap = await FirebaseFirestore.instance.collection('directory').get();
    final candidates =
        snap.docs.where((d) => !members.contains(d.id)).toList();
    if (!mounted) return;
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('إضافة عضو'),
        children: [
          if (candidates.isEmpty)
            const Padding(
                padding: EdgeInsets.all(24),
                child: Text('لا يوجد مستخدمون آخرون')),
          for (final d in candidates)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(d.id),
              child: Text(((d.data()['name'] ?? '') as String).isEmpty
                  ? 'مستخدم'
                  : d.data()['name'] as String),
            ),
        ],
      ),
    );
    if (picked == null) return;
    await _run(() => GroupService.addMember(widget.gid, version, picked));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('معلومات المجموعة')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _ref.snapshots(),
        builder: (context, snap) {
          final g = snap.data?.data();
          if (g == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final members = _strings(g['members']);
          final admins = _strings(g['admins']);
          final version = (g['keyVersion'] ?? 1) as int;
          final iAmAdmin = admins.contains(_me);
          return ListView(
            children: [
              ListTile(
                leading: const Icon(Icons.groups),
                title: Text((g['name'] ?? '') as String),
                subtitle: Text('${members.length} عضو · مشفرة (نسخة المفتاح $version)'),
                trailing: iAmAdmin
                    ? IconButton(
                        tooltip: 'تعديل الاسم',
                        icon: const Icon(Icons.edit),
                        onPressed: _busy
                            ? null
                            : () => _rename((g['name'] ?? '') as String),
                      )
                    : null,
              ),
              if (iAmAdmin)
                ListTile(
                  leading: const Icon(Icons.person_add),
                  title: const Text('إضافة عضو'),
                  onTap: _busy ? null : () => _addMember(members, version),
                ),
              const Divider(),
              for (final m in members)
                ListTile(
                  leading: const CircleAvatar(
                      backgroundColor: AppColors.olive,
                      child: Icon(Icons.person, color: Colors.white)),
                  title: Text(_nameOf(m)),
                  subtitle: admins.contains(m) ? const Text('مشرف') : null,
                  trailing: (iAmAdmin && m != _me)
                      ? PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'remove') {
                              _run(() => GroupService.removeMember(
                                  widget.gid, members, version, m));
                            } else if (v == 'admin') {
                              _run(() => _ref.update({
                                    'admins': FieldValue.arrayUnion([m])
                                  }));
                            }
                          },
                          itemBuilder: (_) => [
                            if (!admins.contains(m))
                              const PopupMenuItem(
                                  value: 'admin', child: Text('تعيين مشرفاً')),
                            const PopupMenuItem(
                                value: 'remove',
                                child: Text('إزالة من المجموعة')),
                          ],
                        )
                      : null,
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.exit_to_app, color: Colors.redAccent),
                title: const Text('مغادرة المجموعة'),
                onTap: _busy
                    ? null
                    : () async {
                        if (iAmAdmin && admins.length == 1 && members.length > 1) {
                          _snack(context, 'عيّن مشرفاً آخر قبل المغادرة');
                          return;
                        }
                        final nav = Navigator.of(context);
                        await _run(() =>
                            GroupService.leave(widget.gid, members, admins));
                        nav.popUntil((r) => r.isFirst);
                      },
              ),
            ],
          );
        },
      ),
    );
  }
}
