import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:atreaos/core/backup/backup_service.dart';
import 'package:atreaos/core/license/keygen_folder.dart';
import 'package:atreaos/core/permissions.dart';
import 'package:atreaos/data/db/database.dart';
import 'package:atreaos/data/db/db_file.dart';
import 'package:atreaos/data/repos/auth_repo.dart';
import 'package:atreaos/data/repos/settings_repo.dart';
import 'package:atreaos/main.dart' show adoptOldAppData;

/// A shop that ran version 1 (roles only, no per-employee pages) upgrades without losing access.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('version 1 database upgrades: employees keep their pages and gain Home', () async {
    final dir = await Directory.systemTemp.createTemp('atreaos_mig');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/shop.db');

    // Build a version 1 file: today's tables without users.permissions, user_version 1.
    var db = AppDatabase.open(file);
    final auth = AuthRepo(db);
    await auth.createOwner(name: 'Karim', username: 'owner', password: 'secret1');
    final cashier = (await auth.roles()).firstWhere((r) => !r.isOwner);
    await auth.saveUser(username: 'sami', name: 'Sami', roleId: cashier.id, password: 'cashier1');
    await db.customStatement("UPDATE roles SET permissions = 'sell,invoices' WHERE is_owner = 0");
    await db.customStatement('ALTER TABLE users DROP COLUMN permissions');
    await db.customStatement('PRAGMA user_version = 1');
    await db.close();

    db = AppDatabase.open(file);
    addTearDown(db.close);
    final sami = (await AuthRepo(db).login('sami', 'cashier1'))!;
    expect(sami.user.permissions, isNull);
    expect(sami.canPage('pos'), isTrue);
    expect(sami.canPage('invoices'), isTrue);
    expect(sami.canPage('dashboard'), isTrue); // Home stays open after the upgrade
    expect(sami.can(Perm.reports), isFalse);
    final owner = (await AuthRepo(db).login('owner', 'secret1'))!;
    expect(owner.can(Perm.users), isTrue);
  });

  group('rename from Mizan to AtreaOS', () {
    late Directory tmp;
    setUp(() async => tmp = await Directory.systemTemp.createTemp('atreaos_rename'));
    tearDown(() => tmp.delete(recursive: true));

    test('the data folder is copied over once, and never over existing data', () async {
      final old = Directory('${tmp.path}/Mizan/Mizan')..createSync(recursive: true);
      File('${old.path}/mizan.db').writeAsStringSync('old db');
      File('${old.path}/license.key').writeAsStringSync('KEY');
      File('${old.path}/device.id').writeAsStringSync('dev-1');
      final support = Directory('${tmp.path}/Atrea/AtreaOS')..createSync(recursive: true);

      await adoptOldAppData(support, old: old);
      expect(File('${support.path}/mizan.db').readAsStringSync(), 'old db');
      expect(File('${support.path}/license.key').readAsStringSync(), 'KEY');
      expect(File('${support.path}/device.id').readAsStringSync(), 'dev-1');
      expect(old.existsSync(), isTrue); // left as a safety copy

      await renameOldDatabase(support);
      expect(File('${support.path}/atreaos.db').readAsStringSync(), 'old db');

      File('${support.path}/atreaos.db').writeAsStringSync('new sales');
      File('${old.path}/mizan.db').writeAsStringSync('stale');
      await adoptOldAppData(support, old: old);
      await renameOldDatabase(support);
      expect(File('${support.path}/atreaos.db').readAsStringSync(), 'new sales');
      expect(File('${support.path}/mizan.db').existsSync(), isFalse);
    });

    test('the database file takes the new name once, with its journal', () async {
      expect(databaseFile(tmp).path, endsWith('atreaos.db')); // a new shop
      File('${tmp.path}/mizan.db').writeAsStringSync('db');
      File('${tmp.path}/mizan.db-wal').writeAsStringSync('wal');
      File('${tmp.path}/mizan-before-restore.db').writeAsStringSync('kept');
      expect(databaseFile(tmp).path, endsWith('mizan.db')); // until it is renamed, the old file is opened

      await renameOldDatabase(tmp);
      expect(File('${tmp.path}/atreaos-before-restore.db').readAsStringSync(), 'kept');
      expect(File('${tmp.path}/mizan-before-restore.db').existsSync(), isFalse);
      expect(File('${tmp.path}/atreaos.db').readAsStringSync(), 'db');
      expect(File('${tmp.path}/atreaos.db-wal').readAsStringSync(), 'wal');
      expect(File('${tmp.path}/mizan.db').existsSync(), isFalse);
      expect(File('${tmp.path}/mizan.db-wal').existsSync(), isFalse);
      expect(databaseFile(tmp).path, endsWith('atreaos.db'));

      // A stray old file never replaces the database in use.
      File('${tmp.path}/mizan.db').writeAsStringSync('stale');
      await renameOldDatabase(tmp);
      expect(File('${tmp.path}/atreaos.db').readAsStringSync(), 'db');
      expect(databaseFile(tmp).path, endsWith('atreaos.db'));
    });

    test('a database that cannot be renamed is still opened, with its journal beside it', () async {
      File('${tmp.path}/mizan.db').writeAsStringSync('db');
      File('${tmp.path}/mizan.db-wal').writeAsStringSync('wal');
      // Something with the new name's journal in the way makes the rename fail part-way on Windows.
      Directory('${tmp.path}/atreaos.db').createSync();
      File('${tmp.path}/atreaos.db/x').writeAsStringSync('');
      await renameOldDatabase(tmp);
      expect(File('${tmp.path}/mizan.db').readAsStringSync(), 'db');
      expect(File('${tmp.path}/mizan.db-wal').readAsStringSync(), 'wal');
      expect(File('${tmp.path}/atreaos.db-wal').existsSync(), isFalse);
      expect(databaseFile(tmp).path, endsWith('mizan.db'));
    });

    test('the seller key folder takes the new name once', () {
      final old = Directory('${tmp.path}/Documents/Mizan Keygen')..createSync(recursive: true);
      File('${old.path}/keypair.json').writeAsStringSync('{"k":1}');
      File('${old.path}/issued.csv').writeAsStringSync('a,b');
      final dir = keygenFolder(tmp.path);
      expect(dir.path, endsWith('AtreaOS Keygen'));
      expect(File('${dir.path}/keypair.json').readAsStringSync(), '{"k":1}');
      expect(File('${dir.path}/issued.csv').readAsStringSync(), 'a,b');
      expect(old.existsSync(), isFalse);
      expect(keygenFolder(tmp.path).path, dir.path);
    });

    test('backups: the old folder is taken over and old and new names sort by date', () async {
      final oldDir = Directory('${tmp.path}/Mizan Backups')..createSync();
      File('${oldDir.path}/mizan-2020-12-01_090000.mzb').writeAsStringSync('a');
      File('${oldDir.path}/mizan-2020-12-07_090000.mzb').writeAsStringSync('b');
      final db = AppDatabase.open(File('${tmp.path}/shop.db'));
      addTearDown(db.close);
      final svc = BackupService(db: db, settings: SettingsRepo(db), documents: tmp, dbFile: File('${tmp.path}/shop.db'));

      final made = await svc.backupNow();
      expect(svc.folder.path, endsWith('AtreaOS Backups'));
      expect(oldDir.existsSync(), isFalse);
      expect(made.path, contains('atreaos-'));
      expect(made.path, endsWith('.aosb'));
      final names = (await svc.files()).map((f) => f.uri.pathSegments.last).toList();
      expect(names, hasLength(3));
      expect(names.first, startsWith('atreaos-')); // today's, newest
      expect(names[1], 'mizan-2020-12-07_090000.mzb');
      expect(names.last, 'mizan-2020-12-01_090000.mzb');
    });
  });
}
