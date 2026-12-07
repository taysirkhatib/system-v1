import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import 'core/ids.dart';
import 'core/printing/invoice_pdf.dart';
import 'data/providers.dart';
import 'ui/root.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('en_GB');
  await initializeDateFormatting('ar');
  // Arabic text with Western digits, as used in Lebanon.
  DateFormat.useNativeDigitsByDefaultFor('ar', false);
  final support = await getApplicationSupportDirectory();
  final docs = await getApplicationDocumentsDirectory();
  await DeviceInfo.load(support);
  // Not awaited: the window opens straight away while the fonts load.
  unawaited(preloadPdfFonts());
  runApp(MizanRoot(dirs: AppDirs(support: support, documents: docs)));
}
