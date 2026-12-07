import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

import 'public_key.dart';

/// What a license key says. Keys look like `MZN1.<payload>.<signature>` (base64url),
/// signed with the owner's Ed25519 private key and checked offline with the public key
/// built into the app.
class LicenseInfo {
  final String shop;
  final String machineId;
  final String edition;
  final DateTime issued;
  const LicenseInfo({required this.shop, required this.machineId, required this.edition, required this.issued});

  Map<String, dynamic> toJson() => {'v': 1, 'shop': shop, 'mid': machineId, 'ed': edition, 'iat': issued.toIso8601String().substring(0, 10)};

  static LicenseInfo fromJson(Map<String, dynamic> j) => LicenseInfo(
        shop: j['shop'] as String,
        machineId: j['mid'] as String,
        edition: (j['ed'] as String?) ?? 'standard',
        issued: DateTime.tryParse(j['iat'] as String? ?? '') ?? DateTime(2026),
      );
}

enum LicenseError { invalid, otherMachine }

class LicenseResult {
  final LicenseInfo? info;
  final LicenseError? error;
  const LicenseResult.ok(LicenseInfo this.info) : error = null;
  const LicenseResult.fail(LicenseError this.error) : info = null;
  bool get ok => info != null;
}

const _prefix = 'MZN1';

String _b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');
List<int> _unb64(String s) => base64Url.decode(s.padRight((s.length + 3) ~/ 4 * 4, '='));

/// Signs a license (used by the key generator only; needs the private key seed).
Future<String> signLicense(LicenseInfo info, List<int> privateSeed) async {
  final algo = Ed25519();
  final kp = await algo.newKeyPairFromSeed(privateSeed);
  final payload = utf8.encode(jsonEncode(info.toJson()));
  final sig = await algo.sign(payload, keyPair: kp);
  return '$_prefix.${_b64(payload)}.${_b64(sig.bytes)}';
}

/// Checks a key's signature and that it was issued for [machineId].
Future<LicenseResult> verifyLicense(String key, String machineId, {List<int>? publicKey}) async {
  try {
    final parts = key.trim().replaceAll(RegExp(r'\s+'), '').split('.');
    if (parts.length != 3 || parts[0] != _prefix) return const LicenseResult.fail(LicenseError.invalid);
    final payload = _unb64(parts[1]);
    final sig = _unb64(parts[2]);
    final ok = await Ed25519().verify(
      payload,
      signature: Signature(sig, publicKey: SimplePublicKey(publicKey ?? base64.decode(kLicensePublicKey), type: KeyPairType.ed25519)),
    );
    if (!ok) return const LicenseResult.fail(LicenseError.invalid);
    final info = LicenseInfo.fromJson(jsonDecode(utf8.decode(payload)) as Map<String, dynamic>);
    if (normalizeMachineId(info.machineId) != normalizeMachineId(machineId)) return const LicenseResult.fail(LicenseError.otherMachine);
    return LicenseResult.ok(info);
  } catch (_) {
    return const LicenseResult.fail(LicenseError.invalid);
  }
}

String normalizeMachineId(String s) => s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// A short, stable ID for this computer: a hash of Windows' MachineGuid, shown as XXXX-XXXX-XXXX-XXXX.
Future<String> machineId() async {
  var raw = '';
  if (Platform.isWindows) {
    try {
      final r = await Process.run('reg', ['query', r'HKLM\SOFTWARE\Microsoft\Cryptography', '/v', 'MachineGuid']);
      final m = RegExp(r'MachineGuid\s+REG_SZ\s+([0-9a-fA-F-]+)').firstMatch('${r.stdout}');
      raw = m?.group(1) ?? '';
    } catch (_) {}
  }
  if (raw.isEmpty) raw = '${Platform.localHostname}|${Platform.environment['USERNAME'] ?? Platform.environment['USER'] ?? ''}';
  final h = await Sha256().hash(utf8.encode('mizan-machine|$raw'));
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final b = StringBuffer();
  for (var i = 0; i < 16; i++) {
    b.write(alphabet[h.bytes[i] % alphabet.length]);
    if (i % 4 == 3 && i < 15) b.write('-');
  }
  return b.toString();
}

/// Where the activated key is kept (per computer, not inside the shop database,
/// so restoring a backup from another computer does not carry its license over).
class LicenseStore {
  LicenseStore(this.dir);
  final Directory dir;
  File get _f => File(p.join(dir.path, 'license.key'));

  Future<String?> read() async => await _f.exists() ? (await _f.readAsString()).trim() : null;
  Future<void> write(String key) => _f.writeAsString(key.trim());
}
