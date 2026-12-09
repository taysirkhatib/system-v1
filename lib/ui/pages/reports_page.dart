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
    final loc = await getSaveLocation(
      suggestedName: 'atreaos-sales-${dayKey(from)}.csv',
      acceptedTypeGroups: const [
        XTypeGroup(label: 'CSV', extensions: ['csv']),
      ],
    );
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
      actions: [AoButton(label: t.saveCsv, icon: 'download', onTap: data.valueOrNull == null ? null : () => _saveCsv(data.valueOrNull!, from))],
      children: [
        ChipRow(
          children: [
            for (final (k, l) in [('today', t.today), ('yesterday', t.yesterday), ('7', t.d7), ('30', t.d30)])
              AoChip(l, on: _rep == k, onTap: () => setState(() => _rep = k)),
            AoChip(_rep == 'day' && _repDay != null ? f.mediumDate(_repDay!) : t.pickDay, icon: 'cal', on: _rep == 'day', onTap: _pickDay),
          ],
        ),
        AsyncBody(data, (ReportData r) {
          final series = r.series(from, to, one);
          final chart = [for (final p in series) (one ? '${p.$1.hour}' : (_rep == '7' ? f.weekday(p.$1) : '${p.$1.day}'), p.$2)];
          final topMax = r.top.isEmpty ? 1 : r.top.first.$6;
          final catTotal = r.byCat.fold<int>(0, (s, x) => s + x.$4);
          final n = r.invoices.length;
          // Busiest hour and best day by money taken.
          final byHour = <int, int>{}, byDay = <String, (DateTime, int)>{};
          var disc = 0;
          for (final v in r.invoices) {
            byHour[v.inv.date.hour] = (byHour[v.inv.date.hour] ?? 0) + v.inv.totalCents;
            final k = dayKey(v.inv.date);
            byDay[k] = (v.inv.date, (byDay[k]?.$2 ?? 0) + v.inv.totalCents);
            disc += v.inv.discountCents;
          }
          final hour = byHour.entries.fold<MapEntry<int, int>?>(null, (m, e) => m == null || e.value > m.value ? e : m);
          final day = byDay.values.fold<(DateTime, int)?>(null, (m, e) => m == null || e.$2 > m.$2 ? e : m);
          final glance = [
            (t.salesCount, '$n', null),
            (t.avgSale, f.money(n == 0 ? 0 : (r.revenue + r.vat) ~/ n), null),
            (t.kgPerSale, f.qty(n == 0 ? 0 : r.kgSold ~/ n, 'kg'), null),
            (
              t.busiestHour,
              hour == null ? '—' : '${hour.key.toString().padLeft(2, '0')}:00–${(hour.key + 1).toString().padLeft(2, '0')}:00',
              hour == null ? null : f.money(hour.value),
            ),
            if (!one) (t.bestDay, day == null ? '—' : '${f.weekday(day.$1)} ${f.date(day.$1)}', day == null ? null : f.money(day.$2)),
            (t.discGiven, f.money(disc), null),
          ];
          return Gap(
            children: [
              KpiGrid([
                KpiCard(
                  icon: 'receipt',
                  value: f.money(r.revenue),
                  label: t.revenue,
                  subText: '${t.invoicesN('${r.invoices.length}')} · ${t.avgTicket(f.money(r.avg))}',
                ),
                KpiCard(icon: 'chart', value: f.money(r.profit), label: t.profit, subText: t.marginOf('${r.margin}')),
                KpiCard(icon: 'scale', value: f.qty(r.kgSold, 'kg'), label: t.kgSold),
                KpiCard(icon: 'wallet', value: f.money(r.owed), label: t.stillOwed, subText: r.vat > 0 ? '${t.vat}: ${f.money(r.vat)}' : null),
              ]),
              AoCard(
                children: [
                  CardHead(one ? t.salesBy : t.salesByDay, trailing: Num(f.money(r.revenue + r.vat), size: 16)),
                  if (r.invoices.isEmpty)
                    EmptyState('chart', t.noData)
                  else
                    SalesChart(data: chart, money: f.money, axis: (v) => axisMoney(s.cur, v), bestLabel: t.bestOf, dense: chart.length > 16),
                ],
              ),
              AoCard(
                children: [
                  CardHead(t.atGlance),
                  AutoGrid(
                    minWidth: 150,
                    gap: 10,
                    children: [
                      for (final (label, value, sub) in glance)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(12)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12.5, color: c.mut, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Num(value, size: 18)),
                              Text(
                                sub ?? ' ',
                                maxLines: 1,
                                style: TextStyle(fontSize: 12, color: c.mut, fontFeatures: tabular),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              TwoCol(
                a: AoCard(
                  children: [
                    CardHead(t.topItems),
                    if (r.top.isEmpty)
                      EmptyState('chart', t.noData)
                    else
                      for (final x in r.top)
                        HBar(
                          label: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: nm(ar, x.$2, x.$3)),
                                TextSpan(
                                  text: ' · ${f.qty(x.$5, x.$4)}',
                                  style: TextStyle(color: c.mut, fontFeatures: tabular),
                                ),
                              ],
                            ),
                          ),
                          value: f.money(x.$6),
                          pct: x.$6 / topMax * 100,
                          sub: '${t.profit}: ${f.money(x.$7)}',
                        ),
                  ],
                ),
                b: AoCard(
                  children: [
                    CardHead(t.byCategory),
                    if (r.byCat.isEmpty)
                      EmptyState('chart', t.noData)
                    else
                      for (final x in r.byCat)
                        HBar(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(color: c.tone(x.$3).$1, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 8),
                              Flexible(child: Text(x.$1.isEmpty ? t.otherCat : nm(ar, x.$1, x.$2), maxLines: 1, overflow: TextOverflow.ellipsis)),
                            ],
                          ),
                          value: f.money(x.$4),
                          pct: catTotal == 0 ? 0 : x.$4 / catTotal * 100,
                          sub: '${t.shareOf('${catTotal == 0 ? 0 : (x.$4 * 100 / catTotal).round()}')}${x.$5 > 0 ? ' · ${f.qty(x.$5, 'kg')}' : ''}',
                        ),
                  ],
                ),
              ),
              TwoCol(
                a: AoCard(
                  children: [
                    CardHead(t.stockLeft),
                    Column(
                      children: [
                        for (var k = 0; k < r.stockLeft.length; k++)
                          () {
                            final i = r.stockLeft[k];
                            return ListRow(
                              first: k == 0,
                              children: [
                                Swatch(i.letter(ar), tone: i.tone),
                                TitleSub(
                                  i.name(ar),
                                  '${t.inStock} ${f.qty(i.item.stockMilli, i.item.unit)}${i.reserved > 0 ? ' · ${t.reserved} ${f.qty(i.reserved, i.item.unit)}' : ''}',
                                ),
                                Num(f.qty(i.avail < 0 ? 0 : i.avail, i.item.unit)),
                                Pill(trKey(t, 's_${i.level}'), tone: Pill.toneFor(i.level)),
                              ],
                            );
                          }(),
                      ],
                    ),
                  ],
                ),
                b: AoCard(
                  children: [
                    CardHead(t.wasteRange, trailing: Num(f.money(r.wasteValue), size: 16, color: c.red)),
                    if (r.waste.isEmpty)
                      EmptyState('check', t.noWaste)
                    else
                      Column(
                        children: [
                          for (var k = 0; k < r.waste.length; k++)
                            () {
                              final (m, it) = r.waste[k];
                              final unit = it?.unit ?? 'kg';
                              return ListRow(
                                first: k == 0,
                                children: [
                                  TitleSub(
                                    '${f.qty(-m.qtyMilli, unit)} ${it == null ? '?' : nm(ar, it.nameEn, it.nameAr)}',
                                    '${reasonLabel(context, m.reason.isEmpty ? 'other' : m.reason)} · ${f.date(m.date)}',
                                  ),
                                  Num(f.money(lineTotal(-m.qtyMilli, m.unitCostCents)), weight: FontWeight.w500),
                                ],
                              );
                            }(),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          );
        }),
      ],
    );
  }
}
