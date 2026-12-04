import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// مفاتيح التشفير للجهاز. المفتاح الخاص لا يغادر الجهاز أبداً.
class CryptoService {
  static const _storage = FlutterSecureStorage();
  static final _algo = X25519();

  static String _storageKey(String uid) => 'cmd_x25519_seed_$uid';

  static Future<SimpleKeyPair> _loadOrCreate(String uid) async {
    final stored = await _storage.read(key: _storageKey(uid));
    if (stored != null) {
      return _algo.newKeyPairFromSeed(base64Decode(stored));
    }
    final rng = Random.secure();
    final seed = List<int>.generate(32, (_) => rng.nextInt(256));
    await _storage.write(key: _storageKey(uid), value: base64Encode(seed));
    return _algo.newKeyPairFromSeed(seed);
  }

  /// المفتاح العام (آمن للنشر) بصيغة base64.
  static Future<String> publicKeyBase64(String uid) async {
    final pair = await _loadOrCreate(uid);
    final pub = await pair.extractPublicKey();
    return base64Encode(pub.bytes);
  }
}
