import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backup/backup_crypto.dart';
import '../../core/legacy.dart';
import '../common.dart';

/// Restoring a backup, shared by Settings → Backups and the first-run setup screen
/// (a new computer starts from the old one's backup instead of empty).

/// Lets the user pick a backup file (opening in Documents\AtreaOS Backups), then restores it.
Future<void> restoreFromFile(BuildContext context, WidgetRef ref) async {
  final dir = ref.read(backupProvider).folder;
  final f = await openFile(
    initialDirectory: await dir.exists() ? dir.path : null,
    acceptedTypeGroups: const [
      XTypeGroup(label: 'AtreaOS backup', extensions: [BackupCrypto.extension, Legacy.backupExtension, 'db']),
    ],
  );
  if (f == null) return;
  final data = await f.readAsBytes();
  if (!context.mounted) return;
  await restoreBytes(context, ref, data);
}

/// Opens a backup (asking for the backup password if it has one), confirms, then replaces the
/// data on this computer with it. The app starts again at sign-in with the backup's accounts.
Future<void> restoreBytes(BuildContext context, WidgetRef ref, Uint8List data) async {
  final t = context.t;
  final b = ref.read(backupProvider);
  Uint8List? plain;
  if (BackupCrypto.isSqlite(data)) {
    plain = data;
  } else if (BackupCrypto.isBackup(data)) {
    plain = await b.open(data);
    if (plain == null && BackupCrypto.needsPassword(data) && context.mounted) {
      final pw = await askBackupPassword(context);
      if (pw != null) plain = await b.open(data, password: pw);
    }
  }
  if (!context.mounted) return;
  if (plain == null) return Toast.show(context, t.restoreBad, bad: true);
  final ok = await confirmDialog(context, title: t.restoreFile, message: t.restoreQ, ok: t.restoreFile, danger: true);
  if (!ok || !context.mounted) return;
  Toast.show(context, t.restoreDone);
  await ref.read(restoreProvider)(plain);
}

/// The backup password, for a backup made with one (needed on another computer).
Future<String?> askBackupPassword(BuildContext context) {
  final ctl = TextEditingController();
  return showMz<String>(context, (ctx) {
    final t = ctx.t;
    return DialogShell(
      title: t.backupPw,
      body: [AoInput(controller: ctl, obscure: true, autofocus: true, onSubmitted: (v) => Navigator.pop(ctx, v))],
      actions: [
        AoButton(label: t.cancel, onTap: () => Navigator.pop(ctx)),
        AoButton(label: t.openNow, icon: 'key', kind: BtnKind.pri, onTap: () => Navigator.pop(ctx, ctl.text)),
      ],
    );
  });
}
