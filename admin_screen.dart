import 'package:flutter/material.dart';
import 'package:command_app/core/widgets.dart';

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
              onTap: () => showSoon(context),
            ),
        ],
      ),
    );
  }
}
