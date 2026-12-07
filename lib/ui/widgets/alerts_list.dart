import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common.dart';
import '../dialogs/pay_dialog.dart';
import '../dialogs/purchase_dialog.dart';

/// "Needs attention": overdue pickups, low stock, suppliers you owe.
class AlertsList extends ConsumerWidget {
  const AlertsList({super.key, this.limit = 7});
  final int limit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final s = ref.watch(sessionProvider);
    return AsyncBody(ref.watch(alertsProvider), (List<AlertItem> a) {
      if (a.isEmpty) return EmptyState('check', t.allGood);
      final shown = a.take(limit).toList();
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var i = 0; i < shown.length; i++) _row(context, ref, shown[i], i == 0, t, f, ar, s),
        if (a.length > limit)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Center(child: MzButton(label: '${t.viewAll} · ${a.length}', size: BtnSize.sm, onTap: () => showAlertsDialog(context))),
          ),
      ]);
    });
  }

  Widget _row(BuildContext context, WidgetRef ref, AlertItem a, bool first, dynamic t, Fmt f, bool ar, Session? s) {
    switch (a.kind) {
      case 'late':
        final r = a.res!;
        return ListRow(first: first, children: [
          const ToneIcon('clock', tone: 'red'),
          TitleSub(t.lateRes(r.r.number, r.cust?.name ?? ''), '${t.wasDue} ${relTime(context, f, r.r.dueAt)}'),
          MzButton(label: t.notify, icon: 'wa', size: BtnSize.sm, kind: BtnKind.wa, onTap: () => sendWhatsApp(context, ref, r.cust?.phone ?? '', resMessage(ref, context, r))),
        ]);
      case 'stock':
        final i = a.item!;
        final sub = (i.level == 'out' ? t.outMsg : t.lowMsg(f.qty(i.avail < 0 ? 0 : i.avail, i.item.unit))) +
            (i.reserved > 0 ? ' · ${f.qty(i.reserved, i.item.unit)} ${t.resShort}' : '');
        return ListRow(first: first, children: [
          const ToneIcon('box', tone: 'amber'),
          TitleSub(i.name(ar), sub),
          if (s?.can(Perm.purchases) ?? false) MzButton(label: t.reorder, icon: 'truck', size: BtnSize.sm, onTap: () => showNewPurchase(context, itemId: i.id)),
        ]);
      default:
        return ListRow(first: first, children: [
          const ToneIcon('wallet', tone: 'blue'),
          TitleSub(t.oweSup(a.supplier!.name), f.money(a.balance)),
          if (s?.can(Perm.payments) ?? false) MzButton(label: t.paySup, size: BtnSize.sm, onTap: () => showPay(context, 'sup', a.supplier!.id)),
        ]);
    }
  }
}

Future<void> showAlertsDialog(BuildContext context) => showMz(
      context,
      (ctx) => DialogShell(title: ctx.t.alerts, body: const [AlertsList(limit: 99)]),
    );
