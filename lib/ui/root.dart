import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core/backup/backup_crypto.dart';
import '../core/backup/backup_service.dart';
import '../core/legacy.dart';
import '../core/license/license.dart';
import '../core/theme.dart';
import '../core/ui/brand.dart';
import '../core/ui/icon.dart';
import '../data/db/db_file.dart';
import '../data/providers.dart';
import '../l10n/app_localizations.dart';
import 'app.dart';

/// Opens the database and decides the first screen. Can re-open everything after a restore.
class AtreaOSRoot extends StatefulWidget {
  const AtreaOSRoot({super.key, required this.dirs});
  final AppDirs dirs;

  @override
  State<AtreaOSRoot> createState() => _AtreaOSRootState();
}

class _Booted {
  _Booted(this.db, this.gate, this.settings, this.backup);
  final AppDatabase db;
  final AppGate gate;
  final AppSettings settings;
  final BackupService backup;
}

/// Puts a restored database in place of [db]. The one it replaces (with its -wal and -shm files)
/// is kept beside it as atreaos-before-restore.db, in case the wrong backup was chosen.
Future<void> replaceDatabase(File db, Uint8List data) async {
  final keep = p.join(db.parent.path, kBeforeRestoreFile);
  for (final s in ['', '-wal', '-shm']) {
    final old = File('$keep$s');
    if (await old.exists()) await old.delete();
    final f = File('${db.path}$s');
    if (await f.exists()) await f.rename('$keep$s');
  }
  await db.writeAsBytes(data, flush: true);
}

class _AtreaOSRootState extends State<AtreaOSRoot> {
  _Booted? _b;
  Object? _error;
  Key _scope = UniqueKey();

  File get _dbFile => databaseFile(widget.dirs.support);

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    AppDatabase? db;
    try {
      await widget.dirs.support.create(recursive: true);
      db = AppDatabase.open(_dbFile);
      final settings = await SettingsRepo(db).load();
      final m = await readMachine();
      LicenseInfo? lic;
      final key = await LicenseStore(widget.dirs.support).read();
      if (key != null) {
        final r = await verifyLicense(key, m.id, legacyId: m.legacy);
        lic = r.info;
      }
      final gate = AppGate(machineId: m.id, legacyMachineId: m.legacy, license: lic, hasUsers: await AuthRepo(db).hasUsers());
      final backup = BackupService(db: db, settings: SettingsRepo(db), documents: widget.dirs.documents, dbFile: _dbFile);
      if (gate.hasUsers) backup.startSchedule(null);
      setState(() {
        _error = null;
        _b = _Booted(db!, gate, settings, backup);
        _scope = UniqueKey();
      });
    } catch (e) {
      // Let go of the file, so a backup can be put in its place.
      try {
        await db?.close();
      } catch (_) {}
      setState(() => _error = e);
    }
  }

  /// Replaces the database with [data] (already decrypted) and starts again at sign-in.
  Future<void> _restore(Uint8List data) async {
    final b = _b!;
    b.backup.stop();
    setState(() => _b = null);
    await b.db.close();
    await replaceDatabase(_dbFile, data);
    await _boot();
  }

  /// The app could not open its data: restore a backup file and start again.
  Future<String?> _recover(Future<String?> Function() askPassword) async {
    final folder = Directory(p.join(widget.dirs.documents.path, 'AtreaOS Backups'));
    final f = await openFile(
      initialDirectory: await folder.exists() ? folder.path : null,
      acceptedTypeGroups: const [
        XTypeGroup(label: 'AtreaOS backup', extensions: [BackupCrypto.extension, Legacy.backupExtension, 'db']),
      ],
    );
    if (f == null) return null;
    final data = await f.readAsBytes();
    Uint8List? plain = BackupCrypto.isSqlite(data) ? data : await BackupCrypto.decrypt(data);
    if (plain == null && BackupCrypto.needsPassword(data)) {
      final pw = await askPassword();
      if (pw != null) plain = await BackupCrypto.decrypt(data, password: pw);
    }
    if (plain == null) return 'bad';
    await replaceDatabase(_dbFile, plain);
    setState(() => _error = null);
    await _boot();
    return null;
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
        theme: buildTheme(dark: false, arabic: false),
        home: StartFailed(
          error: _error!,
          onRestore: _recover,
          onRetry: () {
            setState(() => _error = null);
            _boot();
          },
        ),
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
      child: const AtreaOSApp(),
    );
  }
}

/// Shown when the data cannot be opened (a damaged file, a disk error). The shop's language is
/// stored in that data, so the screen speaks English and Arabic. The way out is the latest backup.
class StartFailed extends StatefulWidget {
  const StartFailed({super.key, required this.error, required this.onRestore, required this.onRetry});
  final Object error;

  /// Picks and restores a backup; returns 'bad' when the file could not be opened.
  final Future<String?> Function(Future<String?> Function() askPassword) onRestore;
  final VoidCallback onRetry;

  @override
  State<StartFailed> createState() => _StartFailedState();
}

class _StartFailedState extends State<StartFailed> {
  bool busy = false, bad = false, details = false;
  final en = lookupS(const Locale('en')), ar = lookupS(const Locale('ar'));
  static const _arFont = TextStyle(fontFamily: 'IBMPlexSansArabic');

  Future<String?> _askPassword() {
    final ctl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${en.backupPw} · ${ar.backupPw}'),
        content: TextField(controller: ctl, obscureText: true, autofocus: true, onSubmitted: (v) => Navigator.pop(ctx, v)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(en.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text), child: Text(en.openNow)),
        ],
      ),
    );
  }

  Future<void> _restore() async {
    setState(() {
      busy = true;
      bad = false;
    });
    final r = await widget.onRestore(_askPassword);
    if (mounted) {
      setState(() {
        busy = false;
        bad = r == 'bad';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFC8312A), ink = Color(0xFF15171C), mut = Color(0xFF6B6F76);
    Widget both(String a, String b, TextStyle style) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(a, style: style),
        const SizedBox(height: 2),
        Text(b, textDirection: TextDirection.rtl, style: style.merge(_arFont)),
      ],
    );
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F7),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 520),
            padding: const EdgeInsets.fromLTRB(28, 26, 28, 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFE7E7EA)),
              boxShadow: const [BoxShadow(color: Color(0x1A101828), blurRadius: 40, offset: Offset(0, 18), spreadRadius: -20)],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(alignment: AlignmentDirectional.centerStart, child: BrandMark(size: 44, dark: false)),
                const SizedBox(height: 16),
                both(en.startFailT, ar.startFailT, const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: ink, letterSpacing: -.3)),
                const SizedBox(height: 10),
                both(en.startFailSub, ar.startFailSub, const TextStyle(fontSize: 14, color: mut, height: 1.45)),
                if (bad) ...[
                  const SizedBox(height: 12),
                  both(en.restoreBad, ar.restoreBad, const TextStyle(fontSize: 13.5, color: red, fontWeight: FontWeight.w600)),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: red,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: busy ? null : _restore,
                  icon: busy
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const AoIcon('upload', size: 20, color: Colors.white, stroke: 2),
                  label: Text('${en.restoreBackup}  ·  ${ar.restoreBackup}', style: const TextStyle(fontWeight: FontWeight.w700).merge(_arFont)),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ink,
                    minimumSize: const Size.fromHeight(44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: busy ? null : widget.onRetry,
                  child: Text('${en.tryAgain}  ·  ${ar.tryAgain}', style: _arFont),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => setState(() => details = !details),
                  child: Text('${en.errDetails} · ${ar.errDetails}', style: const TextStyle(color: mut).merge(_arFont)),
                ),
                if (details) SelectableText('${widget.error}', style: const TextStyle(fontSize: 12, color: mut)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
