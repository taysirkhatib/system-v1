import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

/// The printer layer. Today receipts go out as PDF through Windows printing (any installed
/// printer, including thermal printers with a Windows driver). A raw ESC/POS printer
/// (USB, Bluetooth or network) can be added later by implementing [ReceiptPrinter].
abstract class ReceiptPrinter {
  Future<void> printPdf(Uint8List pdf, {required String jobName, required PdfPageFormat format});
}

/// Prints through Windows. With a chosen printer name it prints straight away,
/// otherwise it shows the Windows print dialog.
class SystemPrinter implements ReceiptPrinter {
  SystemPrinter({this.printerName = ''});
  final String printerName;

  static Future<List<String>> available() async {
    try {
      return [for (final p in await Printing.listPrinters()) p.name];
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> printPdf(Uint8List pdf, {required String jobName, required PdfPageFormat format}) async {
    if (printerName.isNotEmpty) {
      final ps = await Printing.listPrinters();
      final p = ps.where((x) => x.name == printerName).firstOrNull;
      if (p != null) {
        await Printing.directPrintPdf(printer: p, onLayout: (_) async => pdf, name: jobName, format: format);
        return;
      }
    }
    await Printing.layoutPdf(onLayout: (_) async => pdf, name: jobName, format: format);
  }

  /// Prints straight away, never opening a dialog: to the chosen printer, or, when none is chosen
  /// or it is no longer installed, to the Windows default printer. Throws [NoPrinter] when
  /// Windows has no printer at all.
  Future<void> printDirect(Uint8List pdf, {required String jobName, required PdfPageFormat format}) async {
    final ps = await Printing.listPrinters();
    final p = ps.where((x) => printerName.isNotEmpty && x.name == printerName).firstOrNull ?? ps.where((x) => x.isDefault).firstOrNull ?? ps.firstOrNull;
    if (p == null) throw const NoPrinter();
    final ok = await Printing.directPrintPdf(printer: p, onLayout: (_) async => pdf, name: jobName, format: format);
    if (!ok) throw Exception(p.name);
  }
}

/// Windows has no printer installed.
class NoPrinter implements Exception {
  const NoPrinter();
}

/// Future ESC/POS printers (58/80 mm) plug in here: build the receipt as ESC/POS bytes
/// and send them over a [EscPosTransport].
abstract class EscPosTransport {
  Future<void> send(List<int> bytes);
}

/// Asks where to save and writes the PDF. Returns the path, or null if cancelled.
Future<String?> savePdf(Uint8List pdf, String fileName) async {
  final loc = await getSaveLocation(suggestedName: fileName, acceptedTypeGroups: const [XTypeGroup(label: 'PDF', extensions: ['pdf'])]);
  if (loc == null) return null;
  var path = loc.path;
  if (!path.toLowerCase().endsWith('.pdf')) path = '$path.pdf';
  await File(path).writeAsBytes(pdf, flush: true);
  return path;
}

/// Renders the first page of a PDF to PNG for on-screen previews.
Future<Uint8List?> previewPng(Uint8List pdf, {double dpi = 150}) async {
  await for (final page in Printing.raster(pdf, pages: const [0], dpi: dpi)) {
    return page.toPng();
  }
  return null;
}
