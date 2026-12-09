import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/backup/backup_service.dart';
import '../core/format.dart';
import '../core/license/license.dart';
import 'analytics.dart';
import 'models.dart';
import 'repos/auth_repo.dart';
import 'repos/catalog_repo.dart';
import 'repos/orders_repo.dart';
import 'repos/people_repo.dart';
import 'repos/sales_repo.dart';
import 'repos/settings_repo.dart';

export 'analytics.dart';
export 'models.dart';
export 'repos/auth_repo.dart';
export 'repos/settings_repo.dart';

/// Folders the app uses.
class AppDirs {
  const AppDirs({required this.support, required this.documents});
  final Directory support;
  final Directory documents;
}

/// Startup state that decides which screen shows: activation, owner setup, sign-in or the app.
class AppGate extends ChangeNotifier {
  AppGate({required this.machineId, this.legacyMachineId, this.license, required this.hasUsers});
  final String machineId;

  /// The ID shown before the hardware lock; keys issued for it keep working here.
  final String? legacyMachineId;
  LicenseInfo? license;
  bool hasUsers;
  Session? session;

  void setLicense(LicenseInfo l) {
    license = l;
    notifyListeners();
  }

  void signIn(Session s) {
    hasUsers = true;
    session = s;
    notifyListeners();
  }

  void signOut() {
    session = null;
    notifyListeners();
  }
}

final dbProvider = Provider<AppDatabase>((ref) => throw UnimplementedError('dbProvider must be overridden'));
final dirsProvider = Provider<AppDirs>((ref) => throw UnimplementedError('dirsProvider must be overridden'));
final gateProvider = ChangeNotifierProvider<AppGate>((ref) => throw UnimplementedError('gateProvider must be overridden'));
final initialSettingsProvider = Provider<AppSettings>((ref) => const AppSettings({}));

final settingsRepoProvider = Provider((ref) => SettingsRepo(ref.watch(dbProvider)));
final catalogRepoProvider = Provider((ref) => CatalogRepo(ref.watch(dbProvider)));
final peopleRepoProvider = Provider((ref) => PeopleRepo(ref.watch(dbProvider)));
final salesRepoProvider = Provider((ref) => SalesRepo(ref.watch(dbProvider), ref.watch(catalogRepoProvider), ref.watch(settingsRepoProvider)));
final ordersRepoProvider = Provider((ref) => OrdersRepo(ref.watch(dbProvider), ref.watch(catalogRepoProvider), ref.watch(settingsRepoProvider)));
final authRepoProvider = Provider((ref) => AuthRepo(ref.watch(dbProvider)));

final _settingsStream = StreamProvider<AppSettings>((ref) => ref.watch(settingsRepoProvider).watch());

/// Current settings (live).
final settingsProvider = Provider<AppSettings>((ref) => ref.watch(_settingsStream).valueOrNull ?? ref.watch(initialSettingsProvider));

final fmtProvider = Provider<Fmt>((ref) {
  final s = ref.watch(settingsProvider);
  return Fmt(cur: s.cur, rate: s.rate, ar: s.ar);
});

final sessionProvider = Provider<Session?>((ref) => ref.watch(gateProvider).session);

/// Ticks on every database write (except settings-only writes), so derived data reloads.
final dbTickProvider = StreamProvider<int>((ref) {
  var n = 0;
  return ref.watch(dbProvider).tableUpdates().where((u) => u.any((x) => x.table != 'settings')).map((_) => ++n);
});

final usersProvider = FutureProvider<List<User>>((ref) {
  ref.watch(dbTickProvider);
  return ref.watch(authRepoProvider).users();
});

final rolesProvider = FutureProvider<List<Role>>((ref) {
  ref.watch(dbTickProvider);
  return ref.watch(authRepoProvider).roles();
});

final itemsProvider = FutureProvider<List<ItemView>>((ref) {
  ref.watch(dbTickProvider);
  return ref.watch(catalogRepoProvider).itemViews();
});

final categoriesProvider = FutureProvider<List<ItemCategory>>((ref) {
  ref.watch(dbTickProvider);
  return ref.watch(catalogRepoProvider).categories();
});

final customersProvider = FutureProvider<List<Customer>>((ref) {
  ref.watch(dbTickProvider);
  return ref.watch(peopleRepoProvider).customers();
});

final suppliersProvider = FutureProvider<List<Supplier>>((ref) {
  ref.watch(dbTickProvider);
  return ref.watch(peopleRepoProvider).suppliers();
});

final custBalancesProvider = FutureProvider<Map<String, int>>((ref) {
  ref.watch(dbTickProvider);
  return ref.watch(peopleRepoProvider).customerBalances();
});

final partiesProvider = FutureProvider.family<List<PartyView>, bool>((ref, customers) {
  ref.watch(dbTickProvider);
  return ref.watch(peopleRepoProvider).parties(customers);
});

final reservationsProvider = FutureProvider<List<ResView>>((ref) {
  ref.watch(dbTickProvider);
  return ref.watch(ordersRepoProvider).reservations();
});

final purchasesProvider = FutureProvider<List<PurchaseView>>((ref) {
  ref.watch(dbTickProvider);
  return ref.watch(ordersRepoProvider).purchases();
});

/// Invoices between two dates (either may be null).
final invoicesProvider = FutureProvider.family<List<InvoiceView>, (DateTime?, DateTime?)>((ref, r) {
  ref.watch(dbTickProvider);
  return ref.watch(salesRepoProvider).invoices(from: r.$1, to: r.$2);
});

final statementProvider = FutureProvider.family<List<StatementLine>, (bool, String)>((ref, k) {
  ref.watch(dbTickProvider);
  return ref.watch(peopleRepoProvider).statement(k.$1, k.$2);
});

final invoiceProvider = FutureProvider.family<InvoiceView?, String>((ref, id) {
  ref.watch(dbTickProvider);
  return ref.watch(salesRepoProvider).invoice(id);
});

final alertsProvider = FutureProvider<List<AlertItem>>((ref) async {
  ref.watch(dbTickProvider);
  final res = await ref.watch(reservationsProvider.future);
  final items = await ref.watch(itemsProvider.future);
  final sups = await ref.watch(suppliersProvider.future);
  final bal = await ref.watch(peopleRepoProvider).supplierBalances();
  return buildAlerts(res, items, sups, bal);
});

final dashboardProvider = FutureProvider<DashboardData>((ref) async {
  ref.watch(dbTickProvider);
  final sales = ref.watch(salesRepoProvider);
  final now = DateTime.now();
  final today = startOfDay(now);
  final yest = today.subtract(const Duration(days: 1));
  final inv = await sales.invoices(from: DateTime(now.year, now.month, now.day - 59));
  final res = await ref.watch(reservationsProvider.future);
  final cb = await ref.watch(custBalancesProvider.future);
  final alerts = await ref.watch(alertsProvider.future);
  final items = await ref.watch(itemsProvider.future);
  final custs = await ref.watch(customersProvider.future);
  final owers = [
    for (final c in custs)
      if ((cb[c.id] ?? 0) > 0)
        Ower(
          c,
          cb[c.id]!,
          inv.where((v) => v.inv.customerId == c.id && v.due > 0).map((v) => v.inv.date).fold<DateTime?>(null, (m, d) => m == null || d.isBefore(m) ? d : m),
        ),
  ]..sort((a, b) => b.balance.compareTo(a.balance));
  int sumOn(DateTime d) => inv.where((v) => dayKey(v.inv.date) == dayKey(d)).fold(0, (s, v) => s + v.inv.totalCents);
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  return DashboardData(
    salesToday: sumOn(today),
    salesYesterday: sumOn(yest),
    collectedToday: await sales.collectedBetween(today, tomorrow),
    collectedYesterday: await sales.collectedBetween(yest, today),
    custOwed: cb.values.fold(0, (s, v) => s + v),
    debtors: cb.values.where((v) => v > 0).length,
    due: res.where((r) => r.active && r.r.dueAt.isBefore(tomorrow)).toList(),
    invoices: inv,
    alerts: alerts,
    items: items,
    owers: owers,
  );
});

final reportProvider = FutureProvider.family<ReportData, (DateTime, DateTime)>((ref, r) async {
  ref.watch(dbTickProvider);
  final inv = await ref.watch(salesRepoProvider).invoices(from: r.$1, to: r.$2);
  final items = await ref.watch(itemsProvider.future);
  final cat = ref.watch(catalogRepoProvider);
  return ReportData.build(inv, items, await cat.waste(r.$1, r.$2), await cat.itemsById());
});

/// Backups (overridden at start-up).
final backupProvider = Provider<BackupService>((ref) => throw UnimplementedError('backupProvider must be overridden'));

/// Replaces the database with a decrypted backup and restarts the app (overridden at start-up).
final restoreProvider = Provider<Future<void> Function(Uint8List data)>((ref) => (_) async {});
