import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
        // The cart sits beside the items at full height.
        if (wide) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(28, 18, 28, 20),
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: SingleChildScrollView(padding: const EdgeInsets.only(bottom: 8), child: left)),
              const SizedBox(width: 18),
              const SizedBox(width: 392, child: CartPanel()),
            ]),
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 18, 28, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [left, const SizedBox(height: 18), const CartPanel(fill: false)]),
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
    return Opacity(
      opacity: i.level == 'out' ? .55 : 1,
      child: Hover(
        onTap: () => openWeigh(context, i.id),
        builder: (context, h) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          transform: Matrix4.translationValues(0, h ? -2 : 0, 0),
          constraints: const BoxConstraints(minHeight: 128),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: h ? c.red.withValues(alpha: .3) : c.line),
            boxShadow: h ? const [BoxShadow(color: Color(0x4D101828), blurRadius: 32, offset: Offset(0, 18), spreadRadius: -16)] : c.shadow,
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Swatch(i.letter(ar), tone: i.tone),
            const SizedBox(height: 8),
            Text(i.name(ar), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5, height: 1.3)),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: f.money(i.item.priceCents)),
                TextSpan(text: i.item.unit == 'kg' ? t.perKg : t.perPc, style: TextStyle(fontSize: 12.5, color: c.mut, fontWeight: FontWeight.w500)),
              ]),
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -.2, fontFeatures: tabular),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The cart: lines, discount, VAT, totals in USD and LBP, cash or debt, and the two finish buttons.
/// With [fill] it takes the full height beside the items: the totals and buttons stay fixed at the
/// bottom and only a long list of lines scrolls.
class CartPanel extends ConsumerStatefulWidget {
  const CartPanel({super.key, this.fill = true});
  final bool fill;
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
    if (c.method != 'cash' && c.method != 'credit') c.method = 'cash';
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

  bool get _debt => ref.read(cartProvider).method == 'credit';

  CheckoutInput _input(CartModel c, {String? customerId}) {
    final s = ref.read(settingsProvider);
    final debt = c.method == 'credit';
    return CheckoutInput(
      lines: c.lines,
      // Cash sales are walk-in; a customer is only needed to put a balance on their account.
      customerId: debt ? (customerId ?? (c.customer.isEmpty || c.customer == 'new' ? null : c.customer)) : null,
      discountCents: parseCents(c.discount) ?? 0,
      vat: s.vat,
      method: debt ? 'credit' : 'cash',
      tender: PayIn(usdCents: parseCents(c.usd) ?? 0, lbp: parseInt(c.lbp) ?? 0),
      exact: !debt && c.usd.trim().isEmpty && c.lbp.trim().isEmpty,
      changeCurrency: c.changeCurrency,
      rate: s.rate,
      userId: currentUserId(ref),
    );
  }

  Future<void> _checkout({required bool print}) async {
    final t = context.t;
    final cart = ref.read(cartProvider);
    if (cart.isEmpty || busy) return;
    final pv = SalesRepo.preview(_input(cart));
    if (pv.settlement.remaining > 0 && !_debt) return Toast.show(context, t.tooLittle, bad: true);
    if (_debt && cart.customer.isEmpty) return Toast.show(context, t.needCust, bad: true);
    if (_debt && cart.customer == 'new' && cart.newName.trim().isEmpty) return Toast.show(context, t.needName, bad: true);
    setState(() => busy = true);
    try {
      String? cid;
      if (_debt && cart.customer == 'new') cid = await ref.read(peopleRepoProvider).addCustomer(cart.newName, cart.newPhone);
      final id = await ref.read(salesRepoProvider).checkout(_input(cart, customerId: cid));
      final number = (await ref.read(salesRepoProvider).invoice(id))?.inv.number ?? '';
      cart.reset();
      for (final x in [_name, _phone, _disc, _usd, _lbp]) {
        x.clear();
      }
      if (!mounted) return;
      Toast.show(context, t.saleSaved(number));
      if (print) {
        final err = await printReceipt(ref, t, id);
        if (mounted) Toast.show(context, err == null ? '${t.saleSaved(number)} · ${t.printNote}' : t.printFail(err), bad: err != null);
      }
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
    final canDebt = session?.can(Perm.credit) ?? false;
    final items = {for (final i in ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[]) i.id: i};
    final deco = BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.line), boxShadow: c.shadow);
    void upd(void Function(CartModel m) fn) => cart.update(fn);

    final head = Row(children: [
      Expanded(child: SectionTitle(cart.isEmpty ? t.cart : '${t.cart} (${cart.lines.length})', icon: 'cart')),
      if (!cart.isEmpty) MzButton(label: t.clear, icon: 'trash', size: BtnSize.sm, kind: BtnKind.ghost, onTap: () => cart.reset()),
    ]);

    if (cart.isEmpty) {
      return Container(
        decoration: deco,
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: widget.fill ? MainAxisSize.max : MainAxisSize.min, children: [
          head,
          if (widget.fill) Expanded(child: Center(child: EmptyState('scale', t.emptyCart))) else EmptyState('scale', t.emptyCart),
        ]),
      );
    }

    final pv = SalesRepo.preview(_input(cart));
    final tot = pv.totals, st = pv.settlement;
    final debt = cart.method == 'credit';

    final lines = [
      for (var ix = 0; ix < cart.lines.length; ix++)
        () {
          final l = cart.lines[ix];
          final i = items[l.itemId];
          return Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
            decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.line)),
            child: Row(children: [
              Expanded(
                child: Hover(
                  onTap: () => openWeigh(context, l.itemId, index: ix),
                  pressScale: 1,
                  builder: (context, h) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(i?.name(ar) ?? '?', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, decoration: h ? TextDecoration.underline : null)),
                    Text('${f.qty(l.qtyMilli, i?.item.unit ?? 'kg')} × ${f.money(l.priceCents)}', style: TextStyle(color: c.mut, fontSize: 12, fontFeatures: tabular)),
                  ]),
                ),
              ),
              Num(f.money(l.total), size: 14),
              MzButton(icon: 'x', size: BtnSize.sm, kind: BtnKind.ghost, tooltip: t.remove, onTap: () => cart.removeAt(ix)),
            ]),
          );
        }(),
    ];

    // Totals, payment and the two finish buttons: always visible.
    final bottom = Gap(gap: 8, children: [
      Container(height: 1, color: c.line),
      // Subtotal and the discount box share one row.
      Row(children: [
        Text(t.subtotal, style: TextStyle(color: c.mut, fontSize: 14)),
        const SizedBox(width: 8),
        Num(f.money(tot.subtotal), size: 14, weight: FontWeight.w500),
        const Spacer(),
        if (session?.can(Perm.discount) ?? false) ...[
          Text(t.discount, style: TextStyle(color: c.mut, fontSize: 14)),
          const SizedBox(width: 8),
          SizedBox(width: 92, child: MzInput(controller: _disc, number: true, hint: '0.00', height: 32, fontSize: 14, textAlign: TextAlign.end, onChanged: (v) => upd((m) => m.discount = v))),
        ],
      ]),
      if (tot.vat > 0)
        Row(children: [
          Expanded(child: Text('${t.vatLine(Fmt.trimNum(s.vat.rateBp * 10))}${s.vat.included ? ' · ${t.vatIncl}' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.mut, fontSize: 14))),
          Num(f.money(tot.vat), size: 14, weight: FontWeight.w500),
        ]),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(child: Text(t.total, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.4))),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Num(f.money(tot.total), size: 24, weight: FontWeight.w800),
          if (s.showLbp) Text(f.lbp(tot.total), style: TextStyle(color: c.mut, fontSize: 12.5, fontFeatures: tabular)),
        ]),
      ]),
      // Cash or debt. On debt, the customer who owes sits on the same row.
      if (canDebt)
        Row(children: [
          Flexible(
            flex: debt ? 0 : 1,
            child: SizedBox(
              width: debt ? 176 : double.infinity,
              child: Seg<String>(
              small: true,
              items: [SegItem('cash', t.cash, icon: 'cash'), SegItem('credit', t.debt, icon: 'book')],
              value: debt ? 'credit' : 'cash',
              onChanged: (v) => upd((m) {
                m.method = v;
                m.usd = '';
                m.lbp = '';
                _usd.clear();
                _lbp.clear();
              }),
              ),
            ),
          ),
          if (debt) ...[
            const SizedBox(width: 8),
            Expanded(
              child: MzSelect<String>(
                value: cart.customer.isEmpty ? null : cart.customer,
                hint: t.chooseCust,
                items: [
                  for (final x in ref.watch(customersProvider).valueOrNull ?? const <Customer>[]) (x.id, x.name),
                  ('new', t.newCust),
                ],
                onChanged: (v) => upd((m) => m.customer = v ?? ''),
              ),
            ),
          ],
        ]),
      if (debt && cart.customer == 'new')
        Row(children: [
          Expanded(child: MzInput(controller: _name, hint: t.name, height: 38, fontSize: 14, onChanged: (v) => cart.newName = v)),
          const SizedBox(width: 8),
          Expanded(child: MzInput(controller: _phone, hint: t.phone, height: 38, fontSize: 14, dir: TextDirection.ltr, onChanged: (v) => cart.newPhone = v)),
        ]),
      Row(children: [
        Expanded(
          child: MzInput(
            controller: _usd,
            number: true,
            height: 40,
            fontSize: 15,
            hint: debt ? '${t.paidNow} 0.00' : Fmt.dec(tot.total),
            suffix: s.cur,
            onChanged: (v) => upd((m) => m.usd = v),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: MzInput(controller: _lbp, number: true, decimal: false, height: 40, fontSize: 15, hint: '0', suffix: f.lbpUnit, onChanged: (v) => upd((m) => m.lbp = v))),
      ]),
      _ChangeBox(st: st, cart: cart, debt: debt, onCurrency: (v) => upd((m) => m.changeCurrency = v)),
      Row(children: [
        Expanded(child: MzButton(label: t.checkout, icon: 'check', kind: BtnKind.ok, size: BtnSize.xl, block: true, onTap: busy ? null : () => _checkout(print: false))),
        const SizedBox(width: 8),
        Expanded(child: MzButton(label: t.checkoutPrint, icon: 'print', kind: BtnKind.pri, size: BtnSize.xl, block: true, onTap: busy ? null : () => _checkout(print: true))),
      ]),
    ]);

    return Container(
      decoration: deco,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: LayoutBuilder(
        builder: (context, k) {
          if (!widget.fill) {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [head, const SizedBox(height: 8), ...lines, bottom]);
          }
          // Totals and buttons pinned at the bottom, lines in the space left. Only if even the
          // totals do not fit (a very short window) does the cart scroll.
          return SingleChildScrollView(
            child: _CartColumn(
              height: k.maxHeight,
              children: [
                Padding(padding: const EdgeInsets.only(bottom: 8), child: head),
                ListView(padding: EdgeInsets.zero, children: lines),
                bottom,
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Lays out [head], [lines] and [bottom] top to bottom in [height]: head and bottom at their own
/// height, the lines in what is left (at least [minLines]). It is taller than [height] only when
/// head + bottom + minLines do not fit, so the scroll view around it scrolls only then.
class _CartColumn extends MultiChildRenderObjectWidget {
  const _CartColumn({required this.height, required super.children}) : assert(children.length == 3);
  final double height;
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderCartColumn(height);
  @override
  void updateRenderObject(BuildContext context, _RenderCartColumn renderObject) => renderObject.height = height;
}

class _CartParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderCartColumn extends RenderBox with ContainerRenderObjectMixin<RenderBox, _CartParentData>, RenderBoxContainerDefaultsMixin<RenderBox, _CartParentData> {
  _RenderCartColumn(this._height);
  static const minLines = 56.0;
  double _height;
  set height(double v) {
    if (v == _height) return;
    _height = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _CartParentData) child.parentData = _CartParentData();
  }

  @override
  void performLayout() {
    final w = constraints.maxWidth;
    final head = firstChild!, lines = childAfter(head)!, bottom = childAfter(lines)!;
    final loose = BoxConstraints.tightFor(width: w);
    head.layout(loose, parentUsesSize: true);
    bottom.layout(loose, parentUsesSize: true);
    final lh = math.max(minLines, _height - head.size.height - bottom.size.height);
    lines.layout(BoxConstraints.tightFor(width: w, height: lh));
    (head.parentData! as _CartParentData).offset = Offset.zero;
    (lines.parentData! as _CartParentData).offset = Offset(0, head.size.height);
    (bottom.parentData! as _CartParentData).offset = Offset(0, head.size.height + lh);
    size = constraints.constrain(Size(w, head.size.height + lh + bottom.size.height));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => defaultHitTestChildren(result, position: position);
}

/// What is left to pay, or the change to give back (in USD or LBP).
class _ChangeBox extends ConsumerWidget {
  const _ChangeBox({required this.st, required this.cart, required this.debt, required this.onCurrency});
  final Settlement st;
  final CartModel cart;
  final bool debt;
  final ValueChanged<String> onCurrency;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider);
    if (st.remaining > 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: debt ? c.warnBg : c.redBg, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Expanded(
            child: Text(
              debt ? t.leaveDebt(f.money(st.remaining)) : t.tooLittle,
              maxLines: debt ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: debt ? c.warn : c.red, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Num(f.money(st.remaining), size: 17, color: debt ? c.warn : c.red),
        ]),
      );
    }
    if (st.changeCents <= 0) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(color: c.okBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.ok.withValues(alpha: .2))),
      child: Row(children: [
        Text(t.change, style: TextStyle(color: c.ink2, fontWeight: FontWeight.w600, fontSize: 13.5)),
        const SizedBox(width: 8),
        Expanded(child: Num(cart.changeCurrency == 'USD' ? f.money(st.changeCents) : f.lbpRaw(st.changeLbp), size: 18, color: c.ok)),
        SizedBox(
          width: 130,
          child: Seg<String>(small: true, items: const [SegItem('USD', 'USD'), SegItem('LBP', 'LBP')], value: cart.changeCurrency, onChanged: onCurrency),
        ),
      ]),
    );
  }
}
