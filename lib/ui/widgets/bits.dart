import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common.dart';
import '../dialogs/reservation_dialogs.dart';
import '../dialogs/invoice_dialog.dart';

/// Rounded grey tile used in dashboard lists (.cl).
class ClTile extends StatelessWidget {
  const ClTile({super.key, required this.children, this.onTap});
  final List<Widget> children;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget box(bool h) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: h ? c.card : c.card2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: h ? c.line2 : c.line),
      ),
      child: Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(width: 12), children[i]],
        ],
      ),
    );
    if (onTap == null) return box(false);
    return Hover(onTap: onTap, pressScale: 1, builder: (context, h) => box(h));
  }
}

/// Small rounded-square icon (.clic).
class ClIcon extends StatelessWidget {
  const ClIcon(this.icon, {super.key});
  final String icon;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: c.line2),
      ),
      child: AoIcon(icon, size: 18, color: c.ink2),
    );
  }
}

/// Invoice row for the dashboard and quick lists.
class InvoiceTile extends ConsumerWidget {
  const InvoiceTile(this.v, {super.key});
  final InvoiceView v;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(fmtProvider), t = context.t;
    return ClTile(
      onTap: () => showInvoice(context, v.id),
      children: [
        const ClIcon('receipt'),
        TitleSub(v.inv.number, '${v.cust?.name ?? t.walkin} · ${f.time(v.inv.date)}'),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Num(f.money(v.inv.totalCents)), const SizedBox(height: 4), PayPill(v.status)]),
      ],
    );
  }
}

/// Reservation card: who, when, what, money, and one "Handed over" button.
class ResCard extends ConsumerWidget {
  const ResCard(this.r, {super.key});
  final ResView r;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final items = {for (final i in ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[]) i.id: i};
    final rem = r.due;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: r.late ? c.red.withValues(alpha: .45) : c.line),
      ),
      child: Gap(
        gap: 12,
        children: [
          Row(
            children: [
              Avatar(r.cust?.name ?? '?', size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.cust?.name ?? '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    Row(
                      children: [
                        AoIcon('clock', size: 14, color: r.late ? c.red : c.mut),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            relTime(context, f, r.r.dueAt),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: r.late ? c.red : c.mut, fontWeight: r.late ? FontWeight.w600 : null, fontFeatures: tabular),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          r.r.number,
                          style: TextStyle(fontSize: 12, color: c.mut, fontFeatures: tabular),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              AoButton(icon: 'more', size: BtnSize.sm, kind: BtnKind.ghost, tooltip: t.more, onTap: () => showReservationMenu(context, ref, r)),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                for (final l in r.lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: f.qty(l.qtyMilli, items[l.itemId]?.item.unit ?? 'kg'),
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular),
                                ),
                                TextSpan(text: ' ${items[l.itemId]?.name(ar) ?? '?'}'),
                              ],
                            ),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        Text(
                          f.money(l.totalCents),
                          style: TextStyle(fontSize: 13.5, color: c.mut, fontFeatures: tabular),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (r.r.notes.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(color: c.warnBg, borderRadius: BorderRadius.circular(10)),
              child: Text(r.r.notes, style: TextStyle(fontSize: 13, color: c.ink)),
            ),
          Money3([(t.total, f.money(r.r.totalCents), false), (t.paid, f.money(r.r.paidCents), false), (t.remaining, f.money(rem), rem > 0)]),
          if (r.active)
            AoButton(label: t.handedOver, icon: 'check', kind: BtnKind.pri, block: true, onTap: () => showHandover(context, r.id))
          else if (r.r.invoiceId != null)
            Align(alignment: AlignmentDirectional.centerStart, child: _InvButton(r.r.invoiceId!)),
        ],
      ),
    );
  }
}

class _InvButton extends ConsumerWidget {
  const _InvButton(this.id);
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(invoiceProvider(id)).valueOrNull;
    return AoButton(label: v?.inv.number ?? '…', icon: 'receipt', size: BtnSize.sm, kind: BtnKind.ghost, onTap: () => showInvoice(context, id));
  }
}

/// Short axis label for money: $1.2k
String axisMoney(String cur, int cents) {
  final v = cents / 100;
  if (v >= 1000) {
    final k = v / 1000;
    return '$cur${k == k.roundToDouble() ? k.toStringAsFixed(0) : k.toStringAsFixed(1)}k';
  }
  return '$cur${v.round()}';
}
