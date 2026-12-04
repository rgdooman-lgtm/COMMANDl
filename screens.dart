import 'package:flutter/material.dart';
import '../core/theme.dart';

class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.shield, size: size, color: AppColors.gold),
          Icon(Icons.shield, size: size * 0.82, color: AppColors.oliveDark),
          Icon(Icons.chat_bubble, size: size * 0.38, color: Colors.white),
        ],
      ),
    );
  }
}

void _soon(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('تُفعَّل في مرحلة لاحقة')),
  );
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Logo(size: 96),
                const SizedBox(height: 12),
                const Text('COMMAND',
                    style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 4,
                        color: AppColors.gold)),
                const SizedBox(height: 8),
                const Text('منصة تواصل احترافية — الدخول بدعوة فقط',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 32),
                const TextField(
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                      labelText: 'رقم الهاتف', hintText: '+963 ...'),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                            builder: (_) => const HomeScreen())),
                    child: const Text('إرسال رمز التحقق'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => _soon(context),
                    child: const Text('لدي رمز دعوة'),
                  ),
                ),
                const SizedBox(height: 20),
                const Text('للتواصل الإداري والعام غير الحساس فقط',
                    style: TextStyle(fontSize: 12, color: AppColors.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  Widget _body() {
    switch (_index) {
      case 0:
        return ListView(
          children: [
            for (final name in ['محادثة ١', 'محادثة ٢'])
              ListTile(
                leading: const CircleAvatar(
                    backgroundColor: AppColors.olive,
                    child: Icon(Icons.person, color: Colors.white)),
                title: Text(name),
                subtitle: const Text('نموذج تصميم',
                    style: TextStyle(color: AppColors.muted)),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ChatScreen(title: name))),
              ),
          ],
        );
      case 1:
        return const Center(child: Text('جهات الاتصال — قريباً'));
      case 2:
        return const Center(child: Text('المجموعات — قريباً'));
      default:
        return ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.admin_panel_settings,
                  color: AppColors.gold),
              title: const Text('لوحة الإدارة'),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const AdminScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.gold),
              title: const Text('تسجيل الخروج'),
              onTap: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const LoginScreen())),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Logo(size: 32),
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
            onPressed: () => _soon(context),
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

class ChatScreen extends StatefulWidget {
  final String title;
  const ChatScreen({super.key, required this.title});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final List<String> _messages = [];

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _messages.add(text));
    _controller.clear();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? const Center(
                    child: Text('ابدأ المحادثة',
                        style: TextStyle(color: AppColors.muted)))
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final m in _messages)
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.olive,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(m),
                          ),
                        ),
                    ],
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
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
          ),
        ],
      ),
    );
  }
}

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const items = [
      'الموافقة على الحسابات',
      'إنشاء دعوة',
      'إدارة المستخدمين',
      'إدارة المجموعات',
      'الصلاحيات والمشرفون',
      'سجل الإجراءات الإدارية',
      'الأعطال التقنية',
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('لوحة الإدارة')),
      body: ListView(
        children: [
          for (final t in items)
            ListTile(
              title: Text(t),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => _soon(context),
            ),
        ],
      ),
    );
  }
}
