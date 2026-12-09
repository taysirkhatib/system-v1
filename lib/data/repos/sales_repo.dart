import 'package:drift/drift.dart';

import '../../core/calc.dart';
import '../../core/ids.dart';
import '../models.dart';
import 'catalog_repo.dart';
import 'settings_repo.dart';

class CheckoutInput {
  CheckoutInput({
    required this.lines,
    this.customerId,
    this.discountCents = 0,
    this.vat = VatConfig.off,
    this.method = 'cash',
    this.tender = const PayIn(),
    this.exact = false,
    this.changeCurrency = 'USD',
    required this.rate,
    this.userId,
  });

  final List<CartLine> lines;
  final String? customerId;
  final int discountCents;
  final VatConfig vat;

  /// cash, card or credit (on account)
  final String method;
  final PayIn tender;

  /// Cash with nothing typed: the customer paid the exact total in USD.
  final bool exact;
  final String changeCurrency;
  final int rate;
  final String? userId;
}

/// Sales, invoices and payments.
class SalesRepo {
  SalesRepo(this.db, this.catalog, this.settings);
  final AppDatabase db;
  final CatalogRepo catalog;
  final SettingsRepo settings;

  /// Works out what a checkout will record (also used live by the cart).
  static CheckoutPreview preview(CheckoutInput c) {
    final sub = c.lines.fold<int>(0, (s, l) => s + l.total);
    final t = saleTotals(sub, c.discountCents, c.vat);
    int usd = c.tender.usdCents, lbp = c.tender.lbp;
    if (c.method == 'card') {
      usd = (usd == 0 && lbp == 0) ? t.total : usd.clamp(0, t.total);
      lbp = 0;
    } else if (c.method == 'cash' && c.exact) {
      usd = t.total;
      lbp = 0;
    }
    final s = settle(t.total, Tender(usdCents: usd, lbp: lbp, rate: c.rate));
    return CheckoutPreview(t, usd, lbp, s);
  }

  Future<String> checkout(CheckoutInput c) async {
    if (c.lines.isEmpty) throw StateError('empty cart');
    final pv = preview(c);
    if (pv.settlement.remaining > 0 && c.customerId == null) throw StateError('customer needed');
    return db.transaction(() async {
      final now = DateTime.now();
      final id = newId();
      final no = await settings.nextSeq('inv');
      final change = pv.settlement.changeCents;
      await db
          .into(db.invoices)
          .insert(
            InvoicesCompanion.insert(
              id: Value(id),
              number: 'INV-$no',
              date: now,
              customerId: Value(c.customerId),
              subtotalCents: pv.totals.subtotal,
              discountCents: Value(pv.totals.discount),
              vatBp: Value(c.vat.enabled ? c.vat.rateBp : 0),
              vatIncluded: Value(c.vat.included),
              vatCents: Value(pv.totals.vat),
              totalCents: pv.totals.total,
              paidCents: Value(pv.settlement.applied),
              method: Value(pv.settlement.remaining > 0 ? 'credit' : c.method),
              rateLbp: Value(c.rate),
              tenderedUsdCents: Value(pv.usd),
              tenderedLbp: Value(pv.lbp),
              changeUsdCents: Value(change > 0 && c.changeCurrency == 'USD' ? change : 0),
              changeLbp: Value(change > 0 && c.changeCurrency == 'LBP' ? pv.settlement.changeLbp : 0),
              userId: Value(c.userId),
            ),
          );
      await _insertLines(id, c.lines, now, c.userId);
      final method = c.method == 'card' ? 'card' : 'cash';
      await _tenderRows(
        docKind: 'invoice',
        docId: id,
        partyId: c.customerId,
        usd: pv.usd,
        lbp: pv.lbp,
        changeCents: change,
        changeCurrency: c.changeCurrency,
        method: method,
        rate: c.rate,
        userId: c.userId,
        date: now,
      );
      return id;
    });
  }

  Future<void> _insertLines(String invoiceId, List<CartLine> lines, DateTime now, String? userId) async {
    final items = await catalog.itemsById();
    var i = 0;
    for (final l in lines) {
      final it = items[l.itemId];
      await db
          .into(db.invoiceLines)
          .insert(
            InvoiceLinesCompanion.insert(
              invoiceId: invoiceId,
              itemId: l.itemId,
              nameEn: it?.nameEn ?? '?',
              nameAr: it?.nameAr ?? '?',
              unit: it?.unit ?? 'kg',
              qtyMilli: l.qtyMilli,
              priceCents: l.priceCents,
              costCents: Value(it?.costCents ?? 0),
              totalCents: l.total,
              sortOrder: Value(i++),
            ),
          );
      await catalog.moveStock(l.itemId, -l.qtyMilli, 'sale', refId: invoiceId, userId: userId, date: now);
    }
  }

  /// Records money handed over: a row per currency, and the change given back as a negative row.
  Future<void> _tenderRows({
    required String docKind,
    required String docId,
    String? partyId,
    required int usd,
    required int lbp,
    int changeCents = 0,
    String changeCurrency = 'USD',
    required String method,
    required int rate,
    String? userId,
    required DateTime date,
  }) async {
    Future<void> row(int amount, String cur, int original, {String note = ''}) => db
        .into(db.payments)
        .insert(
          PaymentsCompanion.insert(
            date: date,
            docKind: docKind,
            docId: docId,
            partyId: Value(partyId),
            amountCents: amount,
            method: Value(method),
            currency: Value(cur),
            originalAmount: original,
            rateLbp: Value(rate),
            userId: Value(userId),
            note: Value(note),
          ),
        );
    if (usd > 0) await row(usd, 'USD', usd);
    if (lbp > 0) await row(lbpToCents(lbp, rate), 'LBP', lbp);
    if (changeCents > 0) {
      if (changeCurrency == 'LBP') {
        await row(-changeCents, 'LBP', -centsToLbp(changeCents, rate), note: 'change');
      } else {
        await row(-changeCents, 'USD', -changeCents, note: 'change');
      }
    }
  }

  /// Payment against one document (invoice, reservation or purchase). Returns the amount applied.
  Future<int> payDoc(String kind, String docId, PayIn pay, {required int rate, String? userId}) async {
    return db.transaction(() async {
      final (total, paid, party) = await _doc(kind, docId);
      final value = pay.usdCents + lbpToCents(pay.lbp, rate);
      final applied = value.clamp(0, total - paid);
      if (applied <= 0) return 0;
      await _setPaid(kind, docId, paid + applied);
      // Record what was handed over, scaled down if it exceeded the amount due.
      final usd = pay.usdCents.clamp(0, applied);
      final restCents = applied - usd;
      final lbp = restCents > 0 ? (pay.lbp == 0 ? 0 : (pay.lbp * restCents / lbpToCents(pay.lbp, rate)).round()) : 0;
      await _rowsExact(kind, docId, party, usd, lbp, restCents, pay.method, rate, userId, DateTime.now());
      return applied;
    });
  }

  Future<void> _rowsExact(
    String kind,
    String docId,
    String? party,
    int usd,
    int lbp,
    int lbpCents,
    String method,
    int rate,
    String? userId,
    DateTime date,
  ) async {
    if (usd > 0) {
      await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
              date: date,
              docKind: kind,
              docId: docId,
              partyId: Value(party),
              amountCents: usd,
              method: Value(method),
              originalAmount: usd,
              rateLbp: Value(rate),
              userId: Value(userId),
            ),
          );
    }
    if (lbpCents > 0) {
      await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
              date: date,
              docKind: kind,
              docId: docId,
              partyId: Value(party),
              amountCents: lbpCents,
              method: Value(method),
              currency: const Value('LBP'),
              originalAmount: lbp,
              rateLbp: Value(rate),
              userId: Value(userId),
            ),
          );
    }
  }

  /// Customer (or supplier) payment applied to the oldest open documents first.
  Future<int> payParty(bool customer, String partyId, PayIn pay, {required int rate, String? userId}) async {
    return db.transaction(() async {
      final kind = customer ? 'invoice' : 'purchase';
      final List<(String, DateTime, int, int)> open;
      if (customer) {
        final rows = await (db.select(db.invoices)..where((t) => t.customerId.equals(partyId) & t.deletedAt.isNull())).get();
        open = [for (final r in rows) (r.id, r.date, r.totalCents, r.paidCents)];
      } else {
        final rows = await (db.select(db.purchases)..where((t) => t.supplierId.equals(partyId) & t.deletedAt.isNull())).get();
        open = [for (final r in rows) (r.id, r.date, r.totalCents, r.paidCents)];
      }
      final value = pay.usdCents + lbpToCents(pay.lbp, rate);
      final plan = allocateOldestFirst(open, value);
      final now = DateTime.now();
      var usdLeft = pay.usdCents, lbpLeft = pay.lbp, applied = 0;
      for (var i = 0; i < plan.length; i++) {
        final (docId, amt) = plan[i];
        final paidBefore = open.firstWhere((o) => o.$1 == docId).$4;
        await _setPaid(kind, docId, paidBefore + amt);
        final usd = usdLeft.clamp(0, amt);
        usdLeft -= usd;
        final lbpCents = amt - usd;
        var lbp = 0;
        if (lbpCents > 0) {
          lbp = i == plan.length - 1 ? lbpLeft : (lbpCents * rate / 100).round().clamp(0, lbpLeft);
          lbpLeft -= lbp;
        }
        await _rowsExact(kind, docId, partyId, usd, lbp, lbpCents, pay.method, rate, userId, now);
        applied += amt;
      }
      return applied;
    });
  }

  Future<(int, int, String?)> _doc(String kind, String id) async {
    switch (kind) {
      case 'invoice':
        final r = await (db.select(db.invoices)..where((t) => t.id.equals(id))).getSingle();
        return (r.totalCents, r.paidCents, r.customerId);
      case 'reservation':
        final r = await (db.select(db.reservations)..where((t) => t.id.equals(id))).getSingle();
        return (r.totalCents, r.paidCents, r.customerId);
      default:
        final r = await (db.select(db.purchases)..where((t) => t.id.equals(id))).getSingle();
        return (r.totalCents, r.paidCents, r.supplierId);
    }
  }

  Future<void> _setPaid(String kind, String id, int paid) async {
    final now = Value(DateTime.now());
    switch (kind) {
      case 'invoice':
        await (db.update(db.invoices)..where((t) => t.id.equals(id))).write(InvoicesCompanion(paidCents: Value(paid), updatedAt: now));
      case 'reservation':
        await (db.update(db.reservations)..where((t) => t.id.equals(id))).write(ReservationsCompanion(paidCents: Value(paid), updatedAt: now));
      default:
        await (db.update(db.purchases)..where((t) => t.id.equals(id))).write(PurchasesCompanion(paidCents: Value(paid), updatedAt: now));
    }
  }

  /// Hands a reservation over: creates the invoice, takes stock out, collects [pay] now.
  Future<String> handover(String resId, PayIn pay, {required VatConfig vat, required int rate, String? userId}) async {
    return db.transaction(() async {
      final r = await (db.select(db.reservations)..where((t) => t.id.equals(resId))).getSingle();
      final ls = await (db.select(db.reservationLines)..where((t) => t.reservationId.equals(resId) & t.deletedAt.isNull())).get();
      final lines = [for (final l in ls) CartLine(itemId: l.itemId, qtyMilli: l.qtyMilli, priceCents: l.priceCents)];
      final sub = lines.fold<int>(0, (s, l) => s + l.total);
      final t = saleTotals(sub, 0, vat);
      final due = (t.total - r.paidCents).clamp(0, 1 << 40);
      final value = pay.usdCents + lbpToCents(pay.lbp, rate);
      final applied = value.clamp(0, due);
      final now = DateTime.now();
      final id = newId();
      final no = await settings.nextSeq('inv');
      await db
          .into(db.invoices)
          .insert(
            InvoicesCompanion.insert(
              id: Value(id),
              number: 'INV-$no',
              date: now,
              customerId: Value(r.customerId),
              subtotalCents: t.subtotal,
              vatBp: Value(vat.enabled ? vat.rateBp : 0),
              vatIncluded: Value(vat.included),
              vatCents: Value(t.vat),
              totalCents: t.total,
              paidCents: Value(r.paidCents + applied),
              depositCents: Value(r.paidCents),
              reservationId: Value(r.id),
              method: Value(applied < due ? 'credit' : pay.method),
              rateLbp: Value(rate),
              tenderedUsdCents: Value(pay.usdCents),
              tenderedLbp: Value(pay.lbp),
              userId: Value(userId),
            ),
          );
      await _insertLines(id, lines, now, userId);
      final usd = pay.usdCents.clamp(0, applied);
      final lbpCents = applied - usd;
      await _rowsExact('invoice', id, r.customerId, usd, lbpCents > 0 ? pay.lbp : 0, lbpCents, pay.method, rate, userId, now);
      await (db.update(db.reservations)..where((x) => x.id.equals(resId))).write(
        ReservationsCompanion(
          status: const Value('collected'),
          invoiceId: Value(id),
          collectedAt: Value(now),
          totalCents: Value(t.total),
          paidCents: Value(r.paidCents + applied),
          updatedAt: Value(now),
        ),
      );
      return id;
    });
  }

  /// What an edit would change: the new totals and the money to settle. [diff] > 0: the customer
  /// owes more; [diff] < 0: the shop gives that much back.
  static InvoiceEditPreview previewEdit(Invoice inv, List<CartLine> lines, int discountCents) {
    final sub = lines.fold<int>(0, (s, l) => s + l.total);
    final t = saleTotals(sub, discountCents, VatConfig(enabled: inv.vatBp > 0, rateBp: inv.vatBp, included: inv.vatIncluded));
    return InvoiceEditPreview(t, t.total - inv.paidCents);
  }

  /// Rewrites an invoice's lines and discount. Stock follows the change. If the customer paid more
  /// than the new total, the difference is given back in cash (a refund payment row). If the new
  /// total is higher, [collect] takes the difference in cash now; otherwise it stays on the
  /// customer's balance (a walk-in sale always collects).
  Future<void> editInvoice(
    String id, {
    required List<CartLine> lines,
    required int discountCents,
    required bool collect,
    required int rate,
    String? userId,
  }) async {
    if (lines.isEmpty) throw StateError('no lines');
    await db.transaction(() async {
      final inv = await (db.select(db.invoices)..where((t) => t.id.equals(id))).getSingle();
      final now = DateTime.now();
      await _returnLines(id, 'edit', userId, now);
      await _insertLines(id, lines, now, userId);
      final pv = previewEdit(inv, lines, discountCents);
      var paid = inv.paidCents;
      Future<void> cash(int cents, {String note = ''}) => db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
              date: now,
              docKind: 'invoice',
              docId: id,
              partyId: Value(inv.customerId),
              amountCents: cents,
              originalAmount: cents,
              rateLbp: Value(rate),
              userId: Value(userId),
              note: Value(note),
            ),
          );
      if (pv.diff < 0) {
        await cash(pv.diff, note: 'refund');
        paid = pv.totals.total;
      } else if (pv.diff > 0 && (collect || inv.customerId == null)) {
        await cash(pv.diff);
        paid = pv.totals.total;
      }
      await (db.update(db.invoices)..where((t) => t.id.equals(id))).write(
        InvoicesCompanion(
          subtotalCents: Value(pv.totals.subtotal),
          discountCents: Value(pv.totals.discount),
          vatCents: Value(pv.totals.vat),
          totalCents: Value(pv.totals.total),
          paidCents: Value(paid),
          method: Value(paid < pv.totals.total ? 'credit' : (inv.method == 'credit' ? 'cash' : inv.method)),
          updatedAt: Value(now),
        ),
      );
    });
  }

  /// Deletes an invoice: its items go back into stock, its payments are removed (so the day's cash
  /// and the customer's balance drop with it), and an order handed over with it is open again.
  Future<void> deleteInvoice(String id, {String? userId}) async {
    await db.transaction(() async {
      final inv = await (db.select(db.invoices)..where((t) => t.id.equals(id))).getSingle();
      final now = DateTime.now();
      await _returnLines(id, 'void', userId, now);
      await (db.update(db.payments)..where((t) => t.docKind.equals('invoice') & t.docId.equals(id) & t.deletedAt.isNull())).write(
        PaymentsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );
      await (db.update(db.invoices)..where((t) => t.id.equals(id))).write(InvoicesCompanion(deletedAt: Value(now), updatedAt: Value(now)));
      if (inv.reservationId != null) {
        await (db.update(db.reservations)..where((t) => t.id.equals(inv.reservationId!))).write(
          ReservationsCompanion(
            status: const Value('pending'),
            invoiceId: const Value(null),
            collectedAt: const Value(null),
            paidCents: Value(inv.depositCents),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  /// Puts an invoice's current lines back into stock and removes them.
  Future<void> _returnLines(String invoiceId, String kind, String? userId, DateTime now) async {
    final old = await (db.select(db.invoiceLines)..where((t) => t.invoiceId.equals(invoiceId) & t.deletedAt.isNull())).get();
    for (final l in old) {
      await catalog.moveStock(l.itemId, l.qtyMilli, kind, refId: invoiceId, userId: userId, date: now);
    }
    await (db.update(
      db.invoiceLines,
    )..where((t) => t.invoiceId.equals(invoiceId) & t.deletedAt.isNull())).write(InvoiceLinesCompanion(deletedAt: Value(now), updatedAt: Value(now)));
  }

  Future<List<InvoiceView>> _views(List<Invoice> invs) async {
    if (invs.isEmpty) return [];
    final ids = invs.map((v) => v.id).toList();
    final lines = <String, List<InvoiceLine>>{};
    final pays = <String, List<Payment>>{};
    for (var i = 0; i < ids.length; i += 500) {
      final chunk = ids.sublist(i, (i + 500).clamp(0, ids.length));
      for (final l
          in await (db.select(db.invoiceLines)
                ..where((t) => t.invoiceId.isIn(chunk) & t.deletedAt.isNull())
                ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
              .get()) {
        (lines[l.invoiceId] ??= []).add(l);
      }
      for (final p
          in await (db.select(db.payments)
                ..where((t) => t.docKind.equals('invoice') & t.docId.isIn(chunk) & t.deletedAt.isNull())
                ..orderBy([(t) => OrderingTerm.asc(t.date)]))
              .get()) {
        (pays[p.docId] ??= []).add(p);
      }
    }
    final custIds = invs.map((v) => v.customerId).whereType<String>().toSet();
    final custs = {for (final c in await (db.select(db.customers)..where((t) => t.id.isIn(custIds))).get()) c.id: c};
    return [for (final v in invs) InvoiceView(v, lines[v.id] ?? const [], custs[v.customerId], pays[v.id] ?? const [])];
  }

  /// Invoices in [from, to), newest first.
  Future<List<InvoiceView>> invoices({DateTime? from, DateTime? to, int? limit}) async {
    final q = db.select(db.invoices)..where((t) => t.deletedAt.isNull());
    if (from != null) q.where((t) => t.date.isBiggerOrEqualValue(from));
    if (to != null) q.where((t) => t.date.isSmallerThanValue(to));
    q.orderBy([(t) => OrderingTerm.desc(t.date), (t) => OrderingTerm.desc(t.number)]);
    if (limit != null) q.limit(limit);
    return _views(await q.get());
  }

  Future<InvoiceView?> invoice(String id) async {
    final v = await (db.select(db.invoices)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (v == null) return null;
    return (await _views([v])).first;
  }

  Future<Invoice?> latestInvoice() =>
      (db.select(db.invoices)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.desc(t.date)])
            ..limit(1))
          .getSingleOrNull();

  /// Money received on a day (sales and reservation deposits, net of change).
  Future<int> collectedBetween(DateTime from, DateTime to) async {
    final r = await db
        .customSelect(
          "SELECT COALESCE(SUM(amount_cents),0) AS s FROM payments WHERE deleted_at IS NULL AND doc_kind IN ('invoice','reservation') AND date >= ? AND date < ?",
          variables: [Variable.withDateTime(from), Variable.withDateTime(to)],
          readsFrom: {db.payments},
        )
        .getSingle();
    return r.read<int>('s');
  }

  /// Payments for reservations (shown in reservation details).
  Future<List<Payment>> paymentsFor(String kind, String docId) =>
      (db.select(db.payments)
            ..where((t) => t.docKind.equals(kind) & t.docId.equals(docId) & t.deletedAt.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.date)]))
          .get();
}

class InvoiceEditPreview {
  const InvoiceEditPreview(this.totals, this.diff);
  final Totals totals;
  final int diff;
}

class CheckoutPreview {
  CheckoutPreview(this.totals, this.usd, this.lbp, this.settlement);
  final Totals totals;
  final int usd;
  final int lbp;
  final Settlement settlement;
}
