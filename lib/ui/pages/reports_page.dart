import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calc.dart';
import '../../core/ui/charts.dart';
import '../common.dart';
import '../widgets/bits.dart';

String _rep = 'today';
DateTime? _repDay;

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});
  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  (DateTime, DateTime, bool) get _range {
    final n = startOfDay(DateTime.now());
    DateTime d(int o) => DateTime(n.year, n.month, n.day + o);
    return switch (_rep) {
      'today' => (n, d(1), true),
      'yesterday' => (d(-1), n, true),
      'day' => (startOfDay(_repDay ?? n), DateTime(_repDay!.year, _repDay!.month, _repDay!.day + 1), true),
      '7' => (d(-6), d(1), false),
      _ => (d(-29), d(1), false),
    };
  }

  Future<void> _pickDay() async {
    final d = await showDatePicker(context: context, initialDate: _repDay ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime.now());
    if (d != null) {
      setState(() {
        _repDay = d;
        _rep = 'day';
      });
    }
  }

  Future<void> _saveCsv(ReportData r, DateTime from) async {
    final t = context.t;
    final loc = await getSaveLocation(suggestedName: 'mizan-sales-${dayKey(from)}.csv', acceptedTypeGroups: const [XTypeGroup(label: 'CSV', extensions: ['csv'])]);
    if (loc == null) return;
    var path = loc.path;
    if (!path.toLowerCase().endsWith('.csv')) path = '$path.csv';
    // BOM so Excel opens Arabic names correctly.
    await File(path).writeAsBytes([0xEF, 0xBB, 0xBF, ...utf8.encode(r.csv(ref.read(settingsProvider).ar))], flush: true);
    if (mounted) Toast.show(context, t.savedTo(path));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider), ar = s.ar;
    final (from, to, one) = _range;
    final data = ref.watch(reportProvider((from, to)));
    return PageScaffold(
      view: 'reports',
      actions: [
        MzButton(label: t.saveCsv, icon: 'download', onTap: data.valueOrNull == null ? null : () => _saveCsv(data.valueOrNull!, from)),
      ],
      children: [
        ChipRow(children: [
          for (final (k, l) in [('today', t.today), ('yesterday', t.yesterday), ('7', t.d7), ('30', t.d30)]) MzChip(l, on: _rep == k, onTap: () => setState(() => _rep = k)),
          MzChip(_rep == 'day' && _repDay != null ? f.mediumDate(_repDay!) : t.pickDay, icon: 'cal', on: _rep == 'day', onTap: _pickDay),
        ]),
        AsyncBody(data, (ReportData r) {
          final series = r.series(from, to, one);
          final chart = [
            for (final p in series) (one ? '${p.$1.hour}' : (_rep == '7' ? f.weekday(p.$1) : '${p.$1.day}'), p.$2),
          ];
          final topMax = r.top.isEmpty ? 1 : r.top.first.$6;
          final pm = (r.cash + r.card + r.owed) < 1 ? 1 : r.cash + r.card + r.owed;
          return Gap(children: [
            KpiGrid([
              KpiCard(icon: 'receipt', value: f.money(r.revenue), label: t.revenue, subText: '${t.invoicesN('${r.invoices.length}')} · ${t.avgTicket(f.money(r.avg))}'),
              KpiCard(icon: 'chart', value: f.money(r.profit), label: t.profit, subText: t.marginOf('${r.margin}')),
              KpiCard(icon: 'scale', value: f.qty(r.kgSold, 'kg'), label: t.kgSold),
              KpiCard(icon: 'wallet', value: f.money(r.owed), label: t.stillOwed, subText: r.vat > 0 ? '${t.vat}: ${f.money(r.vat)}' : null),
            ]),
            MzCard(children: [
              CardHead(one ? t.salesBy : t.salesByDay, trailing: Num(f.money(r.revenue + r.vat), size: 16)),
              if (r.invoices.isEmpty)
                EmptyState('chart', t.noData)
              else
                SalesChart(data: chart, money: f.money, axis: (v) => axisMoney(s.cur, v), bestLabel: t.bestOf, dense: chart.length > 16),
            ]),
            TwoCol(
              a: MzCard(children: [
                CardHead(t.topItems),
                if (r.top.isEmpty)
                  EmptyState('chart', t.noData)
                else
                  for (final x in r.top)
                    HBar(
                      label: Text.rich(TextSpan(children: [
                        TextSpan(text: nm(ar, x.$2, x.$3)),
                        TextSpan(text: ' · ${f.qty(x.$5, x.$4)}', style: TextStyle(color: c.mut, fontFeatures: tabular)),
                      ])),
                      value: f.money(x.$6),
                      pct: x.$6 / topMax * 100,
                      sub: '${t.profit}: ${f.money(x.$7)}',
                    ),
              ]),
              b: MzCard(children: [
                CardHead(t.payMix),
                HBar(label: _il(context, 'cash', t.cash), value: f.money(r.cash), pct: r.cash / pm * 100),
                HBar(label: _il(context, 'card', t.card), value: f.money(r.card), pct: r.card / pm * 100),
                HBar(label: _il(context, 'book', t.stillOwed), value: f.money(r.owed), pct: r.owed / pm * 100),
              ]),
            ),
            TwoCol(
              a: MzCard(children: [
                CardHead(t.stockLeft),
                Column(children: [
                  for (var k = 0; k < r.stockLeft.length; k++)
                    () {
                      final i = r.stockLeft[k];
                      return ListRow(first: k == 0, children: [
                        Swatch(i.letter(ar), tone: i.tone),
                        TitleSub(i.name(ar), '${t.inStock} ${f.qty(i.item.stockMilli, i.item.unit)}${i.reserved > 0 ? ' · ${t.reserved} ${f.qty(i.reserved, i.item.unit)}' : ''}'),
                        Num(f.qty(i.avail < 0 ? 0 : i.avail, i.item.unit)),
                        Pill(trKey(t, 's_${i.level}'), tone: Pill.toneFor(i.level)),
                      ]);
                    }(),
                ]),
              ]),
              b: MzCard(children: [
                CardHead(t.wasteRange, trailing: Num(f.money(r.wasteValue), size: 16, color: c.red)),
                if (r.waste.isEmpty)
                  EmptyState('check', t.noWaste)
                else
                  Column(children: [
                    for (var k = 0; k < r.waste.length; k++)
                      () {
                        final (m, it) = r.waste[k];
                        final unit = it?.unit ?? 'kg';
                        return ListRow(first: k == 0, children: [
                          TitleSub('${f.qty(-m.qtyMilli, unit)} ${it == null ? '?' : nm(ar, it.nameEn, it.nameAr)}', '${reasonLabel(context, m.reason.isEmpty ? 'other' : m.reason)} · ${f.date(m.date)}'),
                          Num(f.money(lineTotal(-m.qtyMilli, m.unitCostCents)), weight: FontWeight.w500),
                        ]);
                      }(),
                  ]),
              ]),
            ),
          ]);
        }),
      ],
    );
  }

  Widget _il(BuildContext context, String icon, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
        MzIcon(icon, size: 16, color: context.c.ink2),
        const SizedBox(width: 6),
        Text(label),
      ]);
}
