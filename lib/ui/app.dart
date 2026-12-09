import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_localizations.dart';
import 'auth/activation_page.dart';
import 'auth/login_page.dart';
import 'auth/setup_page.dart';
import 'common.dart';
import 'pages/accounts_page.dart';
import 'pages/dashboard_page.dart';
import 'pages/inventory_page.dart';
import 'pages/invoices_page.dart';
import 'pages/pos_page.dart';
import 'pages/purchases_page.dart';
import 'pages/reports_page.dart';
import 'pages/reservations_page.dart';
import 'pages/settings_page.dart';
import 'shell/shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final gate = ref.watch(gateProvider.notifier);
  Widget page(String view, GoRouterState s) => switch (view) {
    'dashboard' => const DashboardPage(),
    'pos' => const PosPage(),
    'reservations' => ReservationsPage(tab: s.uri.queryParameters['tab'], q: s.uri.queryParameters['q']),
    'invoices' => InvoicesPage(range: s.uri.queryParameters['range']),
    'purchases' => const PurchasesPage(),
    'accounts' => AccountsPage(statementFor: s.uri.queryParameters['stmt']),
    'inventory' => const InventoryPage(),
    'reports' => const ReportsPage(),
    _ => const SettingsPage(),
  };
  return GoRouter(
    initialLocation: '/dashboard',
    refreshListenable: gate,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      if (gate.license == null) return loc == '/activate' ? null : '/activate';
      if (!gate.hasUsers) return loc == '/setup' ? null : '/setup';
      final s = gate.session;
      if (s == null) return loc == '/login' ? null : '/login';
      // Someone without Home (or any page they may not open) goes to their first allowed page.
      final home = pagePaths[s.home] ?? '/settings';
      if (loc == '/activate' || loc == '/setup' || loc == '/login') return home;
      final view = viewForPath(loc);
      if (view != null && !s.canPage(view)) return home;
      return null;
    },
    routes: [
      GoRoute(
        path: '/activate',
        pageBuilder: (c, s) => const NoTransitionPage(child: ActivationPage()),
      ),
      GoRoute(
        path: '/setup',
        pageBuilder: (c, s) => const NoTransitionPage(child: SetupPage()),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (c, s) => const NoTransitionPage(child: LoginPage()),
      ),
      ShellRoute(
        builder: (c, s, child) => AppShell(view: viewForPath(s.matchedLocation) ?? 'dashboard', child: child),
        routes: [
          for (final e in pagePaths.entries)
            GoRoute(
              path: e.value,
              pageBuilder: (c, s) => NoTransitionPage(key: ValueKey(s.uri.toString()), child: page(e.key, s)),
            ),
        ],
      ),
    ],
  );
});

class AtreaOSApp extends ConsumerWidget {
  const AtreaOSApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final router = ref.watch(routerProvider);
    final platformDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final dark = s.theme == 'dark' || (s.theme == 'auto' && platformDark);
    return MaterialApp.router(
      title: 'AtreaOS',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: Locale(s.ar ? 'ar' : 'en'),
      supportedLocales: S.supportedLocales,
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildTheme(dark: dark, arabic: s.ar),
      builder: s.ar
          ? (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: ArabicTextScaler(MediaQuery.textScalerOf(context))),
              child: child!,
            )
          : null,
    );
  }
}
