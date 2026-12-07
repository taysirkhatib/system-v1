import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mizan/core/backup/backup_service.dart';
import 'package:mizan/core/license/license.dart';
import 'package:mizan/data/providers.dart';
import 'package:mizan/data/seed.dart';
import 'package:mizan/ui/app.dart';
import 'package:mizan/ui/cart_model.dart';
import 'package:mizan/ui/common.dart' show pagePaths, PageScaffold, DialogShell;
import 'package:mizan/ui/dialogs/invoice_dialog.dart';
import 'package:mizan/ui/dialogs/pay_dialog.dart';
import 'package:mizan/ui/dialogs/purchase_dialog.dart';
import 'package:mizan/ui/dialogs/reservation_dialogs.dart';
import 'package:mizan/ui/dialogs/weigh_dialog.dart';
import 'package:mizan/ui/pages/accounts_page.dart';
import 'package:mizan/ui/pages/inventory_page.dart';
import 'package:mizan/ui/pages/settings_page.dart';
import 'package:mizan/ui/shell/command_palette.dart';
import 'package:mizan/ui/shell/shell.dart' show sideCollapsedProvider;
import 'package:mizan/ui/widgets/alerts_list.dart';

/// Opens every page (English and Arabic, wide and narrow) with the sample shop and fails on any
/// layout or build exception.
void main() {
  late AppDatabase db;
  late AppGate gate;
  late Directory tmp;

  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    await initializeDateFormatting('en_GB');
    await initializeDateFormatting('ar');
    // Real fonts, so text widths (and overflow checks) match the app.
    for (final fam in ['PlusJakartaSans', 'IBMPlexSansArabic']) {
      final loader = FontLoader(fam);
      for (final f in Directory('assets/fonts').listSync().whereType<File>().where((f) => f.path.contains(fam) && f.path.endsWith('.ttf'))) {
        loader.addFont(f.readAsBytes().then((b) => ByteData.view(b.buffer)));
      }
      await loader.load();
    }
  });

  Future<Widget> boot(WidgetTester tester, {String lang = 'en'}) async {
    await tester.runAsync(() async {
      db = AppDatabase.memory();
      tmp = await Directory.systemTemp.createTemp('mizan_test');
      final session = await AuthRepo(db).createOwner(name: 'Karim', username: 'owner', password: 'secret1');
      await seedSampleData(db);
      await SettingsRepo(db).set('lang', lang);
      gate = AppGate(
        machineId: 'TEST-TEST-TEST-TEST',
        license: LicenseInfo(shop: 'Test', machineId: 'TEST-TEST-TEST-TEST', edition: 'standard', issued: DateTime(2026)),
        hasUsers: true,
      )..signIn(session);
    });
    final settings = (await tester.runAsync(() => SettingsRepo(db).load()))!;
    return ProviderScope(
      overrides: [
        dbProvider.overrideWithValue(db),
        dirsProvider.overrideWithValue(AppDirs(support: tmp, documents: tmp)),
        gateProvider.overrideWith((ref) => gate),
        initialSettingsProvider.overrideWithValue(settings),
        backupProvider.overrideWithValue(BackupService(db: db, settings: SettingsRepo(db), documents: tmp, dbFile: File('${tmp.path}/x.db'))),
      ],
      child: const MizanApp(),
    );
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  for (final lang in ['en', 'ar']) {
    for (final size in [const Size(1440, 900), const Size(1000, 760)]) {
      testWidgets('all pages render · $lang · ${size.width.toInt()}', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(await boot(tester, lang: lang));
        await settle(tester);
        final router = ProviderScope.containerOf(tester.element(find.byType(MaterialApp))).read(routerProvider);
        final errors = <String>[];
        final old = FlutterError.onError;
        FlutterError.onError = (d) {
          final info = [d.toString(), ...?d.informationCollector?.call().map((e) => e.toString())].join('\n');
          final where = RegExp(r'lib/[^ :]+\.dart:\d+').firstMatch(info)?.group(0) ?? '';
          errors.add('${router.routerDelegate.currentConfiguration.uri.path} · ${d.exceptionAsString().split('\n').first} · $where');
        };
        for (final path in pagePaths.values) {
          router.go(path);
          await settle(tester);
          if (find.byType(ErrorWidget).evaluate().isNotEmpty) errors.add('$path · ErrorWidget shown');
        }
        FlutterError.onError = old;
        expect(errors.toSet().toList(), isEmpty);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }
  }

  testWidgets('sign-in screen shows when signed out', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(await boot(tester));
    await settle(tester);
    gate.signOut();
    await settle(tester);
    final router = ProviderScope.containerOf(tester.element(find.byType(MaterialApp))).read(routerProvider);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/login');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  for (final lang in ['en', 'ar']) {
    testWidgets('all dialogs open · $lang', (tester) async {
      // No native printing plugin in tests: answer its calls with nothing.
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('net.nfet.printing'), (call) async => null);
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(await boot(tester, lang: lang));
      await settle(tester);
      final data = (await tester.runAsync(() async {
        final sales = AppDatabaseIds(db);
        return sales.load();
      }))!;
      final errors = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        final info = [d.toString(), ...?d.informationCollector?.call().map((e) => e.toString())].join('\n');
        final where = RegExp(r'lib/[^ :]+\.dart:\d+').firstMatch(info)?.group(0) ?? '';
        errors.add('${d.exceptionAsString().split('\n').first} · $where');
      };
      final dialogs = <String, void Function(BuildContext)>{
        'weigh': (c) => openWeigh(c, data.item),
        'invoice': (c) => showInvoice(c, data.invoice),
        'pay invoice': (c) => showPay(c, 'invoice', data.openInvoice),
        'pay customer': (c) => showPay(c, 'cust', data.customer),
        'pay supplier': (c) => showPay(c, 'sup', data.supplier),
        'new reservation': (c) => showReservationEditor(c),
        'edit reservation': (c) => showReservationEditor(c, id: data.reservation),
        'hand over': (c) => showHandover(c, data.reservation),
        'new purchase': (c) => showNewPurchase(c),
        'item editor': (c) => showItemEditor(c, id: data.item),
        'new item': (c) => showItemEditor(c),
        'adjust stock': (c) => showAdjust(c, data.item),
        'categories': (c) => showCategories(c),
        'statement': (c) => showStatement(c, true, data.customer),
        'supplier statement': (c) => showStatement(c, false, data.supplier),
        'add customer': (c) => showPartyEditor(c, true),
        'user editor': (c) => showUserEditor(c),
        'roles': (c) => showRoles(c),
        'alerts': (c) => showAlertsDialog(c),
        'quick search': (c) => openCommandPalette(c),
      };
      for (final e in dialogs.entries) {
        final before = errors.length;
        e.value(tester.element(find.byType(PageScaffold)));
        await settle(tester);
        for (var i = before; i < errors.length; i++) {
          errors[i] = '${e.key} · ${errors[i]}';
        }
        final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
        nav.popUntil((r) => r.isFirst);
        await settle(tester);
      }
      FlutterError.onError = old;
      expect(errors.toSet().toList(), isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  }
  // A full cart sits beside the items and fits with no page scroll: the buttons stay on screen in cash
  // and debt mode, and "Complete sale" saves the sale and empties the cart. Also slides the sidebar.
  for (final size in [const Size(1366, 680), const Size(1366, 768), const Size(1920, 1080)]) {
    testWidgets('sell page with a full cart · ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(await boot(tester));
      await settle(tester);
      final box = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
      final errors = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d.exceptionAsString().split('\n').first);
      box.read(routerProvider).go('/sell');
      await settle(tester);
      final items = (await tester.runAsync(() => db.select(db.items).get()))!;
      final cart = box.read(cartProvider);
      for (final i in items.take(9)) {
        cart.put(i.id, 1250, i.priceCents);
      }
      await settle(tester);
      void onScreen(String label) {
        final f = find.text(label);
        if (f.evaluate().length != 1) return errors.add('$label found ${f.evaluate().length} times');
        final r = tester.getRect(f);
        if (r.bottom > size.height || r.top < 0) errors.add('$label off screen at $r');
      }

      onScreen('Complete sale');
      onScreen('Complete & print');
      // Beside the items, not under them.
      final cartTop = tester.getRect(find.text('Complete sale')).left;
      final firstItem = tester.getRect(find.text(items.first.nameEn).first);
      if (cartTop <= firstItem.right) errors.add('cart is not beside the items');
      // Fold and open the sidebar through every frame of the slide.
      for (final fold in [true, false]) {
        box.read(sideCollapsedProvider.notifier).state = fold;
        for (var f = 0; f < 20; f++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
      }
      await settle(tester);
      onScreen('Complete sale');
      cart.update((m) {
        m.method = 'credit';
        m.customer = 'new';
      });
      await settle(tester);
      onScreen('Complete sale');
      cart.update((m) {
        m.method = 'cash';
        m.customer = '';
      });
      await settle(tester);
      final before = (await tester.runAsync(() => db.select(db.invoices).get()))!.length;
      await tester.tap(find.text('Complete sale'));
      for (var i = 0; i < 4; i++) {
        await settle(tester);
      }
      final after = (await tester.runAsync(() => db.select(db.invoices).get()))!.length;
      FlutterError.onError = old;
      expect(errors, isEmpty);
      expect(after, before + 1);
      expect(cart.isEmpty, isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    });
  }
  // "Complete & print" saves the sale and opens the invoice preview with WhatsApp, Save PDF and
  // Print. Print there goes straight to the printer (no second dialog), or says there is none.
  for (final printers in [<Map<String, Object>>[], [{'url': 'POS-80', 'name': 'POS-80', 'default': true, 'available': true}]]) {
    testWidgets('complete & print · ${printers.isEmpty ? 'no printer' : 'default printer'}', (tester) async {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('net.nfet.printing'), (call) async {
        calls.add(call);
        return call.method == 'listPrinters' ? printers : 1;
      });
      tester.view.physicalSize = const Size(1366, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(await boot(tester));
      await settle(tester);
      final box = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
      box.read(routerProvider).go('/sell');
      await settle(tester);
      final items = (await tester.runAsync(() => db.select(db.items).get()))!;
      final cart = box.read(cartProvider);
      cart.put(items.first.id, 1000, items.first.priceCents);
      await settle(tester);
      final before = (await tester.runAsync(() => db.select(db.invoices).get()))!.length;
      await tester.tap(find.text('Complete & print'));
      for (var i = 0; i < 6; i++) {
        await settle(tester);
      }
      final after = (await tester.runAsync(() => db.select(db.invoices).get()))!.length;
      expect(after, before + 1);
      expect(cart.isEmpty, isTrue);
      // The preview with its three choices, and nothing printed yet.
      expect(find.byType(DialogShell), findsOneWidget);
      for (final b in ['WhatsApp', 'Save PDF', 'Print']) {
        expect(find.text(b), findsOneWidget, reason: b);
      }
      expect(find.text('Record payment'), findsNothing);
      expect(calls.where((c) => c.method == 'printPdf'), isEmpty);
      await tester.tap(find.text('Print'));
      for (var i = 0; i < 4; i++) {
        await settle(tester);
      }
      final prints = calls.where((c) => c.method == 'printPdf').toList();
      if (printers.isEmpty) {
        expect(prints, isEmpty);
        expect(find.textContaining('No printer found'), findsOneWidget);
      } else {
        // Sent to the default printer by name: no Windows dialog (that is a printPdf call without one).
        expect(prints.length, 1);
        expect((prints.single.arguments as Map)['printer'], 'POS-80');
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 4));
    });
  }
}

/// Ids of sample records to open dialogs on.
class AppDatabaseIds {
  AppDatabaseIds(this.db);
  final AppDatabase db;
  late String item, invoice, openInvoice, customer, supplier, reservation;
  Future<AppDatabaseIds> load() async {
    item = (await db.select(db.items).get()).first.id;
    final invs = await db.select(db.invoices).get();
    invoice = invs.first.id;
    openInvoice = invs.firstWhere((v) => v.paidCents < v.totalCents).id;
    customer = invs.firstWhere((v) => v.customerId != null && v.paidCents < v.totalCents).customerId!;
    supplier = (await db.select(db.suppliers).get()).first.id;
    reservation = (await db.select(db.reservations).get()).firstWhere((r) => r.status == 'ready').id;
    return this;
  }
}
