import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common.dart';
import '../dialogs/invoice_dialog.dart';

class InvoicesPage extends ConsumerStatefulWidget {
  const InvoicesPage({super.key, this.range});
  final String? range;
  @override
  ConsumerState<InvoicesPage> createState() => _InvoicesPageState();
}

class _InvoicesPageState extends ConsumerState<InvoicesPage> {
  late String range = const ['today', '7', '30', 'all'].contains(widget.range) ? widget.range! : '7';
  String st = 'all', q = '';

  (DateTime?, DateTime?) get _span {
    final n = DateTime.now();
    final tomorrow = DateTime(n.year, n.month, n.day + 1);
    return switch (range) {
      'today' => (startOfDay(n), tomorrow),
      '7' => (DateTime(n.year, n.month, n.day - 6), tomorrow),
      '30' => (DateTime(n.year, n.month, n.day - 29), tomorrow),
      _ => (null, null),
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final canSell = ref.watch(sessionProvider)?.can(Perm.sell) ?? false;
    return PageScaffold(
      view: 'invoices',
      actions: [if (canSell) AoButton(label: t.newSale, icon: 'plus', kind: BtnKind.pri, onTap: () => goPage(context, 'pos'))],
      children: [
        Wrap(alignment: WrapAlignment.spaceBetween, runSpacing: 10, spacing: 16, children: [
          ChipRow(children: [
            for (final (k, l) in [('today', t.today), ('7', t.d7), ('30', t.d30), ('all', t.all)]) AoChip(l, on: range == k, onTap: () => setState(() => range = k)),
          ]),
          ChipRow(children: [
            for (final k in ['all', 'paid', 'partial', 'unpaid']) AoChip(trKey(t, k), on: st == k, onTap: () => setState(() => st = k)),
          ]),
        ]),
        SearchBox(hint: t.searchInv, onChanged: (v) => setState(() => q = v)),
        AsyncBody(ref.watch(invoicesProvider(_span)), (List<InvoiceView> all) {
          final ql = q.trim().toLowerCase();
          final ls = all.where((v) => (st == 'all' || v.status == st) && (ql.isEmpty || '${v.inv.number} ${v.cust?.name ?? t.walkin}'.toLowerCase().contains(ql))).toList();
          final total = ls.fold<int>(0, (s, v) => s + v.inv.totalCents), unpaid = ls.fold<int>(0, (s, v) => s + v.due);
          return Gap(gap: 12, children: [
            Wrap(spacing: 22, runSpacing: 8, children: [
              Mut(t.invoicesN('${ls.length}'), size: 14),
              Text.rich(TextSpan(children: [TextSpan(text: '${t.total}: '), TextSpan(text: f.money(total), style: TextStyle(color: c.ink, fontWeight: FontWeight.w700))]), style: TextStyle(color: c.mut, fontSize: 14, fontFeatures: tabular)),
              Text.rich(TextSpan(children: [TextSpan(text: '${t.unpaidAmt}: '), TextSpan(text: f.money(unpaid), style: TextStyle(color: c.warn, fontWeight: FontWeight.w700))]), style: TextStyle(color: c.mut, fontSize: 14, fontFeatures: tabular)),
            ]),
            if (ls.isEmpty)
              EmptyState('receipt', t.noInv)
            else
              AoTable(
                minWidth: 900,
                cols: [
                  AoCol(t.invNo, width: 110),
                  AoCol(t.date, width: 130),
                  AoCol(t.customer, flex: 1.2),
                  AoCol(t.items, flex: 2),
                  AoCol(t.total, end: true, width: 100),
                  AoCol(t.paid, end: true, width: 100),
                  AoCol(t.status, width: 110),
                ],
                rows: [
                  for (final v in ls.take(150))
                    AoRow(onTap: () => showInvoice(context, v.id), [
                      Text(v.inv.number, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(f.dateTime(v.inv.date), style: const TextStyle(fontFeatures: tabular)),
                      Text(v.cust?.name ?? t.walkin, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(invLinesText(v, f, ar), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.mut)),
                      Num(f.money(v.inv.totalCents), weight: FontWeight.w500),
                      Num(f.money(v.inv.paidCents), weight: FontWeight.w500),
                      PayPill(v.status),
                    ]),
                ],
              ),
            if (ls.length > 150) Note(t.first150, icon: 'receipt'),
          ]);
        }),
      ],
    );
  }
}
