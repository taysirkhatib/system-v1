import 'package:drift/drift.dart';

import '../../core/ids.dart';
import '../models.dart';

/// Categories, items and stock.
class CatalogRepo {
  CatalogRepo(this.db);
  final AppDatabase db;

  Future<List<ItemCategory>> categories() =>
      (db.select(db.categories)..where((t) => t.deletedAt.isNull())..orderBy([(t) => OrderingTerm.asc(t.sortOrder), (t) => OrderingTerm.asc(t.nameEn)])).get();

  Future<String> saveCategory({String? id, required String nameEn, required String nameAr, required String tone}) async {
    final now = DateTime.now();
    if (id != null) {
      await (db.update(db.categories)..where((t) => t.id.equals(id)))
          .write(CategoriesCompanion(nameEn: Value(nameEn), nameAr: Value(nameAr), tone: Value(tone), updatedAt: Value(now)));
      return id;
    }
    final n = (await categories()).length;
    final nid = newId();
    await db.into(db.categories).insert(CategoriesCompanion.insert(id: Value(nid), nameEn: nameEn, nameAr: nameAr, tone: Value(tone), sortOrder: Value(n)));
    return nid;
  }

  /// Quantity held by active reservations, per item.
  Future<Map<String, int>> reservedMap() async {
    final rows = await db.customSelect(
      "SELECT l.item_id AS item_id, SUM(l.qty_milli) AS q FROM reservation_lines l "
      "JOIN reservations r ON r.id = l.reservation_id "
      "WHERE r.deleted_at IS NULL AND l.deleted_at IS NULL AND r.status IN ('pending','preparing','ready') GROUP BY l.item_id",
      readsFrom: {db.reservations, db.reservationLines},
    ).get();
    return {for (final r in rows) r.read<String>('item_id'): r.read<int>('q')};
  }

  Future<List<ItemView>> itemViews({bool includeInactive = false}) async {
    final cats = {for (final c in await categories()) c.id: c};
    final rm = await reservedMap();
    final q = db.select(db.items)..where((t) => t.deletedAt.isNull());
    if (!includeInactive) q.where((t) => t.active.equals(true));
    q.orderBy([(t) => OrderingTerm.asc(t.sortOrder), (t) => OrderingTerm.asc(t.nameEn)]);
    final items = await q.get();
    final catOrder = {for (final c in cats.values) c.id: c.sortOrder};
    items.sort((a, b) {
      final c = (catOrder[a.categoryId] ?? 99).compareTo(catOrder[b.categoryId] ?? 99);
      return c != 0 ? c : a.sortOrder.compareTo(b.sortOrder);
    });
    return [for (final i in items) ItemView(i, cats[i.categoryId], rm[i.id] ?? 0)];
  }

  Future<Item?> item(String id) => (db.select(db.items)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<Item?> itemByPlu(int plu) =>
      (db.select(db.items)..where((t) => t.plu.equals(plu) & t.deletedAt.isNull())..limit(1)).getSingleOrNull();

  Future<String> saveItem({
    String? id,
    required String nameEn,
    required String nameAr,
    required String categoryId,
    required String unit,
    required int priceCents,
    required int costCents,
    required int lowMilli,
    int openingStockMilli = 0,
    int? plu,
    String? userId,
  }) async {
    final now = DateTime.now();
    if (id != null) {
      await (db.update(db.items)..where((t) => t.id.equals(id))).write(ItemsCompanion(
        nameEn: Value(nameEn),
        nameAr: Value(nameAr),
        categoryId: Value(categoryId),
        unit: Value(unit),
        priceCents: Value(priceCents),
        costCents: Value(costCents),
        lowMilli: Value(lowMilli),
        plu: Value(plu),
        updatedAt: Value(now),
      ));
      return id;
    }
    final nid = newId();
    await db.transaction(() async {
      await db.into(db.items).insert(ItemsCompanion.insert(
            id: Value(nid),
            nameEn: nameEn,
            nameAr: nameAr,
            categoryId: categoryId,
            unit: Value(unit),
            priceCents: priceCents,
            costCents: Value(costCents),
            lowMilli: Value(lowMilli),
            stockMilli: Value(openingStockMilli),
            plu: Value(plu),
          ));
      if (openingStockMilli > 0) {
        await db.into(db.stockMoves).insert(StockMovesCompanion.insert(
              date: now,
              itemId: nid,
              kind: 'in',
              qtyMilli: openingStockMilli,
              unitCostCents: Value(costCents),
              userId: Value(userId),
            ));
      }
    });
    return nid;
  }

  Future<void> deleteItem(String id) =>
      (db.update(db.items)..where((t) => t.id.equals(id))).write(ItemsCompanion(deletedAt: Value(DateTime.now()), updatedAt: Value(DateTime.now())));

  /// Changes stock by [delta] (never below zero) and records why.
  Future<void> moveStock(String itemId, int delta, String kind, {String reason = '', String? refId, String? userId, DateTime? date}) async {
    final now = date ?? DateTime.now();
    final it = await item(itemId);
    await db.customUpdate(
      'UPDATE items SET stock_milli = MAX(0, stock_milli + ?), updated_at = ? WHERE id = ?',
      variables: [Variable.withInt(delta), Variable.withDateTime(DateTime.now()), Variable.withString(itemId)],
      updates: {db.items},
    );
    await db.into(db.stockMoves).insert(StockMovesCompanion.insert(
          date: now,
          itemId: itemId,
          kind: kind,
          qtyMilli: delta,
          reason: Value(reason),
          refId: Value(refId),
          unitCostCents: Value(it?.costCents ?? 0),
          userId: Value(userId),
        ));
  }

  /// Receive (in), waste or a stock count (sets the absolute quantity).
  Future<void> adjust(String itemId, String type, int qtyMilli, {String reason = '', String? userId}) async {
    await db.transaction(() async {
      final it = await item(itemId);
      if (it == null) return;
      switch (type) {
        case 'in':
          await moveStock(itemId, qtyMilli, 'in', userId: userId);
        case 'waste':
          await moveStock(itemId, -qtyMilli.clamp(0, it.stockMilli), 'waste', reason: reason, userId: userId);
        case 'count':
          await moveStock(itemId, qtyMilli - it.stockMilli, 'count', userId: userId);
      }
    });
  }

  /// Waste recorded between two dates (newest first).
  Future<List<StockMove>> waste(DateTime from, DateTime to) => (db.select(db.stockMoves)
        ..where((t) => t.kind.equals('waste') & t.deletedAt.isNull() & t.date.isBiggerOrEqualValue(from) & t.date.isSmallerThanValue(to))
        ..orderBy([(t) => OrderingTerm.desc(t.date)]))
      .get();

  Future<Map<String, Item>> itemsById() async => {for (final i in await db.select(db.items).get()) i.id: i};
}
