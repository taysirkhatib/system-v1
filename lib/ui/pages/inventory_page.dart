import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/calc.dart';
import '../common.dart';

String _itemCat = 'all';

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
    return PageScaffold(
      view: 'inventory',
      actions: [
        if (canEdit) MzButton(label: t.categories, icon: 'tag', onTap: () => showCategories(context)),
        if (canEdit) MzButton(label: t.addItem, icon: 'plus', kind: BtnKind.pri, onTap: () => showItemEditor(context)),
      ],
      children: [
        AsyncBody(ref.watch(itemsProvider), (List<ItemView> all) {
          final resKg = all.where((i) => i.item.unit == 'kg').fold<int>(0, (s, i) => s + i.reserved);
          final ql = q.trim().toLowerCase();
          final ls = all
              .where((i) => (_itemCat == 'all' || i.item.categoryId == _itemCat) && (ql.isEmpty || '${i.item.nameEn} ${i.item.nameAr} ${i.item.plu ?? ''}'.toLowerCase().contains(ql)))
              .toList();
          return Gap(children: [
            KpiGrid([
              KpiCard(icon: 'box', value: '${all.length}', label: t.itemsCount),
              KpiCard(icon: 'cash', value: f.money(all.fold(0, (s, i) => s + lineTotal(i.item.stockMilli < 0 ? 0 : i.item.stockMilli, i.item.costCents))), label: t.stockValue),
              KpiCard(icon: 'chart', value: '${all.where((i) => i.level != 'ok').length}', label: t.lowCount),
              KpiCard(icon: 'cal', value: f.qty(resKg, 'kg'), label: t.reservedKg),
            ]),
            Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, runSpacing: 10, spacing: 12, children: [
              ChipRow(children: [
                MzChip(t.all, on: _itemCat == 'all', onTap: () => setState(() => _itemCat = 'all')),
                for (final k in cats) MzChip(nm(ar, k.nameEn, k.nameAr), on: _itemCat == k.id, onTap: () => setState(() => _itemCat = k.id)),
              ]),
              SizedBox(width: 300, child: SearchBox(hint: t.search, onChanged: (v) => setState(() => q = v))),
            ]),
            if (ls.isEmpty)
              EmptyState('box', t.noItems)
            else
              MzTable(
                minWidth: 1000,
                cols: [
                  MzCol(t.item, flex: 2),
                  MzCol(t.price, end: true, width: 90),
                  MzCol(t.unitCost, end: true, width: 90),
                  MzCol(t.margin, end: true, width: 70),
                  MzCol(t.inStock, end: true, width: 95),
                  MzCol(t.reserved, end: true, width: 95),
                  MzCol(t.avail, end: true, width: 95),
                  MzCol(t.status, width: 80),
                  const MzCol('', width: 190),
                ],
                rows: [
                  for (final i in ls)
                    MzRow([
                      Row(children: [
                        Swatch(i.letter(ar), tone: i.tone),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(i.name(ar), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text('${i.other(ar)}${i.item.plu != null ? ' · PLU ${i.item.plu}' : ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: c.mut)),
                          ]),
                        ),
                      ]),
                      Num(f.money(i.item.priceCents), weight: FontWeight.w500),
                      Num(f.money(i.item.costCents), weight: FontWeight.w500),
                      Num(i.item.priceCents == 0 ? '0%' : '${((i.item.priceCents - i.item.costCents) * 100 / i.item.priceCents).round()}%', weight: FontWeight.w500),
                      Num(f.qty(i.item.stockMilli, i.item.unit), weight: FontWeight.w500),
                      Num(i.reserved > 0 ? f.qty(i.reserved, i.item.unit) : '—', weight: FontWeight.w500),
                      Num(f.qty(i.avail < 0 ? 0 : i.avail, i.item.unit)),
                      Pill(trKey(t, 's_${i.level}'), tone: Pill.toneFor(i.level)),
                      canEdit
                          ? Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                              MzButton(label: t.adjust, icon: 'scale', size: BtnSize.sm, onTap: () => showAdjust(context, i.id)),
                              const SizedBox(width: 6),
                              MzButton(icon: 'edit', size: BtnSize.sm, kind: BtnKind.ghost, tooltip: t.edit, onTap: () => showItemEditor(context, id: i.id)),
                            ])
                          : const SizedBox.shrink(),
                    ]),
                ],
              ),
          ]);
        }),
      ],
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
    await ref.read(catalogRepoProvider).saveItem(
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
    Widget two(Widget a, Widget b) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: a), const SizedBox(width: 12), Expanded(child: b)]);
    return DialogShell(
      title: widget.id != null ? t.editItem : t.addItem,
      body: [
        two(Field(t.nameEn, child: MzInput(controller: en, dir: TextDirection.ltr, autofocus: true)), Field(t.nameAr, child: MzInput(controller: arName, dir: TextDirection.rtl))),
        two(
          Field(t.category, child: MzSelect<String>(value: cat, items: [for (final k in cats) (k.id, nm(ar, k.nameEn, k.nameAr))], onChanged: (v) => setState(() => cat = v))),
          Field(t.unit, child: MzSelect<String>(value: unit, items: [('kg', t.byKg), ('pc', t.byPc)], onChanged: (v) => setState(() => unit = v ?? 'kg'))),
        ),
        two(Field(t.sellPrice, child: MzInput(controller: price, number: true, suffix: s.cur)), Field(t.unitCost, child: MzInput(controller: cost, number: true, suffix: s.cur))),
        two(
          widget.id == null ? Field(t.openStock, child: MzInput(controller: stock, number: true, suffix: unit == 'kg' ? t.kg : t.pc)) : Field(t.plu, child: MzInput(controller: plu, number: true, decimal: false)),
          Field(t.lowAt, child: MzInput(controller: low, number: true, suffix: unit == 'kg' ? t.kg : t.pc)),
        ),
        if (widget.id == null) Field(t.plu, child: MzInput(controller: plu, number: true, decimal: false)),
      ],
      actions: [
        if (widget.id != null) MzButton(label: t.deleteItem, icon: 'trash', kind: BtnKind.danger, onTap: _delete),
        MzButton(label: t.cancel, onTap: () => Navigator.pop(context)),
        MzButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: _save),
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
    final v = switch (type) { 'in' => i.stockMilli + q, 'waste' => i.stockMilli - q, _ => q };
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
          items: [SegItem('in', t.receiveStock, icon: 'plus'), SegItem('waste', t.waste, icon: 'trash'), SegItem('count', t.setCount, icon: 'box')],
          value: type,
          onChanged: (v) => setState(() => type = v),
        ),
        Field('${t.qty} (${i.unit == 'kg' ? t.kg : t.pc})', child: MzInput(controller: qty, number: true, autofocus: true, onChanged: (_) => setState(() {}), onSubmitted: (_) => _save(i))),
        if (type == 'waste')
          Field(t.reason, child: MzSelect<String>(value: reason, items: [for (final r in ['spoiled', 'trim', 'other']) (r, reasonLabel(context, r))], onChanged: (v) => setState(() => reason = v ?? 'other'))),
        TotRow(t.newStock, f.qty(_newStock(i), i.unit), big: true),
      ],
      actions: [
        MzButton(label: t.cancel, onTap: () => Navigator.pop(context)),
        MzButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: () => _save(i)),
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
    await ref.read(catalogRepoProvider).saveCategory(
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
        Column(children: [
          for (var i = 0; i < cats.length; i++)
            ListRow(first: i == 0, onTap: () => _edit(cats[i]), children: [
              Swatch(nm(ar, cats[i].nameEn, cats[i].nameAr).characters.first, tone: cats[i].tone, size: 32),
              TitleSub(nm(ar, cats[i].nameEn, cats[i].nameAr), ar ? cats[i].nameEn : cats[i].nameAr),
              MzIcon('edit', size: 16, color: c.mut),
            ]),
        ]),
        if (editing != null) ...[
          Row(children: [
            Expanded(child: Field(t.nameEn, child: MzInput(controller: en, dir: TextDirection.ltr, autofocus: true))),
            const SizedBox(width: 12),
            Expanded(child: Field(t.nameAr, child: MzInput(controller: arName, dir: TextDirection.rtl))),
          ]),
          Field(
            t.colour,
            child: Wrap(spacing: 10, children: [
              for (final k in _tones)
                Hover(
                  onTap: () => setState(() => tone = k),
                  builder: (context, h) => Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: tone == k ? c.ink : Colors.transparent, width: 2)),
                    child: Swatch('A', tone: k, size: 32),
                  ),
                ),
            ]),
          ),
        ],
      ],
      actions: editing == null
          ? [
              MzButton(label: t.close, onTap: () => Navigator.pop(context)),
              MzButton(label: t.addCategory, icon: 'plus', kind: BtnKind.pri, onTap: () => _edit(null)),
            ]
          : [
              MzButton(label: t.cancel, onTap: () => setState(() => editing = null)),
              MzButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: _save),
            ],
    );
  }
}
