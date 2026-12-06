import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cryptography/cryptography.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:command_app/core/crypto_service.dart';
import 'package:command_app/core/message_payload.dart';
import 'package:command_app/core/widgets.dart';
import 'package:command_app/core/screen_guard.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/features/chat/stickers.dart';

enum _Panel { none, emoji, stickers }

String chatIdFor(String a, String b) {
  final list = [a, b]..sort();
  return list.join('_');
}

/// قائمة المحادثات.
class ChatsTab extends StatefulWidget {
  const ChatsTab({super.key});

  @override
  State<ChatsTab> createState() => _ChatsTabState();
}

class _ChatsTabState extends State<ChatsTab> {
  late final String _me;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream;

  @override
  void initState() {
    super.initState();
    _me = FirebaseAuth.instance.currentUser!.uid;
    _stream = FirebaseFirestore.instance
        .collection('chats')
        .where('members', arrayContains: _me)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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
              (d.data()['updatedAt'] as Timestamp?)?.millisecondsSinceEpoch ??
              0;
          return t(b).compareTo(t(a));
        });
        if (docs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                  'لا توجد محادثات بعد\nافتح جهات الاتصال واختر شخصاً لبدء محادثة مشفرة',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: mutedOf(context))),
            ),
          );
        }
        return ListView(
          children: [
            for (final d in docs)
              _ChatTile(
                peerUid: ((d.data()['members'] ?? []) as List)
                    .cast<String>()
                    .firstWhere((m) => m != _me, orElse: () => ''),
                updatedAt: d.data()['updatedAt'] as Timestamp?,
              ),
          ],
        );
      },
    );
  }
}

class _ChatTile extends StatelessWidget {
  final String peerUid;
  final Timestamp? updatedAt;
  const _ChatTile({required this.peerUid, required this.updatedAt});

  @override
  Widget build(BuildContext context) {
    if (peerUid.isEmpty) return const SizedBox.shrink();
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future:
          FirebaseFirestore.instance.collection('directory').doc(peerUid).get(),
      builder: (context, snap) {
        final name = (snap.data?.data()?['name'] ?? '') as String;
        final shown = name.isEmpty ? 'مستخدم' : name;
        return ListTile(
          leading: AvatarCircle(
              avatar: (snap.data?.data()?['avatar'] ?? '') as String),
          title: Text(shown),
          subtitle: Row(children: [
            Icon(Icons.lock, size: 14, color: mutedOf(context)),
            const SizedBox(width: 4),
            Text('محادثة مشفرة', style: TextStyle(color: mutedOf(context))),
          ]),
          trailing: updatedAt == null
              ? null
              : Text(
                  TimeOfDay.fromDateTime(updatedAt!.toDate()).format(context),
                  style: TextStyle(fontSize: 12, color: mutedOf(context))),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => ChatScreen(peerUid: peerUid, peerName: shown))),
        );
      },
    );
  }
}

/// محادثة فردية مشفرة من طرف إلى طرف.
class ChatScreen extends StatefulWidget {
  final String peerUid;
  final String peerName;
  const ChatScreen({super.key, required this.peerUid, required this.peerName});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  late final String _me;
  late final String _chatId;
  late final CollectionReference<Map<String, dynamic>> _messages;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream;

  SecretKey? _key;
  String? _myPub;
  String? _peerPub;
  bool _keyChanged = false;
  bool _ready = false;
  _Panel _panel = _Panel.none;
  String? _replyId;
  String _replyBy = '';
  String _replyPreview = '';
  DocumentReference<Map<String, dynamic>>? _editRef;
  Payload? _editOriginal;
  bool _searching = false;
  String _query = '';
  String? _setupError;
  final Map<String, Future<String>> _decrypted = {};
  final Set<String> _marked = {};

  @override
  void initState() {
    super.initState();
    _me = FirebaseAuth.instance.currentUser!.uid;
    _chatId = chatIdFor(_me, widget.peerUid);
    _messages = FirebaseFirestore.instance
        .collection('chats')
        .doc(_chatId)
        .collection('messages');
    _stream =
        _messages.orderBy('createdAt', descending: true).limit(200).snapshots();
    ScreenGuard.onScreenshot = _reportScreenshot;
    _setup();
  }

  @override
  void dispose() {
    ScreenGuard.onScreenshot = null;
    _controller.dispose();
    super.dispose();
  }

  Future<void> _setup() async {
    try {
      final peerDoc = await FirebaseFirestore.instance
          .collection('directory')
          .doc(widget.peerUid)
          .get();
      final peerPub = (peerDoc.data()?['publicKey'] ?? '') as String;
      if (peerPub.isEmpty) {
        if (mounted) {
          setState(() => _setupError =
              'هذا المستخدم لم يجهّز مفتاح التشفير بعد. اطلب منه فتح التطبيق.');
        }
        return;
      }
      final myPub = await CryptoService.publicKeyBase64(_me);
      final pinned = await CryptoService.pinnedKey(_me, widget.peerUid);
      if (pinned == null) {
        await CryptoService.pinKey(_me, widget.peerUid, peerPub);
      }
      final key = await CryptoService.chatKey(
          myUid: _me, peerPub: peerPub, chatId: _chatId);
      if (!mounted) return;
      setState(() {
        _peerPub = peerPub;
        _myPub = myPub;
        _key = key;
        _keyChanged = pinned != null && pinned != peerPub;
        _ready = true;
      });
    } catch (e) {
      if (mounted) setState(() => _setupError = 'تعذر تجهيز التشفير: $e');
    }
  }

  Future<String> _decryptDoc(String id, Map<String, dynamic> d) {
    return _decrypted.putIfAbsent('$id|${(d['ciphertext'] ?? '').hashCode}',
        () async {
      try {
        return await CryptoService.decryptText(
          key: _key!,
          chatId: _chatId,
          senderId: (d['senderId'] ?? '') as String,
          data: (d['ciphertext'] ?? '') as String,
        );
      } catch (_) {
        return 'تعذر فك تشفير هذه الرسالة';
      }
    });
  }

  Future<void> _send() {
    if (_editRef != null) return _submitEdit();
    return _sendText(_controller.text.trim(), clearInput: true);
  }

  String get _replyName => _replyBy == _me ? 'أنت' : widget.peerName;

  void _startReply(QueryDocumentSnapshot<Map<String, dynamic>> doc, Payload p) {
    setState(() {
      _replyId = doc.id;
      _replyBy = (doc.data()['senderId'] ?? '') as String;
      _replyPreview = previewOf(p.text);
      _editRef = null;
      _editOriginal = null;
    });
  }

  void _startEdit(QueryDocumentSnapshot<Map<String, dynamic>> doc, Payload p) {
    setState(() {
      _editRef = doc.reference;
      _editOriginal = p;
      _replyId = null;
    });
    _controller.text = p.text;
  }

  void _cancelCompose() {
    final wasEditing = _editRef != null;
    setState(() {
      _replyId = null;
      _editRef = null;
      _editOriginal = null;
    });
    if (wasEditing) _controller.clear();
  }

  Future<void> _submitEdit() async {
    final ref = _editRef;
    final original = _editOriginal;
    final key = _key;
    final text = _controller.text.trim();
    if (ref == null || original == null || key == null || text.isEmpty) return;
    try {
      final payload = Payload(text,
              replyId: original.replyId,
              replyBy: original.replyBy,
              replyPreview: original.replyPreview)
          .encode();
      final enc = await CryptoService.encryptText(
          key: key, chatId: _chatId, senderId: _me, plain: payload);
      await ref.update({'ciphertext': enc, 'edited': true});
      _controller.clear();
      if (mounted) {
        setState(() {
          _editRef = null;
          _editOriginal = null;
        });
      }
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('تعذر التعديل (${e.code})')));
    }
  }

  Future<void> _messageMenu(
      QueryDocumentSnapshot<Map<String, dynamic>> doc, bool mine) async {
    final raw = await _decryptDoc(doc.id, doc.data());
    final p = Payload.decode(raw);
    final canEdit = mine && !p.text.startsWith('sticker:');
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.reply),
              title: const Text('رد'),
              onTap: () {
                Navigator.of(ctx).pop();
                _startReply(doc, p);
              },
            ),
            if (canEdit)
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('تعديل'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _startEdit(doc, p);
                },
              ),
            if (mine)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('حذف عند الجميع'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _deleteForAll(doc.reference);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _filterDocs(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) async {
    final q = _query.toLowerCase();
    final out = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (final d in docs) {
      final data = d.data();
      if (data['deleted'] == true || (data['type'] ?? 'text') != 'text') {
        continue;
      }
      final raw = await _decryptDoc(d.id, data);
      if (Payload.decode(raw).text.toLowerCase().contains(q)) out.add(d);
    }
    return out;
  }

  Widget _composeBanner() {
    final editing = _editRef != null;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(10, 6, 10, 0),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.olive.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(10),
        border: const BorderDirectional(
            start: BorderSide(color: AppColors.gold, width: 3)),
      ),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(editing ? 'تعديل الرسالة' : 'رد على $_replyName',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: AppColors.gold)),
              if (!editing)
                Text(_replyPreview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: mutedOf(context))),
            ],
          ),
        ),
        IconButton(
          tooltip: 'إلغاء',
          icon: const Icon(Icons.close),
          onPressed: _cancelCompose,
        ),
      ]),
    );
  }

  Widget _quote(Payload p, Color fg) {
    if (p.replyId == null) return const SizedBox.shrink();
    final who = p.replyBy == _me ? 'أنت' : widget.peerName;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: const BorderDirectional(
            start: BorderSide(color: AppColors.gold, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(who,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.gold)),
          Text(p.replyPreview ?? '',
              maxLines: 2, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: fg)),
        ],
      ),
    );
  }

  void _togglePanel() {
    if (_panel == _Panel.none) {
      FocusScope.of(context).unfocus();
      setState(() => _panel = _Panel.emoji);
    } else {
      setState(() => _panel = _Panel.none);
    }
  }

  Widget _panelView() {
    return SizedBox(
      height: 300,
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          TextButton(
            onPressed: () => setState(() => _panel = _Panel.emoji),
            child: Text('إيموجي',
                style: TextStyle(
                    fontWeight: _panel == _Panel.emoji
                        ? FontWeight.bold
                        : FontWeight.normal)),
          ),
          TextButton(
            onPressed: () => setState(() => _panel = _Panel.stickers),
            child: Text('ملصقات COMMAND',
                style: TextStyle(
                    fontWeight: _panel == _Panel.stickers
                        ? FontWeight.bold
                        : FontWeight.normal)),
          ),
        ]),
        Expanded(
          child: _panel == _Panel.emoji
              ? EmojiPicker(textEditingController: _controller)
              : StickerPicker(onPick: (s) {
                  setState(() => _panel = _Panel.none);
                  _sendText('sticker:${s.id}');
                }),
        ),
      ]),
    );
  }

  Future<void> _sendText(String text, {bool clearInput = false}) async {
    final key = _key;
    if (text.isEmpty || key == null || _keyChanged) return;
    if (clearInput) _controller.clear();
    try {
      final payload = Payload(text,
              replyId: _replyId,
              replyBy: _replyId == null ? null : _replyBy,
              replyPreview: _replyId == null ? null : _replyPreview)
          .encode();
      if (_replyId != null && mounted) setState(() => _replyId = null);
      final enc = await CryptoService.encryptText(
          key: key, chatId: _chatId, senderId: _me, plain: payload);
      final members = [_me, widget.peerUid]..sort();
      await FirebaseFirestore.instance.collection('chats').doc(_chatId).set({
        'members': members,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await _messages.add({
        'senderId': _me,
        'type': 'text',
        'ciphertext': enc,
        'createdAt': FieldValue.serverTimestamp(),
        'deleted': false,
      });
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('تعذر الإرسال (${e.code})')));
    }
  }

  Future<void> _deleteForAll(DocumentReference<Map<String, dynamic>> ref) async {
    try {
      await ref.update({'deleted': true, 'ciphertext': ''});
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('تعذر الحذف (${e.code})')));
    }
  }

  Future<void> _reportScreenshot() async {
    if (!_ready) return;
    try {
      await _messages.add({
        'senderId': _me,
        'type': 'screenshot',
        'ciphertext': '',
        'createdAt': FieldValue.serverTimestamp(),
        'deleted': false,
      });
    } catch (_) {}
  }

  void _markRead(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    for (final d in docs) {
      final data = d.data();
      if (data['senderId'] != _me &&
          data['readAt'] == null &&
          !_marked.contains(d.id)) {
        _marked.add(d.id);
        d.reference
            .update({'readAt': FieldValue.serverTimestamp()}).catchError((_) {});
      }
    }
  }

  void _showSafety() {
    final mine = _myPub;
    final peer = _peerPub;
    if (mine == null || peer == null) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('رمز الأمان'),
        content: FutureBuilder<String>(
          future: CryptoService.safetyNumber(mine, peer),
          builder: (context, snap) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(snap.data ?? '...',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 12),
              const Text(
                  'قارن هذا الرمز مع الطرف الآخر شخصياً أو بمكالمة. إن تطابق فلا أحد يعترض محادثتكما. وإن اختلف فلا تثق بالمحادثة.',
                  textAlign: TextAlign.center),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إغلاق')),
        ],
      ),
    );
  }

  Widget _bubble(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final mine = d['senderId'] == _me;
    final type = (d['type'] ?? 'text') as String;
    final dark = Theme.of(context).brightness == Brightness.dark;

    if (type == 'screenshot') {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: dark ? AppColors.surface : const Color(0xFFE4E6DC),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.screenshot, size: 16, color: accentOf(context)),
            const SizedBox(width: 6),
            Text(
                mine
                    ? 'أخذتَ لقطة شاشة'
                    : '${widget.peerName} أخذ لقطة شاشة',
                style: TextStyle(fontSize: 12, color: mutedOf(context))),
          ]),
        ),
      );
    }

    final deleted = d['deleted'] == true;
    final ts = d['createdAt'] as Timestamp?;
    final read = d['readAt'] != null;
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
          final p = Payload.decode(snap.data ?? '...');
          Widget body = Text(p.text, style: TextStyle(color: fg));
          if (p.text.startsWith('sticker:')) {
            final s = stickerById(p.text.substring(8));
            if (s != null) body = StickerView(sticker: s, size: 120);
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_quote(p, fg), body],
          );
        },
      );
    }

    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: GestureDetector(
        onLongPress: deleted ? null : () => _messageMenu(doc, mine),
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
              content,
              const SizedBox(height: 4),
              Row(mainAxisSize: MainAxisSize.min, children: [
                if (d['edited'] == true)
                  Text('معدّلة  ',
                      style: TextStyle(
                          fontSize: 11, color: fg.withValues(alpha: 0.75))),
                Text(
                    ts == null
                        ? ''
                        : TimeOfDay.fromDateTime(ts.toDate()).format(context),
                    style: TextStyle(
                        fontSize: 11, color: fg.withValues(alpha: 0.75))),
                if (mine && !deleted) ...[
                  const SizedBox(width: 4),
                  Icon(
                    ts == null
                        ? Icons.schedule
                        : (read ? Icons.done_all : Icons.done),
                    size: 14,
                    color: read ? AppColors.gold : fg.withValues(alpha: 0.75),
                  ),
                ],
              ]),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                    hintText: 'بحث في المحادثة',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none),
                onChanged: (v) => setState(() => _query = v.trim()),
              )
            : Row(children: [
                Flexible(child: Text(widget.peerName)),
                const SizedBox(width: 6),
                const Icon(Icons.lock, size: 16, color: AppColors.gold),
              ]),
        actions: [
          IconButton(
            tooltip: _searching ? 'إغلاق البحث' : 'بحث',
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _searching = !_searching;
              _query = '';
            }),
          ),
          IconButton(
            tooltip: 'رمز الأمان',
            icon: const Icon(Icons.verified_user_outlined),
            onPressed: _ready ? _showSafety : null,
          ),
        ],
      ),
      body: _setupError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(_setupError!, textAlign: TextAlign.center),
              ),
            )
          : !_ready
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    if (_keyChanged)
                      Container(
                        width: double.infinity,
                        color: const Color(0xFF5A3A00),
                        padding: const EdgeInsets.all(12),
                        child: Column(children: [
                          const Text(
                              'تغيّر مفتاح الأمان لهذا المستخدم (ربما أعاد تثبيت التطبيق). تحقق من رمز الأمان قبل المتابعة.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white)),
                          TextButton(
                            onPressed: () async {
                              await CryptoService.pinKey(
                                  _me, widget.peerUid, _peerPub!);
                              if (mounted) setState(() => _keyChanged = false);
                            },
                            child: const Text('قبول المفتاح الجديد',
                                style: TextStyle(color: AppColors.gold)),
                          ),
                        ]),
                      ),
                    Expanded(
                      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: _stream,
                        builder: (context, snap) {
                          if (snap.hasError) {
                            return Center(
                                child: Text('تعذر التحميل: ${snap.error}'));
                          }
                          if (!snap.hasData) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          final docs = snap.data!.docs;
                          WidgetsBinding.instance
                              .addPostFrameCallback((_) => _markRead(docs));
                          if (docs.isEmpty) {
                            return Center(
                                child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: Text(
                                  'ابدأ المحادثة. الرسائل مشفرة من طرف إلى طرف.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: mutedOf(context))),
                            ));
                          }
                          if (_query.isEmpty) {
                            return ListView.builder(
                              reverse: true,
                              padding: const EdgeInsets.all(16),
                              itemCount: docs.length,
                              itemBuilder: (context, i) => _bubble(docs[i]),
                            );
                          }
                          return FutureBuilder<
                              List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
                            future: _filterDocs(docs),
                            builder: (context, fs) {
                              final shown = fs.data;
                              if (shown == null) {
                                return const Center(
                                    child: CircularProgressIndicator());
                              }
                              if (shown.isEmpty) {
                                return Center(
                                    child: Text('لا نتائج',
                                        style: TextStyle(
                                            color: mutedOf(context))));
                              }
                              return ListView.builder(
                                reverse: true,
                                padding: const EdgeInsets.all(16),
                                itemCount: shown.length,
                                itemBuilder: (context, i) => _bubble(shown[i]),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_replyId != null || _editRef != null)
                            _composeBanner(),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                IconButton(
                                  tooltip: 'إيموجي وملصقات',
                                  icon: Icon(_panel == _Panel.none
                                      ? Icons.emoji_emotions_outlined
                                      : Icons.keyboard),
                                  onPressed: _keyChanged ? null : _togglePanel,
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: _controller,
                                    enabled: !_keyChanged,
                                    onTap: () {
                                      if (_panel != _Panel.none) {
                                        setState(() => _panel = _Panel.none);
                                      }
                                    },
                                    decoration: const InputDecoration(
                                        hintText: 'اكتب رسالة'),
                                    onSubmitted: (_) => _send(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton.filled(
                                  tooltip: 'إرسال',
                                  onPressed: _keyChanged ? null : _send,
                                  icon: const Icon(Icons.send),
                                ),
                              ],
                            ),
                          ),
                          if (_panel != _Panel.none) _panelView(),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}
