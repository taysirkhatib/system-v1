import 'package:drift/drift.dart';

import '../../core/calc.dart';
import '../../core/ids.dart';
import '../models.dart';
import 'catalog_repo.dart';
import 'settings_repo.dart';

/// Reservations (customer orders) and purchases (supplier invoices).
class OrdersRepo {
  OrdersRepo(this.db, this.catalog, this.settings);
  final AppDatabase db;
  final CatalogRepo catalog;
  final SettingsRepo settings;

  Future<List<ResView>> reservations() async {
    final rs = await (db.select(db.reservations)..where((t) => t.deletedAt.isNull())).get();
    final ls = await (db.select(db.reservationLines)..where((t) => t.deletedAt.isNull())..orderBy([(t) => OrderingTerm.asc(t.sortOrder)])).get();
    final byRes = <String, List<ReservationLine>>{};
    for (final l in ls) {
      (byRes[l.reservationId] ??= []).add(l);
    }
    final custs = {for (final c in await db.select(db.customers).get()) c.id: c};
    final out = [for (final r in rs) ResView(r, byRes[r.id] ?? const [], custs[r.customerId])];
    out.sort((a, b) => a.r.dueAt.compareTo(b.r.dueAt));
    return out;
  }

  /// Creates or edits a reservation. [lines] are (itemId, qtyMilli).
  Future<String> saveReservation({
    String? id,
    required String customerId,
    required List<(String, int)> lines,
    required DateTime dueAt,
    required String notes,
    required VatConfig vat,
    PayIn deposit = const PayIn(),
    required int rate,
    String? userId,
  }) async {
    return db.transaction(() async {
      final items = await catalog.itemsById();
      final cl = [
        for (final l in lines) CartLine(itemId: l.$1, qtyMilli: l.$2, priceCents: items[l.$1]?.priceCents ?? 0),
      ];
      final total = saleTotals(cl.fold(0, (s, l) => s + l.total), 0, vat).total;
      final now = DateTime.now();
      String rid;
      if (id != null) {
        rid = id;
        await (db.update(db.reservations)..where((t) => t.id.equals(id))).write(ReservationsCompanion(
          customerId: Value(customerId),
          dueAt: Value(dueAt),
          notes: Value(notes),
          totalCents: Value(total),
          updatedAt: Value(now),
        ));
        await (db.update(db.reservationLines)..where((t) => t.reservationId.equals(id))).write(ReservationLinesCompanion(deletedAt: Value(now), updatedAt: Value(now)));
      } else {
        rid = newId();
        final no = await settings.nextSeq('res');
        final dep = (deposit.usdCents + lbpToCents(deposit.lbp, rate)).clamp(0, total);
        await db.into(db.reservations).insert(ReservationsCompanion.insert(
              id: Value(rid),
              number: 'R-$no',
              customerId: customerId,
              dueAt: dueAt,
              totalCents: total,
              paidCents: Value(dep),
              notes: Value(notes),
              userId: Value(userId),
            ));
        if (dep > 0) {
          final usd = deposit.usdCents.clamp(0, dep);
          final lc = dep - usd;
          if (usd > 0) {
            await db.into(db.payments).insert(PaymentsCompanion.insert(
                date: now, docKind: 'reservation', docId: rid, partyId: Value(customerId), amountCents: usd, method: Value(deposit.method), originalAmount: usd, rateLbp: Value(rate), userId: Value(userId)));
          }
          if (lc > 0) {
            await db.into(db.payments).insert(PaymentsCompanion.insert(
                date: now,
                docKind: 'reservation',
                docId: rid,
                partyId: Value(customerId),
                amountCents: lc,
                method: Value(deposit.method),
                currency: const Value('LBP'),
                originalAmount: deposit.lbp,
                rateLbp: Value(rate),
                userId: Value(userId)));
          }
        }
      }
      var i = 0;
      for (final l in cl) {
        await db.into(db.reservationLines).insert(ReservationLinesCompanion.insert(
              reservationId: rid,
              itemId: l.itemId,
              qtyMilli: l.qtyMilli,
              priceCents: l.priceCents,
              totalCents: l.total,
              sortOrder: Value(i++),
            ));
      }
      return rid;
    });
  }

  Future<void> setStatus(String id, String status) => (db.update(db.reservations)..where((t) => t.id.equals(id)))
      .write(ReservationsCompanion(status: Value(status), updatedAt: Value(DateTime.now())));

  Future<List<PurchaseView>> purchases() async {
    final ps = await (db.select(db.purchases)..where((t) => t.deletedAt.isNull())..orderBy([(t) => OrderingTerm.desc(t.date)])).get();
    final ls = await (db.select(db.purchaseLines)..where((t) => t.deletedAt.isNull())..orderBy([(t) => OrderingTerm.asc(t.sortOrder)])).get();
    final byP = <String, List<PurchaseLine>>{};
    for (final l in ls) {
      (byP[l.purchaseId] ??= []).add(l);
    }
    final sups = {for (final s in await db.select(db.suppliers).get()) s.id: s};
    return [for (final p in ps) PurchaseView(p, byP[p.id] ?? const [], sups[p.supplierId])];
  }

  /// Saves a supplier invoice: adds the stock, updates item costs, records what was paid now.
  /// [lines] are (itemId, qtyMilli, costCents per unit).
  Future<String> savePurchase({
    required String supplierId,
    required List<(String, int, int)> lines,
    required PayIn paid,
    required int rate,
    String? userId,
  }) async {
    return db.transaction(() async {
      final now = DateTime.now();
      final id = newId();
      final no = await settings.nextSeq('pur');
      final total = lines.fold<int>(0, (s, l) => s + lineTotal(l.$2, l.$3));
      final value = (paid.usdCents + lbpToCents(paid.lbp, rate)).clamp(0, total);
      await db.into(db.purchases).insert(PurchasesCompanion.insert(
            id: Value(id),
            number: 'PUR-$no',
            supplierId: supplierId,
            date: now,
            totalCents: total,
            paidCents: Value(value),
            userId: Value(userId),
          ));
      var i = 0;
      for (final l in lines) {
        await db.into(db.purchaseLines).insert(PurchaseLinesCompanion.insert(
              purchaseId: id,
              itemId: l.$1,
              qtyMilli: l.$2,
              costCents: l.$3,
              totalCents: lineTotal(l.$2, l.$3),
              sortOrder: Value(i++),
            ));
        if (l.$3 > 0) {
          await (db.update(db.items)..where((t) => t.id.equals(l.$1))).write(ItemsCompanion(costCents: Value(l.$3), updatedAt: Value(now)));
        }
        await catalog.moveStock(l.$1, l.$2, 'purchase', refId: id, userId: userId, date: now);
      }
      if (value > 0) {
        final usd = paid.usdCents.clamp(0, value);
        final lc = value - usd;
        if (usd > 0) {
          await db.into(db.payments).insert(PaymentsCompanion.insert(
              date: now, docKind: 'purchase', docId: id, partyId: Value(supplierId), amountCents: usd, method: Value(paid.method), originalAmount: usd, rateLbp: Value(rate), userId: Value(userId)));
        }
        if (lc > 0) {
          await db.into(db.payments).insert(PaymentsCompanion.insert(
              date: now,
              docKind: 'purchase',
              docId: id,
              partyId: Value(supplierId),
              amountCents: lc,
              method: Value(paid.method),
              currency: const Value('LBP'),
              originalAmount: paid.lbp,
              rateLbp: Value(rate),
              userId: Value(userId)));
        }
      }
      return id;
    });
  }
}
