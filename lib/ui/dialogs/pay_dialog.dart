import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calc.dart';
import '../common.dart';
import 'invoice_dialog.dart';

/// Record a payment.
/// kind: invoice, reservation, purchase (one document) or cust, sup (oldest open documents first).
Future<void> showPay(BuildContext context, String kind, String id) => showMz(context, (ctx) => _PayDialog(kind: kind, id: id));

class _PayDialog extends ConsumerStatefulWidget {
  const _PayDialog({required this.kind, required this.id});
  final String kind, id;
  @override
  ConsumerState<_PayDialog> createState() => _PayDialogState();
}

class _PayDialogState extends ConsumerState<_PayDialog> {
  int? due;
  String who = '';
  String method = 'cash';
  String currency = 'USD';
  final amt = TextEditingController();
  bool busy = false;

  bool get supplierSide => widget.kind == 'sup' || widget.kind == 'purchase';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    int d = 0;
    String w = '';
    switch (widget.kind) {
      case 'invoice':
        final v = await ref.read(salesRepoProvider).invoice(widget.id);
        d = v?.due ?? 0;
        if (!mounted) return;
        w = '${v?.cust?.name ?? context.t.walkin} · ${v?.inv.number ?? ''}';
      case 'reservation':
        final r = (await ref.read(reservationsProvider.future)).where((x) => x.id == widget.id).firstOrNull;
        d = r?.due ?? 0;
        w = '${r?.cust?.name ?? ''} · ${r?.r.number ?? ''}';
      case 'purchase':
        final p = (await ref.read(purchasesProvider.future)).where((x) => x.p.id == widget.id).firstOrNull;
        d = p?.due ?? 0;
        w = '${p?.sup?.name ?? ''} · ${p?.p.number ?? ''}';
      default:
        final ps = await ref.read(partiesProvider(widget.kind == 'cust').future);
        final p = ps.where((x) => x.id == widget.id).firstOrNull;
        d = p?.balance ?? 0;
        w = p?.name ?? '';
    }
    if (!mounted) return;
    setState(() {
      due = d;
      who = w;
      amt.text = Fmt.dec(d);
    });
  }

  void _fill(int cents) {
    final rate = ref.read(settingsProvider).rate;
    amt.text = currency == 'USD' ? Fmt.dec(cents) : '${centsToLbp(cents, rate)}';
    setState(() {});
  }

  Future<void> _save() async {
    final t = context.t;
    final s = ref.read(settingsProvider);
    final PayIn pay;
    if (currency == 'USD') {
      pay = PayIn(usdCents: parseCents(amt.text) ?? 0, method: method);
    } else {
      pay = PayIn(lbp: parseInt(amt.text) ?? 0, method: method);
    }
    if (pay.usdCents <= 0 && pay.lbp <= 0) {
      Toast.show(context, '${t.amount}?', bad: true);
      return;
    }
    setState(() => busy = true);
    final sales = ref.read(salesRepoProvider);
    final uid = currentUserId(ref);
    int applied;
    if (widget.kind == 'cust' || widget.kind == 'sup') {
      applied = await sales.payParty(widget.kind == 'cust', widget.id, pay, rate: s.rate, userId: uid);
    } else {
      applied = await sales.payDoc(widget.kind, widget.id, pay, rate: s.rate, userId: uid);
    }
    if (!mounted) return;
    final f = ref.read(fmtProvider);
    final nav = Navigator.of(context);
    final root = Navigator.of(context, rootNavigator: true).context;
    Toast.show(context, '${t.payRecorded} · ${f.money(applied)}');
    nav.pop();
    if (widget.kind == 'invoice' && root.mounted) showInvoice(root, widget.id);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider);
    final d = due;
    final title = supplierSide ? t.paySup : widget.kind == 'cust' ? t.receive : t.recordPay;
    final value = currency == 'USD' ? (parseCents(amt.text) ?? 0) : lbpToCents(parseInt(amt.text) ?? 0, s.rate);
    return DialogShell(
      title: title,
      body: d == null
          ? [const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(strokeWidth: 2)))]
          : [
              Row(children: [
                Expanded(child: Text(who, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                Text('${t.dueAmt}: ', style: TextStyle(color: c.mut)),
                Num(f.money(d), color: c.warn),
              ]),
              Seg<String>(
                items: [SegItem('cash', t.cash, icon: 'cash'), SegItem('card', t.card, icon: 'card')],
                value: method,
                onChanged: (v) => setState(() {
                  method = v;
                  if (v == 'card' && currency == 'LBP') {
                    currency = 'USD';
                    _fill(d);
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
                    _fill(d);
                  }),
                ),
              Field(
                t.amount,
                hint: currency == 'LBP' ? '= ${f.money(value)} · ${t.rateLine(Fmt.group(s.rate))}' : (s.showLbp ? f.lbp(value) : null),
                child: AoInput(controller: amt, number: true, decimal: currency == 'USD', suffix: currency == 'USD' ? s.cur : f.lbpUnit, autofocus: true, onChanged: (_) => setState(() {}), onSubmitted: (_) => _save()),
              ),
              Wrap(spacing: 8, runSpacing: 8, children: [
                AoChip('${t.full} · ${f.money(d)}', onTap: () => _fill(d)),
                AoChip('${t.half} · ${f.money(d ~/ 2)}', onTap: () => _fill(d ~/ 2)),
              ]),
              if (widget.kind == 'cust' || widget.kind == 'sup') Text(t.fifoHint, style: TextStyle(fontSize: 12.5, color: c.mut)),
            ],
      actions: [
        AoButton(label: t.cancel, onTap: () => Navigator.pop(context)),
        AoButton(label: t.recordPay, icon: 'check', kind: BtnKind.ok, onTap: busy || d == null ? null : _save),
      ],
    );
  }
}

