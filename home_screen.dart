import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:command_app/core/app_user.dart';
import 'package:command_app/core/crypto_service.dart';
import 'package:command_app/core/screen_guard.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/core/widgets.dart';
import 'package:command_app/features/chat/chat_screen.dart';
import 'package:command_app/features/profile/profile_screen.dart';
import 'package:command_app/features/settings/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppUser user;
  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _applyScreen();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.screenshotMode != widget.user.screenshotMode) {
      _applyScreen();
    }
    if (oldWidget.user.name != widget.user.name &&
        widget.user.name.isNotEmpty) {
      _syncSecurity();
    }
  }

  void _applyScreen() {
    final secure =
        widget.user.screenshotMode != 'notify' && !ScreenGuard.paused.value;
    ScreenGuard.setSecure(secure);
    ScreenGuard.watch(widget.user.screenshotMode == 'notify');
  }

  Future<void> _start() async {
    if (!mounted) return;
    if (widget.user.name.isEmpty) {
      await _askName();
    } else {
      await _syncSecurity();
    }
  }

  Future<void> _askName() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('اكتب اسمك'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration:
              const InputDecoration(hintText: 'الاسم الذي يراه الآخرون'),
        ),
        actions: [
          FilledButton(
            onPressed: () {
              final v = controller.text.trim();
              if (v.isNotEmpty) Navigator.of(ctx).pop(v);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .update({'name': name});
    } on FirebaseException catch (_) {}
  }

  /// ينشئ مفتاح التشفير على الجهاز وينشر المفتاح العام فقط في الدليل.
  Future<void> _syncSecurity() async {
    try {
      final uid = widget.user.uid;
      final pub = await CryptoService.publicKeyBase64(uid);
      final db = FirebaseFirestore.instance;
      if (widget.user.publicKey != pub) {
        await db.collection('users').doc(uid).update({'publicKey': pub});
      }
      await db.collection('directory').doc(uid).set({
        'name': widget.user.name,
        'publicKey': pub,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  Widget _body() {
    switch (_index) {
      case 0:
        return const ChatsTab();
      case 1:
        return const _ContactsTab();
      case 2:
        return const _EmptyTab(
            icon: Icons.groups_outlined,
            text: 'المجموعات المشفرة تأتي لاحقاً');
      default:
        return SettingsTab(user: widget.user);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Logo(size: 34),
          SizedBox(width: 10),
          Text('COMMAND',
              style: TextStyle(
                  color: AppColors.gold,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2)),
        ]),
        actions: [
          IconButton(
            tooltip: 'الإشعارات',
            icon: const Icon(Icons.notifications_none),
            onPressed: () => showSoon(context),
          ),
          IconButton(
            tooltip: 'الملف الشخصي',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ProfileScreen(user: widget.user))),
          ),
        ],
      ),
      body: _body(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline), label: 'المحادثات'),
          NavigationDestination(
              icon: Icon(Icons.contacts_outlined), label: 'جهات الاتصال'),
          NavigationDestination(
              icon: Icon(Icons.groups_outlined), label: 'المجموعات'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined), label: 'الإعدادات'),
        ],
      ),
    );
  }
}

class _EmptyTab extends StatelessWidget {
  final IconData icon;
  final String text;
  const _EmptyTab({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: mutedOf(context)),
            const SizedBox(height: 12),
            Text(text,
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedOf(context))),
          ],
        ),
      ),
    );
  }
}

class _ContactsTab extends StatefulWidget {
  const _ContactsTab();

  @override
  State<_ContactsTab> createState() => _ContactsTabState();
}

class _ContactsTabState extends State<_ContactsTab> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _stream = FirebaseFirestore.instance.collection('directory').snapshots();
  }

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'بحث في جهات الاتصال',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _query = v.trim()),
          ),
        ),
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
              final docs = snap.data!.docs.where((d) {
                if (d.id == myUid) return false;
                final name = (d.data()['name'] ?? '') as String;
                return _query.isEmpty || name.contains(_query);
              }).toList();
              if (docs.isEmpty) {
                return Center(
                    child: Text('لا توجد جهات اتصال مفعّلة بعد',
                        style: TextStyle(color: mutedOf(context))));
              }
              return ListView(
                children: [
                  for (final d in docs)
                    ListTile(
                      leading: const CircleAvatar(
                          backgroundColor: AppColors.olive,
                          child: Icon(Icons.person, color: Colors.white)),
                      title: Text(((d.data()['name'] ?? '') as String).isEmpty
                          ? 'مستخدم'
                          : d.data()['name'] as String),
                      subtitle: Text(
                          ((d.data()['publicKey'] ?? '') as String).isEmpty
                              ? 'مفتاح التشفير غير جاهز'
                              : 'مفتاح التشفير جاهز',
                          style: TextStyle(color: mutedOf(context))),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => ChatScreen(
                              peerUid: d.id,
                              peerName: ((d.data()['name'] ?? '') as String)
                                      .isEmpty
                                  ? 'مستخدم'
                                  : d.data()['name'] as String))),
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
