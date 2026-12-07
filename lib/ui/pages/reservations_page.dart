import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common.dart';
import '../dialogs/reservation_dialogs.dart';
import '../widgets/bits.dart';

const _tabs = ['active', 'today', 'ready', 'collected', 'cancelled', 'all'];

bool _inTab(String tab, ResView r) => switch (tab) {
      'active' => r.active,
      'today' => dayKey(r.r.dueAt) == dayKey(DateTime.now()) && r.r.status != 'cancelled',
      'ready' => r.r.status == 'ready',
      'collected' => r.r.status == 'collected',
      'cancelled' => r.r.status == 'cancelled',
      _ => true,
    };

class ReservationsPage extends ConsumerStatefulWidget {
  const ReservationsPage({super.key, this.tab, this.q});
  final String? tab, q;
  @override
  ConsumerState<ReservationsPage> createState() => _ReservationsPageState();
}

class _ReservationsPageState extends ConsumerState<ReservationsPage> {
  late String tab = _tabs.contains(widget.tab) ? widget.tab! : 'active';
  late String q = widget.q ?? '';

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final items = {for (final i in ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[]) i.id: i};
    return PageScaffold(
      view: 'reservations',
      actions: [MzButton(label: t.newRes, icon: 'plus', kind: BtnKind.pri, onTap: () => showReservationEditor(context))],
      children: [
        AsyncBody(ref.watch(reservationsProvider), (List<ResView> all) {
          // Prep list: what to cut for new and in-progress orders due by tomorrow.
          final lim = dayKey(DateTime.now().add(const Duration(days: 1)));
          final prep = <String, (int, int)>{};
          for (final r in all.where((r) => (r.r.status == 'pending' || r.r.status == 'preparing') && dayKey(r.r.dueAt).compareTo(lim) <= 0)) {
            for (final l in r.lines) {
              final x = prep[l.itemId] ?? (0, 0);
              prep[l.itemId] = (x.$1 + l.qtyMilli, x.$2 + 1);
            }
          }
          final prepList = prep.entries.toList()..sort((a, b) => b.value.$1.compareTo(a.value.$1));

          final ql = q.trim().toLowerCase();
          final ls = all.where((r) => _inTab(tab, r)).where((r) => ql.isEmpty || '${r.cust?.name ?? ''} ${r.r.number} ${r.cust?.phone ?? ''}'.toLowerCase().contains(ql)).toList()
            ..sort((a, b) => (tab == 'collected' || tab == 'all') ? b.r.dueAt.compareTo(a.r.dueAt) : a.r.dueAt.compareTo(b.r.dueAt));

          return Gap(children: [
            ChipRow(children: [
              for (final k in _tabs) MzChip(trKey(t, 'rt_$k'), on: tab == k, count: all.where((r) => _inTab(k, r)).length, onTap: () => setState(() => tab = k)),
            ]),
            ResStats(all),
            if (prepList.isNotEmpty)
              MzCard(children: [
                CardHead(t.prepTitle, icon: 'scale', trailing: Mut(t.prepSub)),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final p in prepList)
                    Container(
                      constraints: const BoxConstraints(minWidth: 132),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line), boxShadow: c.shadow),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Num(f.qty(p.value.$1, items[p.key]?.item.unit ?? 'kg'), size: 20),
                        Text(items[p.key]?.name(ar) ?? '?', style: const TextStyle(fontSize: 14)),
                        Mut(t.ordersN('${p.value.$2}'), size: 12.5),
                      ]),
                    ),
                ]),
              ]),
            SearchBox(hint: t.searchRes, initial: q, onChanged: (v) => setState(() => q = v)),
            if (tab == 'active') _board(context, ls) else if (ls.isEmpty) EmptyState('cal', t.noRes) else AutoGrid(minWidth: 330, gap: 14, children: [for (final r in ls) ResCard(r, key: ValueKey(r.id))]),
          ]);
        }),
      ],
    );
  }

  Widget _board(BuildContext context, List<ResView> ls) {
    final t = context.t, c = context.c;
    Widget col(String s, String icon) {
      final rs = ls.where((r) => r.r.status == s).toList();
      return Container(
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(minHeight: 160),
        decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.line)),
        child: Gap(gap: 12, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 2),
            child: Row(children: [
              MzIcon(icon, size: 17, color: c.ink),
              const SizedBox(width: 8),
              Text(trKey(t, 'st_$s'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const Spacer(),
              Container(
                constraints: const BoxConstraints(minWidth: 22),
                height: 22,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.inkBtn, borderRadius: BorderRadius.circular(99)),
                child: Text('${rs.length}', style: TextStyle(color: c.onInkBtn, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
          if (rs.isEmpty) EmptyState('cal', t.noRes) else for (final r in rs) ResCard(r, key: ValueKey(r.id)),
        ]),
      );
    }

    return LayoutBuilder(builder: (context, k) {
      final cols = [col('pending', 'cal'), col('preparing', 'scale'), col('ready', 'check')];
      if (k.maxWidth >= 1000) {
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < 3; i++) ...[if (i > 0) const SizedBox(width: 16), Expanded(child: cols[i])],
        ]);
      }
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < 3; i++) ...[if (i > 0) const SizedBox(width: 16), SizedBox(width: 360, child: cols[i])],
        ]),
      );
    });
  }
}
