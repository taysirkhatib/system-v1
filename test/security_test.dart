import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atreaos/core/backup/backup_crypto.dart';
import 'package:atreaos/core/legacy.dart';
import 'package:atreaos/core/license/license.dart';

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
      expect(key, startsWith('AOS1.'));
      final r = await verifyLicense(key, 'abcd efgh jklm npqr', publicKey: pub);
      expect(r.ok, isTrue);
      expect(r.info!.shop, 'Rana Butchery');
      expect(r.info!.edition, 'standard');
    });

    test('keys issued before the rename still work; an unknown prefix does not', () async {
      final body = (await signLicense(info, seed)).substring(4);
      expect((await verifyLicense('${Legacy.licensePrefix}$body', info.machineId, publicKey: pub)).ok, isTrue);
      expect((await verifyLicense('XYZ1$body', info.machineId, publicKey: pub)).error, LicenseError.invalid);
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
      expect(machineIdLooksRight(a), isTrue);
    });
  });

  group('hardware lock', () {
    const win = '4c4c4544-0042-3510-8052-b4c04f4e3132', board = 'PF2ABC12', disk = 'S4EVNX0N123456';
    late String shop;
    setUpAll(() async => shop = await composeMachineId(win, board, disk));

    test('the same computer matches, and the id has a working typo check', () async {
      expect(machineMatches(shop, await composeMachineId(win, board, disk)), isTrue);
      expect(machineIdLooksRight(shop), isTrue);
      final typo = shop.replaceRange(0, 1, shop[0] == 'A' ? 'B' : 'A');
      expect(machineIdLooksRight(typo), isFalse);
    });

    test('a new disk or a Windows reinstall on the same computer still matches (2 of 3)', () async {
      expect(machineMatches(shop, await composeMachineId(win, board, 'NEWDISK998877')), isTrue);
      expect(machineMatches(shop, await composeMachineId('a-new-windows-guid', board, disk)), isTrue);
    });

    test('another computer, a copied Windows drive or an edited registry is refused', () async {
      // Another laptop: nothing matches.
      expect(machineMatches(shop, await composeMachineId('other-guid', 'OTHERBOARD1', 'OTHERDISK22')), isFalse);
      // The whole Windows drive cloned onto another laptop: only the Windows id matches.
      expect(machineMatches(shop, await composeMachineId(win, 'OTHERBOARD1', 'CLONEDISK33')), isFalse);
      // Another laptop with the Windows id edited in the registry: still only one part.
      expect(machineMatches(shop, await composeMachineId(win, 'OTHERBOARD1', 'OTHERDISK22')), isFalse);
    });

    test('placeholder serials do not count, so they cannot make a match', () async {
      expect(isPlaceholderSerial('To be filled by O.E.M.'), isTrue);
      expect(isPlaceholderSerial('Default string'), isTrue);
      expect(isPlaceholderSerial('00000000'), isTrue);
      expect(isPlaceholderSerial('FFFFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFFF'), isTrue);
      expect(isPlaceholderSerial('PF2ABC12'), isFalse);
      // A computer where only Windows' id could be read: that part alone decides.
      final only = await composeMachineId(win, '', '');
      expect(machineMatches(only, await composeMachineId(win, '', '')), isTrue);
      expect(machineMatches(only, await composeMachineId('other-guid', '', '')), isFalse);
      // A key from a computer with all three parts needs two even if this one reads fewer.
      expect(machineMatches(shop, await composeMachineId(win, '', '')), isFalse);
    });

    test('keys issued before the hardware lock keep working on their computer', () async {
      final seed = List<int>.generate(32, (i) => (i * 11 + 5) % 256);
      final pub = (await (await Ed25519().newKeyPairFromSeed(seed)).extractPublicKey()).bytes;
      final old = LicenseInfo(shop: 'Old Shop', machineId: 'QRST-UVWX-YZ23-4567', edition: 'standard', issued: DateTime(2026, 11, 1));
      final key = await signLicense(old, seed);
      expect((await verifyLicense(key, shop, publicKey: pub, legacyId: 'QRST-UVWX-YZ23-4567')).ok, isTrue);
      expect((await verifyLicense(key, shop, publicKey: pub, legacyId: 'AAAA-BBBB-CCCC-DDDD')).error, LicenseError.otherMachine);
      // A key issued with the new id works on that computer after a disk change.
      final fresh = await signLicense(LicenseInfo(shop: 'New Shop', machineId: shop, edition: 'pro', issued: DateTime(2026, 12, 9)), seed);
      expect((await verifyLicense(fresh, await composeMachineId(win, board, 'NEWDISK998877'), publicKey: pub)).ok, isTrue);
      expect((await verifyLicense(fresh, await composeMachineId('x', 'y1234', 'z5678'), publicKey: pub)).ok, isFalse);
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

    test('new backups carry the AtreaOS header', () async {
      final enc = await BackupCrypto.encrypt(data);
      expect(ascii.decode(enc.sublist(0, 4)), 'AOSB');
    });

    // Made exactly as versions before the rename made them.
    Future<List<int>> oldBackup(String password) async {
      final salt = List<int>.filled(16, 3);
      final key = await Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: 20000,
        bits: 256,
      ).deriveKey(secretKey: SecretKey(utf8.encode(password.isEmpty ? Legacy.backupKey : password)), nonce: salt);
      final box = await AesGcm.with256bits().encrypt(gzip.encode(data), secretKey: key);
      return [...Legacy.backupMagic.codeUnits, 1, password.isEmpty ? 0 : 1, ...salt, ...box.nonce, ...box.mac.bytes, ...box.cipherText];
    }

    test('backups made before the rename still open, with or without a password', () async {
      final plain = await oldBackup('');
      expect(BackupCrypto.isBackup(plain), isTrue);
      expect(BackupCrypto.needsPassword(plain), isFalse);
      expect(await BackupCrypto.decrypt(plain), data);
      final locked = await oldBackup('s3cret');
      expect(BackupCrypto.needsPassword(locked), isTrue);
      expect(await BackupCrypto.decrypt(locked, password: 's3cret'), data);
      expect(await BackupCrypto.decrypt(locked, password: 'nope'), isNull);
    });
  });
}
