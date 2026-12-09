import '../core/calc.dart';
import '../core/format.dart';
import 'models.dart';

/// Something on the "Needs attention" list.
class AlertItem {
  AlertItem.late(this.res) : kind = 'late', item = null, supplier = null, balance = 0;
  AlertItem.stock(this.item) : kind = 'stock', res = null, supplier = null, balance = 0;
  AlertItem.supplier(this.supplier, this.balance) : kind = 'supplier', res = null, item = null;
  final String kind;
  final ResView? res;
  final ItemView? item;
  final Supplier? supplier;
  final int balance;
}

List<AlertItem> buildAlerts(List<ResView> res, List<ItemView> items, List<Supplier> sups, Map<String, int> supBal) => [
  for (final r in res.where((r) => r.late)) AlertItem.late(r),
  for (final i in items.where((i) => i.level != 'ok')) AlertItem.stock(i),
  for (final s in sups.where((s) => (supBal[s.id] ?? 0) > 0)) AlertItem.supplier(s, supBal[s.id]!),
];

/// Totals for one period on the dashboard.
class PeriodStats {
  const PeriodStats(this.revenue, this.profit, this.kgMilli, this.count);
  final int revenue, profit, kgMilli, count;
}

/// A customer who owes the shop.
class Ower {
  const Ower(this.cust, this.balance, this.since);
  final Customer cust;
  final int balance;

  /// Date of the oldest unpaid invoice (within the loaded 60 days), if known.
  final DateTime? since;
}

class DashboardData {
  DashboardData({
    required this.salesToday,
    required this.salesYesterday,
    required this.collectedToday,
    required this.collectedYesterday,
    required this.custOwed,
    required this.debtors,
    required this.due,
    required this.invoices,
    required this.alerts,
    this.items = const [],
    this.owers = const [],
  });
  final int salesToday, salesYesterday, collectedToday, collectedYesterday, custOwed, debtors;

  /// Open reservations due today or overdue.
  final List<ResView> due;

  /// Last 60 days, newest first.
  final List<InvoiceView> invoices;
  final List<AlertItem> alerts;
  final List<ItemView> items;

  /// Customers with a balance, largest first.
  final List<Ower> owers;

  List<InvoiceView> on(DateTime day) {
    final k = dayKey(day);
    return invoices.where((v) => dayKey(v.inv.date) == k).toList();
  }

  /// Start of a period of [days] days ending today, [back] periods ago.
  static DateTime _start(int days, [int back = 0]) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day - days * (back + 1) + 1);
  }

  List<InvoiceView> _between(DateTime from, DateTime to) => invoices.where((v) => !v.inv.date.isBefore(from) && v.inv.date.isBefore(to)).toList();

  /// Invoices in the last [days] days (1 = today), or the period before it when [back] is 1.
  List<InvoiceView> period(int days, [int back = 0]) => _between(_start(days, back), _start(days, back - 1));

  static int profitOf(InvoiceView v) => v.inv.totalCents - v.inv.vatCents - v.lines.fold<int>(0, (s, l) => s + lineTotal(l.qtyMilli, l.costCents));
  static int kgOf(InvoiceView v) => v.lines.where((l) => l.unit == 'kg').fold<int>(0, (s, l) => s + l.qtyMilli);

  PeriodStats stats(int days, [int back = 0]) {
    final ls = period(days, back);
    return PeriodStats(ls.fold(0, (s, v) => s + v.inv.totalCents), ls.fold(0, (s, v) => s + profitOf(v)), ls.fold(0, (s, v) => s + kgOf(v)), ls.length);
  }

  /// Points for a chart or sparkline: by hour for today (7:00 to 21:00), else by day.
  List<(DateTime, int)> points(int days, int Function(InvoiceView v) value) {
    final now = DateTime.now();
    if (days == 1) {
      final today = on(now);
      return [
        for (var h = 7; h <= 21; h++) (DateTime(now.year, now.month, now.day, h), today.where((v) => v.inv.date.hour == h).fold(0, (s, v) => s + value(v))),
      ];
    }
    return [
      for (var o = days - 1; o >= 0; o--)
        () {
          final d = DateTime(now.year, now.month, now.day - o);
          return (d, on(d).fold<int>(0, (s, v) => s + value(v)));
        }(),
    ];
  }

  /// Best sellers in the last [days] days: (name en, name ar, unit, qty, revenue), by revenue.
  List<(String, String, String, int, int)> best(int days) {
    final agg = <String, (String, String, String, int, int)>{};
    for (final v in period(days)) {
      for (final l in v.lines) {
        final a = agg[l.itemId];
        agg[l.itemId] = (l.nameEn, l.nameAr, l.unit, (a?.$4 ?? 0) + l.qtyMilli, (a?.$5 ?? 0) + l.totalCents);
      }
    }
    return agg.values.toList()..sort((a, b) => b.$5.compareTo(a.$5));
  }

  /// Items at or below their alert level, emptiest first.
  List<ItemView> get low {
    double r(ItemView i) => i.avail / (i.item.lowMilli <= 0 ? 1000 : i.item.lowMilli);
    return items.where((i) => i.item.active && i.level != 'ok').toList()..sort((a, b) => r(a).compareTo(r(b)));
  }
}

class ReportData {
  ReportData({
    required this.invoices,
    required this.revenue,
    required this.cost,
    required this.kgSold,
    required this.owed,
    required this.cash,
    required this.card,
    required this.top,
    required this.stockLeft,
    required this.waste,
    required this.wasteValue,
    required this.vat,
    this.byCat = const [],
  });
  final List<InvoiceView> invoices;

  /// Sales by category: (name en, name ar, tone, revenue, kg sold), largest first.
  final List<(String, String, String, int, int)> byCat;
  final int revenue, cost, kgSold, owed, cash, card, wasteValue, vat;

  /// (itemId, name en, name ar, unit, qty, revenue, profit)
  final List<(String, String, String, String, int, int, int)> top;
  final List<ItemView> stockLeft;
  final List<(StockMove, Item?)> waste;

  int get profit => revenue - cost;
  int get avg => invoices.isEmpty ? 0 : revenue ~/ invoices.length;
  int get margin => revenue == 0 ? 0 : (profit * 100 / revenue).round();

  static ReportData build(List<InvoiceView> inv, List<ItemView> items, List<StockMove> waste, Map<String, Item> itemsById) {
    var rev = 0, cost = 0, kg = 0, cash = 0, card = 0, owed = 0, vat = 0;
    final agg = <String, (String, String, String, int, int, int)>{};
    final cats = <String, (String, String, String, int, int)>{};
    final byId = {for (final i in items) i.id: i};
    for (final v in inv) {
      rev += v.inv.totalCents - v.inv.vatCents;
      vat += v.inv.vatCents;
      owed += v.due;
      cash += v.inv.depositCents;
      for (final p in v.payments) {
        if (p.method == 'card') {
          card += p.amountCents;
        } else {
          cash += p.amountCents;
        }
      }
      for (final l in v.lines) {
        final lc = lineTotal(l.qtyMilli, l.costCents);
        cost += lc;
        if (l.unit == 'kg') kg += l.qtyMilli;
        final a = agg[l.itemId];
        agg[l.itemId] = (l.nameEn, l.nameAr, l.unit, (a?.$4 ?? 0) + l.qtyMilli, (a?.$5 ?? 0) + l.totalCents, (a?.$6 ?? 0) + l.totalCents - lc);
        final cat = byId[l.itemId]?.cat;
        final ck = cat?.id ?? '';
        final x = cats[ck];
        cats[ck] = (cat?.nameEn ?? '', cat?.nameAr ?? '', cat?.tone ?? 'mut', (x?.$4 ?? 0) + l.totalCents, (x?.$5 ?? 0) + (l.unit == 'kg' ? l.qtyMilli : 0));
      }
    }
    final top = agg.entries.map((e) => (e.key, e.value.$1, e.value.$2, e.value.$3, e.value.$4, e.value.$5, e.value.$6)).toList()
      ..sort((a, b) => b.$6.compareTo(a.$6));
    final stock = [...items]
      ..sort((a, b) => (a.avail / (a.item.lowMilli == 0 ? 1000 : a.item.lowMilli)).compareTo(b.avail / (b.item.lowMilli == 0 ? 1000 : b.item.lowMilli)));
    final w = [for (final m in waste) (m, itemsById[m.itemId])];
    final wv = waste.fold<int>(0, (s, m) => s + lineTotal(-m.qtyMilli, m.unitCostCents));
    return ReportData(
      invoices: inv,
      revenue: rev,
      cost: cost,
      kgSold: kg,
      owed: owed,
      cash: cash,
      card: card,
      top: top.take(8).toList(),
      stockLeft: stock.take(8).toList(),
      waste: w,
      wasteValue: wv,
      vat: vat,
      byCat: cats.values.toList()..sort((a, b) => b.$4.compareTo(a.$4)),
    );
  }

  /// Hourly (one day) or daily totals for the chart.
  List<(DateTime, int)> series(DateTime from, DateTime to, bool oneDay) {
    if (oneDay) {
      return [
        for (var h = 7; h <= 21; h++)
          (DateTime(from.year, from.month, from.day, h), invoices.where((v) => v.inv.date.hour == h).fold(0, (s, v) => s + v.inv.totalCents)),
      ];
    }
    final out = <(DateTime, int)>[];
    for (var d = from; d.isBefore(to); d = DateTime(d.year, d.month, d.day + 1)) {
      final k = dayKey(d);
      out.add((d, invoices.where((v) => dayKey(v.inv.date) == k).fold(0, (s, v) => s + v.inv.totalCents)));
    }
    return out;
  }

  String csv(bool ar) {
    String q(String s) => s.contains(RegExp(r'[",\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
    final b = StringBuffer('invoice,date,customer,item,qty,unit,price,line_total,status\n');
    for (final v in invoices.reversed) {
      for (final l in v.lines) {
        b.writeln(
          [
            v.inv.number,
            v.inv.date.toIso8601String().substring(0, 16).replaceFirst('T', ' '),
            q(v.cust?.name ?? ''),
            q(nm(ar, l.nameEn, l.nameAr)),
            Fmt.trimNum(l.qtyMilli),
            l.unit,
            Fmt.dec(l.priceCents),
            Fmt.dec(l.totalCents),
            v.status,
          ].join(','),
        );
      }
    }
    return b.toString();
  }
}
