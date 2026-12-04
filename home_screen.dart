import 'package:flutter/material.dart';
import 'package:command_app/core/app_user.dart';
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

  Widget _body() {
    switch (_index) {
      case 0:
        return const _ChatsTab();
      case 1:
        return const _ContactsTab();
      case 2:
        return const _GroupsTab();
      default:
        return SettingsTab(user: widget.user);
    }
  }

  Widget? _fab() {
    if (_index == 1) {
      return FloatingActionButton.extended(
        onPressed: () => showSoon(context),
        icon: const Icon(Icons.person_add),
        label: const Text('دعوة'),
      );
    }
    if (_index == 2) {
      return FloatingActionButton.extended(
        onPressed: () => showSoon(context),
        icon: const Icon(Icons.group_add),
        label: const Text('مجموعة جديدة'),
      );
    }
    return null;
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
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                builder: (_) => ProfileScreen(user: widget.user))),
          ),
        ],
      ),
      body: _body(),
      floatingActionButton: _fab(),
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

class _Avatar extends StatelessWidget {
  final IconData icon;
  const _Avatar(this.icon);

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      backgroundColor: AppColors.olive,
      child: Icon(icon, color: Colors.white),
    );
  }
}

class _ChatsTab extends StatelessWidget {
  const _ChatsTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        for (final name in ['محادثة ١', 'محادثة ٢'])
          ListTile(
            leading: const _Avatar(Icons.person),
            title: Text(name),
            subtitle:
                Text('نموذج تصميم', style: TextStyle(color: mutedOf(context))),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ChatScreen(title: name))),
          ),
      ],
    );
  }
}

class _ContactsTab extends StatefulWidget {
  const _ContactsTab();

  @override
  State<_ContactsTab> createState() => _ContactsTabState();
}

class _ContactsTabState extends State<_ContactsTab> {
  static const _names = ['مستخدم نموذجي ١', 'مستخدم نموذجي ٢', 'مستخدم نموذجي ٣'];
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final shown = _names.where((n) => n.contains(_query.trim())).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'بحث في جهات الاتصال',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? Center(
                  child: Text('لا نتائج',
                      style: TextStyle(color: mutedOf(context))))
              : ListView(
                  children: [
                    for (final n in shown)
                      ListTile(
                        leading: const _Avatar(Icons.person),
                        title: Text(n),
                        subtitle: Text('نموذج تصميم · نشط',
                            style: TextStyle(color: mutedOf(context))),
                        trailing: IconButton(
                          tooltip: 'بدء محادثة',
                          icon: const Icon(Icons.chat),
                          onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                  builder: (_) => ChatScreen(title: n))),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _GroupsTab extends StatelessWidget {
  const _GroupsTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        for (final name in ['مجموعة ١', 'مجموعة ٢'])
          ListTile(
            leading: const _Avatar(Icons.groups),
            title: Text(name),
            subtitle:
                Text('نموذج تصميم', style: TextStyle(color: mutedOf(context))),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ChatScreen(title: name, isGroup: true))),
          ),
      ],
    );
  }
}
