import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

import '../legacy.dart';
import 'public_key.dart';

/// What a license key says. Keys look like `AOS1.<payload>.<signature>` (base64url),
/// signed with the owner's Ed25519 private key and checked offline with the public key
/// built into the app. Keys issued before the rename carry the first name's prefix and still work.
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

const licensePrefix = 'AOS1';

String _b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');
List<int> _unb64(String s) => base64Url.decode(s.padRight((s.length + 3) ~/ 4 * 4, '='));

/// Signs a license (used by the key generator only; needs the private key seed).
Future<String> signLicense(LicenseInfo info, List<int> privateSeed) async {
  final algo = Ed25519();
  final kp = await algo.newKeyPairFromSeed(privateSeed);
  final payload = utf8.encode(jsonEncode(info.toJson()));
  final sig = await algo.sign(payload, keyPair: kp);
  return '$licensePrefix.${_b64(payload)}.${_b64(sig.bytes)}';
}

/// Checks a key's signature and that it was issued for this computer.
/// [machineId] is the computer's current ID (see [readMachine]); [legacyId] is the ID versions
/// before the hardware lock showed, so keys issued for it keep working on the same computer.
Future<LicenseResult> verifyLicense(String key, String machineId, {List<int>? publicKey, String? legacyId}) async {
  try {
    final parts = key.trim().replaceAll(RegExp(r'\s+'), '').split('.');
    if (parts.length != 3 || (parts[0] != licensePrefix && parts[0] != Legacy.licensePrefix)) return const LicenseResult.fail(LicenseError.invalid);
    final payload = _unb64(parts[1]);
    final sig = _unb64(parts[2]);
    final ok = await Ed25519().verify(
      payload,
      signature: Signature(sig, publicKey: SimplePublicKey(publicKey ?? base64.decode(kLicensePublicKey), type: KeyPairType.ed25519)),
    );
    if (!ok) return const LicenseResult.fail(LicenseError.invalid);
    final info = LicenseInfo.fromJson(jsonDecode(utf8.decode(payload)) as Map<String, dynamic>);
    final legacy = legacyId != null && normalizeMachineId(info.machineId) == normalizeMachineId(legacyId);
    if (!legacy && !machineMatches(info.machineId, machineId)) return const LicenseResult.fail(LicenseError.otherMachine);
    return LicenseResult.ok(info);
  } catch (_) {
    return const LicenseResult.fail(LicenseError.invalid);
  }
}

String normalizeMachineId(String s) => s.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// The chunk standing for a part that could not be read. It never counts as a match.
const _missing = '22222';

// ---------------------------------------------------------------------------------------------
// Hardware lock. The machine ID is made of three parts of the computer, five characters each,
// plus one check character:
//   1. Windows' own ID for this installation (MachineGuid)
//   2. the hardware: motherboard serial, else BIOS serial, else the SMBIOS UUID
//   3. the physical system disk's serial (a cloned disk has a different one)
// A key is accepted when at least two of the parts it was issued for still match. Changing the
// disk or reinstalling Windows keeps a shop running; another computer, a copied Windows drive or
// an edited registry matches one part at most and is refused.
// ---------------------------------------------------------------------------------------------

/// What was read from this computer: the ID shown to the shop and the older Windows-only ID.
class MachineIdentity {
  const MachineIdentity({required this.id, required this.legacy});
  final String id, legacy;
}

Future<MachineIdentity>? _machine;

/// Reads this computer's identity once per run (started early, at app start, to save time).
Future<MachineIdentity> readMachine() => _machine ??= _readMachine();

/// The ID shown on the activation screen and sent to the seller: XXXX-XXXX-XXXX-XXXX.
Future<String> machineId() async => (await readMachine()).id;

Future<MachineIdentity> _readMachine() async {
  final win = await _windowsId();
  final hw = await _hardware();
  final id = await composeMachineId(win, hw.$1, hw.$2);
  return MachineIdentity(id: id, legacy: await _legacyId(win));
}

Future<String> _windowsId() async {
  var raw = '';
  if (Platform.isWindows) {
    try {
      final r = await Process.run('reg', ['query', r'HKLM\SOFTWARE\Microsoft\Cryptography', '/v', 'MachineGuid']);
      final m = RegExp(r'MachineGuid\s+REG_SZ\s+([0-9a-fA-F-]+)').firstMatch('${r.stdout}');
      raw = m?.group(1) ?? '';
    } catch (_) {}
  }
  if (raw.isEmpty) raw = '${Platform.localHostname}|${Platform.environment['USERNAME'] ?? Platform.environment['USER'] ?? ''}';
  return raw;
}

/// The ID before the hardware lock: a hash of Windows' ID only. Kept so issued keys still work.
Future<String> _legacyId(String win) async {
  final h = await Sha256().hash(utf8.encode('${Legacy.machineSalt}$win'));
  return _group([for (var i = 0; i < 16; i++) _alphabet[h.bytes[i] % _alphabet.length]].join());
}

/// Motherboard (or BIOS, or SMBIOS UUID) serial and system disk serial, read through Windows'
/// own management tools. Empty when a value cannot be read or is a placeholder.
Future<(String, String)> _hardware() async {
  if (!Platform.isWindows) return ('', '');
  const script = r'''
$ErrorActionPreference = 'SilentlyContinue'
$b = (Get-CimInstance Win32_BaseBoard).SerialNumber
$s = (Get-CimInstance Win32_BIOS).SerialNumber
$u = (Get-CimInstance Win32_ComputerSystemProduct).UUID
$d = (Get-Partition -DriveLetter $env:SystemDrive.Substring(0,1) | Get-Disk).SerialNumber
"B=$b"; "S=$s"; "U=$u"; "D=$d"
''';
  for (var attempt = 0; attempt < 2; attempt++) {
    try {
      final r = await Process.run('powershell', [
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy',
        'Bypass',
        '-Command',
        script,
      ]).timeout(const Duration(seconds: 15));
      final v = <String, String>{};
      for (final line in '${r.stdout}'.split(RegExp(r'\r?\n'))) {
        final i = line.indexOf('=');
        if (i == 1) v[line[0]] = line.substring(2).trim();
      }
      if (v.isEmpty) continue;
      final hw = [v['B'], v['S'], v['U']].firstWhere((x) => x != null && !isPlaceholderSerial(x), orElse: () => '') ?? '';
      final disk = v['D'] ?? '';
      return (hw, isPlaceholderSerial(disk) ? '' : disk);
    } catch (_) {}
  }
  return ('', '');
}

/// Serials that are not real: empty, all zeros or Fs, or a maker's placeholder text.
bool isPlaceholderSerial(String s) {
  final v = s.trim().toUpperCase();
  if (v.length < 4) return true;
  if (RegExp(r'^[0F\s\-._:]+$').hasMatch(v)) return true;
  const bad = {
    'DEFAULT STRING',
    'TO BE FILLED BY O.E.M.',
    'SYSTEM SERIAL NUMBER',
    'BASE BOARD SERIAL NUMBER',
    'CHASSIS SERIAL NUMBER',
    'SERIAL NUMBER',
    'NOT APPLICABLE',
    'NOT SPECIFIED',
    'NOT AVAILABLE',
    'NONE',
    'INVALID',
    '123456789',
    '0123456789',
    '1234567890',
    '03000200-0400-0500-0006-000700080009',
  };
  return bad.contains(v) || v.contains('O.E.M');
}

/// Builds the ID from the three parts (an empty part is "missing").
Future<String> composeMachineId(String windows, String hardware, String disk) async {
  Future<String> chunk(String tag, String raw) async {
    final v = raw.trim().toUpperCase();
    if (v.isEmpty) return _missing;
    final h = await Sha256().hash(utf8.encode('atreaos-part|$tag|$v'));
    final c = [for (var i = 0; i < 5; i++) _alphabet[h.bytes[i] % _alphabet.length]].join();
    return c == _missing ? 'A${c.substring(1)}' : c;
  }

  final body = '${await chunk('win', windows)}${await chunk('hw', hardware)}${await chunk('disk', disk)}';
  return _group('$body${_check(body)}');
}

String _check(String body15) {
  var sum = 0;
  for (var i = 0; i < body15.length; i++) {
    sum += (i + 1) * _alphabet.indexOf(body15[i]);
  }
  return _alphabet[sum % _alphabet.length];
}

String _group(String s16) => '${s16.substring(0, 4)}-${s16.substring(4, 8)}-${s16.substring(8, 12)}-${s16.substring(12)}';

/// True when [id] is a hardware-lock ID whose check character is right (catches typos when an ID
/// is read out over the phone). IDs from versions before the lock have no check character.
bool machineIdLooksRight(String id) {
  final m = normalizeMachineId(id);
  return m.length == 16 && m.split('').every(_alphabet.contains) && _check(m.substring(0, 15)) == m[15];
}

/// Whether a key issued for [keyId] may run on the computer whose ID is [currentId]:
/// the same ID, or at least two of the parts the key was issued for still match (one, when the
/// key's computer had only one part that could be read).
bool machineMatches(String keyId, String currentId) {
  final a = normalizeMachineId(keyId), b = normalizeMachineId(currentId);
  if (a.isEmpty || a != b && !(machineIdLooksRight(a) && machineIdLooksRight(b))) return false;
  if (a == b) return true;
  var known = 0, same = 0;
  for (var i = 0; i < 15; i += 5) {
    final k = a.substring(i, i + 5);
    if (k == _missing) continue;
    known++;
    if (k == b.substring(i, i + 5)) same++;
  }
  return known > 0 && same >= (known < 2 ? known : 2);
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
