import 'package:flutter/material.dart';
import 'package:command_app/core/theme.dart';
import 'package:command_app/core/widgets.dart';

class _Msg {
  final String text;
  final String time;
  const _Msg(this.text, this.time);
}

class ChatScreen extends StatefulWidget {
  final String title;
  final bool isGroup;
  const ChatScreen({super.key, required this.title, this.isGroup = false});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final List<_Msg> _messages = [];

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _messages.add(_Msg(text, TimeOfDay.now().format(context))));
    _controller.clear();
  }

  void _groupInfo() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final t in [
              'أعضاء المجموعة',
              'تعديل الاسم والصورة',
              'صلاحيات الأعضاء',
              'كتم الإشعارات',
              'مغادرة المجموعة',
            ])
              ListTile(
                title: Text(t),
                onTap: () {
                  Navigator.of(ctx).pop();
                  showSoon(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (widget.isGroup)
            IconButton(
              tooltip: 'معلومات المجموعة',
              icon: const Icon(Icons.info_outline),
              onPressed: _groupInfo,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Text('ابدأ المحادثة',
                        style: TextStyle(color: mutedOf(context))))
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
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.text,
                                    style:
                                        const TextStyle(color: Colors.white)),
                                const SizedBox(height: 4),
                                Text('${m.time}  ✓',
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFFDDE0D0))),
                              ],
                            ),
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
