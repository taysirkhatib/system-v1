import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../../data/db/database.dart';
import '../../data/repos/settings_repo.dart';
import 'backup_crypto.dart';
import 'drive_config.dart';
import 'drive_service.dart';

/// Daily encrypted backups in Documents\Mizan Backups (last 30 kept), optional Google Drive upload,
/// "Back up now" and restore.
class BackupService {
  BackupService({required this.db, required this.settings, required this.documents, required this.dbFile});

  final AppDatabase db;
  final SettingsRepo settings;
  final Directory documents;
  final File dbFile;
  static const keep = 30;

  Directory get folder => Directory(p.join(documents.path, 'Mizan Backups'));

  late final drive = DriveService(
    loadCreds: () async => (await settings.load()).s('drive.creds'),
    saveCreds: (v) => settings.set('drive.creds', v),
    loadFolder: () async => (await settings.load()).s('drive.folder'),
    saveFolder: (v) => settings.set('drive.folder', v),
  );

  static String stamp(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}_${d.hour.toString().padLeft(2, '0')}${d.minute.toString().padLeft(2, '0')}${d.second.toString().padLeft(2, '0')}';

  Future<List<File>> files() async {
    if (!await folder.exists()) return [];
    final fs = await folder.list().where((e) => e is File && e.path.toLowerCase().endsWith('.mzb')).cast<File>().toList();
    fs.sort((a, b) => b.path.compareTo(a.path));
    return fs;
  }

  /// Makes an encrypted copy of the database now.
  Future<File> backupNow() async {
    await folder.create(recursive: true);
    final tmp = File(p.join(dbFile.parent.path, 'backup-tmp.db'));
    if (await tmp.exists()) await tmp.delete();
    await db.copyTo(tmp.path);
    final bytes = await tmp.readAsBytes();
    await tmp.delete();
    final s = await settings.load();
    final enc = await BackupCrypto.encrypt(bytes, password: s.s('backup.password'));
    final out = File(p.join(folder.path, 'mizan-${stamp(DateTime.now())}.mzb'));
    await out.writeAsBytes(enc, flush: true);
    await settings.set('backup.last', DateTime.now().toIso8601String());
    final all = await files();
    for (final f in all.skip(keep)) {
      try {
        await f.delete();
      } catch (_) {}
    }
    return out;
  }

  /// One backup per day, then the Google Drive upload when online.
  /// Returns a Drive error message, if any.
  Future<String?> runDaily() async {
    final today = stamp(DateTime.now()).substring(0, 10);
    final fs = await files();
    File? todays = fs.where((f) => p.basename(f.path).startsWith('mizan-$today')).firstOrNull;
    todays ??= await backupNow();
    final s = await settings.load();
    if (driveConfigured && s.s('drive.creds').isNotEmpty && s.b('drive.auto') && s.s('drive.lastUpload') != today) {
      try {
        await drive.upload(todays);
        await settings.set('drive.lastUpload', today);
      } on SocketException {
        return null; // offline: try again at the next check
      } on http.ClientException {
        return null; // offline
      } catch (e) {
        return '$e';
      }
    }
    return null;
  }

  Timer? _timer;

  /// Runs now and then every 30 minutes.
  void startSchedule(void Function(String error)? onDriveError) {
    _timer?.cancel();
    Future<void> tick() async {
      try {
        final e = await runDaily();
        if (e != null) onDriveError?.call(e);
      } catch (_) {}
    }

    unawaited(tick());
    _timer = Timer.periodic(const Duration(minutes: 30), (_) => tick());
  }

  void stop() => _timer?.cancel();

  /// Decrypts a backup. Returns null if it is not a Mizan backup or the password is wrong.
  Future<Uint8List?> open(List<int> data, {String? password}) async {
    final s = await settings.load();
    return BackupCrypto.decrypt(data, password: password ?? s.s('backup.password'));
  }
}
