import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calc.dart';
import '../common.dart';
import 'invoice_dialog.dart';
import 'pay_dialog.dart';

/// Moves an order one step forward (New → Preparing → Ready).
Future<void> advanceReservation(BuildContext context, WidgetRef ref, ResView r) async {
  const next = {'pending': 'preparing', 'preparing': 'ready'};
  final n = next[r.r.status];
  if (n == null) return;
  await ref.read(ordersRepoProvider).setStatus(r.id, n);
  if (context.mounted) Toast.show(context, '${context.t.statusNow}: ${trKey(context.t, 'st_$n')}');
}

/// The main button for an order's next step.
class NextStepButton extends ConsumerWidget {
  const NextStepButton(this.r, {super.key, this.small = true, this.expand = false});
  final ResView r;
  final bool small, expand;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final size = small ? BtnSize.sm : BtnSize.md;
    switch (r.r.status) {
      case 'pending':
        return MzButton(label: t.startPrep, size: size, block: expand, onTap: () => advanceReservation(context, ref, r));
      case 'preparing':
        return MzButton(label: t.markReady, size: size, block: expand, kind: BtnKind.ok, onTap: () => advanceReservation(context, ref, r));
      case 'ready':
        return MzButton(label: t.handover, size: size, block: expand, kind: BtnKind.pri, onTap: () => showHandover(context, r.id));
      default:
        return const SizedBox.shrink();
    }
  }
}

// ---------------------------------------------------------------- new / edit

Future<void> showReservationEditor(BuildContext context, {String? id}) => showMz(context, (ctx) => _ResEditor(id: id));

class _RLine {
  _RLine(this.itemId, String qty) : qty = TextEditingController(text: qty);
  String itemId;
  final TextEditingController qty;
}

class _ResEditor extends ConsumerStatefulWidget {
  const _ResEditor({this.id});
  final String? id;
  @override
  ConsumerState<_ResEditor> createState() => _ResEditorState();
}

class _ResEditorState extends ConsumerState<_ResEditor> {
  String? cust;
  final name = TextEditingController(), phone = TextEditingController(), deposit = TextEditingController(), notes = TextEditingController();
  final lines = <_RLine>[];
  late DateTime date;
  TimeOfDay time = const TimeOfDay(hour: 12, minute: 0);
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final items = ref.read(itemsProvider).valueOrNull ?? const <ItemView>[];
    final r = widget.id == null ? null : (ref.read(reservationsProvider).valueOrNull ?? const <ResView>[]).where((x) => x.id == widget.id).firstOrNull;
    if (r != null) {
      cust = r.r.customerId;
      for (final l in r.lines) {
        lines.add(_RLine(l.itemId, Fmt.trimNum(l.qtyMilli)));
      }
      date = DateTime(r.r.dueAt.year, r.r.dueAt.month, r.r.dueAt.day);
      time = TimeOfDay(hour: r.r.dueAt.hour, minute: r.r.dueAt.minute);
      notes.text = r.r.notes;
    } else {
      final n = DateTime.now().add(const Duration(days: 1));
      date = DateTime(n.year, n.month, n.day);
      lines.add(_RLine(items.isNotEmpty ? items.first.id : '', '1'));
    }
  }

  int get total {
    final items = {for (final i in ref.read(itemsProvider).valueOrNull ?? const <ItemView>[]) i.id: i};
    final sub = lines.fold<int>(0, (s, l) => s + lineTotal(parseMilli(l.qty.text) ?? 0, items[l.itemId]?.item.priceCents ?? 0));
    return saleTotals(sub, 0, ref.read(settingsProvider).vat).total;
  }

  Future<void> _save() async {
    final t = context.t;
    var cid = cust;
    if (cid == null) return Toast.show(context, t.chooseCust, bad: true);
    if (cid == 'new' && name.text.trim().isEmpty) return Toast.show(context, t.needName, bad: true);
    final ls = [
      for (final l in lines)
        if ((parseMilli(l.qty.text) ?? 0) > 0 && l.itemId.isNotEmpty) (l.itemId, parseMilli(l.qty.text)!),
    ];
    if (ls.isEmpty) return Toast.show(context, t.enterQty, bad: true);
    setState(() => busy = true);
    if (cid == 'new') cid = await ref.read(peopleRepoProvider).addCustomer(name.text, phone.text);
    final s = ref.read(settingsProvider);
    await ref.read(ordersRepoProvider).saveReservation(
          id: widget.id,
          customerId: cid,
          lines: ls,
          dueAt: DateTime(date.year, date.month, date.day, time.hour, time.minute),
          notes: notes.text.trim(),
          vat: s.vat,
          deposit: PayIn(usdCents: parseCents(deposit.text) ?? 0),
          rate: s.rate,
          userId: currentUserId(ref),
        );
    if (!mounted) return;
    Toast.show(context, t.resSaved);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider);
    final custs = ref.watch(customersProvider).valueOrNull ?? const <Customer>[];
    final its = ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[];
    final r = widget.id == null ? null : (ref.watch(reservationsProvider).valueOrNull ?? const <ResView>[]).where((x) => x.id == widget.id).firstOrNull;
    Widget pickBox(String text, String icon, VoidCallback onTap) => Hover(
          onTap: onTap,
          pressScale: 1,
          builder: (context, h) => Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: h ? c.mut : c.line2)),
            child: Row(children: [Expanded(child: Text(text, style: const TextStyle(fontSize: 15, fontFeatures: tabular))), MzIcon(icon, size: 18, color: c.mut)]),
          ),
        );
    return DialogShell(
      title: r != null ? '${t.editRes} ${r.r.number}' : t.newRes,
      body: [
        Field(
          t.customer,
          child: MzSelect<String>(
            value: cust,
            hint: t.chooseCust,
            items: [for (final x in custs) (x.id, '${x.name} · ${x.phone}'), ('new', t.newCust)],
            onChanged: (v) => setState(() => cust = v),
          ),
        ),
        if (cust == 'new')
          Row(children: [
            Expanded(child: Field(t.name, child: MzInput(controller: name, autofocus: true))),
            const SizedBox(width: 12),
            Expanded(child: Field(t.phone, child: MzInput(controller: phone, dir: TextDirection.ltr))),
          ]),
        Field(
          t.items,
          child: Gap(gap: 8, children: [
            for (var ix = 0; ix < lines.length; ix++)
              Row(children: [
                Expanded(
                  child: MzSelect<String>(
                    value: lines[ix].itemId,
                    items: [for (final i in its) (i.id, '${i.name(s.ar)} — ${f.money(i.item.priceCents)}')],
                    onChanged: (v) => setState(() => lines[ix].itemId = v ?? ''),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 130,
                  child: MzInput(
                    controller: lines[ix].qty,
                    number: true,
                    suffix: f.unit(its.where((x) => x.id == lines[ix].itemId).firstOrNull?.item.unit ?? 'kg'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 4),
                lines.length > 1 ? MzButton(icon: 'x', kind: BtnKind.ghost, tooltip: t.remove, onTap: () => setState(() => lines.removeAt(ix))) : const SizedBox(width: 42),
              ]),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: MzButton(
                label: t.addLine,
                icon: 'plus',
                size: BtnSize.sm,
                kind: BtnKind.ghost,
                onTap: () => setState(() => lines.add(_RLine(its.isNotEmpty ? its.first.id : '', '1'))),
              ),
            ),
          ]),
        ),
        Row(children: [
          Expanded(
            child: Field(
              t.pickupDate,
              child: pickBox(f.mediumDate(date), 'cal', () async {
                final d = await showDatePicker(context: context, initialDate: date, firstDate: DateTime.now().subtract(const Duration(days: 30)), lastDate: DateTime.now().add(const Duration(days: 365)));
                if (d != null) setState(() => date = d);
              }),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Field(
              t.pickupTime,
              child: pickBox(f.time(DateTime(2000, 1, 1, time.hour, time.minute)), 'clock', () async {
                final x = await showTimePicker(context: context, initialTime: time);
                if (x != null) setState(() => time = x);
              }),
            ),
          ),
        ]),
        if (r == null) Field(t.deposit, child: MzInput(controller: deposit, number: true, hint: '0.00', suffix: s.cur)),
        Field(t.notes, child: MzInput(controller: notes, maxLines: 2)),
        TotRow(t.total, f.money(total), big: true),
      ],
      actions: [
        MzButton(label: t.cancel, onTap: () => Navigator.pop(context)),
        MzButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: busy ? null : _save),
      ],
    );
  }
}

// ---------------------------------------------------------------- hand over

Future<void> showHandover(BuildContext context, String id) => showMz(context, (ctx) => _Handover(id: id));

class _Handover extends ConsumerStatefulWidget {
  const _Handover({required this.id});
  final String id;
  @override
  ConsumerState<_Handover> createState() => _HandoverState();
}

class _HandoverState extends ConsumerState<_Handover> {
  final amt = TextEditingController();
  String method = 'cash', currency = 'USD';
  bool busy = false, _init = false;

  ResView? get r => (ref.read(reservationsProvider).valueOrNull ?? const <ResView>[]).where((x) => x.id == widget.id).firstOrNull;

  int _due(ResView r) {
    final items = {for (final i in ref.read(itemsProvider).valueOrNull ?? const <ItemView>[]) i.id: i};
    final sub = r.lines.fold<int>(0, (s, l) => s + lineTotal(l.qtyMilli, l.priceCents));
    items.length;
    return (saleTotals(sub, 0, ref.read(settingsProvider).vat).total - r.r.paidCents).clamp(0, 1 << 40);
  }

  int _value() {
    final s = ref.read(settingsProvider);
    return currency == 'USD' ? (parseCents(amt.text) ?? 0) : lbpToCents(parseInt(amt.text) ?? 0, s.rate);
  }

  Future<void> _do() async {
    final x = r;
    if (x == null) return;
    setState(() => busy = true);
    final s = ref.read(settingsProvider);
    final pay = currency == 'USD' ? PayIn(usdCents: parseCents(amt.text) ?? 0, method: method) : PayIn(lbp: parseInt(amt.text) ?? 0, method: method);
    final invId = await ref.read(salesRepoProvider).handover(x.id, pay, vat: s.vat, rate: s.rate, userId: currentUserId(ref));
    if (!mounted) return;
    final root = Navigator.of(context, rootNavigator: true).context;
    Navigator.pop(context);
    if (root.mounted) showInvoice(root, invId, fresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider), ar = s.ar;
    final x = (ref.watch(reservationsProvider).valueOrNull ?? const <ResView>[]).where((y) => y.id == widget.id).firstOrNull;
    if (x == null) return const SizedBox.shrink();
    final items = {for (final i in ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[]) i.id: i};
    final due = _due(x);
    if (!_init) {
      amt.text = Fmt.dec(due);
      _init = true;
    }
    final left = due - _value();
    return DialogShell(
      title: '${t.handoverTitle} · ${x.r.number}',
      body: [
        Row(children: [Expanded(child: Text(x.cust?.name ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))), ResPill(x)]),
        Column(children: [
          for (var i = 0; i < x.lines.length; i++)
            () {
              final l = x.lines[i];
              final it = items[l.itemId];
              final unit = it?.item.unit ?? 'kg';
              return ListRow(first: i == 0, children: [
                TitleSub(
                  '${f.qty(l.qtyMilli, unit)} ${it?.name(ar) ?? '?'}',
                  (it != null && it.item.stockMilli < l.qtyMilli) ? t.stockShort(f.qty(it.item.stockMilli, unit)) : null,
                  subColor: c.red,
                ),
                Num(f.money(l.totalCents), weight: FontWeight.w500),
              ]);
            }(),
        ]),
        Money3([(t.total, f.money(x.r.paidCents + due), false), (t.paid, f.money(x.r.paidCents), false), (t.remaining, f.money(due), true)]),
        if (due > 0) ...[
          Seg<String>(
            items: [SegItem('cash', t.cash, icon: 'cash'), SegItem('card', t.card, icon: 'card')],
            value: method,
            onChanged: (v) => setState(() {
              method = v;
              if (v == 'card') {
                currency = 'USD';
                amt.text = Fmt.dec(due);
              }
            }),
          ),
          if (method == 'cash')
            Seg<String>(
              small: true,
              items: [SegItem('USD', '${t.payUsd} (${s.cur})'), SegItem('LBP', t.payLbp)],
              value: currency,
              onChanged: (v) => setState(() {
                currency = v;
                amt.text = v == 'USD' ? Fmt.dec(due) : '${centsToLbp(due, s.rate)}';
              }),
            ),
          Field(t.collectNow, child: MzInput(controller: amt, number: true, decimal: currency == 'USD', suffix: currency == 'USD' ? s.cur : f.lbpUnit, onChanged: (_) => setState(() {}))),
          Wrap(spacing: 8, children: [
            MzChip('${t.full} · ${f.money(due)}', onTap: () => setState(() => amt.text = currency == 'USD' ? Fmt.dec(due) : '${centsToLbp(due, s.rate)}')),
            MzChip(t.nothingNow, onTap: () => setState(() => amt.text = '0')),
          ]),
          if (left > 0) Text(t.leaveDebt(f.money(left)), style: TextStyle(fontSize: 12.5, color: c.warn)),
        ] else
          Text(t.fullyPaid, style: TextStyle(color: c.ok, fontWeight: FontWeight.w700)),
      ],
      actions: [
        MzButton(label: t.cancel, onTap: () => Navigator.pop(context)),
        MzButton(label: t.hoConfirm, icon: 'check', kind: BtnKind.ok, onTap: busy ? null : _do),
      ],
    );
  }
}

// ---------------------------------------------------------------- menu

Future<void> showReservationMenu(BuildContext context, WidgetRef ref, ResView r) {
  return showMz(context, (ctx) {
    final t = ctx.t;
    final root = Navigator.of(ctx, rootNavigator: true).context;
    void then(void Function() f) {
      Navigator.pop(ctx);
      f();
    }

    return DialogShell(
      title: '${r.r.number} · ${r.cust?.name ?? ''}',
      body: [
        if (r.active) MzButton(label: t.edit, icon: 'edit', block: true, onTap: () => then(() => showReservationEditor(root, id: r.id))),
        if (r.active && r.due > 0) MzButton(label: t.recordPay, icon: 'wallet', block: true, onTap: () => then(() => showPay(root, 'reservation', r.id))),
        MzButton(label: t.notify, icon: 'wa', block: true, kind: BtnKind.wa, onTap: () => sendWhatsApp(ctx, ref, r.cust?.phone ?? '', resMessage(ref, ctx, r))),
        if (r.r.status == 'preparing' || r.r.status == 'ready')
          MzButton(
            label: t.moveBack,
            icon: 'back',
            flipIcon: true,
            block: true,
            onTap: () => then(() async {
              await ref.read(ordersRepoProvider).setStatus(r.id, r.r.status == 'ready' ? 'preparing' : 'pending');
              if (root.mounted) Toast.show(root, t.statusNow);
            }),
          ),
        if (r.active)
          MzButton(
            label: t.cancelRes,
            icon: 'trash',
            block: true,
            kind: BtnKind.danger,
            onTap: () => then(() async {
              await ref.read(ordersRepoProvider).setStatus(r.id, 'cancelled');
              if (root.mounted) Toast.show(root, t.resCancelled);
            }),
          ),
      ],
    );
  });
}
