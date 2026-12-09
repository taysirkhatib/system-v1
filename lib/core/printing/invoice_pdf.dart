import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../data/models.dart';
import '../format.dart';

/// Everything the invoice needs besides the invoice itself (shop details and translated labels).
class InvoiceDoc {
  InvoiceDoc({
    required this.v,
    required this.fmt,
    required this.ar,
    required this.shop,
    required this.address,
    required this.phone,
    required this.vatNumber,
    required this.footer,
    required this.showLbp,
    required this.l,
    this.resNumber,
  });
  final InvoiceView v;
  final Fmt fmt;
  final bool ar;
  final String shop, address, phone, vatNumber, footer;
  final bool showLbp;
  final String? resNumber;

  /// Labels: invNo, date, customer, subtotal, discount, vat, total, remaining, fromRes, invTitle,
  /// billTo, item, qty, price, walkin, vatNo
  final Map<String, String> l;
}

class _Fonts {
  _Fonts(this.latin, this.latinBold, this.arabic, this.arabicBold);
  final pw.Font latin, latinBold, arabic, arabicBold;
}

_Fonts? _fonts;

/// Loads the receipt fonts once, at app start, so printing never has to read the app's files
/// later (and the first print is faster). A failure here is retried at the first print.
Future<void> preloadPdfFonts() async {
  try {
    await _loadFonts();
  } catch (_) {}
}

Future<_Fonts> _loadFonts() async {
  if (_fonts != null) return _fonts!;
  Future<pw.Font> f(String n) async => pw.Font.ttf(await rootBundle.load('assets/fonts/$n.ttf'));
  return _fonts = _Fonts(
    await f('PlusJakartaSans-Regular'),
    await f('PlusJakartaSans-ExtraBold'),
    await f('IBMPlexSansArabic-Regular'),
    await f('IBMPlexSansArabic-Bold'),
  );
}

pw.ThemeData _theme(_Fonts f, bool ar, double size) =>
    pw.ThemeData.withFont(base: ar ? f.arabic : f.latin, bold: ar ? f.arabicBold : f.latinBold, fontFallback: ar ? [f.latin] : [f.arabic]).copyWith(
      defaultTextStyle: pw.TextStyle(fontSize: size, font: ar ? f.arabic : f.latin, fontFallback: ar ? [f.latin] : [f.arabic]),
    );

/// Arabic letters, Arabic punctuation and the Arabic presentation forms, as a regex character range.
final _ar = [
  for (final (a, b) in const [(0x0600, 0x06FF), (0x0750, 0x077F), (0x08A0, 0x08FF), (0xFB50, 0xFDFF), (0xFE70, 0xFEFE)])
    '${String.fromCharCode(a)}-${String.fromCharCode(b)}',
].join();
final _arChar = RegExp('[$_ar]');
final _latinChar = RegExp('[A-Za-z]');

/// Arabic words (with the spaces between them) as one piece. Arabic punctuation is in the range.
final _arRun = RegExp('[$_ar]+(?:\\s+[$_ar]+)*');
final _leadNeutral = RegExp(r'^[^\p{L}\p{N}]+', unicode: true);
final _tailNeutral = RegExp(r'[^\p{L}\p{N}]+$', unicode: true);

/// Splits text into English and Arabic pieces, in reading order: (text, isArabic).
/// Separators between the two languages stand on their own, so they stay between them:
/// "Thank you · شكراً" → [("Thank you", false), ("·", false), ("شكراً", true)].
List<(String, bool)> scriptRuns(String s) {
  final out = <(String, bool)>[];
  void add(String x, bool ar) {
    final v = x.trim();
    if (v.isNotEmpty) out.add((v, ar));
  }

  void other(String x, {required bool afterAr, required bool beforeAr}) {
    var lead = '', tail = '';
    final a = afterAr ? _leadNeutral.firstMatch(x) : null;
    if (a != null) {
      lead = a[0]!;
      x = x.substring(a.end);
    }
    final b = beforeAr ? _tailNeutral.firstMatch(x) : null;
    if (b != null) {
      tail = b[0]!;
      x = x.substring(0, b.start);
    }
    add(lead, false);
    add(x, false);
    add(tail, false);
  }

  var at = 0;
  var prevAr = false;
  for (final m in _arRun.allMatches(s)) {
    other(s.substring(at, m.start), afterAr: prevAr, beforeAr: true);
    add(m[0]!, true);
    at = m.end;
    prevAr = true;
  }
  other(s.substring(at), afterAr: prevAr, beforeAr: false);
  return out;
}

/// Text typed by the shop (names, address, footer) that may mix English and Arabic.
/// The pdf package joins Arabic letters and runs them right to left only inside a right-to-left
/// Text drawn with an Arabic font, so in an English invoice the Arabic gets its own piece and font.
pw.Widget _mixed(String s, {required bool rtl, pw.TextStyle? style, pw.TextAlign? align}) {
  final hasAr = _arChar.hasMatch(s), hasLatin = _latinChar.hasMatch(s);
  if (!hasAr || (rtl && !hasLatin)) return pw.Text(s, style: style, textAlign: align);
  final f = _fonts!;
  final arStyle = (style ?? const pw.TextStyle()).copyWith(font: f.arabic, fontNormal: f.arabic, fontBold: f.arabicBold, fontFallback: [f.latin]);
  if (!hasLatin) return pw.Text(s, style: arStyle, textAlign: align, textDirection: pw.TextDirection.rtl);
  final size = style?.fontSize ?? 9;
  return pw.Wrap(
    spacing: size * .3,
    alignment: align == pw.TextAlign.center ? pw.WrapAlignment.center : pw.WrapAlignment.start,
    crossAxisAlignment: pw.WrapCrossAlignment.center,
    children: [
      for (final (x, ar) in scriptRuns(s))
        ar ? pw.Text(x, style: arStyle, textDirection: pw.TextDirection.rtl) : pw.Text(x, style: style, textDirection: pw.TextDirection.ltr),
    ],
  );
}

/// Paper roll widths in mm.
PdfPageFormat rollFormat(String paper) {
  final w = paper == '58' ? 58.0 : 80.0;
  return PdfPageFormat(w * PdfPageFormat.mm, double.infinity, marginAll: 4 * PdfPageFormat.mm);
}

/// Thermal-style receipt on a paper roll (58 or 80 mm).
Future<Uint8List> receiptPdf(InvoiceDoc d, {String paper = '80'}) async {
  final f = await _loadFonts();
  final v = d.v.inv, fm = d.fmt, l = d.l;
  final small = paper == '58';
  final fs = small ? 7.5 : 8.5;
  final doc = pw.Document(theme: _theme(f, d.ar, fs));
  pw.Widget lr(String a, String b, {bool bold = false, double? size}) => pw.Row(
    children: [
      pw.Expanded(
        child: pw.Text(
          a,
          style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : null, fontSize: size),
        ),
      ),
      _mixed(
        b,
        rtl: d.ar,
        style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : null, fontSize: size),
      ),
    ],
  );
  final hr = pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 5),
    child: pw.Divider(borderStyle: pw.BorderStyle.dashed, thickness: .6, color: PdfColors.grey600, height: 1),
  );
  final rem = v.totalCents - v.paidCents;
  doc.addPage(
    pw.Page(
      pageFormat: rollFormat(paper),
      textDirection: d.ar ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Center(
            child: _mixed(
              d.shop,
              rtl: d.ar,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: fs + 4),
              align: pw.TextAlign.center,
            ),
          ),
          if (d.address.isNotEmpty)
            pw.Center(
              child: _mixed(
                d.address,
                rtl: d.ar,
                style: pw.TextStyle(fontSize: fs),
                align: pw.TextAlign.center,
              ),
            ),
          if (d.phone.isNotEmpty) pw.Center(child: pw.Text(d.phone, textDirection: pw.TextDirection.ltr)),
          if (d.vatNumber.isNotEmpty) pw.Center(child: pw.Text(l['vatNo']!)),
          hr,
          lr(l['invNo']!, v.number, bold: true),
          lr(l['date']!, fm.dateTime(v.date)),
          if (d.v.cust != null) lr(l['customer']!, d.v.cust!.name),
          hr,
          for (final x in d.v.lines)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _mixed(
                    nm(d.ar, x.nameEn, x.nameAr),
                    rtl: d.ar,
                    style: pw.TextStyle(fontSize: fs),
                  ),
                  lr('${fm.qty(x.qtyMilli, x.unit)} × ${fm.money(x.priceCents)}', fm.money(x.totalCents)),
                ],
              ),
            ),
          hr,
          if (v.discountCents > 0 || v.vatCents > 0) lr(l['subtotal']!, fm.money(v.subtotalCents)),
          if (v.discountCents > 0) lr(l['discount']!, '-${fm.money(v.discountCents)}'),
          if (v.vatCents > 0) lr(l['vat']!, fm.money(v.vatCents)),
          lr(l['total']!, fm.money(v.totalCents), bold: true, size: fs + 4),
          if (d.showLbp) lr('', fm.lbp(v.totalCents)),
          if (v.depositCents > 0) lr('${l['fromRes']} ${d.resNumber ?? ''}', fm.money(v.depositCents)),
          // The invoice shows what was bought and what is still owed; not the cash handed over or the change.
          if (rem > 0) lr(l['remaining']!, fm.money(rem), bold: true),
          hr,
          pw.Center(
            child: _mixed(
              d.footer,
              rtl: d.ar,
              style: pw.TextStyle(fontSize: fs),
              align: pw.TextAlign.center,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.BarcodeWidget(barcode: pw.Barcode.code128(), data: v.number, height: 26, drawText: false),
          pw.SizedBox(height: 2),
          pw.Center(child: pw.Text(v.number)),
        ],
      ),
    ),
  );
  return doc.save();
}

/// A4 invoice.
Future<Uint8List> a4Pdf(InvoiceDoc d) async {
  final f = await _loadFonts();
  final v = d.v.inv, fm = d.fmt, l = d.l;
  const red = PdfColor.fromInt(0xFFB3261F);
  const mut = PdfColor.fromInt(0xFF6B5E60);
  const head = PdfColor.fromInt(0xFFF5F1EE);
  const line = PdfColor.fromInt(0xFFE9E3DF);
  final doc = pw.Document(theme: _theme(f, d.ar, 10));
  final rem = v.totalCents - v.paidCents;
  pw.Widget cell(String s, {bool end = false, bool bold = false, PdfColor? color}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
    child: _mixed(
      s,
      rtl: d.ar,
      align: end ? pw.TextAlign.right : pw.TextAlign.left,
      style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : null, color: color, fontSize: 10),
    ),
  );
  pw.Widget tl(String a, String b, {bool big = false}) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      children: [
        pw.Expanded(
          child: pw.Text(
            a,
            style: pw.TextStyle(fontWeight: big ? pw.FontWeight.bold : null, fontSize: big ? 13 : null),
          ),
        ),
        pw.Text(
          b,
          style: pw.TextStyle(fontWeight: big ? pw.FontWeight.bold : null, fontSize: big ? 13 : null),
        ),
      ],
    ),
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.copyWith(marginLeft: 36, marginRight: 36, marginTop: 36, marginBottom: 36),
      textDirection: d.ar ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      footer: (ctx) => pw.Container(
        padding: const pw.EdgeInsets.only(top: 8),
        decoration: const pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: line)),
        ),
        child: _mixed(
          d.footer,
          rtl: d.ar,
          style: const pw.TextStyle(color: mut, fontSize: 9),
        ),
      ),
      build: (ctx) => [
        pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 14),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: red, width: 3)),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _mixed(
                      d.shop,
                      rtl: d.ar,
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 15),
                    ),
                    pw.SizedBox(height: 6),
                    if (d.address.isNotEmpty)
                      _mixed(
                        d.address,
                        rtl: d.ar,
                        style: const pw.TextStyle(color: mut, fontSize: 10),
                      ),
                    if (d.phone.isNotEmpty)
                      pw.Text(
                        d.phone,
                        style: const pw.TextStyle(color: mut),
                        textDirection: pw.TextDirection.ltr,
                      ),
                    if (d.vatNumber.isNotEmpty) pw.Text(l['vatNo']!, style: const pw.TextStyle(color: mut)),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    l['invTitle']!,
                    style: pw.TextStyle(color: red, fontSize: 20, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(v.number, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text('${fm.mediumDate(v.date)} ${fm.time(v.date)}'),
                ],
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 14),
        pw.Text(l['billTo']!, style: const pw.TextStyle(color: mut, fontSize: 9)),
        _mixed(
          d.v.cust?.name ?? l['walkin']!,
          rtl: d.ar,
          style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
        ),
        if ((d.v.cust?.phone ?? '').isNotEmpty) pw.Text(d.v.cust!.phone, textDirection: pw.TextDirection.ltr),
        pw.SizedBox(height: 14),
        pw.Table(
          columnWidths: const {0: pw.FlexColumnWidth(3), 1: pw.FlexColumnWidth(1.2), 2: pw.FlexColumnWidth(1.2), 3: pw.FlexColumnWidth(1.2)},
          border: const pw.TableBorder(horizontalInside: pw.BorderSide(color: line)),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: head),
              children: [
                cell(l['item']!, bold: true, color: const PdfColor.fromInt(0xFF4A3D40)),
                cell(l['qty']!, end: true, bold: true, color: const PdfColor.fromInt(0xFF4A3D40)),
                cell(l['price']!, end: true, bold: true, color: const PdfColor.fromInt(0xFF4A3D40)),
                cell(l['total']!, end: true, bold: true, color: const PdfColor.fromInt(0xFF4A3D40)),
              ],
            ),
            for (final x in d.v.lines)
              pw.TableRow(
                children: [
                  cell(nm(d.ar, x.nameEn, x.nameAr)),
                  cell(fm.qty(x.qtyMilli, x.unit), end: true),
                  cell(fm.money(x.priceCents), end: true),
                  cell(fm.money(x.totalCents), end: true),
                ],
              ),
          ],
        ),
        pw.SizedBox(height: 14),
        pw.Align(
          alignment: d.ar ? pw.Alignment.centerLeft : pw.Alignment.centerRight,
          child: pw.SizedBox(
            width: 220,
            child: pw.Column(
              children: [
                if (v.discountCents > 0 || v.vatCents > 0) tl(l['subtotal']!, fm.money(v.subtotalCents)),
                if (v.discountCents > 0) tl(l['discount']!, '-${fm.money(v.discountCents)}'),
                if (v.vatCents > 0) tl(l['vat']!, fm.money(v.vatCents)),
                pw.Container(
                  margin: const pw.EdgeInsets.only(top: 4),
                  padding: const pw.EdgeInsets.only(top: 4),
                  decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(width: 2))),
                  child: tl(l['total']!, fm.money(v.totalCents), big: true),
                ),
                if (d.showLbp) tl('', fm.lbp(v.totalCents)),
                if (v.depositCents > 0) tl('${l['fromRes']} ${d.resNumber ?? ''}', fm.money(v.depositCents)),
                if (rem > 0) tl(l['remaining']!, fm.money(rem), big: true),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  return doc.save();
}
