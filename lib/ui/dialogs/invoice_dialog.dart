import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/printing/invoice_pdf.dart';
import '../../core/printing/printer.dart';
import '../../data/repos/sales_repo.dart';
import '../../l10n/app_localizations.dart';
import '../common.dart';
import 'pay_dialog.dart';

/// One invoice: its items and totals, the receipt as it prints, and WhatsApp, PDF and Print.
/// Edit and Delete for people allowed to change invoices.
Future<void> showInvoice(BuildContext context, String id, {bool fresh = false}) => showMz(context, (ctx) => _InvoiceDialog(id: id, fresh: fresh));

Map<String, String> invoiceLabels(S t, InvoiceView v, AppSettings s) => {
  'invNo': t.invNo,
  'date': t.date,
  'customer': t.customer,
  'subtotal': t.subtotal,
  'discount': t.discount,
  'vat': t.vatLine(Fmt.trimNum(v.inv.vatBp * 10)),
  'total': t.total,
  'remaining': t.remaining,
  'fromRes': t.fromRes,
  'invTitle': t.invTitle,
  'billTo': t.billTo,
  'item': t.item,
  'qty': t.qty,
  'price': t.price,
  'walkin': t.walkin,
  'vatNo': t.vatNoLine(s.s('vatNumber')),
};

/// Plain-text receipt for WhatsApp.
String receiptText(S t, InvoiceView v, Fmt f, AppSettings s) {
  final b = StringBuffer('*${s.shop}*\n${t.invNo} ${v.inv.number} · ${f.dateTime(v.inv.date)}\n\n');
  for (final l in v.lines) {
    b.writeln('${f.qty(l.qtyMilli, l.unit)} ${nm(s.ar, l.nameEn, l.nameAr)} — ${f.money(l.totalCents)}');
  }
  if (v.inv.discountCents > 0) b.writeln('${t.discount}: -${f.money(v.inv.discountCents)}');
  if (v.inv.vatCents > 0) b.writeln('${t.vatLine(Fmt.trimNum(v.inv.vatBp * 10))}: ${f.money(v.inv.vatCents)}');
  b.write('\n*${t.total}: ${f.money(v.inv.totalCents)}*${s.showLbp ? ' (${f.lbp(v.inv.totalCents)})' : ''}');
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
  int _gen = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (v == null) _load();
  }

  Future<void> _load() async {
    final x = await ref.read(salesRepoProvider).invoice(widget.id);
    if (!mounted) return;
    setState(() {
      v = x;
      png = null;
      renderError = null;
    });
    await _render();
  }

  /// Draws the thermal receipt (what Print sends to the receipt printer).
  Future<void> _render() async {
    final x = v;
    if (x == null) return;
    final g = ++_gen;
    final t = context.t;
    Uint8List? bytes;
    try {
      final doc = await invoiceDoc(ref, t, x);
      bytes = await receiptPdf(doc, paper: ref.read(settingsProvider).paper);
      if (!mounted || g != _gen) return;
      setState(() => pdf = bytes);
      final image = await previewPng(bytes, dpi: 200);
      if (!mounted || g != _gen) return;
      setState(() {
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

  /// Straight to the receipt printer chosen in Settings (no second dialog).
  Future<void> _print() async {
    final b = pdf, x = v;
    if (b == null || x == null) return;
    final s = ref.read(settingsProvider);
    final t = context.t;
    try {
      await SystemPrinter(printerName: s.s('printer')).printDirect(b, jobName: x.inv.number, format: rollFormat(s.paper));
      if (mounted) Toast.show(context, t.printNote);
    } on NoPrinter {
      if (mounted) Toast.show(context, t.noPrinter, bad: true);
    } catch (e) {
      if (mounted) Toast.show(context, t.printFail('$e'), bad: true);
    }
  }

  /// A4 invoice saved as a PDF file.
  Future<void> _savePdf() async {
    final x = v;
    if (x == null) return;
    final doc = await invoiceDoc(ref, context.t, x);
    final bytes = await a4Pdf(doc);
    final path = await savePdf(bytes, '${x.inv.number}.pdf');
    if (path != null && mounted) Toast.show(context, context.t.savedTo(path));
  }

  Future<void> _edit(InvoiceView x) async {
    final saved = await showMz<bool>(context, (ctx) => _InvoiceEditor(v: x));
    if (saved == true && mounted) {
      Toast.show(context, context.t.invUpdated);
      await _load();
    }
  }

  Future<void> _delete(InvoiceView x) async {
    final t = context.t;
    final ok = await confirmDialog(
      context,
      title: t.deleteInv,
      message: t.deleteInvQ(x.inv.number) + (x.inv.reservationId != null ? t.deleteInvRes : ''),
      ok: t.deleteInv,
      danger: true,
    );
    if (!ok || !mounted) return;
    await ref.read(salesRepoProvider).deleteInvoice(x.id, userId: currentUserId(ref));
    if (!mounted) return;
    Navigator.pop(context);
    Toast.show(context, t.invDeleted);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider);
    final x = v;
    final session = ref.watch(sessionProvider);
    final canChange = !widget.fresh && (session?.can(Perm.editInvoices) ?? false);
    final paperW = s.paper == '58' ? 224.0 : 302.0;
    return DialogShell(
      maxWidth: 1040,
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
              child: const AoIcon('check', size: 18, color: Colors.white),
            )
          : null,
      title: x == null ? t.invNo : (widget.fresh ? '${t.saleDone} · ${x.inv.number}' : '${t.invNo} ${x.inv.number}'),
      body: x == null
          ? [
              const Center(
                child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            ]
          : [
              LayoutBuilder(
                builder: (context, k) {
                  final details = _Details(x, canChange: canChange, onEdit: () => _edit(x), onDelete: () => _delete(x));
                  final receipt = _ReceiptPreview(png: png, error: renderError, width: paperW);
                  if (k.maxWidth < 760) {
                    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [details, const SizedBox(height: 18), receipt]);
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: details),
                      const SizedBox(width: 20),
                      SizedBox(width: paperW + 40, child: receipt),
                    ],
                  );
                },
              ),
            ],
      actions: x == null
          ? []
          : [
              if (!widget.fresh && x.due > 0 && (session?.can(Perm.payments) ?? false))
                AoButton(
                  label: t.recordPay,
                  icon: 'wallet',
                  onTap: () {
                    final root = Navigator.of(context, rootNavigator: true).context;
                    Navigator.pop(context);
                    showPay(root, 'invoice', x.id);
                  },
                ),
              AoButton(label: t.whatsapp, icon: 'wa', kind: BtnKind.wa, onTap: () => sendWhatsApp(context, ref, x.cust?.phone ?? '', receiptText(t, x, f, s))),
              AoButton(label: t.pdf, icon: 'file', onTap: _savePdf),
              AoButton(label: t.print, icon: 'print', kind: BtnKind.pri, onTap: pdf == null ? null : _print),
            ],
    );
  }
}

/// Who, when, the items, the totals and the payments, read straight from the invoice.
class _Details extends ConsumerWidget {
  const _Details(this.x, {required this.canChange, required this.onEdit, required this.onDelete});
  final InvoiceView x;
  final bool canChange;
  final VoidCallback onEdit, onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider), ar = s.ar;
    final inv = x.inv;
    const cell = TextStyle(fontSize: 14, fontFeatures: tabular);
    final mutStyle = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.mut);
    Widget row(String a, String b, {Color? color, bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(a, style: TextStyle(fontSize: 14, color: color ?? c.mut)),
          ),
          Text(
            b,
            style: TextStyle(fontSize: 14, fontWeight: strong ? FontWeight.w700 : FontWeight.w600, color: color ?? c.ink, fontFeatures: tabular),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Avatar(x.cust?.name ?? t.walkin, size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(x.cust?.name ?? t.walkin, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  Text(
                    f.dateTime(inv.date),
                    style: TextStyle(fontSize: 12.5, color: c.mut, fontFeatures: tabular),
                  ),
                ],
              ),
            ),
            PayPill(x.status),
            if (canChange) ...[
              const SizedBox(width: 10),
              AoButton(label: t.edit, icon: 'edit', size: BtnSize.sm, onTap: onEdit),
              const SizedBox(width: 6),
              AoButton(icon: 'trash', size: BtnSize.sm, kind: BtnKind.danger, tooltip: t.deleteInv, onTap: onDelete),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.line),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: c.card2,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                ),
                child: Row(
                  children: [
                    Expanded(child: Text(t.item, style: mutStyle)),
                    SizedBox(
                      width: 90,
                      child: Text(t.qty, textAlign: TextAlign.end, style: mutStyle),
                    ),
                    SizedBox(
                      width: 90,
                      child: Text(t.price, textAlign: TextAlign.end, style: mutStyle),
                    ),
                    SizedBox(
                      width: 96,
                      child: Text(t.total, textAlign: TextAlign.end, style: mutStyle),
                    ),
                  ],
                ),
              ),
              for (var i = 0; i < x.lines.length; i++)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    border: i == 0 ? null : Border(top: BorderSide(color: c.line)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          nm(ar, x.lines[i].nameEn, x.lines[i].nameAr),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ),
                      SizedBox(
                        width: 90,
                        child: Text(f.qty(x.lines[i].qtyMilli, x.lines[i].unit), textAlign: TextAlign.end, style: cell),
                      ),
                      SizedBox(
                        width: 90,
                        child: Text(
                          f.money(x.lines[i].priceCents),
                          textAlign: TextAlign.end,
                          style: cell.copyWith(color: c.mut),
                        ),
                      ),
                      SizedBox(
                        width: 96,
                        child: Text(
                          f.money(x.lines[i].totalCents),
                          textAlign: TextAlign.end,
                          style: cell.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        row(t.subtotal, f.money(inv.subtotalCents)),
        if (inv.discountCents > 0) row(t.discount, '-${f.money(inv.discountCents)}'),
        if (inv.vatCents > 0) row(t.vatLine(Fmt.trimNum(inv.vatBp * 10)), f.money(inv.vatCents)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: c.card2,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(t.total, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    f.money(inv.totalCents),
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.5, fontFeatures: tabular),
                  ),
                  if (s.showLbp)
                    Text(
                      f.lbp(inv.totalCents),
                      style: TextStyle(fontSize: 12.5, color: c.mut, fontFeatures: tabular),
                    ),
                ],
              ),
            ],
          ),
        ),
        // No "paid" or "change given" lines on the invoice: only what is still owed, if anything.
        if (x.due > 0) ...[const SizedBox(height: 8), row(t.remaining, f.money(x.due), color: c.warn, strong: true)],
      ],
    );
  }
}

/// The thermal receipt exactly as Print sends it.
class _ReceiptPreview extends StatelessWidget {
  const _ReceiptPreview({required this.png, required this.error, required this.width});
  final Uint8List? png;
  final String? error;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 26),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.line),
        gradient: c.dark ? null : const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFECE8E5), Color(0xFFE3DEDA)]),
        color: c.dark ? Colors.white.withValues(alpha: .04) : null,
      ),
      child: Column(
        children: [
          Text(
            context.t.receiptL,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .3, color: c.mut),
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 150),
            child: png == null
                ? SizedBox(
                    key: const ValueKey('l'),
                    height: 300,
                    width: width,
                    child: Center(
                      child: error != null
                          ? Text(
                              error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: c.mut, fontSize: 13),
                            )
                          : const CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : CustomPaint(
                    key: ValueKey(png.hashCode),
                    foregroundPainter: _ZigZag(),
                    child: Container(
                      width: width,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        boxShadow: [BoxShadow(color: Color(0x4D000000), blurRadius: 40, offset: Offset(0, 18), spreadRadius: -14)],
                      ),
                      child: Image.memory(png!, fit: BoxFit.fitWidth, filterQuality: FilterQuality.medium),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Change an invoice's items, weights, prices and discount, then settle the difference.
class _InvoiceEditor extends ConsumerStatefulWidget {
  const _InvoiceEditor({required this.v});
  final InvoiceView v;
  @override
  ConsumerState<_InvoiceEditor> createState() => _InvoiceEditorState();
}

class _EditLine {
  _EditLine(this.itemId, this.nameEn, this.nameAr, this.unit, int qty, int price)
    : qty = TextEditingController(text: Fmt.trimNum(qty)),
      price = TextEditingController(text: (price / 100).toStringAsFixed(2));
  final String itemId, nameEn, nameAr, unit;
  final TextEditingController qty, price;
  int get qtyMilli => parseMilli(qty.text) ?? 0;
  int get priceCents => parseCents(price.text) ?? 0;
}

class _InvoiceEditorState extends ConsumerState<_InvoiceEditor> {
  late final lines = [for (final l in widget.v.lines) _EditLine(l.itemId, l.nameEn, l.nameAr, l.unit, l.qtyMilli, l.priceCents)];
  late final disc = TextEditingController(text: widget.v.inv.discountCents > 0 ? (widget.v.inv.discountCents / 100).toStringAsFixed(2) : '');
  // A fully paid sale takes any extra now; a sale already on account keeps it there.
  late bool collect = widget.v.inv.paidCents >= widget.v.inv.totalCents;
  bool busy = false;

  @override
  void dispose() {
    for (final l in lines) {
      l.qty.dispose();
      l.price.dispose();
    }
    disc.dispose();
    super.dispose();
  }

  List<CartLine> get _cart => [
    for (final l in lines)
      if (l.qtyMilli > 0) CartLine(itemId: l.itemId, qtyMilli: l.qtyMilli, priceCents: l.priceCents),
  ];

  Future<void> _save() async {
    final t = context.t;
    final cart = _cart;
    if (cart.isEmpty) return Toast.show(context, t.needLine, bad: true);
    setState(() => busy = true);
    try {
      await ref
          .read(salesRepoProvider)
          .editInvoice(
            widget.v.id,
            lines: cart,
            discountCents: parseCents(disc.text) ?? 0,
            collect: collect,
            rate: ref.read(settingsProvider).rate,
            userId: currentUserId(ref),
          );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        Toast.show(context, '${t.errorT}: $e', bad: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final items = ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[];
    final inv = widget.v.inv;
    final pv = SalesRepo.previewEdit(inv, _cart, parseCents(disc.text) ?? 0);
    final walkIn = inv.customerId == null;
    final settle = pv.diff < 0
        ? Note(t.giveBack(f.money(-pv.diff)), icon: 'cash')
        : pv.diff == 0
        ? Mut(t.nothingToSettle, size: 13.5)
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Note(t.takeMore(f.money(pv.diff)), icon: 'cash'),
              if (!walkIn) ...[
                const SizedBox(height: 8),
                Seg<bool>(items: [SegItem(true, t.takeNow), SegItem(false, t.onBalance)], value: collect, onChanged: (v) => setState(() => collect = v)),
              ],
            ],
          );
    return DialogShell(
      title: t.editInvT(inv.number),
      maxWidth: 680,
      body: [
        for (final l in lines)
          Row(
            children: [
              Expanded(
                child: Text(
                  nm(ar, l.nameEn, l.nameAr),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 120,
                child: AoInput(
                  controller: l.qty,
                  number: true,
                  height: 40,
                  fontSize: 14.5,
                  suffix: f.unit(l.unit),
                  dir: TextDirection.ltr,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 120,
                child: AoInput(
                  controller: l.price,
                  number: true,
                  height: 40,
                  fontSize: 14.5,
                  suffix: r'$',
                  dir: TextDirection.ltr,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 4),
              AoButton(
                icon: 'x',
                size: BtnSize.sm,
                kind: BtnKind.ghost,
                tooltip: t.remove,
                onTap: () => setState(() {
                  lines.remove(l);
                }),
              ),
            ],
          ),
        Row(
          children: [
            Expanded(
              child: AoSelect<String>(
                value: null,
                hint: '+ ${t.addItem}',
                items: [for (final i in items.where((i) => i.item.active)) (i.id, i.name(ar))],
                onChanged: (id) {
                  final i = items.where((x) => x.id == id).firstOrNull;
                  if (i == null) return;
                  setState(() => lines.add(_EditLine(i.id, i.item.nameEn, i.item.nameAr, i.item.unit, 1000, i.item.priceCents)));
                },
              ),
            ),
            const SizedBox(width: 12),
            Text(t.discount, style: TextStyle(fontSize: 14, color: c.mut)),
            const SizedBox(width: 8),
            SizedBox(
              width: 120,
              child: AoInput(
                controller: disc,
                number: true,
                hint: '0.00',
                height: 40,
                fontSize: 14.5,
                suffix: r'$',
                dir: TextDirection.ltr,
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.card2,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TotRow(t.total, f.money(inv.totalCents)),
              TotRow(t.newTotal, f.money(pv.totals.total), big: true),
              TotRow(t.paidSoFar, f.money(inv.paidCents)),
              const SizedBox(height: 8),
              settle,
            ],
          ),
        ),
      ],
      actions: [
        AoButton(label: t.cancel, onTap: () => Navigator.pop(context)),
        AoButton(label: t.saveChanges, icon: 'check', kind: BtnKind.pri, onTap: busy ? null : _save),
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
