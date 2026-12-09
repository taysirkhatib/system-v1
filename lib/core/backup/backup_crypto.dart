import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../legacy.dart';

/// Backup file format (.aosb):
///   "AOSB" | version (1 byte) | flags (1 byte, 1 = shop password) | salt (16) | nonce (12) | mac (16) | ciphertext
/// The database copy is gzip-compressed, then encrypted with AES-256-GCM. The key comes from
/// PBKDF2-SHA256 over the shop's backup password, or over a key built into the app when no
/// password is set (that only stops casual reading; set a password for real protection).
/// Backups from before the rename (.mzb, "MZNB") have the same layout and still open.
class BackupCrypto {
  static const extension = 'aosb';
  static const _magic = 'AOSB', _builtIn = 'atreaos-backup-v1|82250ee3-02aa-4aab-b781-01b100f24c2a';
  static const _iterations = 20000;

  static Future<SecretKey> _key(String password, List<int> salt, {required String builtIn}) => Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: _iterations,
    bits: 256,
  ).deriveKey(secretKey: SecretKey(utf8.encode(password.isEmpty ? builtIn : password)), nonce: salt);

  static Future<Uint8List> encrypt(List<int> plain, {String password = ''}) async {
    final rnd = Random.secure();
    final salt = List<int>.generate(16, (_) => rnd.nextInt(256));
    final key = await _key(password, salt, builtIn: _builtIn);
    final box = await AesGcm.with256bits().encrypt(gzip.encode(plain), secretKey: key);
    return Uint8List.fromList([..._magic.codeUnits, 1, password.isEmpty ? 0 : 1, ...salt, ...box.nonce, ...box.mac.bytes, ...box.cipherText]);
  }

  static bool _starts(List<int> data, String magic) => data.length > 50 && ascii.decode(data.sublist(0, 4), allowInvalid: true) == magic;

  static bool _isOld(List<int> data) => _starts(data, Legacy.backupMagic);

  static bool isBackup(List<int> data) => _starts(data, _magic) || _isOld(data);

  /// Whether the file was protected with a shop password.
  static bool needsPassword(List<int> data) => isBackup(data) && data[5] == 1;

  /// Returns the database bytes, or null if the password is wrong or the file is damaged.
  static Future<Uint8List?> decrypt(List<int> data, {String password = ''}) async {
    if (!isBackup(data)) return null;
    try {
      final salt = data.sublist(6, 22);
      final nonce = data.sublist(22, 34);
      final mac = data.sublist(34, 50);
      final ct = data.sublist(50);
      final key = await _key(data[5] == 1 ? password : '', salt, builtIn: _isOld(data) ? Legacy.backupKey : _builtIn);
      final plain = await AesGcm.with256bits().decrypt(
        SecretBox(ct, nonce: nonce, mac: Mac(mac)),
        secretKey: key,
      );
      final db = Uint8List.fromList(gzip.decode(plain));
      if (!isSqlite(db)) return null;
      return db;
    } catch (_) {
      return null;
    }
  }

  static bool isSqlite(List<int> b) => b.length > 16 && ascii.decode(b.sublist(0, 15), allowInvalid: true) == 'SQLite format 3';
}
