import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/legacy.dart';

const kDatabaseFile = 'atreaos.db';

/// The database a restore replaced, kept beside it in case the wrong backup was chosen.
const kBeforeRestoreFile = 'atreaos-before-restore.db';

/// The shop's database in [support]: atreaos.db, or the file from before the rename while that
/// could not be renamed yet, so the shop never starts on an empty database.
File databaseFile(Directory support) {
  final now = File(p.join(support.path, kDatabaseFile));
  final old = File(p.join(support.path, Legacy.database));
  return !now.existsSync() && old.existsSync() ? old : now;
}

/// Whether [support] holds a database under either name.
bool hasDatabase(Directory support) => File(p.join(support.path, kDatabaseFile)).existsSync() || File(p.join(support.path, Legacy.database)).existsSync();

/// Renames the database, and the copy a restore kept, from their first names, once.
Future<void> renameOldDatabase(Directory support) async {
  await _rename(File(p.join(support.path, Legacy.database)), File(p.join(support.path, kDatabaseFile)));
  await _rename(File(p.join(support.path, Legacy.beforeRestore)), File(p.join(support.path, kBeforeRestoreFile)));
}

/// The -wal and -shm files go first and the database last, so a rename cut short is finished at
/// the next start without losing data.
Future<void> _rename(File old, File now) async {
  if (await now.exists() || !await old.exists()) return;
  final moved = <String>[];
  try {
    for (final s in ['-wal', '-shm', '']) {
      final f = File('${old.path}$s');
      if (await f.exists()) {
        await f.rename('${now.path}$s');
        moved.add(s);
      }
    }
  } catch (_) {
    // The database stays under its old name and is opened from there (see [databaseFile]),
    // so the files already moved go back beside it.
    for (final s in moved) {
      try {
        await File('${now.path}$s').rename('${old.path}$s');
      } catch (_) {}
    }
  }
}
