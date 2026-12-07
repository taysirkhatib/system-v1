import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';

import '../../core/printing/invoice_pdf.dart';
import '../../core/printing/printer.dart';
import '../../l10n/app_localizations.dart';
import '../common.dart';
import 'pay_dialog.dart';

/// Invoice / receipt preview with print, PDF, WhatsApp and payment.
Future<void> showInvoice(BuildContext context, String id, {bool fresh = false}) =>
    showMz(context, (ctx) => _InvoiceDialog(id: id, fresh: fresh));

String _rcptMode = 'thermal';

Map<String, String> invoiceLabels(S t, InvoiceView v, AppSettings s) => {
      'invNo': t.invNo,
      'date': t.date,
      'customer': t.customer,
      'subtotal': t.subtotal,
      'discount': t.discount,
      'vat': t.vatLine(Fmt.trimNum(v.inv.vatBp * 10)),
      'total': t.total,
      'paid': t.paid,
      'paidUsd': t.paidUsd,
      'paidLbp': t.paidLbp,
      'change': t.changeGiven,
      'remaining': t.remaining,
      'fromRes': t.fromRes,
      'invTitle': t.invTitle,
      'billTo': t.billTo,
      'item': t.item,
      'qty': t.qty,
      'price': t.price,
      'walkin': t.walkin,
      'vatNo': t.vatNoLine(s.s('vatNumber')),
      'tendered': t.tendered,
    };

/// Plain-text receipt for WhatsApp.
String receiptText(S t, InvoiceView v, Fmt f, AppSettings s) {
  final b = StringBuffer('*${s.shop}*\n${t.invNo} ${v.inv.number} · ${f.dateTime(v.inv.date)}\n\n');
  for (final l in v.lines) {
    b.writeln('${f.qty(l.qtyMilli, l.unit)} ${nm(s.ar, l.nameEn, l.nameAr)} — ${f.money(l.totalCents)}');
  }
  if (v.inv.discountCents > 0) b.writeln('${t.discount}: -${f.money(v.inv.discountCents)}');
  if (v.inv.vatCents > 0) b.writeln('${t.vatLine(Fmt.trimNum(v.inv.vatBp * 10))}: ${f.money(v.inv.vatCents)}');
  b.write('\n*${t.total}: ${f.money(v.inv.totalCents)}*${s.showLbp ? ' (${f.lbp(v.inv.totalCents)})' : ''}\n${t.paid}: ${f.money(v.inv.paidCents)}');
  if (v.due > 0) b.write('\n${t.remaining}: ${f.money(v.due)}');
  return '$b\n\n${s.footer}';
}

Future<InvoiceDoc> invoiceDoc(WidgetRef ref, S t, InvoiceView v) async {
  final s = ref.read(settingsProvider);
  String? resNo;
  if (v.inv.reservationId != null) {
    final rs = await ref.read(reservationsProvider.future);
    resNo = rs.where((r) => r.id == v.inv.reservationId).firstOrNull?.r.number;
  }
  return InvoiceDoc(
    v: v,
    fmt: ref.read(fmtProvider),
    ar: s.ar,
    shop: s.shop,
    address: s.s('address'),
    phone: s.s('phone'),
    vatNumber: s.s('vatNumber'),
    footer: s.footer,
    showLbp: s.showLbp,
    l: invoiceLabels(t, v, s),
    resNumber: resNo,
  );
}

/// Prints an invoice's receipt straight away, with no preview or dialog: to the receipt printer
/// chosen in Settings, or the Windows default printer. Returns what to tell the cashier: a
/// success note, or why nothing was printed (the sale itself is already saved).
Future<({bool ok, String message})> printReceipt(WidgetRef ref, S t, String id) async {
  var number = '';
  try {
    final v = await ref.read(salesRepoProvider).invoice(id);
    if (v == null) return (ok: false, message: t.errorT);
    number = v.inv.number;
    final s = ref.read(settingsProvider);
    final bytes = await receiptPdf(await invoiceDoc(ref, t, v), paper: s.paper);
    await SystemPrinter(printerName: s.s('printer')).printDirect(bytes, jobName: number, format: rollFormat(s.paper));
    return (ok: true, message: '${t.saleSaved(number)} · ${t.printNote}');
  } on NoPrinter {
    return (ok: false, message: t.noPrinter(number));
  } catch (e) {
    return (ok: false, message: '${t.saleSaved(number)} · ${t.printFail('$e')}');
  }
}

class _InvoiceDialog extends ConsumerStatefulWidget {
  const _InvoiceDialog({required this.id, required this.fresh});
  final String id;
  final bool fresh;
  @override
  ConsumerState<_InvoiceDialog> createState() => _InvoiceDialogState();
}

class _InvoiceDialogState extends ConsumerState<_InvoiceDialog> {
  InvoiceView? v;
  Uint8List? pdf, png;
  String? renderError;
  String mode = _rcptMode;
  int _gen = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (v == null) _load();
  }

  Future<void> _load() async {
    final x = await ref.read(salesRepoProvider).invoice(widget.id);
    if (!mounted) return;
    setState(() => v = x);
    await _render();
  }

  Future<void> _render() async {
    final x = v;
    if (x == null) return;
    final g = ++_gen;
    final t = context.t;
    Uint8List? bytes;
    try {
      final doc = await invoiceDoc(ref, t, x);
      final paper = ref.read(settingsProvider).paper;
      bytes = mode == 'a4' ? await a4Pdf(doc) : await receiptPdf(doc, paper: paper);
      final image = await previewPng(bytes, dpi: mode == 'a4' ? 110 : 200);
      if (!mounted || g != _gen) return;
      setState(() {
        pdf = bytes;
        png = image;
        renderError = image == null ? t.errorT : null;
      });
    } catch (e) {
      if (!mounted || g != _gen) return;
      setState(() {
        pdf = bytes;
        renderError = '${t.errorT}: $e';
      });
    }
  }

  Future<void> _print() async {
    final b = pdf, x = v;
    if (b == null || x == null) return;
    final s = ref.read(settingsProvider);
    try {
      await SystemPrinter(printerName: mode == 'a4' ? '' : s.s('printer'))
          .printPdf(b, jobName: x.inv.number, format: mode == 'a4' ? PdfPageFormat.a4 : rollFormat(s.paper));
      if (mounted) Toast.show(context, context.t.printNote);
    } catch (e) {
      if (mounted) Toast.show(context, context.t.printFail('$e'), bad: true);
    }
  }

  Future<void> _savePdf() async {
    final x = v;
    if (x == null) return;
    final doc = await invoiceDoc(ref, context.t, x);
    final bytes = await a4Pdf(doc);
    final path = await savePdf(bytes, '${x.inv.number}.pdf');
    if (path != null && mounted) Toast.show(context, context.t.savedTo(path));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider);
    final x = v;
    final session = ref.watch(sessionProvider);
    final paperW = mode == 'a4' ? 620.0 : (s.paper == '58' ? 224.0 : 302.0);
    return DialogShell(
      wide: true,
      leading: widget.fresh
          ? Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(begin: Alignment(-.5, -1), end: Alignment(.5, 1), colors: [kGreen, Color(0xFF0D774D)]),
                boxShadow: [BoxShadow(color: Color(0x990D774D), blurRadius: 14, offset: Offset(0, 6), spreadRadius: -6)],
              ),
              child: const MzIcon('check', size: 18, color: Colors.white),
            )
          : null,
      title: x == null ? t.invNo : (widget.fresh ? '${t.saleDone} · ${x.inv.number}' : '${t.invNo} ${x.inv.number}'),
      body: x == null
          ? [const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator(strokeWidth: 2)))]
          : [
              Row(children: [
                Expanded(child: Mut('${x.cust?.name ?? t.walkin} · ${f.dateTime(x.inv.date)}', size: 14.5)),
                PayPill(x.status),
              ]),
              Seg<String>(
                items: [SegItem('thermal', t.thermal, icon: 'receipt'), SegItem('a4', t.a4, icon: 'file')],
                value: mode,
                onChanged: (m) {
                  setState(() {
                    mode = m;
                    _rcptMode = m;
                    png = null;
                    renderError = null;
                  });
                  _render();
                },
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 24, 12, 32),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: c.line),
                  gradient: c.dark ? null : const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFECE8E5), Color(0xFFE3DEDA)]),
                  color: c.dark ? Colors.white.withValues(alpha: .04) : null,
                ),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 150),
                    child: png == null
                        ? SizedBox(
                            key: const ValueKey('l'),
                            height: 300,
                            width: paperW,
                            child: Center(
                              child: renderError != null
                                  ? Text(renderError!, textAlign: TextAlign.center, style: TextStyle(color: c.mut, fontSize: 13))
                                  : const CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : CustomPaint(
                            key: ValueKey(png.hashCode),
                            foregroundPainter: mode == 'a4' ? null : _ZigZag(),
                            child: Container(
                              width: paperW,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: mode == 'a4' ? BorderRadius.circular(4) : null,
                                boxShadow: const [BoxShadow(color: Color(0x4D000000), blurRadius: 40, offset: Offset(0, 18), spreadRadius: -14)],
                              ),
                              child: Image.memory(png!, fit: BoxFit.fitWidth, filterQuality: FilterQuality.medium),
                            ),
                          ),
                  ),
                ),
              ),
              if (x.payments.isNotEmpty) ...[
                SectionTitle(t.payments),
                for (final p in x.payments)
                  TotRow(
                    '${f.dateTime(p.date)} · ${p.note == 'change' ? t.changeGiven : trKey(t, p.method)}${p.currency == 'LBP' ? ' · ${f.lbpRaw(p.originalAmount.abs())}' : ''}',
                    f.money(p.amountCents),
                  ),
              ],
            ],
      actions: x == null
          ? []
          : [
              if (x.due > 0 && (session?.can(Perm.payments) ?? false))
                MzButton(
                  label: t.recordPay,
                  icon: 'wallet',
                  onTap: () {
                    final root = Navigator.of(context, rootNavigator: true).context;
                    Navigator.pop(context);
                    showPay(root, 'invoice', x.id);
                  },
                ),
              MzButton(label: t.whatsapp, icon: 'wa', kind: BtnKind.wa, onTap: () => sendWhatsApp(context, ref, x.cust?.phone ?? '', receiptText(t, x, f, s))),
              MzButton(label: t.pdf, icon: 'file', onTap: _savePdf),
              MzButton(label: t.print, icon: 'print', kind: BtnKind.pri, onTap: pdf == null ? null : _print),
            ],
    );
  }
}

/// Torn-paper edge under the thermal receipt.
class _ZigZag extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white;
    for (double x = 6; x < size.width; x += 12) {
      canvas.drawCircle(Offset(x, size.height), 6, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
