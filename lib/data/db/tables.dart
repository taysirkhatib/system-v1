import 'package:drift/drift.dart';

import '../../core/ids.dart';

/// Columns every table has, so devices can sync later:
/// UUID id, created/updated timestamps, soft delete and the device that made the change.
mixin SyncColumns on Table {
  TextColumn get id => text().clientDefault(() => newId())();
  DateTimeColumn get createdAt => dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get updatedAt => dateTime().clientDefault(() => DateTime.now())();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get deviceId => text().clientDefault(() => DeviceInfo.id)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Roles extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get permissions => text().withDefault(const Constant(''))();
  BoolColumn get isOwner => boolean().withDefault(const Constant(false))();
}

class Users extends Table with SyncColumns {
  TextColumn get username => text()();
  TextColumn get displayName => text()();
  TextColumn get passwordHash => text()();
  TextColumn get pinHash => text().nullable()();
  TextColumn get roleId => text()();

  /// What this person may open and do (Perm keys, comma separated), set by the owner for each
  /// employee. Null: use the role's list (accounts made before version 2).
  TextColumn get permissions => text().nullable()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  DateTimeColumn get lastLoginAt => dateTime().nullable()();
}

/// Key/value shop settings. The key is the row id.
@DataClassName('SettingRow')
class Settings extends Table with SyncColumns {
  TextColumn get value => text()();
}

@DataClassName('ItemCategory')
class Categories extends Table with SyncColumns {
  TextColumn get nameEn => text()();
  TextColumn get nameAr => text()();

  /// Colour tone: amber, red, plum, green, blue.
  TextColumn get tone => text().withDefault(const Constant('amber'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class Items extends Table with SyncColumns {
  TextColumn get nameEn => text()();
  TextColumn get nameAr => text()();
  TextColumn get categoryId => text()();

  /// 'kg' or 'pc'
  TextColumn get unit => text().withDefault(const Constant('kg'))();
  IntColumn get priceCents => integer()();
  IntColumn get costCents => integer().withDefault(const Constant(0))();

  /// Stock in milli-units (grams for kg items).
  IntColumn get stockMilli => integer().withDefault(const Constant(0))();
  IntColumn get lowMilli => integer().withDefault(const Constant(0))();

  /// Code used by barcode-label scales.
  IntColumn get plu => integer().nullable()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class Customers extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

class Suppliers extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
}

@TableIndex(name: 'idx_invoices_date', columns: {#date})
@TableIndex(name: 'idx_invoices_customer', columns: {#customerId})
class Invoices extends Table with SyncColumns {
  TextColumn get number => text()();
  DateTimeColumn get date => dateTime()();
  TextColumn get customerId => text().nullable()();
  IntColumn get subtotalCents => integer()();
  IntColumn get discountCents => integer().withDefault(const Constant(0))();
  IntColumn get vatBp => integer().withDefault(const Constant(0))();
  BoolColumn get vatIncluded => boolean().withDefault(const Constant(false))();
  IntColumn get vatCents => integer().withDefault(const Constant(0))();
  IntColumn get totalCents => integer()();
  IntColumn get paidCents => integer().withDefault(const Constant(0))();

  /// Paid earlier as a reservation deposit (counted in paidCents).
  IntColumn get depositCents => integer().withDefault(const Constant(0))();
  TextColumn get reservationId => text().nullable()();

  /// cash, card or credit (on account)
  TextColumn get method => text().withDefault(const Constant('cash'))();
  IntColumn get rateLbp => integer().withDefault(const Constant(0))();
  IntColumn get tenderedUsdCents => integer().withDefault(const Constant(0))();
  IntColumn get tenderedLbp => integer().withDefault(const Constant(0))();
  IntColumn get changeUsdCents => integer().withDefault(const Constant(0))();
  IntColumn get changeLbp => integer().withDefault(const Constant(0))();
  TextColumn get userId => text().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
}

@TableIndex(name: 'idx_invoice_lines_invoice', columns: {#invoiceId})
class InvoiceLines extends Table with SyncColumns {
  TextColumn get invoiceId => text()();
  TextColumn get itemId => text()();
  TextColumn get nameEn => text()();
  TextColumn get nameAr => text()();
  TextColumn get unit => text()();
  IntColumn get qtyMilli => integer()();
  IntColumn get priceCents => integer()();
  IntColumn get costCents => integer().withDefault(const Constant(0))();
  IntColumn get totalCents => integer()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// Money in or out. amountCents is the USD value applied to the document;
/// currency/originalAmount record what was actually handed over (cents for USD, whole LBP).
/// Change given back is stored as a negative cash row in the change currency.
@TableIndex(name: 'idx_payments_doc', columns: {#docId})
@TableIndex(name: 'idx_payments_date', columns: {#date})
class Payments extends Table with SyncColumns {
  DateTimeColumn get date => dateTime()();

  /// invoice, reservation or purchase
  TextColumn get docKind => text()();
  TextColumn get docId => text()();
  TextColumn get partyId => text().nullable()();
  IntColumn get amountCents => integer()();

  /// cash or card
  TextColumn get method => text().withDefault(const Constant('cash'))();

  /// USD or LBP
  TextColumn get currency => text().withDefault(const Constant('USD'))();
  IntColumn get originalAmount => integer()();
  IntColumn get rateLbp => integer().withDefault(const Constant(0))();
  TextColumn get userId => text().nullable()();
  TextColumn get note => text().withDefault(const Constant(''))();
}

class Reservations extends Table with SyncColumns {
  TextColumn get number => text()();
  TextColumn get customerId => text()();
  DateTimeColumn get dueAt => dateTime()();

  /// pending (open), collected (handed over) or cancelled. Older versions also used preparing and
  /// ready; those count as open.
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get totalCents => integer()();
  IntColumn get paidCents => integer().withDefault(const Constant(0))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get invoiceId => text().nullable()();
  DateTimeColumn get collectedAt => dateTime().nullable()();
  TextColumn get userId => text().nullable()();
}

@TableIndex(name: 'idx_reservation_lines_res', columns: {#reservationId})
class ReservationLines extends Table with SyncColumns {
  TextColumn get reservationId => text()();
  TextColumn get itemId => text()();
  IntColumn get qtyMilli => integer()();
  IntColumn get priceCents => integer()();
  IntColumn get totalCents => integer()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

class Purchases extends Table with SyncColumns {
  TextColumn get number => text()();
  TextColumn get supplierId => text()();
  DateTimeColumn get date => dateTime()();
  IntColumn get totalCents => integer()();
  IntColumn get paidCents => integer().withDefault(const Constant(0))();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get userId => text().nullable()();
}

@TableIndex(name: 'idx_purchase_lines_pur', columns: {#purchaseId})
class PurchaseLines extends Table with SyncColumns {
  TextColumn get purchaseId => text()();
  TextColumn get itemId => text()();
  IntColumn get qtyMilli => integer()();
  IntColumn get costCents => integer()();
  IntColumn get totalCents => integer()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
}

/// Every change to stock, with a reason. Items.stockMilli is the running total.
@TableIndex(name: 'idx_stock_moves_date', columns: {#date})
class StockMoves extends Table with SyncColumns {
  DateTimeColumn get date => dateTime()();
  TextColumn get itemId => text()();

  /// sale, purchase, waste, count, in, handover
  TextColumn get kind => text()();

  /// Signed change in milli-units.
  IntColumn get qtyMilli => integer()();

  /// For waste: spoiled, trim, other.
  TextColumn get reason => text().withDefault(const Constant(''))();
  TextColumn get refId => text().nullable()();
  IntColumn get unitCostCents => integer().withDefault(const Constant(0))();
  TextColumn get userId => text().nullable()();
}
