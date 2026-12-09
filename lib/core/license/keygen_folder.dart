import 'dart:io';

import 'package:path/path.dart' as p;

import '../legacy.dart';

/// The seller's folder with keypair.json and issued.csv: Documents\AtreaOS Keygen.
/// The folder made before the rename is renamed to it once. If that cannot be done (a file in it
/// is open), the old folder is used as it is, so keys can still be made.
Directory keygenFolder(String home) {
  final docs = p.join(home, 'Documents');
  final dir = Directory(p.join(docs, 'AtreaOS Keygen'));
  final old = Directory(p.join(docs, Legacy.keygenFolder));
  if (!dir.existsSync() && old.existsSync()) {
    try {
      old.renameSync(dir.path);
    } catch (_) {
      return old;
    }
  }
  return dir;
}

/// The user's home folder.
String get homeFolder => Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? '.';
