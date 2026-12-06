import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:command_app/core/theme.dart';

class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.22),
      child: Image.asset(
        'assets/logo.jpg',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}

void showSoon(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('تُفعَّل في مرحلة لاحقة')),
  );
}

/// صورة المستخدم (صغيرة ومضغوطة، مخزنة كنص base64).
class AvatarCircle extends StatelessWidget {
  final String avatar;
  final double radius;
  const AvatarCircle({super.key, this.avatar = '', this.radius = 20});

  @override
  Widget build(BuildContext context) {
    Uint8List? bytes;
    if (avatar.isNotEmpty) {
      try {
        bytes = base64Decode(avatar);
      } catch (_) {}
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.olive,
      backgroundImage: bytes == null ? null : MemoryImage(bytes),
      child: bytes == null
          ? Icon(Icons.person, color: Colors.white, size: radius)
          : null,
    );
  }
}
