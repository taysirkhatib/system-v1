import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calc.dart';
import '../common.dart';

/// New supplier invoice: adds stock and records what was paid now.
/// Items are picked from a searchable grid (not a long dropdown), so a shop with 50+ items
/// finds one by typing a few letters, by category, or among the low-stock items.
Future<void> showNewPurchase(BuildContext context, {String? itemId}) => showMz(context, (ctx) => _PurchaseDialog(itemId: itemId));

class _PLine {
  _PLine(this.itemId, int costCents) : cost = TextEditingController(text: Fmt.dec(costCents));
  final String itemId;
  final qty = TextEditingController();
  final TextEditingController cost;
  final qtyFocus = FocusNode(), costFocus = FocusNode();

  void dispose() {
    qty.dispose();
    cost.dispose();
    qtyFocus.dispose();
    costFocus.dispose();
  }
}

class _PurchaseDialog extends ConsumerStatefulWidget {
  const _PurchaseDialog({this.itemId});
  final String? itemId;
  @override
  ConsumerState<_PurchaseDialog> createState() => _PurchaseDialogState();
}

class _PurchaseDialogState extends ConsumerState<_PurchaseDialog> {
  String? sup;
  final newName = TextEditingController();
  final paid = TextEditingController();
  final search = TextEditingController();
  final searchFocus = FocusNode();
  final linesScroll = ScrollController();
  final lines = <_PLine>[];
  String q = '';

  /// 'all', 'low' or a category id.
  String cat = 'all';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final id = widget.itemId;
    if (id != null) {
      // Opened from a low-stock alert: that item is already on the list, ready for its quantity.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final i = (ref.read(itemsProvider).valueOrNull ?? const <ItemView>[]).where((x) => x.id == id).firstOrNull;
        if (i != null && mounted) _add(i);
      });
    }
  }

  @override
  void dispose() {
    for (final l in lines) {
      l.dispose();
    }
    newName.dispose();
    paid.dispose();
    search.dispose();
    searchFocus.dispose();
    linesScroll.dispose();
    super.dispose();
  }

  int get total => lines.fold(0, (s, l) => s + lineTotal(parseMilli(l.qty.text) ?? 0, parseCents(l.cost.text) ?? 0));

  /// Adds the item (or goes to its line if it is already there) and puts the cursor in its quantity.
  void _add(ItemView i) {
    var l = lines.where((x) => x.itemId == i.id).firstOrNull;
    if (l == null) {
      l = _PLine(i.id, i.item.costCents);
      setState(() => lines.add(l!));
    }
    final line = l;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      line.qtyFocus.requestFocus();
      final ix = lines.indexOf(line);
      if (ix == lines.length - 1 && linesScroll.hasClients) {
        linesScroll.animateTo(linesScroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  void _remove(_PLine l) {
    setState(() => lines.remove(l));
    l.dispose();
  }

  List<ItemView> _shown(List<ItemView> its, List<PurchaseView> purs, bool ar) {
    // Items bought most often come first; those bought from the chosen supplier before all others.
    final fromSup = <String, int>{}, bought = <String, int>{};
    for (final p in purs) {
      for (final l in p.lines) {
        bought[l.itemId] = (bought[l.itemId] ?? 0) + 1;
        if (p.p.supplierId == sup) fromSup[l.itemId] = (fromSup[l.itemId] ?? 0) + 1;
      }
    }
    final query = q.trim().toLowerCase();
    final ls = its
        .where(
          (i) =>
              (cat == 'all' || (cat == 'low' ? i.level != 'ok' : i.item.categoryId == cat)) &&
              (query.isEmpty || '${i.item.nameEn} ${i.item.nameAr} ${i.item.plu ?? ''}'.toLowerCase().contains(query)),
        )
        .toList();
    ls.sort((a, b) {
      final s = (fromSup[b.id] ?? 0).compareTo(fromSup[a.id] ?? 0);
      if (s != 0) return s;
      final n = (bought[b.id] ?? 0).compareTo(bought[a.id] ?? 0);
      return n != 0 ? n : a.name(ar).toLowerCase().compareTo(b.name(ar).toLowerCase());
    });
    return ls;
  }

  /// Enter in the search box adds the first item shown.
  void _submitSearch(List<ItemView> shown) {
    if (shown.isEmpty) return Toast.show(context, context.t.noItems, bad: true);
    final code = int.tryParse(q.trim());
    final hit = (code == null ? null : shown.where((i) => i.item.plu == code).firstOrNull) ?? shown.first;
    search.clear();
    setState(() => q = '');
    _add(hit);
  }

  Future<void> _save() async {
    final t = context.t;
    var sid = sup;
    if (sid == null) return Toast.show(context, t.chooseSup, bad: true);
    if (sid == 'new' && newName.text.trim().isEmpty) return Toast.show(context, t.needName, bad: true);
    final ls = [
      for (final l in lines)
        if ((parseMilli(l.qty.text) ?? 0) > 0) (l.itemId, parseMilli(l.qty.text)!, parseCents(l.cost.text) ?? 0),
    ];
    if (ls.isEmpty) return Toast.show(context, t.enterQty, bad: true);
    setState(() => busy = true);
    if (sid == 'new') sid = await ref.read(peopleRepoProvider).addSupplier(newName.text, '');
    await ref
        .read(ordersRepoProvider)
        .savePurchase(
          supplierId: sid,
          lines: ls,
          paid: PayIn(usdCents: parseCents(paid.text) ?? 0),
          rate: ref.read(settingsProvider).rate,
          userId: currentUserId(ref),
        );
    if (!mounted) return;
    Toast.show(context, t.purSaved);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider), ar = s.ar;
    final sups = ref.watch(suppliersProvider).valueOrNull ?? const <Supplier>[];
    final its = ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[];
    final purs = ref.watch(purchasesProvider).valueOrNull ?? const <PurchaseView>[];
    final cats = ref.watch(categoriesProvider).valueOrNull ?? const <ItemCategory>[];
    final byId = {for (final i in its) i.id: i};
    final shown = _shown(its, purs, ar);
    final low = its.where((i) => i.level != 'ok').length;
    final added = {for (final l in lines) l.itemId: l};
    final h = MediaQuery.sizeOf(context).height;

    final picker = Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(t.chooseItems, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          SearchBox(
            controller: search,
            focusNode: searchFocus,
            hint: '${t.search}  ·  ${t.plu}',
            suffix: t.enterHint,
            onChanged: (v) => setState(() => q = v),
            onSubmitted: (_) => _submitSearch(shown),
          ),
          const SizedBox(height: 12),
          ChipRow(
            children: [
              AoChip(t.all, on: cat == 'all', dot: c.ink, onTap: () => setState(() => cat = 'all')),
              if (low > 0) AoChip(t.lowCount, on: cat == 'low', dot: c.warn, count: low, onTap: () => setState(() => cat = 'low')),
              for (final x in cats) AoChip(nm(ar, x.nameEn, x.nameAr), on: cat == x.id, dot: c.tone(x.tone).$1, onTap: () => setState(() => cat = x.id)),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: shown.isEmpty
                ? Center(child: EmptyState('search', t.noItems))
                : SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AutoGrid(
                      minWidth: 150,
                      gap: 10,
                      children: [for (final i in shown) _PickTile(i, line: added[i.id], onTap: () => _add(i), key: ValueKey(i.id))],
                    ),
                  ),
          ),
        ],
      ),
    );

    final form = Container(
      decoration: BoxDecoration(
        color: c.card2,
        border: BorderDirectional(start: BorderSide(color: c.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Gap(
              gap: 10,
              children: [
                Field(
                  t.supplier,
                  child: AoSelect<String>(
                    value: sup,
                    hint: t.chooseSup,
                    items: [for (final x in sups) (x.id, x.name), ('new', t.newSup)],
                    onChanged: (v) => setState(() => sup = v),
                  ),
                ),
                if (sup == 'new') Field(t.name, child: AoInput(controller: newName, autofocus: true)),
                Row(
                  children: [
                    Text(t.thisPurchase, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 8),
                    if (lines.isNotEmpty) Pill('${lines.length}', tone: 'red'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: lines.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          EmptyState('box', t.purNone),
                          const SizedBox(height: 4),
                          Text(
                            t.purPick,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.mut, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    controller: linesScroll,
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    children: [
                      for (final l in lines)
                        if (byId[l.itemId] case final i?)
                          _LineRow(
                            i,
                            l,
                            key: ObjectKey(l),
                            onChanged: () => setState(() {}),
                            onRemove: () => _remove(l),
                            onDone: () => searchFocus.requestFocus(),
                          ),
                    ],
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TotRow(t.total, f.money(total), big: true),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Field(
                        t.paidNow,
                        child: AoInput(controller: paid, number: true, hint: '0.00', suffix: s.cur, height: 42),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          AoChip(t.full, onTap: () => setState(() => paid.text = Fmt.dec(total))),
                          const SizedBox(width: 6),
                          AoChip(t.later, onTap: () => setState(() => paid.text = '0')),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return DialogShell(
      title: t.newPurchase,
      maxWidth: 1180,
      scroll: false,
      bodyPadding: EdgeInsets.zero,
      body: [
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: (h * .92 - 140).clamp(320.0, 680.0)),
            child: LayoutBuilder(
              builder: (context, k) => Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: picker),
                  SizedBox(width: (k.maxWidth * .4).clamp(340.0, 440.0), child: form),
                ],
              ),
            ),
          ),
        ),
      ],
      actions: [
        AoButton(label: t.cancel, onTap: () => Navigator.pop(context)),
        AoButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: busy ? null : _save),
      ],
    );
  }
}

/// One item in the picker: name, stock left (coloured when low) and the last cost.
class _PickTile extends ConsumerWidget {
  const _PickTile(this.i, {required this.line, required this.onTap, super.key});
  final ItemView i;
  final _PLine? line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final on = line != null;
    final qty = parseMilli(line?.qty.text ?? '') ?? 0;
    final stockColor = switch (i.level) {
      'out' => c.red,
      'low' => c.warn,
      _ => c.mut,
    };
    return Hover(
      onTap: onTap,
      builder: (context, h) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: const BoxConstraints(minHeight: 96),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: on ? c.accent.withValues(alpha: .5) : (h ? c.line2 : c.line), width: on ? 1.5 : 1),
          boxShadow: h ? const [BoxShadow(color: Color(0x26101828), blurRadius: 18, offset: Offset(0, 8), spreadRadius: -12)] : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Swatch(i.letter(ar), tone: i.tone, size: 28),
                const Spacer(),
                if (on)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: c.chip, borderRadius: BorderRadius.circular(99)),
                    child: qty > 0
                        ? Text(
                            '+${f.qty(qty, i.item.unit)}',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: c.chipInk, fontFeatures: tabular),
                          )
                        : AoIcon('check', size: 13, stroke: 2.4, color: c.chipInk),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              i.name(ar),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, height: 1.25),
            ),
            const SizedBox(height: 4),
            Text(
              t.haveQ(f.qty(i.item.stockMilli < 0 ? 0 : i.item.stockMilli, i.item.unit)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: stockColor, fontWeight: i.level == 'ok' ? null : FontWeight.w600, fontFeatures: tabular),
            ),
            Text(
              '${f.money(i.item.costCents)}${i.item.unit == 'kg' ? t.perKg : t.perPc}',
              style: TextStyle(fontSize: 12, color: c.mut, fontFeatures: tabular),
            ),
          ],
        ),
      ),
    );
  }
}

/// A line of the purchase: quantity × cost = line total. Enter in the quantity goes to the cost,
/// Enter in the cost goes back to the search box for the next item.
class _LineRow extends ConsumerWidget {
  const _LineRow(this.i, this.l, {required this.onChanged, required this.onRemove, required this.onDone, super.key});
  final ItemView i;
  final _PLine l;
  final VoidCallback onChanged, onRemove, onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider), ar = s.ar;
    final sum = lineTotal(parseMilli(l.qty.text) ?? 0, parseCents(l.cost.text) ?? 0);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Swatch(i.letter(ar), tone: i.tone, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  i.name(ar),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
              ),
              Text(
                f.money(sum),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, fontFeatures: tabular),
              ),
              const SizedBox(width: 2),
              AoButton(icon: 'x', kind: BtnKind.ghost, size: BtnSize.sm, tooltip: t.remove, onTap: onRemove),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: AoInput(
                  controller: l.qty,
                  focusNode: l.qtyFocus,
                  number: true,
                  hint: '0',
                  height: 40,
                  suffix: f.unit(i.item.unit),
                  onChanged: (_) => onChanged(),
                  onSubmitted: (_) => l.costFocus.requestFocus(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text('×', style: TextStyle(color: c.mut, fontSize: 16)),
              ),
              Expanded(
                child: AoInput(
                  controller: l.cost,
                  focusNode: l.costFocus,
                  number: true,
                  height: 40,
                  suffix: '${s.cur}${i.item.unit == 'kg' ? t.perKg : t.perPc}',
                  onChanged: (_) => onChanged(),
                  onSubmitted: (_) => onDone(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
