import '../core/calc.dart';
import '../core/format.dart';
import 'models.dart';

/// Something on the "Needs attention" list.
class AlertItem {
  AlertItem.late(this.res)
      : kind = 'late',
        item = null,
        supplier = null,
        balance = 0;
  AlertItem.stock(this.item)
      : kind = 'stock',
        res = null,
        supplier = null,
        balance = 0;
  AlertItem.supplier(this.supplier, this.balance)
      : kind = 'supplier',
        res = null,
        item = null;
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
  });
  final int salesToday, salesYesterday, collectedToday, collectedYesterday, custOwed, debtors;

  /// Active reservations due today or overdue.
  final List<ResView> due;

  /// Last 30 days, newest first.
  final List<InvoiceView> invoices;
  final List<AlertItem> alerts;

  int get readyCount => due.where((r) => r.r.status == 'ready').length;

  List<InvoiceView> on(DateTime day) {
    final k = dayKey(day);
    return invoices.where((v) => dayKey(v.inv.date) == k).toList();
  }

  /// Chart data: 'daily' (by hour today), 'weekly' (7 days) or 'monthly' (30 days).
  List<(DateTime, int)> series(String range) {
    final now = DateTime.now();
    if (range == 'daily') {
      final today = on(now);
      return [
        for (var h = 8; h <= 20; h++) (DateTime(now.year, now.month, now.day, h), today.where((v) => v.inv.date.hour == h).fold(0, (s, v) => s + v.inv.totalCents)),
      ];
    }
    final n = range == 'weekly' ? 7 : 30;
    return [
      for (var o = n - 1; o >= 0; o--)
        () {
          final d = DateTime(now.year, now.month, now.day - o);
          return (d, on(d).fold<int>(0, (s, v) => s + v.inv.totalCents));
        }(),
    ];
  }

  /// Last 7 days: cash, card, still owed, number of invoices.
  (int, int, int, int, int) week() {
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day - 6);
    final wk = invoices.where((v) => !v.inv.date.isBefore(from)).toList();
    var cash = 0, card = 0;
    for (final v in wk) {
      for (final p in v.payments) {
        if (p.method == 'card') {
          card += p.amountCents;
        } else {
          cash += p.amountCents;
        }
      }
      cash += v.inv.depositCents;
    }
    final total = wk.fold<int>(0, (s, v) => s + v.inv.totalCents);
    final owed = wk.fold<int>(0, (s, v) => s + v.due);
    final pct = total == 0 ? 0 : ((total - owed) * 100 / total).round();
    return (cash, card, owed, wk.length, pct);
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
  });
  final List<InvoiceView> invoices;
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
      }
    }
    final top = agg.entries.map((e) => (e.key, e.value.$1, e.value.$2, e.value.$3, e.value.$4, e.value.$5, e.value.$6)).toList()..sort((a, b) => b.$6.compareTo(a.$6));
    final stock = [...items]..sort((a, b) => (a.avail / (a.item.lowMilli == 0 ? 1000 : a.item.lowMilli)).compareTo(b.avail / (b.item.lowMilli == 0 ? 1000 : b.item.lowMilli)));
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
        b.writeln([
          v.inv.number,
          v.inv.date.toIso8601String().substring(0, 16).replaceFirst('T', ' '),
          q(v.cust?.name ?? ''),
          q(nm(ar, l.nameEn, l.nameAr)),
          Fmt.trimNum(l.qtyMilli),
          l.unit,
          Fmt.dec(l.priceCents),
          Fmt.dec(l.totalCents),
          v.status,
        ].join(','));
      }
    }
    return b.toString();
  }
}
