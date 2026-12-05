import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// التشفير من طرف إلى طرف: تبادل مفاتيح X25519 ثم AES-256-GCM.
/// المفتاح الخاص لا يغادر الجهاز أبداً.
/// تنبيه: لا يوفّر هذا التصميم السرية الأمامية (forward secrecy)، ولم يُراجَع أمنياً بعد.
class CryptoService {
  static const _storage = FlutterSecureStorage();
  static final _x25519 = X25519();
  static final _aes = AesGcm.with256bits();

  static String _seedKey(String uid) => 'cmd_x25519_seed_$uid';
  static String _pinKey(String me, String peer) => 'cmd_pin_${me}_$peer';

  static Future<SimpleKeyPair> _loadOrCreate(String uid) async {
    final stored = await _storage.read(key: _seedKey(uid));
    if (stored != null) {
      return _x25519.newKeyPairFromSeed(base64Decode(stored));
    }
    final rng = Random.secure();
    final seed = List<int>.generate(32, (_) => rng.nextInt(256));
    await _storage.write(key: _seedKey(uid), value: base64Encode(seed));
    return _x25519.newKeyPairFromSeed(seed);
  }

  /// المفتاح العام (آمن للنشر) بصيغة base64.
  static Future<String> publicKeyBase64(String uid) async {
    final pair = await _loadOrCreate(uid);
    final pub = await pair.extractPublicKey();
    return base64Encode(pub.bytes);
  }

  /// المفتاح العام للطرف الآخر كما رأيناه أول مرة (لاكتشاف تغيّره).
  static Future<String?> pinnedKey(String me, String peer) =>
      _storage.read(key: _pinKey(me, peer));

  static Future<void> pinKey(String me, String peer, String key) =>
      _storage.write(key: _pinKey(me, peer), value: key);

  /// مفتاح المحادثة المشترك بين الطرفين.
  static Future<SecretKey> chatKey({
    required String myUid,
    required String peerPub,
    required String chatId,
  }) async {
    final pair = await _loadOrCreate(myUid);
    final peer =
        SimplePublicKey(base64Decode(peerPub), type: KeyPairType.x25519);
    final shared =
        await _x25519.sharedSecretKey(keyPair: pair, remotePublicKey: peer);
    final hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
    return hkdf.deriveKey(
      secretKey: shared,
      nonce: utf8.encode(chatId),
      info: utf8.encode('command-chat-v1'),
    );
  }

  static List<int> _aad(String chatId, String senderId) =>
      utf8.encode('$chatId|$senderId');

  static Future<String> encryptText({
    required SecretKey key,
    required String chatId,
    required String senderId,
    required String plain,
  }) async {
    final box = await _aes.encrypt(
      utf8.encode(plain),
      secretKey: key,
      aad: _aad(chatId, senderId),
    );
    return base64Encode(box.concatenation());
  }

  static Future<String> decryptText({
    required SecretKey key,
    required String chatId,
    required String senderId,
    required String data,
  }) async {
    final box = SecretBox.fromConcatenation(
      base64Decode(data),
      nonceLength: 12,
      macLength: 16,
    );
    final clear = await _aes.decrypt(box,
        secretKey: key, aad: _aad(chatId, senderId));
    return utf8.decode(clear);
  }

  // ===== مفاتيح المجموعات =====

  static Future<SecretKey> newGroupKey() => _aes.newSecretKey();

  static Future<SecretKey> _pairKey(
      String myUid, String peerPub, String salt, String info) async {
    final pair = await _loadOrCreate(myUid);
    final peer =
        SimplePublicKey(base64Decode(peerPub), type: KeyPairType.x25519);
    final shared =
        await _x25519.sharedSecretKey(keyPair: pair, remotePublicKey: peer);
    final hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
    return hkdf.deriveKey(
      secretKey: shared,
      nonce: utf8.encode(salt),
      info: utf8.encode(info),
    );
  }

  /// يغلّف مفتاح المجموعة بحيث لا يفتحه إلا العضو المقصود.
  static Future<String> wrapGroupKey({
    required String myUid,
    required String memberUid,
    required String memberPub,
    required String gid,
    required int version,
    required SecretKey groupKey,
  }) async {
    final k = await _pairKey(
        myUid, memberPub, 'group:$gid', 'command-group-wrap-v1');
    final bytes = await groupKey.extractBytes();
    final box = await _aes.encrypt(bytes,
        secretKey: k, aad: utf8.encode('$gid|$version|$memberUid'));
    return base64Encode(box.concatenation());
  }

  static Future<SecretKey> unwrapGroupKey({
    required String myUid,
    required String wrapperPub,
    required String gid,
    required int version,
    required String wrapped,
  }) async {
    final k = await _pairKey(
        myUid, wrapperPub, 'group:$gid', 'command-group-wrap-v1');
    final box = SecretBox.fromConcatenation(base64Decode(wrapped),
        nonceLength: 12, macLength: 16);
    final bytes = await _aes.decrypt(box,
        secretKey: k, aad: utf8.encode('$gid|$version|$myUid'));
    return SecretKey(bytes);
  }

  /// رمز الأمان: يجب أن يتطابق عند الطرفين، وإلا فهناك اعتراض أو تغيير مفتاح.
  static Future<String> safetyNumber(String keyA, String keyB) async {
    final list = [keyA, keyB]..sort();
    final hash = await Sha256().hash(utf8.encode(list.join('|')));
    final b = hash.bytes;
    final groups = <String>[];
    for (var i = 0; i < 12; i++) {
      final v = (b[i * 2] << 8) | b[i * 2 + 1];
      groups.add((v % 100000).toString().padLeft(5, '0'));
    }
    return groups.join(' ');
  }
}
