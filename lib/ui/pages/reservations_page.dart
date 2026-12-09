import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common.dart';
import '../dialogs/reservation_dialogs.dart';
import '../widgets/bits.dart';

/// Open reservations as cards, soonest first. Each card has one button: Handed over, which takes
/// the payment and makes the invoice. Handed-over orders leave this page (their invoice stays).
class ReservationsPage extends ConsumerStatefulWidget {
  const ReservationsPage({super.key, this.tab, this.q});

  /// Kept for old links; the page always shows open reservations.
  final String? tab;
  final String? q;
  @override
  ConsumerState<ReservationsPage> createState() => _ReservationsPageState();
}

class _ReservationsPageState extends ConsumerState<ReservationsPage> {
  late String q = widget.q ?? '';

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c;
    return PageScaffold(
      view: 'reservations',
      actions: [AoButton(label: t.newRes, icon: 'plus', kind: BtnKind.pri, onTap: () => showReservationEditor(context))],
      children: [
        AsyncBody(ref.watch(reservationsProvider), (List<ResView> all) {
          final open = all.where((r) => r.active).toList();
          final ql = q.trim().toLowerCase();
          final ls = open.where((r) => ql.isEmpty || '${r.cust?.name ?? ''} ${r.r.number} ${r.cust?.phone ?? ''}'.toLowerCase().contains(ql)).toList()
            ..sort((a, b) => a.r.dueAt.compareTo(b.r.dueAt));
          return Gap(
            children: [
              Row(
                children: [
                  Text('${t.openRes} · ${open.length}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t.openResSub,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: c.mut),
                    ),
                  ),
                ],
              ),
              if (open.length > 6 || q.isNotEmpty) SearchBox(hint: t.searchRes, initial: q, onChanged: (v) => setState(() => q = v)),
              if (ls.isEmpty) EmptyState('cal', t.noRes) else AutoGrid(minWidth: 320, gap: 14, children: [for (final r in ls) ResCard(r, key: ValueKey(r.id))]),
            ],
          );
        }),
      ],
    );
  }
}
