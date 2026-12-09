import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'core/ids.dart';
import 'core/legacy.dart';
import 'core/license/license.dart';
import 'core/printing/invoice_pdf.dart';
import 'data/db/db_file.dart';
import 'data/providers.dart';
import 'ui/root.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Reading the hardware for the license takes a moment: start it now, alongside the rest.
  unawaited(readMachine());
  await initializeDateFormatting('en_GB');
  await initializeDateFormatting('ar');
  // Arabic text with Western digits, as used in Lebanon.
  DateFormat.useNativeDigitsByDefaultFor('ar', false);
  final support = await getApplicationSupportDirectory();
  final docs = await getApplicationDocumentsDirectory();
  await adoptOldAppData(support);
  await renameOldDatabase(support);
  await DeviceInfo.load(support);
  // Not awaited: the window opens straight away while the fonts load.
  unawaited(preloadPdfFonts());
  runApp(
    AtreaOSRoot(
      dirs: AppDirs(support: support, documents: docs),
    ),
  );
}

/// Windows names the app's data folder after the exe's company and product. Before the rename to
/// AtreaOS that was another folder in %APPDATA%, so on the first start after the update the
/// database, device id and license are copied over. The old folder is left in place as a safety copy.
Future<void> adoptOldAppData(Directory support, {Directory? old}) async {
  final appData = Platform.environment['APPDATA'];
  old ??= appData == null ? null : Directory(p.joinAll([appData, ...Legacy.appData]));
  if (old == null || p.equals(old.path, support.path) || !await old.exists()) return;
  if (hasDatabase(support)) return;
  try {
    await for (final e in old.list(recursive: true)) {
      final to = p.join(support.path, p.relative(e.path, from: old.path));
      if (e is Directory) {
        await Directory(to).create(recursive: true);
      } else if (e is File) {
        await Directory(p.dirname(to)).create(recursive: true);
        await e.copy(to);
      }
    }
  } catch (_) {
    // A half copy must not hide the old data: without the database the next start tries again.
    try {
      await File(p.join(support.path, Legacy.database)).delete();
    } catch (_) {}
  }
}
