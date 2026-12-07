import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core/backup/backup_service.dart';
import '../core/license/license.dart';
import '../data/providers.dart';
import 'app.dart';

/// Opens the database and decides the first screen. Can re-open everything after a restore.
class MizanRoot extends StatefulWidget {
  const MizanRoot({super.key, required this.dirs});
  final AppDirs dirs;

  @override
  State<MizanRoot> createState() => _MizanRootState();
}

class _Booted {
  _Booted(this.db, this.gate, this.settings, this.backup);
  final AppDatabase db;
  final AppGate gate;
  final AppSettings settings;
  final BackupService backup;
}

class _MizanRootState extends State<MizanRoot> {
  _Booted? _b;
  Object? _error;
  Key _scope = UniqueKey();

  File get _dbFile => File(p.join(widget.dirs.support.path, 'mizan.db'));

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    try {
      await widget.dirs.support.create(recursive: true);
      final db = AppDatabase.open(_dbFile);
      final settings = await SettingsRepo(db).load();
      final mid = await machineId();
      LicenseInfo? lic;
      final key = await LicenseStore(widget.dirs.support).read();
      if (key != null) {
        final r = await verifyLicense(key, mid);
        lic = r.info;
      }
      final gate = AppGate(machineId: mid, license: lic, hasUsers: await AuthRepo(db).hasUsers());
      final backup = BackupService(db: db, settings: SettingsRepo(db), documents: widget.dirs.documents, dbFile: _dbFile);
      if (gate.hasUsers) backup.startSchedule(null);
      setState(() {
        _b = _Booted(db, gate, settings, backup);
        _scope = UniqueKey();
      });
    } catch (e) {
      setState(() => _error = e);
    }
  }

  /// Replaces the database with [data] (already decrypted) and starts again at sign-in.
  Future<void> _restore(Uint8List data) async {
    final b = _b!;
    b.backup.stop();
    setState(() => _b = null);
    await b.db.close();
    for (final s in ['', '-wal', '-shm']) {
      final f = File('${_dbFile.path}$s');
      if (await f.exists()) await f.delete();
    }
    await _dbFile.writeAsBytes(data, flush: true);
    await _boot();
  }

  @override
  void dispose() {
    _b?.backup.stop();
    _b?.db.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(24), child: SelectableText('Mizan could not start:\n\n$_error')))),
      );
    }
    final b = _b;
    if (b == null) {
      return const MaterialApp(debugShowCheckedModeBanner: false, home: Scaffold(backgroundColor: Color(0xFFF6F6F7)));
    }
    return ProviderScope(
      key: _scope,
      overrides: [
        dbProvider.overrideWithValue(b.db),
        dirsProvider.overrideWithValue(widget.dirs),
        gateProvider.overrideWith((ref) => b.gate),
        initialSettingsProvider.overrideWithValue(b.settings),
        backupProvider.overrideWithValue(b.backup),
        restoreProvider.overrideWithValue(_restore),
      ],
      child: const MizanApp(),
    );
  }
}
