import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/charts.dart';
import '../common.dart';
import '../dialogs/reservation_dialogs.dart';
import '../widgets/alerts_list.dart';
import 'accounts_page.dart' show debtMessage;

/// Period shown on the dashboard: 1 (today), 7 or 30 days. Kept while the app runs.
int _days = 7;

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});
  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider);
    final session = ref.watch(sessionProvider);
    final name = (session?.user.displayName ?? ref.watch(settingsProvider).shop).trim().split(RegExp(r'\s+')).first;
    final h = DateTime.now().hour;
    final hi = h < 12 ? t.hiMorning(name) : (h < 18 ? t.hiAfternoon(name) : t.hiEvening(name));
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(28, 22, 28, 0),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${t.overview} · ${f.longDate(DateTime.now())}', style: TextStyle(fontSize: 12.5, color: c.mut)),
              const SizedBox(height: 2),
              Text(hi, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -.5, height: 1.2)),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Bell(count: ref.watch(alertsProvider).valueOrNull?.length ?? 0),
              const SizedBox(width: 10),
              _RangeTabs(value: _days, onChanged: (v) => setState(() => _days = v)),
              if (session?.can(Perm.sell) ?? false) ...[
                const SizedBox(width: 10),
                Shimmer(
                  child: AoButton(label: t.newSale, icon: 'plus', kind: BtnKind.pri, onTap: () => goPage(context, 'pos')),
                ),
              ],
            ],
          ),
        ],
      ),
    );
    return PageScaffold(
      view: 'dashboard',
      header: header,
      children: [
        AsyncBody(ref.watch(dashboardProvider), (DashboardData d) {
          return LayoutBuilder(
            builder: (context, k) {
              final wide = k.maxWidth >= 900;
              return Gap(
                gap: 14,
                children: [
                  _kpis(context, d, wide),
                  if (wide)
                    SizedBox(
                      height: 322,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 175,
                            child: _RevenueCard(d: d, days: _days),
                          ),
                          const SizedBox(width: 14),
                          Expanded(flex: 100, child: _PickupsCard(d: d)),
                        ],
                      ),
                    )
                  else ...[
                    SizedBox(
                      height: 300,
                      child: _RevenueCard(d: d, days: _days),
                    ),
                    SizedBox(height: 300, child: _PickupsCard(d: d)),
                  ],
                  _row(k.maxWidth >= 780, [_LowCard(d: d), _BestCard(d: d, days: _days), _OwersCard(d: d)]),
                  if (ref.watch(settingsProvider).b('sampleLoaded')) Note(t.sample),
                ],
              );
            },
          );
        }),
      ],
    );
  }

  Widget _kpis(BuildContext context, DashboardData d, bool wide) {
    final t = context.t, f = ref.read(fmtProvider);
    final cur = d.stats(_days), prev = d.stats(_days, 1);
    String? delta(int a, int b) {
      if (b == 0) return null;
      final p = (a - b) * 100 / b.abs();
      return '${p >= 0 ? '+' : '−'}${p.abs().toStringAsFixed(1)}%';
    }

    final cards = [
      _Kpi(
        label: t.revenue,
        value: f.money(cur.revenue),
        delta: delta(cur.revenue, prev.revenue),
        up: cur.revenue >= prev.revenue,
        spark: d.points(_days, (v) => v.inv.totalCents),
        beam: true,
      ),
      _Kpi(
        label: t.profit,
        value: f.money(cur.profit),
        delta: delta(cur.profit, prev.profit),
        up: cur.profit >= prev.profit,
        spark: d.points(_days, DashboardData.profitOf),
      ),
      _Kpi(
        label: t.kgSold,
        value: f.qty(cur.kgMilli, 'kg'),
        delta: delta(cur.kgMilli, prev.kgMilli),
        up: cur.kgMilli >= prev.kgMilli,
        spark: d.points(_days, DashboardData.kgOf),
      ),
      _Kpi(label: t.custOwe, value: f.money(d.custOwed), note: t.nCust('${d.debtors}'), spark: d.points(_days, (v) => v.due)),
    ];
    if (wide) return _row(true, cards);
    return Column(children: [_row(true, cards.sublist(0, 2)), const SizedBox(height: 14), _row(true, cards.sublist(2))]);
  }

  /// Cards side by side with equal heights, or stacked.
  Widget _row(bool side, List<Widget> cards) {
    if (!side) return Gap(gap: 14, children: cards);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i++) ...[if (i > 0) const SizedBox(width: 14), Expanded(child: cards[i])],
        ],
      ),
    );
  }
}

/// Alerts bell with a red dot when something needs attention.
class _Bell extends StatelessWidget {
  const _Bell({required this.count});
  final int count;
  @override
  Widget build(BuildContext context) {
    final c = context.c, t = context.t;
    return Hover(
      onTap: () => showAlertsDialog(context),
      tooltip: count > 0 ? '${t.alerts} · $count' : t.alerts,
      builder: (context, h) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: h ? c.card2 : c.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.line),
        ),
        child: Stack(
          children: [
            Center(child: AoIcon('bell', size: 18, color: c.ink)),
            if (count > 0)
              PositionedDirectional(
                top: 8,
                end: 9,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: c.accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.card, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Today / 7 days / 30 days.
class _RangeTabs extends StatelessWidget {
  const _RangeTabs({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.c, t = context.t;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (v, l) in [(1, t.today), (7, t.d7), (30, t.d30)])
            Hover(
              onTap: () => onChanged(v),
              pressScale: 1,
              builder: (context, h) => AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: v == value ? c.chip : Colors.transparent, borderRadius: BorderRadius.circular(7)),
                child: Text(
                  l,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: v == value ? c.chipInk : (h ? c.ink : c.mut)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// White card with a 1 px border, radius 16.
class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.fromLTRB(18, 16, 18, 16)});
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.line),
      ),
      child: child,
    );
  }
}

Widget _title(String s) => Text(s, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700));

Widget _link(BuildContext context, String s, VoidCallback onTap) {
  final c = context.c;
  return Hover(
    onTap: onTap,
    pressScale: 1,
    builder: (context, h) => Text(
      s,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: c.chipInk,
        decoration: h ? TextDecoration.underline : null,
        decorationColor: c.chipInk,
      ),
    ),
  );
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value, required this.spark, this.delta, this.up = true, this.note, this.beam = false});
  final String label, value;
  final String? delta, note;
  final bool up, beam;
  final List<(DateTime, int)> spark;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final card = _Card(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: c.mut, fontWeight: FontWeight.w600),
                ),
              ),
              if (delta != null)
                Text(
                  delta!,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: up ? c.ok : c.red, fontFeatures: tabular),
                ),
              if (note != null)
                Flexible(
                  child: Text(
                    note!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: c.mut),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            alignment: AlignmentDirectional.centerStart,
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -.5, fontFeatures: tabular),
            ),
          ),
          const SizedBox(height: 6),
          Sparkline([for (final p in spark) p.$2]),
        ],
      ),
    );
    return beam ? BorderBeam(child: card) : card;
  }
}

class _RevenueCard extends ConsumerWidget {
  const _RevenueCard({required this.d, required this.days});
  final DashboardData d;
  final int days;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider);
    final pts = d.points(days, (v) => v.inv.totalCents);
    final kg = d.points(days, DashboardData.kgOf);
    final total = pts.fold<int>(0, (s, p) => s + p.$2);
    final n = pts.length;
    String axisLabel(int i) => days == 1 ? '${pts[i].$1.hour}:00' : f.date(pts[i].$1);
    final axis = n == 0
        ? <String>[]
        : <String>{
            for (final i in [0, n ~/ 3, 2 * n ~/ 3, n - 1]) axisLabel(i),
          }.toList();
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 12,
            children: [
              _title(days == 1 ? t.revToday : t.revDays('$days')),
              Text(
                days == 1 ? f.money(total) : t.totAvg(f.money(total), f.money(total ~/ days)),
                style: TextStyle(fontSize: 12.5, color: c.mut, fontFeatures: tabular),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: LineAreaChart(
              values: [for (final p in pts) p.$2],
              axis: axis,
              label: (i) =>
                  (days == 1 ? '${pts[i].$1.hour}:00' : '${f.weekday(pts[i].$1)} ${f.date(pts[i].$1)}', '${f.money(pts[i].$2)} · ${f.qty(kg[i].$2, 'kg')}'),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickupsCard extends ConsumerWidget {
  const _PickupsCard({required this.d});
  final DashboardData d;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final items = {for (final i in d.items) i.id: i};
    final can = ref.watch(sessionProvider)?.can(Perm.reservations) ?? false;
    final due = [...d.due]..sort((a, b) => a.r.dueAt.compareTo(b.r.dueAt));
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _title(t.dueToday)),
              if (can) _link(context, t.allRes, () => goPage(context, 'reservations')),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: due.isEmpty
                ? Center(
                    child: Text(t.noPickups, style: TextStyle(color: c.mut, fontSize: 13)),
                  )
                : ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      for (final r in due)
                        Hover(
                          onTap: can ? () => showHandover(context, r.id) : null,
                          pressScale: 1,
                          builder: (context, h) => Container(
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                            decoration: BoxDecoration(color: h ? c.card2 : null, borderRadius: BorderRadius.circular(10)),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 50,
                                  child: Text(
                                    f.time(r.r.dueAt),
                                    style: TextStyle(fontSize: 12, color: r.late ? c.red : c.mut, fontFeatures: tabular, height: 1.6),
                                  ),
                                ),
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(top: 6),
                                  decoration: BoxDecoration(color: r.late ? c.red : c.accent, shape: BoxShape.circle),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        r.cust?.name ?? '—',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                                      ),
                                      Text(
                                        resLinesText(r, items, f, ar),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 12, color: c.mut),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  r.late ? t.overdue : (r.due > 0 ? f.money(r.due) : t.paid),
                                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: r.late ? c.red : c.mut, fontFeatures: tabular),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Thin progress bar.
Widget _bar(BuildContext context, double v) {
  final c = context.c;
  return Container(
    height: 4,
    decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(99)),
    child: FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: v.clamp(0.02, 1),
      child: Container(
        decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(99)),
      ),
    ),
  );
}

class _LowCard extends ConsumerWidget {
  const _LowCard({required this.d});
  final DashboardData d;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final low = d.low.take(5).toList();
    final can = ref.watch(sessionProvider)?.can(Perm.inventory) ?? false;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _title(t.runLow)),
              if (can && low.isNotEmpty) _link(context, t.viewAll, () => goPage(context, 'inventory')),
            ],
          ),
          const SizedBox(height: 12),
          if (low.isEmpty)
            Text(t.stockFine, style: TextStyle(color: c.mut, fontSize: 13))
          else
            for (final i in low)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(i.name(ar), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                        ),
                        Text(
                          t.lowMsg(f.qty(i.avail < 0 ? 0 : i.avail, i.item.unit)),
                          style: TextStyle(fontSize: 13, color: i.avail <= 0 ? c.red : c.mut, fontFeatures: tabular),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    _bar(context, i.item.lowMilli <= 0 ? 0 : i.avail / i.item.lowMilli),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _BestCard extends ConsumerWidget {
  const _BestCard({required this.d, required this.days});
  final DashboardData d;
  final int days;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final best = d.best(days).take(5).toList();
    final top = best.isEmpty ? 1 : best.first.$5;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(t.bestToday),
          const SizedBox(height: 12),
          if (best.isEmpty)
            Text(t.noSalesYet, style: TextStyle(color: c.mut, fontSize: 13))
          else
            for (var i = 0; i < best.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: i == 0 ? c.chip : c.card2, borderRadius: BorderRadius.circular(7)),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: i == 0 ? c.chipInk : c.mut),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(nm(ar, best[i].$1, best[i].$2), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                              ),
                              Text(
                                '${f.qty(best[i].$4, best[i].$3)} · ',
                                style: TextStyle(fontSize: 12.5, color: c.mut, fontFeatures: tabular),
                              ),
                              Text(
                                f.money(best[i].$5),
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, fontFeatures: tabular),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          _bar(context, best[i].$5 / top),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _OwersCard extends ConsumerWidget {
  const _OwersCard({required this.d});
  final DashboardData d;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider);
    final can = ref.watch(sessionProvider)?.can(Perm.payments) ?? false;
    final owers = d.owers.take(5).toList();
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _title(t.whoOwes)),
              if (can && owers.isNotEmpty) _link(context, t.viewAll, () => goPage(context, 'accounts')),
            ],
          ),
          const SizedBox(height: 8),
          if (owers.isEmpty)
            Text(t.nobodyOwes, style: TextStyle(color: c.mut, fontSize: 13))
          else
            for (final o in owers)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Avatar(o.cust.name, size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            o.cust.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            o.since != null ? t.sinceN(f.date(o.since!)) : o.cust.phone,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: c.mut, fontFeatures: tabular),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Num(f.money(o.balance), size: 13.5),
                    const SizedBox(width: 8),
                    AoButton(
                      icon: 'wa',
                      size: BtnSize.sm,
                      kind: BtnKind.wa,
                      tooltip: t.remind,
                      onTap: () => sendWhatsApp(context, ref, o.cust.phone, debtMessage(ref, o.cust.name, o.balance)),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
