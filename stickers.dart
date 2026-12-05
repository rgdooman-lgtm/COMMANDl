import 'package:flutter/material.dart';
import 'package:command_app/core/theme.dart';

/// ملصقات COMMAND الأصلية: إيموجي وعبارة عربية داخل إطار بهوية التطبيق.
class Sticker {
  final String id;
  final String emoji;
  final String label;
  const Sticker(this.id, this.emoji, this.label);
}

const List<Sticker> commandStickers = [
  Sticker('ok', '👍', 'تمام'),
  Sticker('great', '👌', 'ممتاز'),
  Sticker('thanks', '🙏', 'شكراً'),
  Sticker('welcome', '🤝', 'أهلاً بك'),
  Sticker('received', '📨', 'تم الاستلام'),
  Sticker('done', '✅', 'تم'),
  Sticker('wait', '⏳', 'انتظر'),
  Sticker('coming', '🚶', 'في الطريق'),
  Sticker('congrats', '🎉', 'مبروك'),
  Sticker('morning', '☀️', 'صباح الخير'),
  Sticker('evening', '🌙', 'مساء الخير'),
  Sticker('sorry', '🙇', 'آسف'),
  Sticker('yes', '✔️', 'نعم'),
  Sticker('no', '❌', 'لا'),
  Sticker('order', '🎖️', 'أمرك'),
  Sticker('luck', '💪', 'بالتوفيق'),
  Sticker('love', '❤️', 'محبة'),
  Sticker('smile', '😄', 'ابتسم'),
  Sticker('laugh', '😂', 'ههه'),
  Sticker('think', '🤔', 'سأفكر'),
  Sticker('call', '📞', 'اتصل بي'),
  Sticker('now', '⏰', 'الآن'),
  Sticker('watch', '👀', 'أتابع'),
  Sticker('protect', '🛡️', 'بحفظ الله'),
];

Sticker? stickerById(String id) {
  for (final s in commandStickers) {
    if (s.id == id) return s;
  }
  return null;
}

class StickerView extends StatelessWidget {
  final Sticker sticker;
  final double size;
  const StickerView({super.key, required this.sticker, this.size = 110});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.olive, AppColors.oliveDark],
        ),
        borderRadius: BorderRadius.circular(size * 0.18),
        border: Border.all(color: AppColors.gold, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(sticker.emoji, style: TextStyle(fontSize: size * 0.42)),
          SizedBox(height: size * 0.04),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: size * 0.06),
            child: Text(
              sticker.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: size * 0.14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StickerPicker extends StatelessWidget {
  final void Function(Sticker) onPick;
  const StickerPicker({super.key, required this.onPick});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 4,
      padding: const EdgeInsets.all(10),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      children: [
        for (final s in commandStickers)
          InkWell(
            onTap: () => onPick(s),
            child: StickerView(sticker: s, size: 80),
          ),
      ],
    );
  }
}
