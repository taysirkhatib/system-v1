// Creates the owner's Ed25519 key pair for signing AtreaOS license keys.
//
//   dart run tool/gen_keypair.dart [output.json]
//
// The private key stays with the owner (default: Documents\AtreaOS Keygen\keypair.json).
// Paste the printed public key into lib/core/license/public_key.dart and rebuild the app.
import 'dart:convert';
import 'dart:io';

import 'package:atreaos/core/license/keygen_folder.dart';
import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

Future<void> main(List<String> args) async {
  final out = File(args.isNotEmpty ? args.first : p.join(keygenFolder(homeFolder).path, 'keypair.json'));
  if (await out.exists()) {
    stderr.writeln('Refusing to overwrite ${out.path}. Move it away first if you really want a new pair.');
    exit(1);
  }
  final kp = await Ed25519().newKeyPair();
  final seed = await kp.extractPrivateKeyBytes();
  final pub = (await kp.extractPublicKey()).bytes;
  await out.parent.create(recursive: true);
  await out.writeAsString(
    const JsonEncoder.withIndent('  ').convert({
      'algorithm': 'Ed25519',
      'privateSeed': base64.encode(seed),
      'publicKey': base64.encode(pub),
      'created': DateTime.now().toIso8601String(),
      'warning': 'KEEP THIS FILE SECRET AND BACKED UP. Anyone with it can create AtreaOS licenses.',
    }),
  );
  stdout.writeln('Private key saved to ${out.path}');
  stdout.writeln('Public key: ${base64.encode(pub)}');
}
