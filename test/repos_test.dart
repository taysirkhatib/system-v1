import 'package:flutter_test/flutter_test.dart';
import 'package:mizan/core/calc.dart';
import 'package:mizan/core/permissions.dart';
import 'package:mizan/data/models.dart';
import 'package:mizan/data/repos/auth_repo.dart';
import 'package:mizan/data/repos/catalog_repo.dart';
import 'package:mizan/data/repos/orders_repo.dart';
import 'package:mizan/data/repos/people_repo.dart';
import 'package:mizan/data/repos/sales_repo.dart';
import 'package:mizan/data/repos/settings_repo.dart';
import 'package:mizan/data/seed.dart';

void main() {
  late AppDatabase db;
  late CatalogRepo catalog;
  late PeopleRepo people;
  late SalesRepo sales;
  late OrdersRepo orders;
  late String breast, wings, rana;
  const rate = 89500;

  setUp(() async {
    db = AppDatabase.memory();
    final settings = SettingsRepo(db);
    catalog = CatalogRepo(db);
    people = PeopleRepo(db);
    sales = SalesRepo(db, catalog, settings);
    orders = OrdersRepo(db, catalog, settings);
    final cat = await catalog.saveCategory(nameEn: 'Chicken', nameAr: 'دجاج', tone: 'amber');
    breast = await catalog.saveItem(nameEn: 'Chicken breast', nameAr: 'صدر دجاج', categoryId: cat, unit: 'kg', priceCents: 650, costCents: 450, lowMilli: 3000, openingStockMilli: 20000, plu: 101);
    wings = await catalog.saveItem(nameEn: 'Wings', nameAr: 'جوانح', categoryId: cat, unit: 'kg', priceCents: 400, costCents: 250, lowMilli: 2000, openingStockMilli: 10000);
    rana = await people.addCustomer('Rana Haddad', '70123456');
  });

  tearDown(() => db.close());

  Future<int> stock(String id) async => (await catalog.item(id))!.stockMilli;

  test('cash sale makes an invoice, takes stock, records the payment', () async {
    final id = await sales.checkout(CheckoutInput(lines: [CartLine(itemId: breast, qtyMilli: 1500, priceCents: 650)], exact: true, rate: rate));
    final v = (await sales.invoice(id))!;
    expect(v.inv.number, 'INV-1001');
    expect(v.inv.totalCents, 975);
    expect(v.status, 'paid');
    expect(v.payments.fold<int>(0, (s, p) => s + p.amountCents), 975);
    expect(await stock(breast), 18500);
  });

  test('mixed USD + LBP with change in LBP', () async {
    // $26 total: $20 + 600,000 LBP (= $6.70) -> change $0.70 given in LBP
    final id = await sales.checkout(CheckoutInput(
      lines: [CartLine(itemId: breast, qtyMilli: 4000, priceCents: 650)],
      tender: const PayIn(usdCents: 2000, lbp: 600000),
      changeCurrency: 'LBP',
      rate: rate,
    ));
    final v = (await sales.invoice(id))!;
    expect(v.inv.paidCents, 2600);
    expect(v.inv.changeLbp, centsToLbp(70, rate));
    expect(v.payments.fold<int>(0, (s, p) => s + p.amountCents), 2600);
    expect(v.payments.where((p) => p.currency == 'LBP' && p.amountCents > 0).single.originalAmount, 600000);
  });

  test('VAT is added and stored on the invoice', () async {
    final id = await sales.checkout(CheckoutInput(
      lines: [CartLine(itemId: wings, qtyMilli: 10000, priceCents: 400)],
      vat: const VatConfig(enabled: true, rateBp: 1100),
      exact: true,
      rate: rate,
    ));
    final v = (await sales.invoice(id))!;
    expect((v.inv.subtotalCents, v.inv.vatCents, v.inv.totalCents, v.inv.vatBp), (4000, 440, 4440, 1100));
  });

  test('a short payment needs a customer and goes on their account', () async {
    final short = CheckoutInput(lines: [CartLine(itemId: wings, qtyMilli: 5000, priceCents: 400)], tender: const PayIn(usdCents: 500), rate: rate);
    expect(() => sales.checkout(short), throwsStateError);
    await sales.checkout(CheckoutInput(lines: short.lines, tender: short.tender, customerId: rana, rate: rate));
    expect((await people.customerBalances())[rana], 1500);
  });

  test('customer payment clears the oldest invoices first', () async {
    final a = await sales.checkout(CheckoutInput(lines: [CartLine(itemId: wings, qtyMilli: 5000, priceCents: 400)], method: 'credit', customerId: rana, rate: rate));
    await Future<void>.delayed(const Duration(milliseconds: 1100)); // dates are stored in seconds
    final b = await sales.checkout(CheckoutInput(lines: [CartLine(itemId: wings, qtyMilli: 2500, priceCents: 400)], method: 'credit', customerId: rana, rate: rate));
    expect((await people.customerBalances())[rana], 3000);
    final applied = await sales.payParty(true, rana, const PayIn(usdCents: 2500), rate: rate);
    expect(applied, 2500);
    expect((await sales.invoice(a))!.status, 'paid');
    expect((await sales.invoice(b))!.inv.paidCents, 500);
    expect((await people.customerBalances())[rana], 500);
    final st = await people.statement(true, rana);
    expect(st.last.balance, 500);
  });

  test('reservation holds stock, hand-over invoices it and takes stock out', () async {
    final resId = await orders.saveReservation(
      customerId: rana,
      lines: [(breast, 5000)],
      dueAt: DateTime.now().add(const Duration(hours: 3)),
      notes: 'cut in cubes',
      vat: VatConfig.off,
      deposit: const PayIn(usdCents: 1000),
      rate: rate,
    );
    var view = (await catalog.itemViews()).firstWhere((i) => i.id == breast);
    expect(view.reserved, 5000);
    expect(view.avail, 15000);
    expect(await stock(breast), 20000);

    await orders.setStatus(resId, 'ready');
    final invId = await sales.handover(resId, const PayIn(usdCents: 1000), vat: VatConfig.off, rate: rate);
    final v = (await sales.invoice(invId))!;
    expect(v.inv.totalCents, 3250);
    expect(v.inv.depositCents, 1000);
    expect(v.inv.paidCents, 2000);
    expect(v.inv.reservationId, resId);
    expect(await stock(breast), 15000);
    view = (await catalog.itemViews()).firstWhere((i) => i.id == breast);
    expect(view.reserved, 0);
    final r = (await orders.reservations()).firstWhere((x) => x.id == resId);
    expect(r.r.status, 'collected');
    expect(r.r.invoiceId, invId);
    expect((await people.customerBalances())[rana], 1250);
  });

  test('purchase adds stock and supplier balance; waste and counts adjust stock', () async {
    final sup = await people.addSupplier('Hawa Chicken', '');
    await orders.savePurchase(supplierId: sup, lines: [(wings, 8000, 260)], paid: const PayIn(usdCents: 1000), rate: rate);
    expect(await stock(wings), 18000);
    expect((await people.supplierBalances())[sup], 2080 - 1000);
    await sales.payParty(false, sup, const PayIn(usdCents: 1080), rate: rate);
    expect((await people.supplierBalances())[sup], 0);

    await catalog.adjust(wings, 'waste', 500, reason: 'spoiled');
    expect(await stock(wings), 17500);
    await catalog.adjust(wings, 'count', 17000);
    expect(await stock(wings), 17000);
    final w = await catalog.waste(DateTime.now().subtract(const Duration(days: 1)), DateTime.now().add(const Duration(days: 1)));
    expect(w.single.qtyMilli, -500);
  });

  test('owner account: password and PIN sign-in, permissions', () async {
    final auth = AuthRepo(db);
    expect(await auth.hasUsers(), isFalse);
    final s = await auth.createOwner(name: 'Karim', username: 'Owner', password: 'secret1', pin: '1234');
    expect(s.role.isOwner, isTrue);
    expect(s.can(Perm.backups), isTrue);
    expect(await auth.login('owner', 'secret1'), isNotNull);
    expect(await auth.login('owner', 'wrong'), isNull);
    expect(await auth.loginPin(s.user.id, '1234'), isNotNull);
    expect(await auth.loginPin(s.user.id, '9999'), isNull);
    final cashier = (await auth.roles()).firstWhere((r) => !r.isOwner);
    expect(await auth.saveUser(username: 'sami', name: 'Sami', roleId: cashier.id, password: 'cashier1'), isTrue);
    expect(await auth.saveUser(username: 'OWNER', name: 'Dup', roleId: cashier.id, password: 'cashier1'), isFalse);
    final sami = (await auth.login('sami', 'cashier1'))!;
    expect(sami.can(Perm.sell), isTrue);
    expect(sami.can(Perm.settings), isFalse);
    expect(sami.canPage('reports'), isFalse);
    expect(sami.canPage('pos'), isTrue);
  });

  test('sample data loads and is consistent', () async {
    await seedSampleData(db);
    final items = await catalog.itemViews();
    expect(items, isNotEmpty);
    expect(items.every((i) => i.item.stockMilli >= 0), isTrue);
    final inv = await sales.invoices();
    expect(inv.length, greaterThan(50));
    for (final v in inv) {
      expect(v.inv.paidCents, lessThanOrEqualTo(v.inv.totalCents));
    }
    expect((await orders.reservations()).where((r) => r.active), isNotEmpty);
    final flag = await (db.select(db.settings)..where((t) => t.id.equals('sampleLoaded'))).getSingle();
    expect(flag.value, '1');
  });
}
