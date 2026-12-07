import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common.dart';
import '../dialogs/invoice_dialog.dart';
import '../dialogs/weigh_dialog.dart';

/// Ctrl+K quick search: pages, items, customers, invoices and reservations.
void openCommandPalette(BuildContext context) {
  showMz(context, (ctx) => const _Palette(), top: true);
}

class _Hit {
  _Hit(this.icon, this.title, this.sub, this.go);
  final Widget icon;
  final String title, sub;
  final void Function(BuildContext ctx) go;
}

class _Palette extends ConsumerStatefulWidget {
  const _Palette();
  @override
  ConsumerState<_Palette> createState() => _PaletteState();
}

class _PaletteState extends ConsumerState<_Palette> {
  String q = '';
  List<InvoiceView> _invs = const [];

  @override
  void initState() {
    super.initState();
    ref.read(salesRepoProvider).invoices(limit: 400).then((v) {
      if (mounted) setState(() => _invs = v);
    });
  }

  List<(String, List<_Hit>)> _groups(BuildContext context) {
    final t = context.t, f = ref.read(fmtProvider), ar = ref.read(settingsProvider).ar;
    final s = ref.read(sessionProvider);
    final query = q.trim().toLowerCase();
    bool has(String x) => x.toLowerCase().contains(query);
    void close(BuildContext c) => Navigator.of(c).pop();
    final pages = [
      for (final v in pageOrder)
        if ((s?.canPage(v) ?? false) && (query.isEmpty || has(trKey(t, v))))
          _Hit(OutlineIcon(pageIcons[v]!, size: 34), trKey(t, v), trKey(t, 'sub_$v'), (c) {
            close(c);
            goPage(context, v);
          }),
    ];
    if (query.isEmpty) return [(t.pagesG, pages)];
    final items = ref.read(itemsProvider).valueOrNull ?? const <ItemView>[];
    final custs = ref.read(customersProvider).valueOrNull ?? const <Customer>[];
    final bal = ref.read(custBalancesProvider).valueOrNull ?? const <String, int>{};
    final res = ref.read(reservationsProvider).valueOrNull ?? const <ResView>[];
    return [
      (t.pagesG, pages.take(4).toList()),
      (
        t.items,
        [
          if (s?.can(Perm.sell) ?? false)
            for (final i in items.where((i) => has('${i.item.nameEn} ${i.item.nameAr}')).take(5))
              _Hit(Swatch(i.letter(ar), tone: i.tone, size: 34), i.name(ar), '${f.money(i.item.priceCents)}${i.item.unit == 'kg' ? t.perKg : t.perPc}', (c) {
                close(c);
                goPage(context, 'pos');
                Future.delayed(const Duration(milliseconds: 120), () {
                  if (context.mounted) openWeigh(context, i.id);
                });
              }),
        ]
      ),
      (
        t.customers,
        [
          for (final cu in custs.where((c) => has('${c.name} ${c.phone}')).take(5))
            _Hit(Avatar(cu.name, size: 34), cu.name, '${cu.phone}${(bal[cu.id] ?? 0) > 0 ? ' · ${t.owes} ${f.money(bal[cu.id]!)}' : ''}', (c) {
              close(c);
              goPage(context, 'accounts', {'stmt': cu.id});
            }),
        ]
      ),
      (
        t.invoices,
        [
          for (final v in _invs.where((v) => has('${v.inv.number} ${v.cust?.name ?? t.walkin}')).take(5))
            _Hit(const OutlineIcon('receipt', size: 34), '${v.inv.number} · ${f.money(v.inv.totalCents)}', '${v.cust?.name ?? t.walkin} · ${f.date(v.inv.date)} · ${trKey(t, v.status)}', (c) {
              close(c);
              showInvoice(context, v.id);
            }),
        ]
      ),
      (
        t.reservations,
        [
          for (final r in res.where((r) => has('${r.r.number} ${r.cust?.name ?? ''}')).take(5))
            _Hit(const OutlineIcon('cal', size: 34), '${r.r.number} · ${r.cust?.name ?? ''}', '${relTime(context, f, r.r.dueAt)} · ${trKey(t, 'st_${r.r.status}')}', (c) {
              close(c);
              goPage(context, 'reservations', {'tab': 'all', 'q': r.r.number});
            }),
        ]
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, t = context.t;
    final groups = _groups(context).where((g) => g.$2.isNotEmpty).toList();
    final first = groups.isEmpty ? null : groups.first.$2.first;
    return Material(
      type: MaterialType.transparency,
      child: Container(
        constraints: BoxConstraints(maxWidth: 620, maxHeight: MediaQuery.sizeOf(context).height * .75),
        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.line2), boxShadow: c.shadowDialog),
        clipBehavior: Clip.antiAlias,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
            child: Row(children: [
              MzIcon('search', color: c.mut),
              const SizedBox(width: 10),
              Expanded(
                child: CallbackShortcuts(
                  bindings: {const SingleActivator(LogicalKeyboardKey.enter): () => first?.go(context)},
                  child: TextField(
                    autofocus: true,
                    onChanged: (v) => setState(() => q = v),
                    style: TextStyle(fontSize: 16, color: c.ink),
                    decoration: InputDecoration.collapsed(hintText: t.searchAll, hintStyle: TextStyle(color: c.mut)),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(border: Border.all(color: c.line2), borderRadius: BorderRadius.circular(6)),
                child: Text('Esc', style: TextStyle(fontSize: 11, color: c.mut)),
              ),
            ]),
          ),
          Flexible(
            child: groups.isEmpty
                ? EmptyState('search', t.noMatch)
                : ListView(shrinkWrap: true, padding: const EdgeInsets.all(8), children: [
                    for (final g in groups) ...[
                      Padding(padding: const EdgeInsets.fromLTRB(10, 10, 10, 4), child: Text(g.$1, style: TextStyle(fontSize: 12, color: c.mut, fontWeight: FontWeight.w600))),
                      for (final h in g.$2)
                        Hover(
                          onTap: () => h.go(context),
                          pressScale: 1,
                          builder: (context, hv) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                            decoration: BoxDecoration(color: hv ? c.card2 : null, borderRadius: BorderRadius.circular(12)),
                            child: Row(children: [
                              h.icon,
                              const SizedBox(width: 12),
                              TitleSub(h.title, h.sub),
                              MzIcon('arrow', size: 18, color: c.mut, flip: true),
                            ]),
                          ),
                        ),
                    ],
                  ]),
          ),
        ]),
      ),
    );
  }
}
