import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:googleapis/drive/v3.dart' as drive;
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../legacy.dart';
import 'drive_config.dart';

/// Uploads backups to the shop's own Google Drive, in an "AtreaOS Backups" folder.
/// Uses the drive.file scope, so AtreaOS only sees files it created.
class DriveService {
  DriveService({required this.loadCreds, required this.saveCreds, required this.loadFolder, required this.saveFolder});

  final Future<String> Function() loadCreds;
  final Future<void> Function(String json) saveCreds;
  final Future<String> Function() loadFolder;
  final Future<void> Function(String id) saveFolder;

  static final _scopes = [drive.DriveApi.driveFileScope];
  ClientId get _id => ClientId(kDriveClientId, kDriveClientSecret.isEmpty ? null : kDriveClientSecret);

  Future<bool> get connected async => (await loadCreds()).isNotEmpty;

  /// Opens the browser for the shop owner to sign in; stores the refresh token.
  Future<void> connect() async {
    final client = http.Client();
    try {
      final creds = await obtainAccessCredentialsViaUserConsent(_id, _scopes, client, (url) => launchUrl(Uri.parse(url)));
      await saveCreds(jsonEncode(creds.toJson()));
    } finally {
      client.close();
    }
  }

  Future<void> disconnect() async {
    await saveCreds('');
    await saveFolder('');
  }

  Future<(drive.DriveApi, AutoRefreshingAuthClient)> _api() async {
    final raw = await loadCreds();
    if (raw.isEmpty) throw StateError('Google Drive is not connected');
    final creds = AccessCredentials.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    final client = autoRefreshingClient(_id, creds, http.Client());
    client.credentialUpdates.listen((c) => saveCreds(jsonEncode(c.toJson())));
    return (drive.DriveApi(client), client);
  }

  static const _name = 'AtreaOS Backups', _oldName = Legacy.backupsFolder;

  Future<String> _folder(drive.DriveApi api) async {
    final saved = await loadFolder();
    if (saved.isNotEmpty) {
      try {
        final f = await api.files.get(saved, $fields: 'id,name,trashed') as drive.File;
        if (f.trashed != true) {
          // A folder made before the rename to AtreaOS gets the new name.
          if (f.name == _oldName) await api.files.update(drive.File()..name = _name, saved);
          return saved;
        }
      } catch (_) {}
    }
    final found = await api.files.list(
      q: "mimeType = 'application/vnd.google-apps.folder' and name = '$_name' and trashed = false",
      $fields: 'files(id)',
      spaces: 'drive',
    );
    String id;
    if (found.files?.isNotEmpty == true) {
      id = found.files!.first.id!;
    } else {
      final f = await api.files.create(
        drive.File()
          ..name = _name
          ..mimeType = 'application/vnd.google-apps.folder',
      );
      id = f.id!;
    }
    await saveFolder(id);
    return id;
  }

  Future<void> upload(File file) async {
    final (api, client) = await _api();
    try {
      final folder = await _folder(api);
      final len = await file.length();
      await api.files.create(
        drive.File()
          ..name = file.uri.pathSegments.last
          ..parents = [folder],
        uploadMedia: drive.Media(file.openRead(), len, contentType: 'application/octet-stream'),
      );
    } finally {
      client.close();
    }
  }

  /// Newest first: (file id, name, created).
  Future<List<(String, String, DateTime?)>> list() async {
    final (api, client) = await _api();
    try {
      final folder = await _folder(api);
      final r = await api.files.list(
        q: "'$folder' in parents and trashed = false",
        orderBy: 'createdTime desc',
        pageSize: 50,
        $fields: 'files(id,name,createdTime)',
      );
      return [for (final f in r.files ?? <drive.File>[]) (f.id!, f.name ?? '', f.createdTime)];
    } finally {
      client.close();
    }
  }

  Future<Uint8List> download(String id) async {
    final (api, client) = await _api();
    try {
      final media = await api.files.get(id, downloadOptions: drive.DownloadOptions.fullMedia) as drive.Media;
      final b = BytesBuilder();
      await for (final chunk in media.stream) {
        b.add(chunk);
      }
      return b.takeBytes();
    } finally {
      client.close();
    }
  }
}
