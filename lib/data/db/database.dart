import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import '../../core/ids.dart';

import 'tables.dart';

export 'tables.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Roles,
    Users,
    Settings,
    Categories,
    Items,
    Customers,
    Suppliers,
    Invoices,
    InvoiceLines,
    Payments,
    Reservations,
    ReservationLines,
    Purchases,
    PurchaseLines,
    StockMoves,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens (or creates) the database file.
  factory AppDatabase.open(File file) => AppDatabase(NativeDatabase.createInBackground(file));

  /// In-memory database for tests.
  factory AppDatabase.memory() => AppDatabase(NativeDatabase.memory());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // Each employee now has their own list of pages; Home became one of them.
        await m.addColumn(users, users.permissions);
        await customStatement(
          "UPDATE roles SET permissions = CASE WHEN permissions = '' THEN 'dashboard' ELSE permissions || ',dashboard' END WHERE is_owner = 0",
        );
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA journal_mode = WAL');
    },
  );

  /// Shop data tables (everything except users, roles and settings).
  List<TableInfo> get shopTables => [
    categories,
    items,
    customers,
    suppliers,
    invoices,
    invoiceLines,
    payments,
    reservations,
    reservationLines,
    purchases,
    purchaseLines,
    stockMoves,
  ];

  /// Writes a consistent copy of the database to [path] (used for backups).
  Future<void> copyTo(String path) async {
    await customStatement('VACUUM INTO ?', [path]);
  }
}
