import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calc.dart';
import '../cart_model.dart';
import '../common.dart';

/// The weighing keypad: type the weight (or the money amount) like a scale display.
/// [index] edits an existing cart line.
Future<void> openWeigh(BuildContext context, String itemId, {int? index}) => showMz(context, (ctx) => _Weigh(itemId: itemId, index: index));

class _Weigh extends ConsumerStatefulWidget {
  const _Weigh({required this.itemId, this.index});
  final String itemId;
  final int? index;
  @override
  ConsumerState<_Weigh> createState() => _WeighState();
}

class _WeighState extends ConsumerState<_Weigh> {
  late String mode; // w (weight), a (amount), q (pieces)
  String buf = '';
  final _focus = FocusNode();

  ItemView? get item => (ref.read(itemsProvider).valueOrNull ?? const <ItemView>[]).where((i) => i.id == widget.itemId).firstOrNull;

  @override
  void initState() {
    super.initState();
    final i = item;
    mode = i?.item.unit == 'pc' ? 'q' : 'w';
    if (widget.index != null) {
      final l = ref.read(cartProvider).lines[widget.index!];
      buf = Fmt.trimNum(l.qtyMilli);
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  (int qty, int amt) _vals(ItemView i) {
    final n = double.tryParse(buf) ?? 0;
    if (mode == 'a') {
      final cents = (n * 100).round();
      return (qtyForAmount(cents, i.item.priceCents), cents);
    }
    final q = (n * 1000).round();
    return (q, lineTotal(q, i.item.priceCents));
  }

  void key(String k) {
    setState(() {
      if (k == '⌫') {
        if (buf.isNotEmpty) buf = buf.substring(0, buf.length - 1);
      } else if (k == 'C') {
        buf = '';
      } else if (k == '.') {
        if (!buf.contains('.') && mode != 'q') buf = '${buf.isEmpty ? '0' : buf}.';
      } else if (buf.replaceAll('.', '').length < 6) {
        buf = (buf == '0' ? '' : buf) + k;
      }
    });
  }

  void add() {
    final i = item;
    if (i == null) return;
    final t = context.t, f = ref.read(fmtProvider), ar = ref.read(settingsProvider).ar;
    final (qty, _) = _vals(i);
    if (qty <= 0) {
      Toast.show(context, t.enterQty, bad: true);
      return;
    }
    final cart = ref.read(cartProvider);
    final av = i.avail - cart.inCart(i.id, skip: widget.index);
    cart.put(i.id, qty, i.item.priceCents, index: widget.index);
    Navigator.pop(context);
    if (qty > av && i.reserved > 0) {
      Toast.show(context, t.exceeds(f.qty(i.reserved, i.item.unit)), bad: true);
    } else {
      Toast.show(context, '${t.added}: ${f.qty(qty, i.item.unit)} ${i.name(ar)}');
    }
  }

  KeyEventResult _onKey(FocusNode n, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final ch = e.character;
    if (ch != null && RegExp(r'^[0-9]$').hasMatch(ch)) {
      key(ch);
    } else if (ch == '.' || ch == ',') {
      key('.');
    } else if (e.logicalKey == LogicalKeyboardKey.backspace) {
      key('⌫');
    } else if (e.logicalKey == LogicalKeyboardKey.delete) {
      key('C');
    } else if (e.logicalKey == LogicalKeyboardKey.enter || e.logicalKey == LogicalKeyboardKey.numpadEnter) {
      add();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final i = ref.watch(itemsProvider).valueOrNull?.where((x) => x.id == widget.itemId).firstOrNull;
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider);
    if (i == null) return const SizedBox.shrink();
    final ar = s.ar;
    final cart = ref.watch(cartProvider);
    final av = i.avail - cart.inCart(i.id, skip: widget.index);
    final pc = i.item.unit == 'pc';
    final quick = pc
        ? [1, 2, 3, 5, 10, 12].map((x) => x * 1000).toList()
        : mode == 'w'
        ? [250, 500, 750, 1000, 1500, 2000, 3000, 5000]
        : [500, 1000, 1500, 2000, 3000, 5000];
    final (qty, amt) = _vals(i);
    const amber = Color(0xFFFFC766);
    final h = MediaQuery.sizeOf(context).height;
    // Laptop screens: a slimmer display and body padding leave more room for the keys.
    final short = h < 820;
    // Very short windows: the keypad goes beside the display, so nothing needs scrolling.
    final side = h < 680;
    final info = Row(
      children: [
        Num(f.money(i.item.priceCents)),
        Mut(pc ? t.perPc : t.perKg, size: 14.5),
        const Spacer(),
        Mut('${t.avail}: ', size: 14.5),
        Num(f.qty(av < 0 ? 0 : av, i.item.unit), color: av <= 0 ? c.red : null),
        if (i.reserved > 0) ...[Mut(' · ${t.reserved} ', size: 14.5), Num(f.qty(i.reserved, i.item.unit))],
      ],
    );
    final seg = pc
        ? null
        : Seg<String>(
            items: [
              SegItem('w', t.byWeight, icon: 'scale'),
              SegItem('a', t.byAmount, icon: 'cash'),
            ],
            value: mode,
            onChanged: (m) => setState(() {
              mode = m;
              buf = '';
            }),
          );
    final display = Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 22, vertical: short ? 10 : 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: .08)),
          gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF22171A), Color(0xFF120B0D)]),
          boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 30, offset: Offset(0, 14), spreadRadius: -16)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  if (mode == 'a')
                    TextSpan(
                      text: '${s.cur} ',
                      style: const TextStyle(fontSize: 20, color: Color(0xFFE6B86A)),
                    ),
                  TextSpan(text: buf.isEmpty ? '0' : buf),
                  if (mode != 'a')
                    TextSpan(
                      text: pc ? ' pc' : ' kg',
                      style: const TextStyle(fontSize: 20, color: Color(0xFFE6B86A)),
                    ),
                ],
              ),
              style: TextStyle(
                fontSize: short ? 40 : 48,
                fontWeight: FontWeight.w700,
                height: 1.1,
                color: amber,
                fontFeatures: tabular,
                shadows: const [Shadow(color: Color(0x59FFC766), blurRadius: 22)],
              ),
            ),
            Text(
              mode == 'a' ? '= ${f.qty(qty, 'kg')}' : '= ${f.money(amt)}',
              style: TextStyle(color: const Color(0xFFE7D4CF), fontSize: short ? 16 : 18, fontFeatures: tabular),
            ),
          ],
        ),
      ),
    );
    final chips = ChipRow(
      children: [
        for (final q in quick)
          AoChip(mode == 'a' ? f.money(q) : f.qty(q, i.item.unit), onTap: () => setState(() => buf = mode == 'a' ? Fmt.dec(q) : Fmt.trimNum(q))),
      ],
    );
    Widget keypad(double keyH) {
      final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', pc ? 'C' : '.', '0', '⌫'];
      Widget pad(String k) => Hover(
        onTap: () => key(k),
        tooltip: k == '⌫' ? t.backspace : null,
        builder: (context, h) => Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: h ? c.card2 : c.card,
            borderRadius: BorderRadius.circular(keyH < 50 ? 12 : 16),
            border: Border.all(color: c.line2),
            boxShadow: const [BoxShadow(color: Color(0x1F101828), blurRadius: 6, offset: Offset(0, 2), spreadRadius: -2)],
          ),
          child: k == '⌫'
              ? AoIcon('back', size: keyH < 50 ? 21 : 24, color: c.ink)
              : Text(
                  k,
                  style: TextStyle(fontSize: keyH < 50 ? 20 : 23, fontWeight: FontWeight.w600, color: c.ink),
                ),
        ),
      );
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < 4; r++) ...[
              if (r > 0) const SizedBox(height: 8),
              SizedBox(
                height: keyH,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var col = 0; col < 3; col++) ...[if (col > 0) const SizedBox(width: 8), Expanded(child: pad(keys[r * 3 + col]))],
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: DialogShell(
        scroll: false,
        maxWidth: side ? 900 : null,
        bodyPadding: short ? const EdgeInsets.fromLTRB(22, 14, 22, 14) : null,
        leading: Swatch(i.letter(ar), tone: i.tone),
        title: i.name(ar),
        body: side
            ? [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Gap(gap: 12, children: [info, ?seg, display, chips])),
                    const SizedBox(width: 18),
                    SizedBox(width: 340, child: keypad(pc ? 44 : 52)),
                  ],
                ),
              ]
            : [
                info,
                ?seg,
                display,
                chips,
                // The keys take the height that is left, so the whole pad (0 included) is always on
                // screen: as tall as before on a big screen, shorter on a small one.
                Flexible(child: LayoutBuilder(builder: (context, k) => keypad(((k.maxHeight - 3 * 8) / 4).clamp(34.0, 64.0)))),
              ],
        actions: [
          AoButton(label: t.cancel, onTap: () => Navigator.pop(context)),
          AoButton(label: widget.index != null ? t.update : t.addToCart, icon: widget.index != null ? 'check' : 'plus', kind: BtnKind.pri, onTap: add),
        ],
      ),
    );
  }
}
