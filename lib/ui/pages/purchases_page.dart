import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common.dart';
import '../dialogs/pay_dialog.dart';
import '../dialogs/purchase_dialog.dart';

class PurchasesPage extends ConsumerWidget {
  const PurchasesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final canPay = ref.watch(sessionProvider)?.can(Perm.payments) ?? false;
    final items = {for (final i in ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[]) i.id: i};
    return PageScaffold(
      view: 'purchases',
      actions: [MzButton(label: t.newPurchase, icon: 'plus', kind: BtnKind.pri, onTap: () => showNewPurchase(context))],
      children: [
        AsyncBody(ref.watch(purchasesProvider), (List<PurchaseView> all) {
          final n = DateTime.now();
          final m0 = DateTime(n.year, n.month, 1);
          final mo = all.where((p) => !p.p.date.isBefore(m0)).toList();
          final open = all.where((p) => p.due > 0).toList();
          String lines(PurchaseView p) => p.lines.map((l) {
                final i = items[l.itemId];
                return '${f.qty(l.qtyMilli, i?.item.unit ?? 'kg')} ${i?.name(ar) ?? '?'}';
              }).join(' · ');
          return Gap(children: [
            KpiGrid([
              KpiCard(icon: 'truck', value: f.money(mo.fold(0, (s, p) => s + p.p.totalCents)), label: t.purMonth, subText: t.invoicesN('${mo.length}')),
              KpiCard(icon: 'wallet', value: f.money(all.fold(0, (s, p) => s + p.due)), label: t.youOwe, subText: t.openInv('${open.length}')),
            ]),
            SectionTitle(t.purList),
            if (all.isEmpty)
              EmptyState('truck', t.noItems)
            else
              MzTable(
                minWidth: 960,
                cols: [
                  const MzCol('#', width: 100),
                  MzCol(t.date, width: 90),
                  MzCol(t.supplier, flex: 1.2),
                  MzCol(t.items, flex: 2),
                  MzCol(t.total, end: true, width: 100),
                  MzCol(t.paid, end: true, width: 100),
                  MzCol(t.status, width: 110),
                  const MzCol('', width: 140),
                ],
                rows: [
                  for (final p in all)
                    MzRow([
                      Text(p.p.number, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(f.date(p.p.date), style: const TextStyle(fontFeatures: tabular)),
                      Text(p.sup?.name ?? '—', maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(lines(p), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.mut)),
                      Num(f.money(p.p.totalCents), weight: FontWeight.w500),
                      Num(f.money(p.p.paidCents), weight: FontWeight.w500),
                      PayPill(p.status),
                      p.status != 'paid' && canPay
                          ? Align(alignment: AlignmentDirectional.centerEnd, child: MzButton(label: t.paySup, icon: 'wallet', size: BtnSize.sm, onTap: () => showPay(context, 'purchase', p.p.id)))
                          : const SizedBox.shrink(),
                    ]),
                ],
              ),
          ]);
        }),
      ],
    );
  }
}
