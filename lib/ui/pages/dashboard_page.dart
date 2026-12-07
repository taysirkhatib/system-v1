import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/charts.dart';
import '../common.dart';
import '../dialogs/purchase_dialog.dart';
import '../dialogs/reservation_dialogs.dart';
import '../widgets/alerts_list.dart';
import '../widgets/bits.dart';

String _dRange = 'weekly';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});
  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider), ar = s.ar;
    final session = ref.watch(sessionProvider);
    final items = {for (final i in ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[]) i.id: i};
    return PageScaffold(
      view: 'dashboard',
      actions: [
        if (session?.can(Perm.purchases) ?? false) MzButton(label: t.newPurchase, icon: 'truck', onTap: () => showNewPurchase(context)),
        if (session?.can(Perm.reservations) ?? false) MzButton(label: t.newRes, icon: 'cal', onTap: () => showReservationEditor(context)),
        if (session?.can(Perm.sell) ?? false) MzButton(label: t.newSale, icon: 'plus', kind: BtnKind.pri, onTap: () => goPage(context, 'pos')),
      ],
      children: [
        AsyncBody(ref.watch(dashboardProvider), (DashboardData d) {
          final data = d.series(_dRange);
          final chart = [
            for (final p in data)
              (
                _dRange == 'daily'
                    ? '${p.$1.hour}'
                    : _dRange == 'weekly'
                        ? f.weekday(p.$1)
                        : '${p.$1.day}',
                p.$2
              ),
          ];
          final (cash, card, owed, nInv, pct) = d.week();
          final recent = d.invoices.take(6).toList();
          final due = [...d.due]..sort((a, b) => a.r.dueAt.compareTo(b.r.dueAt));
          return Gap(children: [
            KpiGrid([
              KpiCard(
                icon: 'receipt',
                value: f.money(d.salesToday),
                label: t.todaySales,
                sub: Trend(cur: d.salesToday, prev: d.salesYesterday, upText: t.upFrom, downText: t.downFrom),
                detailsLabel: t.viewDetails,
                onDetails: (session?.can(Perm.invoices) ?? false) ? () => goPage(context, 'invoices', {'range': 'today'}) : null,
              ),
              KpiCard(
                icon: 'cash',
                value: f.money(d.collectedToday),
                label: t.collectedToday,
                sub: Trend(cur: d.collectedToday, prev: d.collectedYesterday, upText: t.upFrom, downText: t.downFrom),
                detailsLabel: t.viewDetails,
                onDetails: (session?.can(Perm.reports) ?? false) ? () => goPage(context, 'reports') : null,
              ),
              KpiCard(
                icon: 'cal',
                value: '${d.due.length}',
                label: t.dueToday,
                subText: t.readyN('${d.readyCount}'),
                detailsLabel: t.viewDetails,
                onDetails: (session?.can(Perm.reservations) ?? false) ? () => goPage(context, 'reservations') : null,
              ),
              KpiCard(
                icon: 'wallet',
                value: f.money(d.custOwed),
                label: t.custOwe,
                subText: t.debtorsN('${d.debtors}'),
                detailsLabel: t.viewDetails,
                onDetails: (session?.can(Perm.payments) ?? false) ? () => goPage(context, 'accounts') : null,
              ),
            ]),
            TwoCol(
              flexA: 145,
              flexB: 100,
              breakAt: 1100,
              a: MzCard(children: [
                CardHead(t.salesStats, sub: t.salesStatsSub, trailing: Num(f.money(data.fold(0, (s, p) => s + p.$2)), size: 16)),
                Seg<String>(
                  small: true,
                  items: [SegItem('daily', t.daily), SegItem('weekly', t.weekly), SegItem('monthly', t.monthly)],
                  value: _dRange,
                  onChanged: (v) => setState(() => _dRange = v),
                ),
                SalesChart(data: chart, money: f.money, axis: (v) => axisMoney(s.cur, v), bestLabel: t.bestOf, dense: _dRange == 'monthly'),
              ]),
              b: MzCard(children: [
                CardHead(
                  t.dueToday,
                  sub: t.pickSub,
                  trailing: (session?.can(Perm.reservations) ?? false) ? MzButton(label: t.viewAll, size: BtnSize.sm, onTap: () => goPage(context, 'reservations')) : null,
                ),
                if (due.isEmpty)
                  EmptyState('cal', t.noRes)
                else
                  Gap(gap: 10, children: [
                    for (final r in due.take(5))
                      ClTile(children: [
                        Avatar(r.cust?.name ?? '?'),
                        TitleSub(r.cust?.name ?? '—', relTime(context, f, r.r.dueAt), sub2: resLinesText(r, items, f, ar)),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          ResPill(r),
                          const SizedBox(height: 6),
                          NextStepButton(r),
                        ]),
                      ]),
                  ]),
              ]),
            ),
            TwoCol(
              flexA: 145,
              flexB: 100,
              breakAt: 1100,
              a: MzCard(children: [
                CardHead(t.payBreak, sub: t.payBreakSub),
                LayoutBuilder(builder: (context, k) {
                  final legend = Gap(gap: 12, cross: CrossAxisAlignment.start, children: [
                    _leg(context, const Color(0xFF2DBE7E), f.money(cash), t.cash),
                    _leg(context, const Color(0xFF3B82F6), f.money(card), t.card),
                    _leg(context, const Color(0xFFE0574F), f.money(owed), t.stillOwed),
                    _leg(context, c.inkBtn, '$nInv', t.invoices),
                  ]);
                  final g = Gauge(pct: pct, label: t.collectedPct);
                  if (k.maxWidth < 520) return Gap(children: [legend, Center(child: g)]);
                  return Row(children: [Expanded(flex: 10, child: legend), const SizedBox(width: 16), Expanded(flex: 11, child: Center(child: g))]);
                }),
              ]),
              b: MzCard(children: [CardHead(t.alerts, sub: t.attSub), const AlertsList(limit: 4)]),
            ),
            MzCard(children: [
              CardHead(
                t.recent,
                sub: t.recentSub,
                trailing: (session?.can(Perm.invoices) ?? false) ? MzButton(label: t.viewAll, size: BtnSize.sm, onTap: () => goPage(context, 'invoices')) : null,
              ),
              if (recent.isEmpty) EmptyState('receipt', t.noInv) else AutoGrid(minWidth: 300, gap: 10, children: [for (final v in recent) InvoiceTile(v)]),
            ]),
            if (ref.watch(settingsProvider).b('sampleLoaded')) Note(t.sample),
          ]);
        }),
      ],
    );
  }

  Widget _leg(BuildContext context, Color col, String value, String label) => Row(children: [
        Container(width: 11, height: 11, decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 10),
        Flexible(
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: context.c.ink, fontFeatures: tabular)),
              TextSpan(text: '  $label'),
            ]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14, color: context.c.mut),
          ),
        ),
      ]);
}
