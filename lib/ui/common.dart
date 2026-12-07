import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../core/ui/dialogs.dart';
import '../core/ui/widgets.dart';
import '../core/whatsapp.dart';
import '../data/providers.dart';
import '../l10n/app_localizations.dart';
import '../l10n/tr_key.dart';

export '../core/format.dart';
export '../core/permissions.dart';
export '../core/theme.dart';
export '../core/ui/dialogs.dart';
export '../core/ui/widgets.dart';
export '../data/providers.dart';
export '../l10n/tr_key.dart';

/// Page order (Alt+1…9) and routes.
const pageOrder = ['dashboard', 'pos', 'reservations', 'invoices', 'purchases', 'accounts', 'inventory', 'reports', 'settings'];
const pagePaths = {
  'dashboard': '/dashboard',
  'pos': '/sell',
  'reservations': '/reservations',
  'invoices': '/invoices',
  'purchases': '/purchases',
  'accounts': '/debts',
  'inventory': '/inventory',
  'reports': '/reports',
  'settings': '/settings',
};
const pageIcons = {
  'dashboard': 'grid',
  'pos': 'cart',
  'reservations': 'cal',
  'invoices': 'receipt',
  'purchases': 'truck',
  'accounts': 'wallet',
  'inventory': 'box',
  'reports': 'chart',
  'settings': 'sliders',
};

String? viewForPath(String path) {
  for (final e in pagePaths.entries) {
    if (path == e.value || path.startsWith('${e.value}?')) return e.key;
  }
  return null;
}

void goPage(BuildContext context, String view, [Map<String, String>? q]) {
  final path = pagePaths[view] ?? '/dashboard';
  context.go(Uri(path: path, queryParameters: q?.isEmpty ?? true ? null : q).toString());
}

/// "Today · 17:00" in the shop's language.
String relTime(BuildContext context, Fmt f, DateTime d) => f.rel(d, today: context.t.today, tomorrow: context.t.tomorrow, yesterday: context.t.yesterday);

/// Item lines as "5 kg Chicken breast · 2 kg Shish tawouk".
String resLinesText(ResView r, Map<String, ItemView> items, Fmt f, bool ar) => r.lines.map((l) {
      final i = items[l.itemId];
      return '${f.qty(l.qtyMilli, i?.item.unit ?? 'kg')} ${i?.name(ar) ?? '?'}';
    }).join(' · ');

String invLinesText(InvoiceView v, Fmt f, bool ar) => v.lines.map((l) => '${f.qty(l.qtyMilli, l.unit)} ${nm(ar, l.nameEn, l.nameAr)}').join(' · ');

/// Status pill for a reservation (overdue wins).
class ResPill extends StatelessWidget {
  const ResPill(this.r, {super.key});
  final ResView r;
  @override
  Widget build(BuildContext context) {
    final k = r.late ? 'late' : r.r.status;
    return Pill(r.late ? context.t.overdue : trKey(context.t, 'st_${r.r.status}'), tone: Pill.toneFor(k));
  }
}

class PayPill extends StatelessWidget {
  const PayPill(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) => Pill(trKey(context.t, status), tone: Pill.toneFor(status));
}

/// Message text for a reservation (confirmation or "ready").
String resMessage(WidgetRef ref, BuildContext context, ResView r) {
  final s = ref.read(settingsProvider);
  final f = ref.read(fmtProvider);
  final items = {for (final i in ref.read(itemsProvider).valueOrNull ?? <ItemView>[]) i.id: i};
  final kind = r.r.status == 'ready' ? 'ready' : 'conf';
  return fillTemplate(s.tpl(kind, s.lang), {
    'name': r.cust?.name ?? '',
    'id': r.r.number,
    'items': resLinesText(r, items, f, s.ar),
    'due': relTime(context, f, r.r.dueAt),
    'total': f.money(r.r.totalCents),
    'remaining': f.money(r.due),
    'shop': s.shop,
  });
}

Future<void> sendWhatsApp(BuildContext context, WidgetRef ref, String phone, String text) async {
  if (phone.trim().isEmpty) {
    Toast.show(context, context.t.noPhone, bad: true);
    return;
  }
  await openWhatsApp(phone, ref.read(settingsProvider).cc, text);
}

String? currentUserId(WidgetRef ref) => ref.read(sessionProvider)?.user.id;

/// Shows async data, or a quiet placeholder while loading.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody(this.value, this.builder, {super.key});
  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  @override
  Widget build(BuildContext context) => value.when(
        data: builder,
        loading: () => const Padding(padding: EdgeInsets.all(40), child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)))),
        error: (e, st) => Padding(padding: const EdgeInsets.all(24), child: SelectableText('${context.t.errorT}: $e', style: TextStyle(color: context.c.red))),
      );
}

/// Page header (big title, description, actions on the right) and padded scrolling content.
class PageScaffold extends StatelessWidget {
  const PageScaffold({super.key, required this.view, this.actions = const [], this.children, this.body});
  final String view;
  final List<Widget> actions;
  final List<Widget>? children;

  /// Use instead of [children] for pages that manage their own scrolling.
  final Widget? body;

  @override
  Widget build(BuildContext context) {
    final c = context.c, t = context.t;
    final header = view == 'dashboard' ? _fullHeader(c, t) : _slimHeader(c, t);
    if (body != null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [header, Expanded(child: body!)]);
    }
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        header,
        Padding(padding: const EdgeInsets.fromLTRB(28, 18, 28, 32), child: Gap(children: children ?? const [])),
      ]),
    );
  }

  /// Dashboard: big title and description under the full app bar.
  Widget _fullHeader(MzColors c, S t) => Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 2),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        runSpacing: 12,
        spacing: 16,
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(trKey(t, view), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -.75, height: 1.15)),
            const SizedBox(height: 4),
            Text(trKey(t, 'sub_$view'), style: TextStyle(fontSize: 14, color: c.mut)),
          ]),
          if (actions.isNotEmpty) Wrap(spacing: 10, runSpacing: 10, children: actions),
        ],
      ),
    );

  /// Other pages (no app bar): one slim row with the page's red round icon and title, and the
  /// page's buttons on the right.
  Widget _slimHeader(MzColors c, S t) => Padding(
        padding: const EdgeInsets.fromLTRB(28, 16, 28, 0),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 10,
          spacing: 16,
          children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(begin: Alignment(-.5, -1), end: Alignment(.5, 1), colors: [kRedA, kRedB]),
                  boxShadow: [BoxShadow(color: Color(0x99B3261F), blurRadius: 12, offset: Offset(0, 5), spreadRadius: -5)],
                ),
                child: MzIcon(pageIcons[view]!, size: 19, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Text(trKey(t, view), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.5, height: 1.15)),
            ]),
            if (actions.isNotEmpty) Wrap(spacing: 10, runSpacing: 10, children: actions),
          ],
        ),
      );
}

/// Search box with a magnifier.
class SearchBox extends StatelessWidget {
  const SearchBox({super.key, required this.hint, required this.onChanged, this.initial, this.focusNode, this.onSubmitted, this.controller});
  final String hint;
  final ValueChanged<String> onChanged;
  final String? initial;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;
  final TextEditingController? controller;
  @override
  Widget build(BuildContext context) => MzInput(
        controller: controller,
        initial: controller == null ? initial : null,
        hint: hint,
        prefixIcon: 'search',
        onChanged: onChanged,
        focusNode: focusNode,
        onSubmitted: onSubmitted,
      );
}

/// Translated label of a stock move / waste reason.
String reasonLabel(BuildContext context, String r) => trKey(context.t, 'rs_$r');
