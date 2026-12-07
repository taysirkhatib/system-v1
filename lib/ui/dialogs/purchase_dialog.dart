import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calc.dart';
import '../common.dart';

/// New supplier invoice: adds stock and records what was paid now.
Future<void> showNewPurchase(BuildContext context, {String? itemId}) => showMz(context, (ctx) => _PurchaseDialog(itemId: itemId));

class _PLine {
  _PLine(this.itemId, this.cost);
  String itemId;
  final qty = TextEditingController();
  final TextEditingController cost;
}

class _PurchaseDialog extends ConsumerStatefulWidget {
  const _PurchaseDialog({this.itemId});
  final String? itemId;
  @override
  ConsumerState<_PurchaseDialog> createState() => _PurchaseDialogState();
}

class _PurchaseDialogState extends ConsumerState<_PurchaseDialog> {
  String? sup;
  final newName = TextEditingController();
  final paid = TextEditingController();
  final lines = <_PLine>[];
  bool busy = false;

  List<ItemView> get items => ref.read(itemsProvider).valueOrNull ?? const [];

  _PLine _line(String? id) {
    final i = items.where((x) => x.id == id).firstOrNull ?? (items.isNotEmpty ? items.first : null);
    return _PLine(i?.id ?? '', TextEditingController(text: i == null ? '' : Fmt.dec(i.item.costCents)));
  }

  @override
  void initState() {
    super.initState();
    lines.add(_line(widget.itemId));
  }

  int get total => lines.fold(0, (s, l) => s + lineTotal(parseMilli(l.qty.text) ?? 0, parseCents(l.cost.text) ?? 0));

  Future<void> _save() async {
    final t = context.t;
    var sid = sup;
    if (sid == null) return Toast.show(context, t.chooseSup, bad: true);
    if (sid == 'new' && newName.text.trim().isEmpty) return Toast.show(context, t.needName, bad: true);
    final ls = [
      for (final l in lines)
        if ((parseMilli(l.qty.text) ?? 0) > 0 && l.itemId.isNotEmpty) (l.itemId, parseMilli(l.qty.text)!, parseCents(l.cost.text) ?? 0),
    ];
    if (ls.isEmpty) return Toast.show(context, t.enterQty, bad: true);
    setState(() => busy = true);
    if (sid == 'new') sid = await ref.read(peopleRepoProvider).addSupplier(newName.text, '');
    await ref.read(ordersRepoProvider).savePurchase(
          supplierId: sid,
          lines: ls,
          paid: PayIn(usdCents: parseCents(paid.text) ?? 0),
          rate: ref.read(settingsProvider).rate,
          userId: currentUserId(ref),
        );
    if (!mounted) return;
    Toast.show(context, t.purSaved);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider);
    final sups = ref.watch(suppliersProvider).valueOrNull ?? const <Supplier>[];
    final its = ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[];
    return DialogShell(
      title: t.newPurchase,
      body: [
        Field(
          t.supplier,
          child: MzSelect<String>(
            value: sup,
            hint: t.chooseSup,
            items: [for (final x in sups) (x.id, x.name), ('new', t.newSup)],
            onChanged: (v) => setState(() => sup = v),
          ),
        ),
        if (sup == 'new') Field(t.name, child: MzInput(controller: newName, autofocus: true)),
        Field(
          t.items,
          child: Gap(gap: 8, children: [
            for (var ix = 0; ix < lines.length; ix++)
              Row(children: [
                Expanded(
                  flex: 5,
                  child: MzSelect<String>(
                    value: lines[ix].itemId,
                    items: [for (final i in its) (i.id, '${i.name(s.ar)} — ${f.money(i.item.costCents)}')],
                    onChanged: (v) => setState(() {
                      lines[ix].itemId = v ?? '';
                      final i = its.where((x) => x.id == v).firstOrNull;
                      if (i != null) lines[ix].cost.text = Fmt.dec(i.item.costCents);
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: MzInput(
                    controller: lines[ix].qty,
                    number: true,
                    hint: '0',
                    suffix: f.unit(its.where((x) => x.id == lines[ix].itemId).firstOrNull?.item.unit ?? 'kg'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(flex: 2, child: MzInput(controller: lines[ix].cost, number: true, suffix: s.cur, onChanged: (_) => setState(() {}))),
                const SizedBox(width: 4),
                lines.length > 1
                    ? MzButton(icon: 'x', kind: BtnKind.ghost, tooltip: t.remove, onTap: () => setState(() => lines.removeAt(ix)))
                    : const SizedBox(width: 42),
              ]),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: MzButton(label: t.addLine, icon: 'plus', size: BtnSize.sm, kind: BtnKind.ghost, onTap: () => setState(() => lines.add(_line(null)))),
            ),
          ]),
        ),
        TotRow(t.total, f.money(total), big: true),
        Field(t.paidNow, child: MzInput(controller: paid, number: true, hint: '0.00', suffix: s.cur)),
        Wrap(spacing: 8, children: [
          MzChip(t.full, onTap: () => setState(() => paid.text = Fmt.dec(total))),
          MzChip(t.later, onTap: () => setState(() => paid.text = '0')),
        ]),
      ],
      actions: [
        MzButton(label: t.cancel, onTap: () => Navigator.pop(context)),
        MzButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: busy ? null : _save),
      ],
    );
  }
}
