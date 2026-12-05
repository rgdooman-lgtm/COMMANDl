import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cryptography/cryptography.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:command_app/core/crypto_service.dart';

/// منطق المجموعات المشفرة (بدون واجهة).
/// لكل مجموعة مفتاح AES سري يُغلَّف لكل عضو بمفتاحه العام.
/// عند إزالة عضو أو مغادرته يُنشأ مفتاح جديد (نسخة جديدة).
class GroupService {
  static final _db = FirebaseFirestore.instance;
  static final Map<String, SecretKey> _cache = {};

  static String get _me => FirebaseAuth.instance.currentUser!.uid;

  static Future<Map<String, String>> directoryNames() async {
    final snap = await _db.collection('directory').get();
    return {
      for (final d in snap.docs) d.id: (d.data()['name'] ?? '') as String,
    };
  }

  static Future<Map<String, String>> _publicKeys(Iterable<String> uids) async {
    final out = <String, String>{};
    for (final u in uids) {
      final d = await _db.collection('directory').doc(u).get();
      final k = (d.data()?['publicKey'] ?? '') as String;
      if (k.isNotEmpty) out[u] = k;
    }
    return out;
  }

  static Future<void> _writeKeys(String gid, SecretKey key, int version,
      List<String> members, Map<String, String> pubs) async {
    final batch = _db.batch();
    for (final m in members) {
      final wrapped = await CryptoService.wrapGroupKey(
        myUid: _me,
        memberUid: m,
        memberPub: pubs[m]!,
        gid: gid,
        version: version,
        groupKey: key,
      );
      batch.set(
        _db.collection('groups').doc(gid).collection('keys').doc('${m}_$version'),
        {'uid': m, 'version': version, 'wrappedBy': _me, 'wrapped': wrapped},
      );
    }
    await batch.commit();
  }

  static Future<String> createGroup(String name, List<String> others) async {
    final members = {...others, _me}.toList()..sort();
    final pubs = await _publicKeys(members);
    if (pubs.length != members.length) {
      throw 'بعض الأعضاء لم يجهّزوا مفتاح التشفير بعد (يجب أن يفتحوا التطبيق مرة)';
    }
    final ref = _db.collection('groups').doc();
    await ref.set({
      'name': name,
      'members': members,
      'admins': [_me],
      'createdBy': _me,
      'keyVersion': 1,
      'needsRotation': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    final key = await CryptoService.newGroupKey();
    await _writeKeys(ref.id, key, 1, members, pubs);
    _cache['${ref.id}_1'] = key;
    return ref.id;
  }

  /// مفتاح المجموعة لنسخة معينة، أو null إن لم يكن لدينا.
  static Future<SecretKey?> keyFor(String gid, int version) async {
    final ck = '${gid}_$version';
    final cached = _cache[ck];
    if (cached != null) return cached;
    try {
      final doc = await _db
          .collection('groups')
          .doc(gid)
          .collection('keys')
          .doc('${_me}_$version')
          .get();
      if (!doc.exists) return null;
      final d = doc.data()!;
      final wrapper =
          await _db.collection('directory').doc(d['wrappedBy'] as String).get();
      final wrapperPub = wrapper.data()?['publicKey'] as String?;
      if (wrapperPub == null || wrapperPub.isEmpty) return null;
      final key = await CryptoService.unwrapGroupKey(
        myUid: _me,
        wrapperPub: wrapperPub,
        gid: gid,
        version: version,
        wrapped: d['wrapped'] as String,
      );
      _cache[ck] = key;
      return key;
    } catch (_) {
      return null;
    }
  }

  static Future<void> sendText(String gid, int version, String text) async {
    final key = await keyFor(gid, version);
    if (key == null) throw 'لا تملك مفتاح هذه المجموعة';
    final enc = await CryptoService.encryptText(
        key: key, chatId: gid, senderId: _me, plain: text);
    await _db.collection('groups').doc(gid).collection('messages').add({
      'senderId': _me,
      'type': 'text',
      'ciphertext': enc,
      'keyVersion': version,
      'createdAt': FieldValue.serverTimestamp(),
      'deleted': false,
    });
  }

  /// إضافة عضو: يحصل على مفتاح النسخة الحالية فقط (لا يقرأ ما قبل انضمامه).
  static Future<void> addMember(String gid, int version, String newUid) async {
    final key = await keyFor(gid, version);
    if (key == null) throw 'لا تملك مفتاح المجموعة';
    final pubs = await _publicKeys([newUid]);
    if (pubs[newUid] == null) {
      throw 'هذا المستخدم لم يجهّز مفتاح التشفير بعد';
    }
    await _writeKeys(gid, key, version, [newUid], pubs);
    await _db.collection('groups').doc(gid).update({
      'members': FieldValue.arrayUnion([newUid]),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// مفتاح جديد للأعضاء المتبقين فقط (بعد إزالة أو مغادرة عضو).
  static Future<void> rotate(
      String gid, List<String> members, int currentVersion) async {
    final pubs = await _publicKeys(members);
    final ok = members.where(pubs.containsKey).toList();
    final newVersion = currentVersion + 1;
    final key = await CryptoService.newGroupKey();
    await _writeKeys(gid, key, newVersion, ok, pubs);
    _cache['${gid}_$newVersion'] = key;
    await _db.collection('groups').doc(gid).update({
      'members': ok,
      'keyVersion': newVersion,
      'needsRotation': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> removeMember(
      String gid, List<String> members, int version, String uid) async {
    await rotate(gid, members.where((m) => m != uid).toList(), version);
    await _db.collection('groups').doc(gid).update({
      'admins': FieldValue.arrayRemove([uid]),
    });
  }

  static Future<void> leave(
      String gid, List<String> members, List<String> admins) async {
    await _db.collection('groups').doc(gid).update({
      'members': members.where((m) => m != _me).toList(),
      'admins': admins.where((a) => a != _me).toList(),
      'needsRotation': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
