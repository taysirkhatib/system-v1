import 'package:drift/drift.dart';

import '../../core/ids.dart';
import '../models.dart';

/// Customers, suppliers, balances and statements.
class PeopleRepo {
  PeopleRepo(this.db);
  final AppDatabase db;

  Future<List<Customer>> customers() =>
      (db.select(db.customers)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();

  Future<List<Supplier>> suppliers() =>
      (db.select(db.suppliers)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .get();

  Future<Customer?> customer(String? id) => id == null ? Future.value(null) : (db.select(db.customers)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<Supplier?> supplier(String? id) => id == null ? Future.value(null) : (db.select(db.suppliers)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<String> addCustomer(String name, String phone) async {
    final id = newId();
    await db.into(db.customers).insert(CustomersCompanion.insert(id: Value(id), name: name.trim(), phone: Value(phone.trim())));
    return id;
  }

  /// The customer for a typed name: [keep] if its name still matches, else the customer with
  /// exactly that name (case ignored), else a new customer.
  Future<String> customerByName(String name, {String? keep}) async {
    final n = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final k = n.toLowerCase();
    final all = await customers();
    if (keep != null && all.any((c) => c.id == keep && c.name.trim().toLowerCase() == k)) return keep;
    final hit = all.where((c) => c.name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase() == k).firstOrNull;
    return hit?.id ?? await addCustomer(n, '');
  }

  Future<String> addSupplier(String name, String phone) async {
    final id = newId();
    await db.into(db.suppliers).insert(SuppliersCompanion.insert(id: Value(id), name: name.trim(), phone: Value(phone.trim())));
    return id;
  }

  Future<void> updateParty(bool customer, String id, String name, String phone) async {
    final now = Value(DateTime.now());
    if (customer) {
      await (db.update(db.customers)..where((t) => t.id.equals(id))).write(CustomersCompanion(name: Value(name), phone: Value(phone), updatedAt: now));
    } else {
      await (db.update(db.suppliers)..where((t) => t.id.equals(id))).write(SuppliersCompanion(name: Value(name), phone: Value(phone), updatedAt: now));
    }
  }

  /// customer id -> amount owed to the shop.
  Future<Map<String, int>> customerBalances() async {
    final rows = await db
        .customSelect(
          'SELECT customer_id AS id, SUM(total_cents - paid_cents) AS bal FROM invoices '
          'WHERE deleted_at IS NULL AND customer_id IS NOT NULL GROUP BY customer_id',
          readsFrom: {db.invoices},
        )
        .get();
    return {for (final r in rows) r.read<String>('id'): r.read<int>('bal')};
  }

  /// supplier id -> amount the shop owes.
  Future<Map<String, int>> supplierBalances() async {
    final rows = await db
        .customSelect(
          'SELECT supplier_id AS id, SUM(total_cents - paid_cents) AS bal FROM purchases WHERE deleted_at IS NULL GROUP BY supplier_id',
          readsFrom: {db.purchases},
        )
        .get();
    return {for (final r in rows) r.read<String>('id'): r.read<int>('bal')};
  }

  Future<List<PartyView>> parties(bool isCustomer) async {
    final docTable = isCustomer ? 'invoices' : 'purchases';
    final col = isCustomer ? 'customer_id' : 'supplier_id';
    final rows = await db
        .customSelect(
          'SELECT $col AS id, SUM(total_cents - paid_cents) AS bal, '
          'SUM(CASE WHEN total_cents > paid_cents THEN 1 ELSE 0 END) AS open, MAX(updated_at) AS last '
          'FROM $docTable WHERE deleted_at IS NULL AND $col IS NOT NULL GROUP BY $col',
          readsFrom: {isCustomer ? db.invoices : db.purchases},
        )
        .get();
    final agg = {for (final r in rows) r.read<String>('id'): (r.read<int>('bal'), r.read<int>('open'), r.readNullable<DateTime>('last'))};
    final list = isCustomer ? [for (final c in await customers()) (c.id, c.name, c.phone)] : [for (final s in await suppliers()) (s.id, s.name, s.phone)];
    final out = [
      for (final p in list)
        PartyView(id: p.$1, name: p.$2, phone: p.$3, balance: agg[p.$1]?.$1 ?? 0, open: agg[p.$1]?.$2 ?? 0, last: agg[p.$1]?.$3, isCustomer: isCustomer),
    ];
    out.sort((a, b) {
      final c = b.balance.compareTo(a.balance);
      if (c != 0) return c;
      return (b.last ?? DateTime(2000)).compareTo(a.last ?? DateTime(2000));
    });
    return out;
  }

  /// Statement: documents (charges) and payments (credits), oldest first, with running balance.
  /// Labels are keys resolved by the UI: `inv|number`, `pur|number`, `dep|res number`, `pay|method`.
  Future<List<StatementLine>> statement(bool isCustomer, String id) async {
    final ev = <StatementLine>[];
    if (isCustomer) {
      final invs = await (db.select(db.invoices)..where((t) => t.customerId.equals(id) & t.deletedAt.isNull())).get();
      final resIds = invs.map((v) => v.reservationId).whereType<String>().toList();
      final resNums = {for (final r in await (db.select(db.reservations)..where((t) => t.id.isIn(resIds))).get()) r.id: r.number};
      final pays = await (db.select(db.payments)..where((t) => t.docKind.equals('invoice') & t.docId.isIn(invs.map((v) => v.id)) & t.deletedAt.isNull())).get();
      for (final v in invs) {
        ev.add(StatementLine(date: v.date, label: 'inv|${v.number}', debit: v.totalCents, docId: v.id));
        if (v.depositCents > 0) ev.add(StatementLine(date: v.date, label: 'dep|${resNums[v.reservationId] ?? ''}', credit: v.depositCents));
      }
      _addPays(ev, pays);
    } else {
      final purs = await (db.select(db.purchases)..where((t) => t.supplierId.equals(id) & t.deletedAt.isNull())).get();
      final pays = await (db.select(
        db.payments,
      )..where((t) => t.docKind.equals('purchase') & t.docId.isIn(purs.map((v) => v.id)) & t.deletedAt.isNull())).get();
      for (final p in purs) {
        ev.add(StatementLine(date: p.date, label: 'pur|${p.number}', debit: p.totalCents, docId: p.id));
      }
      _addPays(ev, pays);
    }
    ev.sort((a, b) {
      final c = a.date.compareTo(b.date);
      if (c != 0) return c;
      return (b.debit > 0 ? 1 : 0) - (a.debit > 0 ? 1 : 0);
    });
    var bal = 0;
    for (final e in ev) {
      bal += e.debit - e.credit;
      e.balance = bal;
    }
    return ev;
  }

  /// Payments made at the same moment (e.g. USD + LBP + change) are merged into one line.
  void _addPays(List<StatementLine> ev, List<Payment> pays) {
    final byKey = <String, (DateTime, String, int)>{};
    for (final p in pays) {
      final k = '${p.docId}|${p.date.millisecondsSinceEpoch}';
      final cur = byKey[k];
      byKey[k] = (p.date, p.method, (cur?.$3 ?? 0) + p.amountCents);
    }
    for (final v in byKey.values) {
      if (v.$3 != 0) ev.add(StatementLine(date: v.$1, label: 'pay|${v.$2}', credit: v.$3));
    }
  }
}
