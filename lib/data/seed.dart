import 'package:drift/drift.dart';

import '../core/calc.dart';
import '../core/ids.dart';
import 'db/database.dart';

/// Same small PRNG as the prototype, so the sample shop looks the same.
class _Rng {
  _Rng(this.a);
  int a;
  static int _ushr(int x, int n) => (x & 0xFFFFFFFF) >> n;
  static int _imul(int x, int y) => (x * y).toSigned(32);
  double next() {
    a = (a + 0x6D2B79F5).toSigned(32);
    var q = _imul(a ^ _ushr(a, 15), 1 | a);
    q = (q + _imul(q ^ _ushr(q, 7), 61 | q)).toSigned(32) ^ q;
    return ((q ^ _ushr(q, 14)) & 0xFFFFFFFF) / 4294967296;
  }

  T pick<T>(List<T> x) => x[(next() * x.length).floor()];
}

const _cats = [
  ('chicken', 'Chicken', 'دجاج', 'amber'),
  ('beef', 'Beef', 'بقر', 'red'),
  ('lamb', 'Lamb', 'غنم', 'plum'),
  ('prep', 'Marinated & ready', 'متبّل وجاهز', 'green'),
  ('other', 'Other', 'أخرى', 'blue'),
];

// id, en, ar, cat, unit, price, cost, stock, low
const _items = [
  ('c1', 'Whole chicken', 'دجاج كامل', 'chicken', 'kg', 3.4, 2.3, 46.0, 15.0),
  ('c2', 'Chicken breast, boneless', 'صدر دجاج مسحّب', 'chicken', 'kg', 7.5, 5.2, 28.0, 10.0),
  ('c3', 'Chicken thighs', 'أفخاذ دجاج', 'chicken', 'kg', 5.2, 3.5, 19.0, 8.0),
  ('c4', 'Chicken wings', 'جوانح دجاج', 'chicken', 'kg', 4.6, 3.0, 6.5, 8.0),
  ('c5', 'Drumsticks', 'سيقان دجاج', 'chicken', 'kg', 4.9, 3.2, 14.0, 6.0),
  ('c6', 'Chicken liver', 'سودة دجاج', 'chicken', 'kg', 4.2, 2.6, 3.2, 4.0),
  ('b1', 'Minced beef', 'لحم بقر مفروم', 'beef', 'kg', 12.5, 9.2, 17.0, 6.0),
  ('b2', 'Beef fillet', 'فيليه بقر', 'beef', 'kg', 24.0, 18.5, 4.5, 3.0),
  ('b3', 'Beef cubes', 'لحم بقر مكعبات', 'beef', 'kg', 14.0, 10.4, 11.0, 5.0),
  ('l1', 'Lamb chops', 'ريش غنم', 'lamb', 'kg', 19.0, 14.0, 7.0, 4.0),
  ('l2', 'Lamb leg', 'فخذ غنم', 'lamb', 'kg', 16.5, 12.0, 12.0, 4.0),
  ('l3', 'Minced lamb', 'لحم غنم مفروم', 'lamb', 'kg', 15.0, 11.0, 2.1, 4.0),
  ('p1', 'Shish tawouk, marinated', 'شيش طاووق متبّل', 'prep', 'kg', 9.0, 5.8, 9.0, 5.0),
  ('p2', 'Kafta mix', 'كفتة', 'prep', 'kg', 13.0, 9.0, 6.0, 4.0),
  ('p3', 'Arayes, ready to grill', 'عرايس جاهزة للشوي', 'prep', 'pc', 2.5, 1.4, 24.0, 10.0),
  ('o1', 'Eggs, tray of 30', 'كرتونة بيض 30', 'other', 'pc', 6.5, 5.0, 18.0, 6.0),
  ('o2', 'Charcoal bag 3 kg', 'كيس فحم 3 كغ', 'other', 'pc', 5.0, 3.2, 0.0, 5.0),
  ('o3', 'Garlic sauce (toum)', 'ثوم', 'other', 'pc', 2.5, 1.0, 22.0, 8.0),
];

const _customers = [
  ('Rana Haddad', '03 412 558'),
  ('Karim Saleh', '71 220 941'),
  ('Nour Kitchen (catering)', '76 845 120'),
  ('Abu Ali Snack', '03 990 317'),
  ('Layla Fares', '70 318 664'),
  ('Maya Khoury', '81 204 773'),
  ('Samir Aoun', '03 657 209'),
  ('Hadi Mansour', '71 503 886'),
];

const _suppliers = [('Golden Feather Poultry', '05 812 300'), ('Bekaa Valley Livestock', '08 540 211'), ('Al Sahel Distributors', '01 377 940')];

int _c(double v) => (v * 100).round();
int _m(double v) => (v * 1000).round();

/// Deletes all shop data (items, sales, orders, people). Users, roles and settings stay.
Future<void> clearShopData(AppDatabase db) async {
  await db.transaction(() async {
    for (final t in db.shopTables) {
      await db.delete(t).go();
    }
    for (final k in ['seq.inv', 'seq.res', 'seq.pur']) {
      await (db.delete(db.settings)..where((t) => t.id.equals(k))).go();
    }
    await _flag(db, '0');
  });
}

Future<void> _flag(AppDatabase db, String v) =>
    db.into(db.settings).insertOnConflictUpdate(SettingsCompanion.insert(id: const Value('sampleLoaded'), value: v, updatedAt: Value(DateTime.now())));

/// Categories every new shop starts with (no items).
Future<void> seedCategories(AppDatabase db) async {
  var i = 0;
  for (final c in _cats) {
    await db.into(db.categories).insert(CategoriesCompanion.insert(nameEn: c.$2, nameAr: c.$3, tone: Value(c.$4), sortOrder: Value(i++)));
  }
}

/// Replaces shop data with a realistic sample: 30 days of sales, orders, purchases and waste.
Future<void> seedSampleData(AppDatabase db) async {
  await clearShopData(db);
  await _flag(db, '1');
  final rng = _Rng(7);
  final now = DateTime.now();
  DateTime at(int o, int h, [int m = 0]) => DateTime(now.year, now.month, now.day + o, h, m);

  await db.transaction(() async {
    final catIds = <String, String>{};
    var i = 0;
    for (final c in _cats) {
      final id = newId();
      catIds[c.$1] = id;
      await db.into(db.categories).insert(CategoriesCompanion.insert(id: Value(id), nameEn: c.$2, nameAr: c.$3, tone: Value(c.$4), sortOrder: Value(i++)));
    }
    final itemIds = <String, String>{};
    final itemByKey = <String, (String, String, String, int, int)>{}; // en, ar, unit, price, cost
    i = 0;
    for (final it in _items) {
      final id = newId();
      itemIds[it.$1] = id;
      itemByKey[it.$1] = (it.$2, it.$3, it.$5, _c(it.$6), _c(it.$7));
      await db
          .into(db.items)
          .insert(
            ItemsCompanion.insert(
              id: Value(id),
              nameEn: it.$2,
              nameAr: it.$3,
              categoryId: catIds[it.$4]!,
              unit: Value(it.$5),
              priceCents: _c(it.$6),
              costCents: Value(_c(it.$7)),
              stockMilli: Value(_m(it.$8)),
              lowMilli: Value(_m(it.$9)),
              plu: Value(100 + i),
              sortOrder: Value(i++),
            ),
          );
    }
    final custIds = <String>[];
    for (final c in _customers) {
      final id = newId();
      custIds.add(id);
      await db.into(db.customers).insert(CustomersCompanion.insert(id: Value(id), name: c.$1, phone: Value(c.$2)));
    }
    final supIds = <String>[];
    for (final s in _suppliers) {
      final id = newId();
      supIds.add(id);
      await db.into(db.suppliers).insert(SuppliersCompanion.insert(id: Value(id), name: s.$1, phone: Value(s.$2)));
    }

    // Sales for the last 30 days.
    const w = ['c1', 'c1', 'c2', 'c2', 'c2', 'c3', 'c4', 'c5', 'c6', 'b1', 'b1', 'b2', 'b3', 'l1', 'l2', 'l3', 'p1', 'p1', 'p2', 'p3', 'o1', 'o3'];
    final invs = <({DateTime dt, String? cust, List<(String, int, int, int)> lines, int total, int paid, String method, List<(DateTime, int, String)> pays})>[];
    for (var d = 29; d >= 0; d--) {
      final day = DateTime(now.year, now.month, now.day - d);
      final wk = day.weekday; // 6 = Sat, 7 = Sun
      final cnt = 7 + (rng.next() * 8).floor() + (wk == 6 || wk == 7 ? 5 : 0);
      for (var k = 0; k < cnt; k++) {
        final dt = DateTime(day.year, day.month, day.day, 8 + (rng.next() * 12).floor(), (rng.next() * 60).floor());
        final used = <String>{};
        final lines = <(String, int, int, int)>[]; // key, qty, price, cost
        final nl = 1 + (rng.next() * 3).floor();
        for (var j = 0; j < nl; j++) {
          final id = rng.pick(w);
          if (!used.add(id)) continue;
          final x = itemByKey[id]!;
          final q = x.$3 == 'kg' ? _m(rng.pick(const [.5, .75, 1.0, 1.0, 1.0, 1.5, 2.0, 2.0, 2.5, 3.0, 4.0])) : (1 + (rng.next() * 3).floor()) * 1000;
          lines.add((id, q, x.$4, x.$5));
        }
        final total = lines.fold<int>(0, (s, l) => s + lineTotal(l.$2, l.$3));
        final x = rng.next();
        var method = 'cash';
        String? cust;
        var paid = total;
        if (x > .72 && x <= .85) method = 'card';
        if (x > .85) {
          method = 'credit';
          cust = rng.pick(custIds);
          paid = rng.next() < .5 ? 0 : (total / 200).round() * 100;
        } else if (rng.next() < .25) {
          cust = rng.pick(custIds);
        }
        final pays = <(DateTime, int, String)>[];
        if (paid > 0) pays.add((dt, paid, method == 'credit' ? 'cash' : method));
        if (method == 'credit' && d > 8 && rng.next() < .7) {
          pays.add((dt.add(Duration(days: 3 + (rng.next() * 4).floor())), total - paid, 'cash'));
          paid = total;
        }
        if (dt.isAfter(now)) continue;
        invs.add((dt: dt, cust: cust, lines: lines, total: total, paid: paid, method: method, pays: pays));
      }
    }
    invs.sort((a, b) => a.dt.compareTo(b.dt));
    var no = 1001;
    for (final v in invs) {
      final id = newId();
      await db
          .into(db.invoices)
          .insert(
            InvoicesCompanion.insert(
              id: Value(id),
              number: 'INV-${no++}',
              date: v.dt,
              customerId: Value(v.cust),
              subtotalCents: v.total,
              totalCents: v.total,
              paidCents: Value(v.paid),
              method: Value(v.method),
              rateLbp: const Value(89500),
              tenderedUsdCents: Value(v.pays.isNotEmpty ? v.pays.first.$2 : 0),
            ),
          );
      var s = 0;
      for (final l in v.lines) {
        final x = itemByKey[l.$1]!;
        await db
            .into(db.invoiceLines)
            .insert(
              InvoiceLinesCompanion.insert(
                invoiceId: id,
                itemId: itemIds[l.$1]!,
                nameEn: x.$1,
                nameAr: x.$2,
                unit: x.$3,
                qtyMilli: l.$2,
                priceCents: l.$3,
                costCents: Value(l.$4),
                totalCents: lineTotal(l.$2, l.$3),
                sortOrder: Value(s++),
              ),
            );
      }
      for (final p in v.pays) {
        await db
            .into(db.payments)
            .insert(
              PaymentsCompanion.insert(
                date: p.$1,
                docKind: 'invoice',
                docId: id,
                partyId: Value(v.cust),
                amountCents: p.$2,
                method: Value(p.$3),
                originalAmount: p.$2,
                rateLbp: const Value(89500),
              ),
            );
      }
    }

    // Reservations.
    Future<void> res(String number, int cust, List<(String, double)> ls, DateTime due, String status, Object paid, [String notes = '']) async {
      final rid = newId();
      final lines = [for (final l in ls) (itemIds[l.$1]!, _m(l.$2), itemByKey[l.$1]!.$4)];
      final total = lines.fold<int>(0, (s, l) => s + lineTotal(l.$2, l.$3));
      final p = paid == 'full' ? total : _c((paid as num).toDouble());
      await db
          .into(db.reservations)
          .insert(
            ReservationsCompanion.insert(
              id: Value(rid),
              number: number,
              customerId: custIds[cust],
              dueAt: due,
              status: Value(status),
              totalCents: total,
              paidCents: Value(p),
              notes: Value(notes),
              collectedAt: Value(status == 'collected' ? due : null),
              createdAt: Value(at(-2, 10)),
            ),
          );
      var s = 0;
      for (final l in lines) {
        await db
            .into(db.reservationLines)
            .insert(
              ReservationLinesCompanion.insert(
                reservationId: rid,
                itemId: l.$1,
                qtyMilli: l.$2,
                priceCents: l.$3,
                totalCents: lineTotal(l.$2, l.$3),
                sortOrder: Value(s++),
              ),
            );
      }
      if (p > 0) {
        await db
            .into(db.payments)
            .insert(
              PaymentsCompanion.insert(
                date: at(-2, 10),
                docKind: 'reservation',
                docId: rid,
                partyId: Value(custIds[cust]),
                amountCents: p,
                originalAmount: p,
                rateLbp: const Value(89500),
              ),
            );
      }
    }

    await res('R-301', 0, [('c2', 5), ('p1', 2)], at(0, 17), 'pending', 20, 'Skin off, cut into cubes');
    await res('R-302', 2, [('c1', 12), ('p2', 4), ('l2', 3)], at(0, 12), 'pending', 0, 'Catering — whole chickens cut in 8');
    await res('R-303', 1, [('b2', 1.5)], at(1, 11), 'pending', 'full');
    await res('R-304', 3, [('c2', 8), ('c4', 5)], at(1, 9), 'pending', 0, 'Wings for the weekend grill');
    await res('R-305', 4, [('l1', 2), ('l3', 1)], at(-1, 18), 'pending', 20);
    await res('R-306', 5, [('p3', 12), ('o3', 2)], at(2, 13), 'pending', 10);
    await res('R-307', 6, [('c1', 3)], at(-1, 16), 'collected', 'full');
    await res('R-308', 7, [('b1', 2)], at(-2, 12), 'cancelled', 0);

    // Purchases.
    Future<void> pur(String number, int sup, int daysAgo, List<(String, double, double)> ls, Object paid) async {
      final pid = newId();
      final date = at(-daysAgo, 7, 30);
      final lines = [for (final l in ls) (itemIds[l.$1]!, _m(l.$2), _c(l.$3))];
      final total = lines.fold<int>(0, (s, l) => s + lineTotal(l.$2, l.$3));
      final p = paid == 'full' ? total : _c((paid as num).toDouble());
      await db
          .into(db.purchases)
          .insert(PurchasesCompanion.insert(id: Value(pid), number: number, supplierId: supIds[sup], date: date, totalCents: total, paidCents: Value(p)));
      var s = 0;
      for (final l in lines) {
        await db
            .into(db.purchaseLines)
            .insert(
              PurchaseLinesCompanion.insert(
                purchaseId: pid,
                itemId: l.$1,
                qtyMilli: l.$2,
                costCents: l.$3,
                totalCents: lineTotal(l.$2, l.$3),
                sortOrder: Value(s++),
              ),
            );
      }
      if (p > 0) {
        await db
            .into(db.payments)
            .insert(
              PaymentsCompanion.insert(
                date: date,
                docKind: 'purchase',
                docId: pid,
                partyId: Value(supIds[sup]),
                amountCents: p,
                originalAmount: p,
                rateLbp: const Value(89500),
              ),
            );
      }
    }

    await pur('PUR-501', 0, 12, [('c1', 60, 2.3), ('c2', 30, 5.2), ('c3', 20, 3.5)], 'full');
    await pur('PUR-502', 1, 9, [('b1', 20, 9.2), ('b3', 15, 10.4), ('l2', 15, 12)], 300);
    await pur('PUR-503', 0, 5, [('c1', 50, 2.3), ('c4', 20, 3), ('c5', 20, 3.2), ('c6', 8, 2.6)], 'full');
    await pur('PUR-504', 2, 4, [('o1', 20, 5), ('o2', 10, 3.2), ('o3', 30, 1)], 0);
    await pur('PUR-505', 0, 1, [('c1', 40, 2.3), ('c2', 25, 5.2)], 0);

    // Waste.
    for (final x in [(-3, 19, 'c6', .8, 'spoiled'), (-1, 18, 'b1', .5, 'trim'), (0, 9, 'c1', 1.2, 'spoiled')]) {
      await db
          .into(db.stockMoves)
          .insert(
            StockMovesCompanion.insert(
              date: at(x.$1, x.$2),
              itemId: itemIds[x.$3]!,
              kind: 'waste',
              qtyMilli: -_m(x.$4),
              reason: Value(x.$5),
              unitCostCents: Value(itemByKey[x.$3]!.$5),
            ),
          );
    }

    for (final e in {'seq.inv': '$no', 'seq.res': '309', 'seq.pur': '506'}.entries) {
      await db.into(db.settings).insertOnConflictUpdate(SettingsCompanion.insert(id: Value(e.key), value: e.value));
    }
  });
}
