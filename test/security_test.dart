import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan/core/backup/backup_crypto.dart';
import 'package:mizan/core/license/license.dart';

void main() {
  group('license keys', () {
    late List<int> seed, pub;
    setUpAll(() async {
      seed = List<int>.generate(32, (i) => (i * 7 + 3) % 256);
      final kp = await Ed25519().newKeyPairFromSeed(seed);
      pub = (await kp.extractPublicKey()).bytes;
    });

    final info = LicenseInfo(shop: 'Rana Butchery', machineId: 'ABCD-EFGH-JKLM-NPQR', edition: 'standard', issued: DateTime(2026, 12, 7));

    test('a signed key verifies on its machine', () async {
      final key = await signLicense(info, seed);
      expect(key, startsWith('MZN1.'));
      final r = await verifyLicense(key, 'abcd efgh jklm npqr', publicKey: pub);
      expect(r.ok, isTrue);
      expect(r.info!.shop, 'Rana Butchery');
      expect(r.info!.edition, 'standard');
    });

    test('a key for another machine is refused', () async {
      final key = await signLicense(info, seed);
      final r = await verifyLicense(key, 'ZZZZ-ZZZZ-ZZZZ-ZZZZ', publicKey: pub);
      expect(r.error, LicenseError.otherMachine);
    });

    test('a tampered key is refused', () async {
      final key = await signLicense(info, seed);
      final parts = key.split('.');
      final forged = jsonEncode({...info.toJson(), 'ed': 'pro'});
      final tampered = '${parts[0]}.${base64Url.encode(utf8.encode(forged)).replaceAll('=', '')}.${parts[2]}';
      final r = await verifyLicense(tampered, info.machineId, publicKey: pub);
      expect(r.error, LicenseError.invalid);
      expect((await verifyLicense('garbage', info.machineId, publicKey: pub)).ok, isFalse);
    });

    test('a key signed with another private key is refused', () async {
      final other = List<int>.generate(32, (i) => 255 - i);
      final key = await signLicense(info, other);
      expect((await verifyLicense(key, info.machineId, publicKey: pub)).ok, isFalse);
    });

    test('machine id has the XXXX-XXXX-XXXX-XXXX shape and is stable', () async {
      final a = await machineId(), b = await machineId();
      expect(a, matches(RegExp(r'^[A-Z2-9]{4}-[A-Z2-9]{4}-[A-Z2-9]{4}-[A-Z2-9]{4}$')));
      expect(a, b);
    });
  });

  group('backup encryption', () {
    final data = Uint8List.fromList([...utf8.encode('SQLite format 3\u0000'), ...List<int>.generate(5000, (i) => i % 251)]);

    test('round trip without a password', () async {
      final enc = await BackupCrypto.encrypt(data);
      expect(BackupCrypto.isBackup(enc), isTrue);
      expect(BackupCrypto.needsPassword(enc), isFalse);
      expect(BackupCrypto.isSqlite(enc), isFalse);
      final dec = await BackupCrypto.decrypt(enc);
      expect(dec, data);
      expect(BackupCrypto.isSqlite(dec!), isTrue);
    });

    test('round trip with a password; wrong password fails', () async {
      final enc = await BackupCrypto.encrypt(data, password: 's3cret');
      expect(BackupCrypto.needsPassword(enc), isTrue);
      expect(await BackupCrypto.decrypt(enc, password: 's3cret'), data);
      expect(await BackupCrypto.decrypt(enc, password: 'nope'), isNull);
      expect(await BackupCrypto.decrypt(enc), isNull);
    });

    test('random bytes are not a backup', () async {
      expect(BackupCrypto.isBackup(Uint8List(100)), isFalse);
      expect(await BackupCrypto.decrypt(Uint8List(100)), isNull);
    });
  });
}
