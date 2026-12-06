import 'dart:convert';

/// محتوى الرسالة قبل التشفير: نص، مع اقتباس اختياري عند الرد.
/// الاقتباس يُشفَّر مع الرسالة نفسها، فلا يراه الخادم.
class Payload {
  final String text;
  final String? replyId;
  final String? replyBy;
  final String? replyPreview;
  const Payload(this.text, {this.replyId, this.replyBy, this.replyPreview});

  static const _mark = '\u0001J';

  String encode() {
    if (replyId == null) return text;
    return _mark +
        jsonEncode({
          't': text,
          'r': {'id': replyId, 'b': replyBy, 'p': replyPreview},
        });
  }

  static Payload decode(String s) {
    if (!s.startsWith(_mark)) return Payload(s);
    try {
      final m = jsonDecode(s.substring(_mark.length)) as Map<String, dynamic>;
      final r = m['r'] as Map<String, dynamic>?;
      return Payload(
        (m['t'] ?? '') as String,
        replyId: r?['id'] as String?,
        replyBy: r?['b'] as String?,
        replyPreview: r?['p'] as String?,
      );
    } catch (_) {
      return Payload(s);
    }
  }
}

String previewOf(String text) {
  if (text.startsWith('sticker:')) return 'ملصق';
  return text.length > 60 ? '${text.substring(0, 60)}…' : text;
}
