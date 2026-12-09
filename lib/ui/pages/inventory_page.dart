import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calc.dart';
import '../common.dart';

String _itemCat = 'all';
bool _attention = false;

/// Stock as cards. "All" shows four cards a row, best sellers first, and scrolls; one category
/// is laid out to fit the screen without scrolling.
class InventoryPage extends ConsumerStatefulWidget {
  const InventoryPage({super.key});
  @override
  ConsumerState<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends ConsumerState<InventoryPage> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final cats = ref.watch(categoriesProvider).valueOrNull ?? const <ItemCategory>[];
    final canEdit = ref.watch(sessionProvider)?.can(Perm.inventory) ?? false;
    // How often each item was sold in the last 60 days: best sellers come first.
    final sold = <String, int>{};
    for (final v in ref.watch(dashboardProvider).valueOrNull?.invoices ?? const <InvoiceView>[]) {
      for (final l in v.lines) {
        sold[l.itemId] = (sold[l.itemId] ?? 0) + 1;
      }
    }
    return PageScaffold(
      view: 'inventory',
      actions: [
        if (canEdit) AoButton(label: t.categories, icon: 'tag', onTap: () => showCategories(context)),
        if (canEdit) AoButton(label: t.addItem, icon: 'plus', kind: BtnKind.pri, onTap: () => showItemEditor(context)),
      ],
      body: AsyncBody(ref.watch(itemsProvider), (List<ItemView> all) {
        final resKg = all.where((i) => i.item.unit == 'kg').fold<int>(0, (s, i) => s + i.reserved);
        final attention = all.where((i) => i.level != 'ok').length;
        final ql = q.trim().toLowerCase();
        final ls =
            all
                .where(
                  (i) =>
                      (_itemCat == 'all' || i.item.categoryId == _itemCat) &&
                      (!_attention || i.level != 'ok') &&
                      (ql.isEmpty || '${i.item.nameEn} ${i.item.nameAr} ${i.item.plu ?? ''}'.toLowerCase().contains(ql)),
                )
                .toList()
              ..sort((a, b) {
                final d = (sold[b.id] ?? 0).compareTo(sold[a.id] ?? 0);
                return d != 0 ? d : a.name(ar).compareTo(b.name(ar));
              });
        final stats = [
          (t.itemsCount, '${all.length}', c.ink),
          (t.stockValue, f.money(all.fold(0, (s, i) => s + lineTotal(i.item.stockMilli < 0 ? 0 : i.item.stockMilli, i.item.costCents))), c.ink),
          (t.lowCount, '$attention', attention > 0 ? c.warn : c.ink),
          (t.reservedKg, f.qty(resKg, 'kg'), c.ink),
        ];
        final fit = _itemCat != 'all';
        return Padding(
          padding: const EdgeInsets.fromLTRB(28, 16, 28, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Summary strip.
              Container(
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.line),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var k = 0; k < stats.length; k++) ...[
                        if (k > 0) VerticalDivider(width: 1, thickness: 1, color: c.line),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stats[k].$1,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.mut),
                                ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(
                                    stats[k].$2,
                                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: stats[k].$3, fontFeatures: tabular),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ChipRow(
                      children: [
                        AoChip(t.all, on: _itemCat == 'all', dot: c.ink, onTap: () => setState(() => _itemCat = 'all')),
                        for (final k in cats)
                          AoChip(nm(ar, k.nameEn, k.nameAr), on: _itemCat == k.id, dot: c.tone(k.tone).$1, onTap: () => setState(() => _itemCat = k.id)),
                        if (attention > 0) _AttentionChip(n: attention, on: _attention, onTap: () => setState(() => _attention = !_attention)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 240,
                    child: SearchBox(hint: t.search, onChanged: (v) => setState(() => q = v)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ls.isEmpty
                    ? Align(alignment: Alignment.topCenter, child: EmptyState('box', t.noItems))
                    : LayoutBuilder(
                        builder: (context, k) {
                          const gap = 12.0;
                          Widget card(ItemView i, double? h) => _StockCard(i, height: h, canEdit: canEdit);
                          if (fit) {
                            // Pick the fewest columns (from 4) that let every card fit without scrolling.
                            for (var cols = math.min(4, ls.length); cols <= 8; cols++) {
                              final w = (k.maxWidth - gap * (cols - 1)) / cols;
                              if (w < 190) break;
                              final rows = (ls.length / cols).ceil();
                              final h = (k.maxHeight - gap * (rows - 1)) / rows;
                              if (h >= _StockCard.minHeight) {
                                return Wrap(
                                  spacing: gap,
                                  runSpacing: gap,
                                  children: [for (final i in ls) SizedBox(width: w, child: card(i, math.min(h, _StockCard.maxHeight)))],
                                );
                              }
                            }
                          }
                          final cols = ((k.maxWidth + gap) / (230 + gap)).floor().clamp(1, 4);
                          final w = (k.maxWidth - gap * (cols - 1)) / cols;
                          return SingleChildScrollView(
                            child: Wrap(
                              spacing: gap,
                              runSpacing: gap,
                              children: [for (final i in ls) SizedBox(width: w, child: card(i, null))],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _AttentionChip extends StatelessWidget {
  const _AttentionChip({required this.n, required this.on, required this.onTap});
  final int n;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c, t = context.t;
    return Hover(
      onTap: onTap,
      builder: (context, h) => Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: on ? c.warn : c.warnBg,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: c.warn.withValues(alpha: .3)),
        ),
        alignment: Alignment.center,
        child: Text(
          '${t.lowCount} · $n',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? Colors.white : c.warn),
        ),
      ),
    );
  }
}

/// One item: name, status, how much is free to sell, a bar (free and held), price and actions.
class _StockCard extends ConsumerWidget {
  const _StockCard(this.i, {this.height, required this.canEdit});
  final ItemView i;
  final double? height;
  final bool canEdit;
  static const minHeight = 150.0, maxHeight = 200.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final (fg, bg) = c.tone(i.tone);
    final lvl = i.level;
    final barColor = lvl == 'out' ? c.red : (lvl == 'low' ? c.warn : c.ink);
    final avail = math.max(0, i.avail);
    final max = math.max(math.max(i.item.stockMilli, i.item.lowMilli * 2), 1);
    final unit = i.item.unit;
    return Container(
      height: height,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: lvl == 'out' ? c.red.withValues(alpha: .4) : (lvl == 'low' ? c.warn.withValues(alpha: .35) : c.line),
          width: lvl == 'ok' ? 1 : 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
                child: Text(
                  i.letter(ar),
                  style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i.name(ar),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${i.other(ar)}${i.item.plu != null ? ' · PLU ${i.item.plu}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: c.mut),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Pill(trKey(t, 's_$lvl'), tone: Pill.toneFor(lvl)),
            ],
          ),
          if (height == null) const SizedBox(height: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    f.qty(avail, unit),
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -.4, fontFeatures: tabular),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      t.avail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: c.mut),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: SizedBox(
                  height: 8,
                  child: ColoredBox(
                    color: c.card2,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: (avail * 1000 ~/ max).clamp(0, 1000),
                          child: ColoredBox(color: barColor),
                        ),
                        Expanded(
                          flex: (i.reserved * 1000 ~/ max).clamp(0, 1000),
                          child: ColoredBox(color: barColor.withValues(alpha: .35)),
                        ),
                        Expanded(flex: (1000 - avail * 1000 ~/ max - i.reserved * 1000 ~/ max).clamp(0, 1000), child: const SizedBox()),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (height == null) const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: f.money(i.item.priceCents),
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.ink),
                        ),
                        TextSpan(text: unit == 'kg' ? t.perKg : t.perPc),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: c.mut, fontFeatures: tabular),
                  ),
                ),
                if (canEdit) ...[
                  AoButton(label: t.adjustShort, size: BtnSize.sm, onTap: () => showAdjust(context, i.id)),
                  const SizedBox(width: 6),
                  AoButton(
                    icon: 'edit',
                    size: BtnSize.sm,
                    tooltip: t.edit,
                    onTap: () => showItemEditor(context, id: i.id),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- item editor

Future<void> showItemEditor(BuildContext context, {String? id}) => showMz(context, (ctx) => _ItemEditor(id: id));

class _ItemEditor extends ConsumerStatefulWidget {
  const _ItemEditor({this.id});
  final String? id;
  @override
  ConsumerState<_ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends ConsumerState<_ItemEditor> {
  final en = TextEditingController(), arName = TextEditingController(), price = TextEditingController(), cost = TextEditingController();
  final stock = TextEditingController(), low = TextEditingController(text: '5'), plu = TextEditingController();
  String? cat;
  String unit = 'kg';

  @override
  void initState() {
    super.initState();
    final i = (ref.read(itemsProvider).valueOrNull ?? const <ItemView>[]).where((x) => x.id == widget.id).firstOrNull;
    final cats = ref.read(categoriesProvider).valueOrNull ?? const <ItemCategory>[];
    cat = cats.isNotEmpty ? cats.first.id : null;
    if (i != null) {
      en.text = i.item.nameEn;
      arName.text = i.item.nameAr;
      price.text = Fmt.dec(i.item.priceCents);
      cost.text = Fmt.dec(i.item.costCents);
      low.text = Fmt.trimNum(i.item.lowMilli);
      plu.text = i.item.plu?.toString() ?? '';
      cat = i.item.categoryId;
      unit = i.item.unit;
    }
  }

  Future<void> _save() async {
    final t = context.t;
    final p = parseCents(price.text) ?? 0;
    if ((en.text.trim().isEmpty && arName.text.trim().isEmpty) || p <= 0 || cat == null) return Toast.show(context, t.needName, bad: true);
    final pl = int.tryParse(plu.text.trim());
    if (pl != null) {
      final other = await ref.read(catalogRepoProvider).itemByPlu(pl);
      if (other != null && other.id != widget.id && mounted) return Toast.show(context, '${t.plu}: $pl ✕', bad: true);
    }
    await ref
        .read(catalogRepoProvider)
        .saveItem(
          id: widget.id,
          nameEn: en.text.trim().isEmpty ? arName.text.trim() : en.text.trim(),
          nameAr: arName.text.trim().isEmpty ? en.text.trim() : arName.text.trim(),
          categoryId: cat!,
          unit: unit,
          priceCents: p,
          costCents: parseCents(cost.text) ?? 0,
          lowMilli: parseMilli(low.text) ?? 0,
          openingStockMilli: parseMilli(stock.text) ?? 0,
          plu: pl,
          userId: currentUserId(ref),
        );
    if (!mounted) return;
    Navigator.pop(context);
    Toast.show(context, t.itemSaved);
  }

  Future<void> _delete() async {
    final t = context.t;
    final ok = await confirmDialog(context, title: t.deleteItem, message: t.deleteItemQ, ok: t.deleteItem, danger: true);
    if (!ok || !mounted) return;
    await ref.read(catalogRepoProvider).deleteItem(widget.id!);
    if (!mounted) return;
    Navigator.pop(context);
    Toast.show(context, t.itemDeleted);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, ar = ref.watch(settingsProvider).ar, s = ref.watch(settingsProvider);
    final cats = ref.watch(categoriesProvider).valueOrNull ?? const <ItemCategory>[];
    Widget two(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: a),
        const SizedBox(width: 12),
        Expanded(child: b),
      ],
    );
    return DialogShell(
      title: widget.id != null ? t.editItem : t.addItem,
      body: [
        two(
          Field(
            t.nameEn,
            child: AoInput(controller: en, dir: TextDirection.ltr, autofocus: true),
          ),
          Field(
            t.nameAr,
            child: AoInput(controller: arName, dir: TextDirection.rtl),
          ),
        ),
        two(
          Field(
            t.category,
            child: AoSelect<String>(value: cat, items: [for (final k in cats) (k.id, nm(ar, k.nameEn, k.nameAr))], onChanged: (v) => setState(() => cat = v)),
          ),
          Field(
            t.unit,
            child: AoSelect<String>(value: unit, items: [('kg', t.byKg), ('pc', t.byPc)], onChanged: (v) => setState(() => unit = v ?? 'kg')),
          ),
        ),
        two(
          Field(
            t.sellPrice,
            child: AoInput(controller: price, number: true, suffix: s.cur),
          ),
          Field(
            t.unitCost,
            child: AoInput(controller: cost, number: true, suffix: s.cur),
          ),
        ),
        two(
          widget.id == null
              ? Field(
                  t.openStock,
                  child: AoInput(controller: stock, number: true, suffix: unit == 'kg' ? t.kg : t.pc),
                )
              : Field(t.plu, child: AoInput(controller: plu, number: true, decimal: false)),
          Field(
            t.lowAt,
            child: AoInput(controller: low, number: true, suffix: unit == 'kg' ? t.kg : t.pc),
          ),
        ),
        if (widget.id == null) Field(t.plu, child: AoInput(controller: plu, number: true, decimal: false)),
      ],
      actions: [
        if (widget.id != null) AoButton(label: t.deleteItem, icon: 'trash', kind: BtnKind.danger, onTap: _delete),
        AoButton(label: t.cancel, onTap: () => Navigator.pop(context)),
        AoButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: _save),
      ],
    );
  }
}

// ---------------------------------------------------------------- stock adjust

Future<void> showAdjust(BuildContext context, String id) => showMz(context, (ctx) => _Adjust(id: id));

class _Adjust extends ConsumerStatefulWidget {
  const _Adjust({required this.id});
  final String id;
  @override
  ConsumerState<_Adjust> createState() => _AdjustState();
}

class _AdjustState extends ConsumerState<_Adjust> {
  String type = 'in', reason = 'spoiled';
  final qty = TextEditingController();

  int _newStock(Item i) {
    final q = parseMilli(qty.text) ?? 0;
    final v = switch (type) {
      'in' => i.stockMilli + q,
      'waste' => i.stockMilli - q,
      _ => q,
    };
    return v < 0 ? 0 : v;
  }

  Future<void> _save(Item i) async {
    final t = context.t;
    final q = parseMilli(qty.text);
    if (q == null || (q <= 0 && type != 'count')) return Toast.show(context, t.enterQty, bad: true);
    await ref.read(catalogRepoProvider).adjust(i.id, type, q, reason: type == 'waste' ? reason : '', userId: currentUserId(ref));
    if (!mounted) return;
    Navigator.pop(context);
    Toast.show(context, t.stockSaved);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, f = ref.watch(fmtProvider), ar = ref.watch(settingsProvider).ar;
    final iv = (ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[]).where((x) => x.id == widget.id).firstOrNull;
    if (iv == null) return const SizedBox.shrink();
    final i = iv.item;
    return DialogShell(
      title: '${t.adjust} · ${iv.name(ar)}',
      body: [
        Row(children: [Mut(t.inStock, size: 14.5), const Spacer(), Num(f.qty(i.stockMilli, i.unit))]),
        Seg<String>(
          items: [
            SegItem('in', t.receiveStock, icon: 'plus'),
            SegItem('waste', t.waste, icon: 'trash'),
            SegItem('count', t.setCount, icon: 'box'),
          ],
          value: type,
          onChanged: (v) => setState(() => type = v),
        ),
        Field(
          '${t.qty} (${i.unit == 'kg' ? t.kg : t.pc})',
          child: AoInput(controller: qty, number: true, autofocus: true, onChanged: (_) => setState(() {}), onSubmitted: (_) => _save(i)),
        ),
        if (type == 'waste')
          Field(
            t.reason,
            child: AoSelect<String>(
              value: reason,
              items: [
                for (final r in ['spoiled', 'trim', 'other']) (r, reasonLabel(context, r)),
              ],
              onChanged: (v) => setState(() => reason = v ?? 'other'),
            ),
          ),
        TotRow(t.newStock, f.qty(_newStock(i), i.unit), big: true),
      ],
      actions: [
        AoButton(label: t.cancel, onTap: () => Navigator.pop(context)),
        AoButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: () => _save(i)),
      ],
    );
  }
}

// ---------------------------------------------------------------- categories

const _tones = ['amber', 'red', 'plum', 'green', 'blue'];

Future<void> showCategories(BuildContext context) => showMz(context, (ctx) => const _Categories());

class _Categories extends ConsumerStatefulWidget {
  const _Categories();
  @override
  ConsumerState<_Categories> createState() => _CategoriesState();
}

class _CategoriesState extends ConsumerState<_Categories> {
  String? editing; // id, 'new' or null
  final en = TextEditingController(), arName = TextEditingController();
  String tone = 'blue';

  void _edit(ItemCategory? k) => setState(() {
    editing = k?.id ?? 'new';
    en.text = k?.nameEn ?? '';
    arName.text = k?.nameAr ?? '';
    tone = k?.tone ?? 'blue';
  });

  Future<void> _save() async {
    final t = context.t;
    if (en.text.trim().isEmpty && arName.text.trim().isEmpty) return Toast.show(context, t.needName, bad: true);
    await ref
        .read(catalogRepoProvider)
        .saveCategory(
          id: editing == 'new' ? null : editing,
          nameEn: en.text.trim().isEmpty ? arName.text.trim() : en.text.trim(),
          nameAr: arName.text.trim().isEmpty ? en.text.trim() : arName.text.trim(),
          tone: tone,
        );
    if (!mounted) return;
    setState(() => editing = null);
    Toast.show(context, t.catSaved);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, ar = ref.watch(settingsProvider).ar;
    final cats = ref.watch(categoriesProvider).valueOrNull ?? const <ItemCategory>[];
    return DialogShell(
      title: t.categories,
      body: [
        Column(
          children: [
            for (var i = 0; i < cats.length; i++)
              ListRow(
                first: i == 0,
                onTap: () => _edit(cats[i]),
                children: [
                  Swatch(nm(ar, cats[i].nameEn, cats[i].nameAr).characters.first, tone: cats[i].tone, size: 32),
                  TitleSub(nm(ar, cats[i].nameEn, cats[i].nameAr), ar ? cats[i].nameEn : cats[i].nameAr),
                  AoIcon('edit', size: 16, color: c.mut),
                ],
              ),
          ],
        ),
        if (editing != null) ...[
          Row(
            children: [
              Expanded(
                child: Field(
                  t.nameEn,
                  child: AoInput(controller: en, dir: TextDirection.ltr, autofocus: true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Field(
                  t.nameAr,
                  child: AoInput(controller: arName, dir: TextDirection.rtl),
                ),
              ),
            ],
          ),
          Field(
            t.colour,
            child: Wrap(
              spacing: 10,
              children: [
                for (final k in _tones)
                  Hover(
                    onTap: () => setState(() => tone = k),
                    builder: (context, h) => Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: tone == k ? c.ink : Colors.transparent, width: 2),
                      ),
                      child: Swatch('A', tone: k, size: 32),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
      actions: editing == null
          ? [
              AoButton(label: t.close, onTap: () => Navigator.pop(context)),
              AoButton(label: t.addCategory, icon: 'plus', kind: BtnKind.pri, onTap: () => _edit(null)),
            ]
          : [AoButton(label: t.cancel, onTap: () => setState(() => editing = null)), AoButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: _save)],
    );
  }
}
