import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calc.dart';
import '../../core/scale/scale.dart';
import '../../data/repos/sales_repo.dart';
import '../cart_model.dart';
import '../common.dart';
import '../dialogs/invoice_dialog.dart';
import '../dialogs/weigh_dialog.dart';

String _posQ = '';
String _posCat = 'all';

class PosPage extends ConsumerStatefulWidget {
  const PosPage({super.key});
  @override
  ConsumerState<PosPage> createState() => _PosPageState();
}

class _PosPageState extends ConsumerState<PosPage> {
  final _q = TextEditingController(text: _posQ);
  final _qFocus = FocusNode();

  @override
  void dispose() {
    _q.dispose();
    _qFocus.dispose();
    super.dispose();
  }

  List<ItemView> _filter(List<ItemView> all, bool ar) {
    final q = _posQ.trim().toLowerCase();
    return all
        .where((i) => (_posCat == 'all' || i.item.categoryId == _posCat) &&
            (q.isEmpty || '${i.item.nameEn} ${i.item.nameAr} ${i.item.plu ?? ''}'.toLowerCase().contains(q)))
        .toList();
  }

  /// Enter in the search box: a scale label adds straight to the cart, a PLU or a single match opens the keypad.
  Future<void> _submit(String v) async {
    final t = context.t, f = ref.read(fmtProvider), ar = ref.read(settingsProvider).ar;
    final all = ref.read(itemsProvider).valueOrNull ?? const <ItemView>[];
    final code = v.trim();
    final label = ScaleLabel.parse(code);
    if (label != null) {
      final it = all.where((i) => i.item.plu == label.plu).firstOrNull;
      if (it == null) return Toast.show(context, t.noCode('${label.plu}'), bad: true);
      final qty = label.grams ?? qtyForAmount(label.priceCents ?? 0, it.item.priceCents);
      ref.read(cartProvider).put(it.id, qty, it.item.priceCents);
      Toast.show(context, '${t.added}: ${f.qty(qty, it.item.unit)} ${it.name(ar)}');
      _clearSearch();
      return;
    }
    final plu = int.tryParse(code);
    if (plu != null) {
      final it = all.where((i) => i.item.plu == plu).firstOrNull;
      if (it != null) {
        _clearSearch();
        await openWeigh(context, it.id);
        return;
      }
    }
    final ls = _filter(all, ar);
    if (ls.length == 1) {
      _clearSearch();
      await openWeigh(context, ls.first.id);
    } else if (ls.isEmpty && code.isNotEmpty) {
      Toast.show(context, t.noCode(code), bad: true);
    }
  }

  void _clearSearch() => setState(() {
        _posQ = '';
        _q.clear();
      });

  @override
  Widget build(BuildContext context) {
    final t = context.t, s = ref.watch(settingsProvider), ar = s.ar;
    final cats = ref.watch(categoriesProvider).valueOrNull ?? const <ItemCategory>[];
    return PageScaffold(
      view: 'pos',
      actions: [_RateChip()],
      body: LayoutBuilder(builder: (context, k) {
        final wide = k.maxWidth >= 900;
        final left = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SearchBox(
            controller: _q,
            focusNode: _qFocus,
            hint: '${t.search}  ·  ${t.plu}',
            onChanged: (v) => setState(() => _posQ = v),
            onSubmitted: _submit,
          ),
          const SizedBox(height: 14),
          ChipRow(children: [
            MzChip(t.all, on: _posCat == 'all', onTap: () => setState(() => _posCat = 'all')),
            for (final c in cats) MzChip(nm(ar, c.nameEn, c.nameAr), on: _posCat == c.id, onTap: () => setState(() => _posCat = c.id)),
          ]),
          const SizedBox(height: 14),
          AsyncBody(ref.watch(itemsProvider), (List<ItemView> all) {
            final ls = _filter(all, ar);
            if (ls.isEmpty) return EmptyState('search', t.noItems);
            return AutoGrid(minWidth: 168, gap: 12, children: [for (final i in ls) _ItemTile(i)]);
          }),
        ]);
        if (wide) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: SingleChildScrollView(padding: const EdgeInsets.only(bottom: 28), child: left)),
              const SizedBox(width: 18),
              SizedBox(width: 392, child: Padding(padding: const EdgeInsets.only(bottom: 20), child: const CartPanel())),
            ]),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 18, 28, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [left, const SizedBox(height: 18), const CartPanel(scroll: false)]),
        );
      }),
    );
  }
}

/// Today's exchange rate; the owner can change it here.
class _RateChip extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, s = ref.watch(settingsProvider);
    final can = ref.watch(sessionProvider)?.can(Perm.settings) ?? false;
    return MzButton(
      label: t.rateLine(Fmt.group(s.rate)),
      icon: 'cash',
      onTap: can ? () => showRateDialog(context, ref) : null,
    );
  }
}

Future<void> showRateDialog(BuildContext context, WidgetRef ref) {
  final s = ref.read(settingsProvider);
  final ctl = TextEditingController(text: '${s.rate}');
  return showMz(context, (ctx) {
    final t = ctx.t;
    Future<void> save() async {
      final r = parseInt(ctl.text) ?? 0;
      if (r <= 0) return;
      await ref.read(settingsRepoProvider).setAll({'rate': '$r', 'rateDate': dayKey(DateTime.now())});
      if (ctx.mounted) {
        Navigator.pop(ctx);
        Toast.show(context, t.rateUpdated);
      }
    }

    return DialogShell(
      title: t.rateToday,
      body: [Field(t.rate, child: MzInput(controller: ctl, number: true, decimal: false, autofocus: true, suffix: 'LBP', onSubmitted: (_) => save()))],
      actions: [
        MzButton(label: t.cancel, onTap: () => Navigator.pop(ctx)),
        MzButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: save),
      ],
    );
  });
}

class _ItemTile extends ConsumerWidget {
  const _ItemTile(this.i);
  final ItemView i;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final cart = ref.watch(cartProvider);
    final lv = i.level;
    final avail = i.avail - cart.inCart(i.id);
    final frac = (i.avail / ((i.item.lowMilli < 1 ? 1 : i.item.lowMilli) * 3)).clamp(.03, 1.0);
    return Opacity(
      opacity: lv == 'out' ? .55 : 1,
      child: Hover(
        onTap: () => openWeigh(context, i.id),
        builder: (context, h) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transform: Matrix4.translationValues(0, h ? -2 : 0, 0),
          constraints: const BoxConstraints(minHeight: 150),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: h ? c.red.withValues(alpha: .3) : c.line),
            boxShadow: h ? const [BoxShadow(color: Color(0x4D101828), blurRadius: 32, offset: Offset(0, 18), spreadRadius: -16)] : c.shadow,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Swatch(i.letter(ar), tone: i.tone),
            const SizedBox(height: 7),
            Text(i.name(ar), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5, height: 1.3)),
            const SizedBox(height: 7),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: f.money(i.item.priceCents)),
                TextSpan(text: i.item.unit == 'kg' ? t.perKg : t.perPc, style: TextStyle(fontSize: 12.5, color: c.mut, fontWeight: FontWeight.w500)),
              ]),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -.2, fontFeatures: tabular),
            ),
            const SizedBox(height: 7),
            Row(children: [
              LevelDot(lv),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  (lv == 'out' ? t.s_out : '${f.qty(avail < 0 ? 0 : avail, i.item.unit)} ${t.left}') + (i.reserved > 0 ? ' · ${f.qty(i.reserved, i.item.unit)} ${t.resShort}' : ''),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: c.mut),
                ),
              ),
            ]),
            const SizedBox(height: 7),
            Meter(frac.toDouble(), lv),
          ]),
        ),
      ),
    );
  }
}

/// The cart: customer, lines, discount, VAT, totals in USD and LBP, how they pay, and checkout.
class CartPanel extends ConsumerStatefulWidget {
  const CartPanel({super.key, this.scroll = true});
  final bool scroll;
  @override
  ConsumerState<CartPanel> createState() => _CartPanelState();
}

class _CartPanelState extends ConsumerState<CartPanel> {
  final _name = TextEditingController(), _phone = TextEditingController(), _disc = TextEditingController(), _usd = TextEditingController(), _lbp = TextEditingController();
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final c = ref.read(cartProvider);
    _name.text = c.newName;
    _phone.text = c.newPhone;
    _disc.text = c.discount;
    _usd.text = c.usd;
    _lbp.text = c.lbp;
  }

  @override
  void dispose() {
    for (final x in [_name, _phone, _disc, _usd, _lbp]) {
      x.dispose();
    }
    super.dispose();
  }

  CheckoutInput _input(CartModel c, {String? customerId}) {
    final s = ref.read(settingsProvider);
    final usd = parseCents(c.usd) ?? 0, lbp = parseInt(c.lbp) ?? 0;
    return CheckoutInput(
      lines: c.lines,
      customerId: customerId ?? (c.customer.isEmpty || c.customer == 'new' ? null : c.customer),
      discountCents: parseCents(c.discount) ?? 0,
      vat: s.vat,
      method: c.method,
      tender: PayIn(usdCents: usd, lbp: lbp, method: c.method == 'card' ? 'card' : 'cash'),
      exact: c.method == 'cash' && c.usd.trim().isEmpty && c.lbp.trim().isEmpty,
      changeCurrency: c.changeCurrency,
      rate: s.rate,
      userId: currentUserId(ref),
    );
  }

  Future<void> _checkout() async {
    final t = context.t;
    final cart = ref.read(cartProvider);
    if (cart.isEmpty) return;
    final pv = SalesRepo.preview(_input(cart));
    final hasCust = cart.customer.isNotEmpty;
    if (pv.settlement.remaining > 0 && !hasCust) return Toast.show(context, t.tooLittle, bad: true);
    if (cart.customer == 'new' && cart.newName.trim().isEmpty) return Toast.show(context, t.needName, bad: true);
    setState(() => busy = true);
    try {
      String? cid;
      if (cart.customer == 'new') cid = await ref.read(peopleRepoProvider).addCustomer(cart.newName, cart.newPhone);
      final id = await ref.read(salesRepoProvider).checkout(_input(cart, customerId: cid));
      cart.reset();
      for (final x in [_name, _phone, _disc, _usd, _lbp]) {
        x.clear();
      }
      if (mounted) showInvoice(context, id, fresh: true);
    } catch (e) {
      if (mounted) Toast.show(context, '${t.errorT}: $e', bad: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider), ar = s.ar;
    final cart = ref.watch(cartProvider);
    final session = ref.watch(sessionProvider);
    final items = {for (final i in ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[]) i.id: i};
    final custs = ref.watch(customersProvider).valueOrNull ?? const <Customer>[];
    final bal = ref.watch(custBalancesProvider).valueOrNull ?? const <String, int>{};
    final deco = BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.line), boxShadow: c.shadow);

    if (cart.isEmpty) {
      return Container(
        decoration: deco,
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          SectionTitle(t.cart, icon: 'cart'),
          EmptyState('scale', t.emptyCart),
        ]),
      );
    }

    final pv = SalesRepo.preview(_input(cart));
    final tot = pv.totals, st = pv.settlement;
    void upd(void Function(CartModel m) fn) => cart.update(fn);

    final body = Gap(gap: 14, children: [
      Row(children: [
        Expanded(child: SectionTitle('${t.cart} (${cart.lines.length})', icon: 'cart')),
        MzButton(label: t.clear, icon: 'trash', size: BtnSize.sm, kind: BtnKind.ghost, onTap: () => cart.reset()),
      ]),
      Field(
        t.customer,
        child: MzSelect<String>(
          value: cart.customer,
          items: [
            ('', t.walkin),
            for (final x in custs) (x.id, '${x.name}${(bal[x.id] ?? 0) > 0 ? ' — ${t.owes} ${f.money(bal[x.id]!)}' : ''}'),
            ('new', t.newCust),
          ],
          onChanged: (v) => upd((m) => m.customer = v ?? ''),
        ),
      ),
      if (cart.customer == 'new')
        Row(children: [
          Expanded(child: Field(t.name, child: MzInput(controller: _name, onChanged: (v) => cart.newName = v))),
          const SizedBox(width: 10),
          Expanded(child: Field(t.phone, child: MzInput(controller: _phone, dir: TextDirection.ltr, onChanged: (v) => cart.newPhone = v))),
        ]),
      Column(children: [
        for (var ix = 0; ix < cart.lines.length; ix++)
          () {
            final l = cart.lines[ix];
            final i = items[l.itemId];
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.line)),
              child: Row(children: [
                Expanded(
                  child: Hover(
                    onTap: () => openWeigh(context, l.itemId, index: ix),
                    pressScale: 1,
                    builder: (context, h) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(i?.name(ar) ?? '?', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5, decoration: h ? TextDecoration.underline : null)),
                      Text('${f.qty(l.qtyMilli, i?.item.unit ?? 'kg')} × ${f.money(l.priceCents)}', style: TextStyle(color: c.mut, fontSize: 12.5, fontFeatures: tabular)),
                    ]),
                  ),
                ),
                Num(f.money(l.total)),
                const SizedBox(width: 4),
                MzButton(icon: 'x', size: BtnSize.sm, kind: BtnKind.ghost, tooltip: t.remove, onTap: () => cart.removeAt(ix)),
              ]),
            );
          }(),
      ]),
      TotRow(t.subtotal, f.money(tot.subtotal)),
      if (session?.can(Perm.discount) ?? false)
        TotRow(
          t.discount,
          '',
          labelWidget: Row(children: [
            Expanded(child: Text(t.discount, style: TextStyle(color: c.mut, fontSize: 15))),
            SizedBox(width: 120, child: MzInput(controller: _disc, number: true, hint: '0.00', height: 38, textAlign: TextAlign.end, onChanged: (v) => upd((m) => m.discount = v))),
          ]),
        ),
      if (tot.vat > 0) TotRow('${t.vatLine(Fmt.trimNum(s.vat.rateBp * 10))}${s.vat.included ? ' (${t.vatIncl})' : ''}', f.money(tot.vat)),
      TotRow(t.total, f.money(tot.total), big: true),
      if (s.showLbp) Align(alignment: AlignmentDirectional.centerEnd, child: Text(f.lbp(tot.total), style: TextStyle(color: c.mut, fontFeatures: tabular))),
      Seg<String>(
        items: [
          SegItem('cash', t.cash, icon: 'cash'),
          SegItem('card', t.card, icon: 'card'),
          if (session?.can(Perm.credit) ?? false) SegItem('credit', t.credit, icon: 'book'),
        ],
        value: cart.method,
        onChanged: (v) => upd((m) {
          m.method = v;
          m.usd = '';
          m.lbp = '';
          _usd.clear();
          _lbp.clear();
        }),
      ),
      if (cart.method != 'card')
        Row(children: [
          Expanded(
            child: Field(
              '${t.paidUsd} (${s.cur})',
              child: MzInput(
                controller: _usd,
                number: true,
                hint: cart.method == 'credit' ? '0.00' : Fmt.dec(tot.total),
                onChanged: (v) => upd((m) => m.usd = v),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Field(
              t.paidLbp,
              child: MzInput(controller: _lbp, number: true, decimal: false, hint: '0', suffix: f.lbpUnit, onChanged: (v) => upd((m) => m.lbp = v)),
            ),
          ),
        ]),
      if (cart.method != 'card')
        Wrap(spacing: 8, runSpacing: 8, children: [
          MzChip(t.exact, onTap: () => upd((m) {
            m.usd = Fmt.dec(tot.total);
            m.lbp = '';
            _usd.text = m.usd;
            _lbp.clear();
          })),
          MzChip('${t.inLbp} · ${f.lbp(tot.total)}', onTap: () => upd((m) {
            m.usd = '';
            m.lbp = '${centsToLbp(tot.total, s.rate)}';
            _usd.clear();
            _lbp.text = m.lbp;
          })),
        ]),
      _ChangeBox(st: st, cart: cart, onCurrency: (v) => upd((m) => m.changeCurrency = v)),
      MzButton(label: t.checkout, icon: 'check', kind: BtnKind.pri, size: BtnSize.xl, block: true, onTap: busy ? null : _checkout),
    ]);

    return Container(
      decoration: deco,
      child: widget.scroll
          ? ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height - 210),
              child: SingleChildScrollView(padding: const EdgeInsets.all(18), child: body),
            )
          : Padding(padding: const EdgeInsets.all(18), child: body),
    );
  }
}

class _ChangeBox extends ConsumerWidget {
  const _ChangeBox({required this.st, required this.cart, required this.onCurrency});
  final Settlement st;
  final CartModel cart;
  final ValueChanged<String> onCurrency;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider);
    if (st.remaining > 0) {
      return Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Row(children: [Text(t.remaining, style: TextStyle(color: c.mut)), const Spacer(), Num(f.money(st.remaining), size: 20, color: c.warn)]),
        Align(alignment: AlignmentDirectional.centerEnd, child: Text(f.lbp(st.remaining), style: TextStyle(color: c.mut, fontSize: 12.5, fontFeatures: tabular))),
        if (cart.customer.isEmpty) Text(t.needCust, textAlign: TextAlign.end, style: TextStyle(color: c.red, fontSize: 12)),
      ]);
    }
    if (st.changeCents <= 0) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: c.okBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.ok.withValues(alpha: .2))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text(t.change, style: TextStyle(color: c.ink2, fontWeight: FontWeight.w600)),
          const Spacer(),
          Num(cart.changeCurrency == 'USD' ? f.money(st.changeCents) : f.lbpRaw(st.changeLbp), size: 20, color: c.ok),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Text(t.changeIn, style: TextStyle(color: c.mut, fontSize: 13)),
          const Spacer(),
          SizedBox(
            width: 170,
            child: Seg<String>(
              small: true,
              items: const [SegItem('USD', 'USD'), SegItem('LBP', 'LBP')],
              value: cart.changeCurrency,
              onChanged: onCurrency,
            ),
          ),
        ]),
      ]),
    );
  }
}
