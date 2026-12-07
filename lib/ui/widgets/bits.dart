import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/charts.dart';
import '../common.dart';
import '../dialogs/pay_dialog.dart';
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
          child: Row(children: [for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(width: 12), children[i]]]),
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
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(11), border: Border.all(color: c.line2)),
      child: MzIcon(icon, size: 18, color: c.ink2),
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
    return ClTile(onTap: () => showInvoice(context, v.id), children: [
      const ClIcon('receipt'),
      TitleSub(v.inv.number, '${v.cust?.name ?? t.walkin} · ${f.time(v.inv.date)}'),
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Num(f.money(v.inv.totalCents)), const SizedBox(height: 4), PayPill(v.status)]),
    ]);
  }
}

/// Status strip: ready / preparing / overdue out of all active orders.
class ResStats extends StatelessWidget {
  const ResStats(this.res, {super.key});
  final List<ResView> res;
  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c;
    final act = res.where((r) => r.active).toList();
    final a = act.isEmpty ? 1 : act.length;
    Widget cell(String icon, int n, String label, Color fg, Color bar, Color bgL, Color bgD) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(color: c.dark ? bgD : bgL, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.line)),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: c.card, boxShadow: const [BoxShadow(color: Color(0x0F101828), blurRadius: 2, offset: Offset(0, 1))]),
              child: MzIcon(icon, size: 18, color: fg),
            ),
            const SizedBox(width: 14),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Num('$n/${act.length}', size: 20),
              Text(label, style: TextStyle(fontSize: 12.5, color: c.mut)),
            ]),
            const Spacer(),
            MiniBars(on: (n / a * 24).round(), color: bar),
          ]),
        );
    return AutoGrid(minWidth: 260, gap: 14, maxColumns: 3, children: [
      cell('check', act.where((r) => r.r.status == 'ready').length, t.rt_ready, const Color(0xFF12925A), const Color(0xFF2DBE7E), const Color(0xFFEFF8F3), const Color(0xFF132A1F)),
      cell('scale', act.where((r) => r.r.status == 'preparing').length, t.st_preparing, const Color(0xFFD07A08), const Color(0xFFE39A2A), const Color(0xFFFDF5EA), const Color(0xFF2E2414)),
      cell('clock', act.where((r) => r.late).length, t.overdue, const Color(0xFFC4302B), const Color(0xFFE0574F), const Color(0xFFFCEFEE), const Color(0xFF2E1717)),
    ]);
  }
}

/// Reservation card (.rc) with progress steps, lines, money and actions.
class ResCard extends ConsumerWidget {
  const ResCard(this.r, {super.key});
  final ResView r;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final items = {for (final i in ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[]) i.id: i};
    final session = ref.watch(sessionProvider);
    final si = const ['pending', 'preparing', 'ready', 'collected'].indexOf(r.r.status);
    final cancelled = r.r.status == 'cancelled';
    final rem = r.due;
    return Opacity(
      opacity: cancelled ? .7 : 1,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: r.late ? c.red.withValues(alpha: .45) : c.line),
          boxShadow: [
            if (r.late) BoxShadow(color: c.redBg, spreadRadius: 3),
            const BoxShadow(color: Color(0x0A101828), blurRadius: 2, offset: Offset(0, 1)),
          ],
        ),
        child: Gap(gap: 10, children: [
          Row(children: [
            Num(r.r.number, size: 14.5),
            const SizedBox(width: 6),
            ResPill(r),
            const SizedBox(width: 6),
            PayPill(r.payState),
            const Spacer(),
            MzButton(icon: 'more', size: BtnSize.sm, kind: BtnKind.ghost, tooltip: t.more, onTap: () => showReservationMenu(context, ref, r)),
          ]),
          if (!cancelled)
            Row(children: [
              for (var k = 0; k < 4; k++) ...[
                if (k > 0) const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      gradient: k <= si ? const LinearGradient(colors: [Color(0xFF16A36A), Color(0xFF0D774D)]) : null,
                      color: k <= si ? null : (c.dark ? Colors.white.withValues(alpha: .1) : const Color(0x14101828)),
                    ),
                  ),
                ),
              ],
            ]),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Avatar(r.cust?.name ?? '?', size: 32),
              const SizedBox(width: 10),
              Expanded(child: Text(r.cust?.name ?? '—', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16.5))),
            ]),
            const SizedBox(height: 4),
            Wrap(spacing: 14, runSpacing: 4, children: [
              _meta(context, 'clock', relTime(context, f, r.r.dueAt)),
              if ((r.cust?.phone ?? '').isNotEmpty) _meta(context, 'phone', r.cust!.phone, ltr: true),
            ]),
          ]),
          Column(children: [
            for (final l in r.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: f.qty(l.qtyMilli, items[l.itemId]?.item.unit ?? 'kg'), style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: tabular)),
                        TextSpan(text: ' ${items[l.itemId]?.name(ar) ?? '?'}'),
                      ]),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                  Text(f.money(l.totalCents), style: TextStyle(fontSize: 14, color: c.mut, fontFeatures: tabular)),
                ]),
              ),
          ]),
          if (r.r.notes.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(color: c.warnBg, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.warn.withValues(alpha: .18))),
              child: Text(r.r.notes, style: TextStyle(fontSize: 13, color: c.ink)),
            ),
          Money3([(t.total, f.money(r.r.totalCents), false), (t.paid, f.money(r.r.paidCents), false), (t.remaining, f.money(rem), rem > 0)]),
          if (r.active)
            Row(children: [
              Expanded(child: NextStepButton(r, expand: true)),
              if (rem > 0 && (session?.can(Perm.payments) ?? false)) ...[
                const SizedBox(width: 8),
                MzButton(label: t.addPay, icon: 'wallet', size: BtnSize.sm, onTap: () => showPay(context, 'reservation', r.id)),
              ],
              const SizedBox(width: 8),
              MzButton(icon: 'wa', size: BtnSize.sm, kind: BtnKind.wa, tooltip: t.notify, onTap: () => sendWhatsApp(context, ref, r.cust?.phone ?? '', resMessage(ref, context, r))),
            ])
          else if (r.r.invoiceId != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _InvButton(r.r.invoiceId!),
            ),
        ]),
      ),
    );
  }

  Widget _meta(BuildContext context, String icon, String text, {bool ltr = false}) => Row(mainAxisSize: MainAxisSize.min, children: [
        MzIcon(icon, size: 15, color: context.c.mut),
        const SizedBox(width: 5),
        Text(text, textDirection: ltr ? TextDirection.ltr : null, style: TextStyle(fontSize: 13, color: context.c.mut, fontFeatures: tabular)),
      ]);
}

class _InvButton extends ConsumerWidget {
  const _InvButton(this.id);
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(invoiceProvider(id)).valueOrNull;
    return MzButton(label: v?.inv.number ?? '…', icon: 'receipt', size: BtnSize.sm, kind: BtnKind.ghost, onTap: () => showInvoice(context, id));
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
