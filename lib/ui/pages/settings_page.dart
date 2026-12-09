import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../core/backup/drive_config.dart';
import '../../core/printing/printer.dart';
import '../../core/whatsapp.dart';
import '../../data/seed.dart';
import '../common.dart';
import '../dialogs/invoice_dialog.dart';
import '../dialogs/restore_flow.dart';

/// Settings: a section list on the left and setting rows on the right (name and help, then the
/// control). Everything saves as it changes.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});
  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _keys = <String, GlobalKey>{};
  final _scrollKey = GlobalKey();
  String _active = 'general';
  bool _jumping = false;

  GlobalKey _k(String id) => _keys.putIfAbsent(id, GlobalKey.new);

  Future<void> _go(String id) async {
    setState(() => _active = id);
    final ctx = _keys[id]?.currentContext;
    if (ctx == null) return;
    _jumping = true;
    await Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    _jumping = false;
  }

  /// Highlights the section at the top of the list while scrolling.
  bool _onScroll(ScrollNotification n, List<String> ids) {
    if (_jumping || n.depth != 0) return false;
    final view = _scrollKey.currentContext?.findRenderObject() as RenderBox?;
    if (view == null) return false;
    var cur = ids.first;
    if (n.metrics.pixels >= n.metrics.maxScrollExtent - 4) {
      cur = ids.last;
    } else {
      for (final id in ids) {
        final box = _keys[id]?.currentContext?.findRenderObject() as RenderBox?;
        if (box != null && box.localToGlobal(Offset.zero, ancestor: view).dy <= 60) cur = id;
      }
    }
    if (cur != _active) setState(() => _active = cur);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c;
    final s = ref.watch(sessionProvider);
    final canSettings = s?.can(Perm.settings) ?? false;
    final canBackups = s?.can(Perm.backups) ?? false, canUsers = s?.can(Perm.users) ?? false;
    // (group, id, label, icon)
    final nav = <(String, String, String, String)>[
      (t.grpShop, 'general', t.setGeneral, 'home'),
      if (canSettings) (t.grpShop, 'receipts', t.navReceipts, 'print'),
      if (canSettings) (t.grpMoney, 'tax', t.navTax, 'receipt'),
      if (canSettings) (t.grpCustomers, 'wa', t.templates, 'wa'),
      if (canBackups) (t.grpSafety, 'backups', t.backupsT, 'shield'),
      if (canUsers) (t.grpSafety, 'users', t.usersT, 'users'),
      (t.grpSafety, 'license', t.licenseT, 'key'),
      if (canSettings) (t.grpSafety, 'data', t.data, 'box'),
    ];
    final ids = [for (final n in nav) n.$2];
    Widget anchor(String id, Widget child) => KeyedSubtree(key: _k(id), child: child);
    const gap = SizedBox(height: 16);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        anchor(
          'general',
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(t.setGeneral, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -.3)),
              const SizedBox(height: 2),
              Text(t.genSub, style: TextStyle(fontSize: 13.5, color: c.mut)),
              gap,
              if (canSettings) ...[const _ShopSec(), gap],
              const _LookSec(),
              if (canSettings) ...[gap, const _MoneySec()],
            ],
          ),
        ),
        if (canSettings) ...[gap, anchor('receipts', const _ReceiptSec()), gap, anchor('tax', const _TaxSec()), gap, anchor('wa', const _WhatsAppSec())],
        if (canBackups) ...[gap, anchor('backups', const _BackupSec())],
        if (canUsers) ...[gap, anchor('users', const _UsersSec())],
        gap,
        anchor('license', const _LicenseSec()),
        if (canSettings) ...[gap, anchor('data', const _DangerSec())],
      ],
    );
    return PageScaffold(
      view: 'settings',
      actions: const [_SavedBadge()],
      body: LayoutBuilder(
        builder: (context, k) {
          final wide = k.maxWidth >= 860;
          return Padding(
            padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (wide) ...[
                  SizedBox(
                    width: 232,
                    child: _Nav(nav: nav, active: _active, onTap: _go),
                  ),
                  const SizedBox(width: 20),
                ],
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (n) => _onScroll(n, ids),
                    child: SingleChildScrollView(
                      key: _scrollKey,
                      padding: const EdgeInsets.only(bottom: 32),
                      child: Align(
                        alignment: AlignmentDirectional.topStart,
                        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 880), child: content),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SavedBadge extends StatelessWidget {
  const _SavedBadge();
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(color: c.okBg, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AoIcon('check', size: 14, stroke: 2.4, color: c.ok),
          const SizedBox(width: 6),
          Text(
            context.t.allSaved,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.ok),
          ),
        ],
      ),
    );
  }
}

class _Nav extends StatelessWidget {
  const _Nav({required this.nav, required this.active, required this.onTap});
  final List<(String, String, String, String)> nav;
  final String active;
  final ValueChanged<String> onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final rows = <Widget>[];
    String? grp;
    for (final n in nav) {
      if (n.$1 != grp) {
        grp = n.$1;
        rows.add(
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 12, 10, 4),
            child: Text(
              grp,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .6, color: c.mut),
            ),
          ),
        );
      }
      final on = n.$2 == active;
      rows.add(
        Hover(
          onTap: () => onTap(n.$2),
          pressScale: 1,
          builder: (context, h) => Container(
            height: 38,
            margin: const EdgeInsets.only(bottom: 2),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(color: on ? c.chip : (h ? c.rowHover : null), borderRadius: BorderRadius.circular(10)),
            child: Row(
              children: [
                AoIcon(n.$4, size: 17, color: on ? c.chipInk : c.ink2),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    n.$3,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13.5, fontWeight: on ? FontWeight.w700 : FontWeight.w500, color: on ? c.chipInk : c.ink2),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.line),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: rows),
    );
  }
}

// ---------------------------------------------------------------- building blocks

/// A white section card: a title bar, then rows split by thin lines.
class _Sec extends StatelessWidget {
  const _Sec(this.title, {required this.children, this.trailing});
  final String title;
  final Widget? trailing;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 50),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
                ?trailing,
              ],
            ),
          ),
          for (var i = 0; i < children.length; i++) ...[if (i > 0) Divider(height: 1, thickness: 1, color: c.line), children[i]],
        ],
      ),
    );
  }
}

/// One setting: its name and a line of help on the left, the control on the right.
class _Row extends StatelessWidget {
  const _Row(this.label, {this.help, required this.child});
  final String label;
  final String? help;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final lab = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
        if (help != null) Text(help!, style: TextStyle(fontSize: 12.5, color: c.mut)),
      ],
    );
    return LayoutBuilder(
      builder: (context, k) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        child: k.maxWidth < 600
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [lab, const SizedBox(height: 10), child])
            : Row(
                children: [
                  SizedBox(width: 260, child: lab),
                  const SizedBox(width: 20),
                  Expanded(child: child),
                ],
              ),
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch(this.value, this.onChanged);
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Hover(
        onTap: () => onChanged(!value),
        pressScale: 1,
        builder: (context, h) => AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 44,
          height: 26,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            color: value ? c.accent : (c.dark ? Colors.white.withValues(alpha: .18) : const Color(0x26101828)),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 150),
            alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
            child: Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            ),
          ),
        ),
      ),
    );
  }
}

/// A text box bound to a setting; saves shortly after typing stops.
class _SetInput extends ConsumerStatefulWidget {
  const _SetInput(this.k, {this.number = false, this.dir, this.hint, this.toStore, this.fromStore, this.obscure = false, this.suffix});
  final String k;
  final bool number, obscure;
  final TextDirection? dir;
  final String? hint, suffix;
  final String? Function(String v)? toStore;
  final String Function(String v)? fromStore;
  @override
  ConsumerState<_SetInput> createState() => _SetInputState();
}

class _SetInputState extends ConsumerState<_SetInput> {
  late final ctl = TextEditingController(text: (widget.fromStore ?? (v) => v)(ref.read(settingsProvider).s(widget.k)));
  Timer? _t;
  String? _pending;

  void _changed(String v) {
    _pending = v;
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 500), _flush);
  }

  void _flush() {
    final v = _pending;
    if (v == null) return;
    _pending = null;
    final out = widget.toStore == null ? v : widget.toStore!(v);
    if (out != null) ref.read(settingsRepoProvider).set(widget.k, out);
  }

  @override
  void dispose() {
    _t?.cancel();
    _flush();
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AoInput(
    controller: ctl,
    number: widget.number,
    dir: widget.dir,
    hint: widget.hint,
    obscure: widget.obscure,
    suffix: widget.suffix,
    onChanged: _changed,
    height: 42,
    fontSize: 14.5,
  );
}

Widget _two(Widget a, Widget b) => Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Expanded(child: a),
    const SizedBox(width: 12),
    Expanded(child: b),
  ],
);

/// A big pickable tile (language, theme): red ring when chosen.
class _Pick extends StatelessWidget {
  const _Pick({required this.on, required this.onTap, required this.child, this.padding = const EdgeInsets.all(8)});
  final bool on;
  final VoidCallback onTap;
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Hover(
      onTap: onTap,
      builder: (context, h) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: on ? c.markSoft : c.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: on ? c.accent : (h ? c.line2 : c.line), width: on ? 2 : 1),
        ),
        child: child,
      ),
    );
  }
}

// ---------------------------------------------------------------- general

class _ShopSec extends StatelessWidget {
  const _ShopSec();
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return _Sec(
      t.shop,
      children: [
        _Row(t.shopName, help: t.shopNameHelp, child: const _SetInput('shop')),
        _Row(
          t.phone,
          help: t.phoneHelp,
          child: const _SetInput('phone', dir: TextDirection.ltr),
        ),
        _Row(t.address, child: const _SetInput('address')),
        _Row(
          t.vatNo,
          help: t.vatNoHelp,
          child: _SetInput('vatNumber', dir: TextDirection.ltr, hint: t.notSet),
        ),
      ],
    );
  }
}

class _LookSec extends ConsumerWidget {
  const _LookSec();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, s = ref.watch(settingsProvider), repo = ref.read(settingsRepoProvider);
    Widget lang(String v, String mark, String label) => Expanded(
      child: _Pick(
        on: s.lang == v,
        onTap: () => repo.set('lang', v),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              Text(mark, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(width: 10),
              Text(label, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
    Widget block(Color bg, Color? border) => Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: border == null ? null : Border.all(color: border),
      ),
    );
    Widget mock(Color bg, Color panel, Color? border) => Container(
      height: 56,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: border == null ? null : Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 14, child: block(panel, border)),
          const SizedBox(width: 4),
          Expanded(child: block(panel, border)),
        ],
      ),
    );
    const lightBg = Color(0xFFF7F6F5), lightLine = Color(0xFFE9E6E3), darkBg = Color(0xFF0C0D10), darkPanel = Color(0xFF15171C);
    Widget theme(String v, String label, Widget art) => Expanded(
      child: _Pick(
        on: s.theme == v,
        onTap: () => repo.set('theme', v),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            art,
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
    return _Sec(
      t.langTheme,
      children: [
        _Row(
          t.language,
          help: t.langHelp,
          child: Row(children: [lang('en', 'Aa', 'English'), const SizedBox(width: 10), lang('ar', 'أب', 'العربية')]),
        ),
        _Row(
          t.theme,
          help: t.themeHelp,
          child: Row(
            children: [
              theme('light', t.light, mock(lightBg, Colors.white, lightLine)),
              const SizedBox(width: 10),
              theme('dark', t.dark, mock(darkBg, darkPanel, null)),
              const SizedBox(width: 10),
              theme(
                'auto',
                t.auto,
                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: c.dark ? c.line : lightLine),
                    gradient: const LinearGradient(colors: [lightBg, lightBg, darkBg, darkBg], stops: [0, .5, .5, 1]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MoneySec extends ConsumerWidget {
  const _MoneySec();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, s = ref.watch(settingsProvider), repo = ref.read(settingsRepoProvider);
    final sym = s.s('cur').isEmpty ? r'$' : s.s('cur');
    return _Sec(
      t.curRate,
      children: [
        _Row(
          t.dollarRate,
          help: t.rateHelp,
          child: Row(
            textDirection: TextDirection.ltr,
            children: [
              Text(
                '${sym}1 =',
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, fontFeatures: tabular),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 160,
                child: _SetInput(
                  'rate',
                  number: true,
                  dir: TextDirection.ltr,
                  toStore: (v) {
                    final r = parseInt(v);
                    return r == null || r <= 0 ? null : '$r';
                  },
                ),
              ),
              const SizedBox(width: 10),
              Text('LBP', style: TextStyle(fontSize: 14, color: c.mut)),
            ],
          ),
        ),
        _Row(
          t.curSym,
          help: t.symHelp,
          child: const Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox(width: 120, child: _SetInput('cur')),
          ),
        ),
        _Row(t.showLbp, help: t.lbpHelp, child: _Switch(s.showLbp, (v) => repo.set('showLbp', v ? '1' : '0'))),
      ],
    );
  }
}

// ---------------------------------------------------------------- receipts & tax

class _ReceiptSec extends ConsumerStatefulWidget {
  const _ReceiptSec();
  @override
  ConsumerState<_ReceiptSec> createState() => _ReceiptSecState();
}

class _ReceiptSecState extends ConsumerState<_ReceiptSec> {
  List<String>? printers;

  @override
  void initState() {
    super.initState();
    SystemPrinter.available()
        .then((v) {
          if (mounted) setState(() => printers = v);
        })
        .catchError((_) {
          if (mounted) setState(() => printers = const []);
        });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, s = ref.watch(settingsProvider), repo = ref.read(settingsRepoProvider);
    final cur = s.s('printer');
    final list = {...?printers, if (cur.isNotEmpty) cur}.toList();
    return _Sec(
      t.navReceipts,
      children: [
        _Row(
          t.paper,
          help: t.paperHelp,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox(
              width: 240,
              child: Seg<String>(items: const [SegItem('58', '58 mm'), SegItem('80', '80 mm')], value: s.paper, onChanged: (v) => repo.set('paper', v)),
            ),
          ),
        ),
        _Row(t.footer, help: t.footerHelp, child: const _SetInput('footer')),
        _Row(
          t.printerL,
          help: t.printerHelp,
          child: AoSelect<String>(value: cur, items: [('', '—'), for (final x in list) (x, x)], onChanged: (v) => repo.set('printer', v ?? '')),
        ),
        _Row(
          t.preview,
          help: t.previewHelp,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: AoButton(
              label: t.preview,
              icon: 'receipt',
              onTap: () async {
                final inv = await ref.read(salesRepoProvider).latestInvoice();
                if (inv != null && context.mounted) showInvoice(context, inv.id);
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _TaxSec extends ConsumerWidget {
  const _TaxSec();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, s = ref.watch(settingsProvider), repo = ref.read(settingsRepoProvider);
    return _Sec(
      t.navTax,
      children: [
        _Row(t.vatEnable, help: t.vatHelp, child: _Switch(s.b('vatOn'), (v) => repo.set('vatOn', v ? '1' : '0'))),
        if (s.b('vatOn')) ...[
          _Row(
            t.vatRateL,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: SizedBox(
                width: 140,
                child: _SetInput(
                  'vatBp',
                  number: true,
                  suffix: '%',
                  dir: TextDirection.ltr,
                  fromStore: (v) => Fmt.trimNum((int.tryParse(v) ?? 0) * 10),
                  toStore: (v) {
                    final c = parseCents(v);
                    return c == null || c < 0 || c > 10000 ? null : '$c';
                  },
                ),
              ),
            ),
          ),
          _Row(t.vatIncl, child: _Switch(s.b('vatIncl'), (v) => repo.set('vatIncl', v ? '1' : '0'))),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------- WhatsApp

class _WhatsAppSec extends ConsumerStatefulWidget {
  const _WhatsAppSec();
  @override
  ConsumerState<_WhatsAppSec> createState() => _WhatsAppSecState();
}

class _WhatsAppSecState extends ConsumerState<_WhatsAppSec> {
  String kind = 'conf';
  late String lang = ref.read(settingsProvider).lang;
  late final ctl = TextEditingController(text: ref.read(settingsProvider).s(_key));
  final focus = FocusNode();
  Timer? _t;
  String? _pendingKey;

  String get _key => 'tpl.$kind.$lang';

  /// Saves the text being edited, then switches to another message or language.
  void _switchTo({String? kind, String? lang}) {
    _flush();
    setState(() {
      this.kind = kind ?? this.kind;
      this.lang = lang ?? this.lang;
      ctl.text = ref.read(settingsProvider).s(_key);
    });
  }

  void _changed() {
    _pendingKey = _key;
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 500), _flush);
    setState(() {});
  }

  void _flush() {
    _t?.cancel();
    final k = _pendingKey;
    if (k == null) return;
    _pendingKey = null;
    ref.read(settingsRepoProvider).set(k, ctl.text);
  }

  void _insert(String tag) {
    final v = ctl.value;
    final sel = v.selection.isValid ? v.selection : TextSelection.collapsed(offset: v.text.length);
    ctl.value = TextEditingValue(
      text: v.text.replaceRange(sel.start, sel.end, '{$tag}'),
      selection: TextSelection.collapsed(offset: sel.start + tag.length + 2),
    );
    focus.requestFocus();
    _changed();
  }

  @override
  void dispose() {
    _flush();
    ctl.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider), s = ref.watch(settingsProvider);
    final ar = lang == 'ar';
    final tags = kind == 'conf' ? const ['name', 'id', 'items', 'due', 'total', 'remaining', 'shop'] : const ['name', 'balance', 'shop'];
    final sample = fillTemplate(ctl.text, {
      'name': ar ? 'رنا' : 'Rana',
      'id': 'R-301',
      'items': ar ? '5 كغ صدر دجاج، 2 كغ شيش طاووق' : '5 kg Chicken breast, 2 kg Shish tawouk',
      'due': ar ? 'اليوم 17:00' : 'today 17:00',
      'total': f.money(5550),
      'remaining': f.money(3550),
      'balance': f.money(4200),
      'shop': s.shop,
    });
    final mutInk = c.dark ? Colors.white60 : const Color(0xFF6B6560);
    final editor = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AoInput(
          controller: ctl,
          focusNode: focus,
          maxLines: 5,
          height: 124,
          fontSize: 14,
          dir: ar ? TextDirection.rtl : TextDirection.ltr,
          onChanged: (_) => _changed(),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(t.insertT, style: TextStyle(fontSize: 12.5, color: c.mut)),
            for (final x in tags)
              Hover(
                onTap: () => _insert(x),
                builder: (context, h) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: h ? c.rowHover : c.card2,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: c.line),
                  ),
                  child: Text(
                    '+ ${trKey(t, 'ph_$x')}',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.ink2),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AoButton(
              label: ar ? t.enVersion : t.arVersion,
              icon: 'globe',
              size: BtnSize.sm,
              onTap: () => _switchTo(lang: ar ? 'en' : 'ar'),
            ),
            AoButton(
              label: t.resetDefault,
              icon: 'refresh',
              size: BtnSize.sm,
              kind: BtnKind.ghost,
              onTap: () {
                ctl.text = AppSettings.defaults[_key] ?? '';
                _changed();
              },
            ),
          ],
        ),
      ],
    );
    final preview = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.dark ? const Color(0xFF0B141A) : const Color(0xFFEFE7DD), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.previewCap,
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: .4, color: mutInk),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 236),
              padding: const EdgeInsets.fromLTRB(11, 9, 11, 7),
              decoration: BoxDecoration(
                color: c.dark ? const Color(0xFF005C4B) : const Color(0xFFDCF8C6),
                borderRadius: const BorderRadiusDirectional.only(
                  topStart: Radius.circular(12),
                  topEnd: Radius.circular(12),
                  bottomStart: Radius.circular(12),
                  bottomEnd: Radius.circular(2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    sample,
                    textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
                    style: TextStyle(fontSize: 13, height: 1.5, color: c.dark ? Colors.white : const Color(0xFF1C1917)),
                  ),
                  Text(
                    '09:41',
                    textAlign: TextAlign.end,
                    style: TextStyle(fontSize: 11, color: mutInk, fontFeatures: tabular),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    return _Sec(
      t.templates,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(t.cc, style: TextStyle(fontSize: 13, color: c.mut)),
          const SizedBox(width: 8),
          const SizedBox(width: 96, child: _SetInput('cc', number: true, dir: TextDirection.ltr)),
        ],
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SizedBox(
                  width: 380,
                  child: Seg<String>(
                    small: true,
                    items: [SegItem('conf', t.tabBooked), SegItem('debt', t.tpl_debt)],
                    value: kind,
                    onChanged: (v) => _switchTo(kind: v),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, k) => k.maxWidth < 620
                    ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [editor, const SizedBox(height: 14), preview])
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: editor),
                          const SizedBox(width: 18),
                          SizedBox(width: 270, child: preview),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- backups

class _BackupSec extends ConsumerStatefulWidget {
  const _BackupSec();
  @override
  ConsumerState<_BackupSec> createState() => _BackupSecState();
}

class _BackupSecState extends ConsumerState<_BackupSec> {
  bool busy = false;
  bool? driveOn;
  late Future<List<File>> recent = ref.read(backupProvider).files();

  @override
  void initState() {
    super.initState();
    _checkDrive();
  }

  Future<void> _checkDrive() async {
    final v = await ref.read(backupProvider).drive.connected;
    if (mounted) setState(() => driveOn = v);
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() => busy = true);
    try {
      await f();
    } catch (e) {
      if (mounted) Toast.show(context, '${context.t.errorT}: $e', bad: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _backupNow() => _run(() async {
    final f = await ref.read(backupProvider).backupNow();
    if (!mounted) return;
    setState(() => recent = ref.read(backupProvider).files());
    Toast.show(context, '${context.t.backupDone} · ${p.basename(f.path)}');
  });

  Future<void> _openFolder() async {
    final dir = ref.read(backupProvider).folder;
    await dir.create(recursive: true);
    await Process.start('explorer', [dir.path]);
  }

  /// Opens the backup (asking for its password if needed), confirms, then restores.
  Future<void> _restoreBytes(Uint8List data) => restoreBytes(context, ref, data);

  Future<void> _restoreFile() => restoreFromFile(context, ref);

  Future<void> _connectDrive() => _run(() async {
    Toast.show(context, context.t.driveWait);
    await ref.read(backupProvider).drive.connect();
    await _checkDrive();
    if (mounted) Toast.show(context, context.t.driveConnected);
  });

  Future<void> _restoreDrive() => _run(() async {
    final t = context.t;
    final b = ref.read(backupProvider);
    final list = await b.drive.list();
    if (!mounted) return;
    if (list.isEmpty) return Toast.show(context, t.noBackups, bad: true);
    final id = await showMz<String>(context, (ctx) {
      final f = ref.read(fmtProvider);
      return DialogShell(
        title: t.pickBackup,
        body: [
          Column(
            children: [
              for (var i = 0; i < list.length; i++)
                ListRow(
                  first: i == 0,
                  onTap: () => Navigator.pop(ctx, list[i].$1),
                  children: [
                    const ToneIcon('cloud', tone: 'blue'),
                    TitleSub(list[i].$2, list[i].$3 == null ? null : f.dateTime(list[i].$3!.toLocal())),
                  ],
                ),
            ],
          ),
        ],
      );
    });
    if (id == null) return;
    final data = await b.drive.download(id);
    await _restoreBytes(data);
  });

  static String _size(int b) => b >= 1 << 20 ? '${(b / (1 << 20)).toStringAsFixed(1)} MB' : '${(b / 1024).ceil()} KB';

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c, s = ref.watch(settingsProvider), f = ref.watch(fmtProvider), repo = ref.read(settingsRepoProvider);
    final last = DateTime.tryParse(s.s('backup.last'));
    final fg = last != null ? c.ok : c.warn;
    final banner = Container(
      margin: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: last != null ? c.okBg : c.warnBg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(10)),
            child: AoIcon('shield', size: 18, stroke: 2, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  last != null ? t.backedUp(f.dateTime(last.toLocal())) : t.noBackupYet,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: fg),
                ),
                Text(t.backupFolder, style: TextStyle(fontSize: 12.5, color: fg)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AoButton(label: t.backupNow, icon: 'download', kind: BtnKind.pri, onTap: busy ? null : _backupNow),
        ],
      ),
    );
    final Widget drive;
    if (!driveConfigured) {
      drive = Text(t.driveNotSet, style: TextStyle(fontSize: 13, color: c.mut));
    } else if (driveOn == true) {
      drive = Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle, size: 16, color: c.ok),
              const SizedBox(width: 6),
              Text(
                t.driveConnected,
                style: TextStyle(fontSize: 13, color: c.ok, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          AoButton(label: t.restoreDrive, icon: 'cloud', size: BtnSize.sm, onTap: busy ? null : _restoreDrive),
          AoButton(
            label: t.driveDisconnect,
            size: BtnSize.sm,
            kind: BtnKind.ghost,
            onTap: () async {
              await ref.read(backupProvider).drive.disconnect();
              await _checkDrive();
            },
          ),
        ],
      );
    } else {
      drive = Row(
        children: [
          Expanded(
            child: Text(t.notConnected, style: TextStyle(fontSize: 13, color: c.mut)),
          ),
          AoButton(label: t.driveConnect, icon: 'cloud', onTap: busy ? null : _connectDrive),
        ],
      );
    }
    return _Sec(
      t.backupsT,
      children: [
        banner,
        _Row('Google Drive', help: t.driveHelp, child: drive),
        if (driveConfigured && driveOn == true) _Row(t.driveAuto, child: _Switch(s.b('drive.auto'), (v) => repo.set('drive.auto', v ? '1' : '0'))),
        _Row(
          t.backupPw,
          help: t.backupPwHint,
          child: _SetInput('backup.password', obscure: true, hint: t.optional),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: FutureBuilder<List<File>>(
            future: recent,
            builder: (context, snap) {
              final fs = (snap.data ?? const <File>[]).take(3).toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Text(t.recentBackups, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                      Wrap(
                        spacing: 8,
                        children: [
                          AoButton(label: t.openFolder, icon: 'folder', size: BtnSize.sm, onTap: _openFolder),
                          AoButton(label: t.restoreFile, icon: 'upload', size: BtnSize.sm, onTap: busy ? null : _restoreFile),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (fs.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(t.noBackups, style: TextStyle(fontSize: 13, color: c.mut)),
                    ),
                  for (final file in fs)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: c.line)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              f.dateTime(file.statSync().modified),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, fontFeatures: tabular),
                            ),
                          ),
                          SizedBox(
                            width: 80,
                            child: Text(
                              _size(file.lengthSync()),
                              style: TextStyle(fontSize: 13, color: c.mut, fontFeatures: tabular),
                            ),
                          ),
                          AoButton(
                            label: t.restoreShort,
                            size: BtnSize.sm,
                            kind: BtnKind.ghost,
                            onTap: busy ? null : () async => _restoreBytes(await file.readAsBytes()),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- employees

class _UsersSec extends ConsumerWidget {
  const _UsersSec();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c;
    final users = ref.watch(usersProvider).valueOrNull ?? const <User>[];
    final roles = {for (final r in ref.watch(rolesProvider).valueOrNull ?? const <Role>[]) r.id: r};
    return _Sec(
      t.usersT,
      trailing: AoButton(label: t.addUser, icon: 'plus', size: BtnSize.sm, kind: BtnKind.pri, onTap: () => showUserEditor(context)),
      children: [
        for (final u in users)
          Hover(
            onTap: () => showUserEditor(context, user: u),
            pressScale: 1,
            builder: (context, h) {
              final role = roles[u.roleId];
              final owner = role?.isOwner ?? false;
              final pages = _pagePerms.where(Perm.parse(u.permissions ?? role?.permissions ?? '').contains).length;
              return Container(
                color: h ? c.rowHover : null,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    Avatar(u.displayName, size: 34),
                    const SizedBox(width: 12),
                    TitleSub(u.displayName, '@${u.username}'),
                    if (!u.active) ...[Pill(t.disabled, tone: 'grey'), const SizedBox(width: 8)],
                    Pill(owner ? t.owner : t.nPages('$pages'), tone: owner ? 'red' : 'grey'),
                    const SizedBox(width: 12),
                    AoIcon('edit', size: 16, color: c.mut),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

/// The pages an employee can be given, in rail order, with the permission that opens each.
/// Settings stands for the shop settings (anyone can open the page for language and look).
const _pageViews = ['dashboard', 'pos', 'reservations', 'invoices', 'purchases', 'accounts', 'inventory', 'reports', 'settings'];
Perm _permFor(String view) => view == 'settings' ? Perm.settings : pagePerm[view]!;
final _pagePerms = [for (final v in _pageViews) _permFor(v)];

/// Extra rights on top of pages.
const _extraPerms = [Perm.discount, Perm.credit, Perm.editInvoices, Perm.backups, Perm.users];

/// Quick fills for the editor.
const _presetCashier = {Perm.sell, Perm.reservations, Perm.invoices, Perm.payments};
const _presetManager = {
  Perm.dashboard,
  Perm.sell,
  Perm.discount,
  Perm.credit,
  Perm.reservations,
  Perm.invoices,
  Perm.payments,
  Perm.purchases,
  Perm.inventory,
  Perm.reports,
};

Future<void> showUserEditor(BuildContext context, {User? user}) => showMz(context, (ctx) => _UserEditor(user: user));

/// Add or edit an employee: name, sign-in, and exactly which pages they may open.
class _UserEditor extends ConsumerStatefulWidget {
  const _UserEditor({this.user});
  final User? user;
  @override
  ConsumerState<_UserEditor> createState() => _UserEditorState();
}

class _UserEditorState extends ConsumerState<_UserEditor> {
  late final name = TextEditingController(text: widget.user?.displayName ?? ''), username = TextEditingController(text: widget.user?.username ?? '');
  final pw = TextEditingController(), pin = TextEditingController();
  late bool active = widget.user?.active ?? true;
  Set<Perm>? perms;
  bool busy = false;

  @override
  void dispose() {
    for (final x in [name, username, pw, pin]) {
      x.dispose();
    }
    super.dispose();
  }

  Future<void> _save(bool owner) async {
    final t = context.t;
    if (name.text.trim().isEmpty) return Toast.show(context, t.needName, bad: true);
    if (username.text.trim().isEmpty) return Toast.show(context, t.needUsername, bad: true);
    if (widget.user == null && pw.text.length < 6) return Toast.show(context, t.pwShort, bad: true);
    if (pw.text.isNotEmpty && pw.text.length < 6) return Toast.show(context, t.pwShort, bad: true);
    if (pin.text.isNotEmpty && !RegExp(r'^\d{4,6}$').hasMatch(pin.text)) return Toast.show(context, t.pinBad, bad: true);
    if (!owner && !_pagePerms.any(perms!.contains)) return Toast.show(context, t.needPage, bad: true);
    final repo = ref.read(authRepoProvider);
    final me = ref.read(sessionProvider)?.user.id;
    setState(() => busy = true);
    final ok = await repo.saveUser(
      id: widget.user?.id,
      username: username.text.trim(),
      name: name.text.trim(),
      roleId: widget.user?.roleId ?? await repo.staffRoleId(),
      password: pw.text.isEmpty ? null : pw.text,
      pin: pin.text.isEmpty ? null : pin.text,
      active: widget.user?.id == me ? true : active,
      perms: owner ? null : perms,
    );
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok) return Toast.show(context, t.usernameTaken, bad: true);
    ref.invalidate(usersProvider);
    Navigator.pop(context);
    Toast.show(context, t.userSaved);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, c = context.c;
    final roles = ref.watch(rolesProvider).valueOrNull ?? const <Role>[];
    final role = roles.where((r) => r.id == widget.user?.roleId).firstOrNull;
    final owner = role?.isOwner ?? false;
    final session = ref.watch(sessionProvider);
    final isMe = widget.user?.id == session?.user.id;
    // New employees start as cashiers; older accounts start from their role's list.
    perms ??= widget.user == null ? {..._presetCashier} : Perm.parse(widget.user!.permissions ?? role?.permissions ?? '');
    final p = perms!;
    // Only the owner hands out the rights to manage employees, backups and invoices, and nobody changes
    // their own access.
    final locked = owner || isMe;
    bool may(Perm x) => !locked && ((session?.isOwner ?? false) || (x != Perm.users && x != Perm.backups && x != Perm.editInvoices));
    void toggle(Perm x) => setState(() => p.contains(x) ? p.remove(x) : p.add(x));
    void fill(Set<Perm> s) => setState(() {
      p
        ..removeWhere((x) => may(x))
        ..addAll(s.where(may));
    });

    Widget tile(String view) {
      final x = _permFor(view), on = owner || p.contains(x), enabled = may(x);
      return Hover(
        onTap: enabled ? () => toggle(x) : null,
        pressScale: 1,
        builder: (context, h) => Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: on ? c.markSoft : (h && enabled ? c.rowHover : c.card),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: on ? c.accent : c.line, width: on ? 1.5 : 1),
          ),
          child: Row(
            children: [
              AoIcon(pageIcons[view]!, size: 18, color: on ? c.chipInk : c.mut),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  view == 'settings' ? t.shopSettingsPg : trKey(t, 'rl_$view'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: on ? c.ink : c.ink2),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: on ? c.accent : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: on ? c.accent : c.line2, width: 1.5),
                ),
                child: on ? Center(child: AoIcon('check', size: 12, stroke: 3, color: c.onAccent)) : null,
              ),
            ],
          ),
        ),
      );
    }

    Widget head(String s) => Text(s, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700));
    return DialogShell(
      title: widget.user == null ? t.addUser : t.editUser,
      maxWidth: 620,
      body: [
        _two(
          Field(
            t.name,
            child: AoInput(controller: name, autofocus: widget.user == null),
          ),
          Field(
            t.username,
            child: AoInput(controller: username, dir: TextDirection.ltr),
          ),
        ),
        _two(
          Field(
            widget.user == null ? t.password : t.newPassword,
            child: AoInput(controller: pw, obscure: true, dir: TextDirection.ltr),
          ),
          Field(
            t.pinOptional,
            child: AoInput(controller: pin, obscure: true, number: true, decimal: false, dir: TextDirection.ltr),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(child: head(t.pagesTitle)),
            if (!locked) ...[
              Text(t.quickFill, style: TextStyle(fontSize: 12.5, color: c.mut)),
              const SizedBox(width: 6),
              for (final (label, set) in [
                (t.preCashier, _presetCashier),
                (t.preManager, _presetManager),
                (t.preAll, {..._pagePerms, ...p.where((x) => _extraPerms.contains(x))}),
              ]) ...[const SizedBox(width: 6), AoButton(label: label, size: BtnSize.sm, onTap: () => fill(set))],
            ],
          ],
        ),
        if (locked) Note(owner ? t.ownerAll : t.ownAccess, icon: 'lock'),
        LayoutBuilder(
          builder: (context, k) {
            final cols = k.maxWidth >= 520 ? 3 : 2;
            final w = (k.maxWidth - 8 * (cols - 1)) / cols;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final v in _pageViews) SizedBox(width: w, child: tile(v))],
            );
          },
        ),
        const SizedBox(height: 4),
        head(t.alsoAllowed),
        Column(
          children: [
            for (final x in _extraPerms)
              Opacity(
                opacity: may(x) || owner ? 1 : .5,
                child: AoToggle(label: trKey(t, 'perm_${x.name}'), value: owner || p.contains(x), onChanged: may(x) ? (_) => toggle(x) : (_) {}),
              ),
          ],
        ),
        if (!isMe && widget.user != null) AoToggle(label: t.active, value: active, onChanged: (v) => setState(() => active = v)),
      ],
      actions: [
        AoButton(label: t.cancel, onTap: () => Navigator.pop(context)),
        AoButton(label: t.save, icon: 'check', kind: BtnKind.pri, onTap: busy ? null : () => _save(owner)),
      ],
    );
  }
}

// ---------------------------------------------------------------- license & data

class _LicenseSec extends ConsumerWidget {
  const _LicenseSec();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c, f = ref.watch(fmtProvider);
    final g = ref.watch(gateProvider);
    final l = g.license;
    const val = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);
    return _Sec(
      t.licenseT,
      trailing: Text(t.version('1.0.0'), style: TextStyle(fontSize: 12.5, color: c.mut)),
      children: [
        if (l != null) ...[
          _Row(t.licensedTo, child: Text(l.shop, style: val)),
          _Row(t.edition, child: Text(l.edition, style: val)),
          _Row(t.issued, child: Text(f.mediumDate(l.issued), style: val)),
        ],
        _Row(
          t.machineId,
          child: Row(
            children: [
              Expanded(
                child: SelectableText(g.machineId, style: val.copyWith(fontFeatures: tabular)),
              ),
              const SizedBox(width: 8),
              AoButton(
                label: t.copyId,
                icon: 'copy',
                size: BtnSize.sm,
                onTap: () {
                  Clipboard.setData(ClipboardData(text: g.machineId));
                  Toast.show(context, t.copied);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DangerSec extends ConsumerWidget {
  const _DangerSec();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t, c = context.c;
    final db = ref.read(dbProvider);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.red.withValues(alpha: .35)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.dangerZone,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: c.red),
              ),
              Text(t.dangerHelp, style: TextStyle(fontSize: 12.5, color: c.mut)),
            ],
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              AoButton(
                label: t.resetSample,
                icon: 'refresh',
                onTap: () async {
                  if (!await confirmDialog(context, title: t.resetSample, message: t.resetQ, ok: t.resetSample)) return;
                  await seedSampleData(db);
                  if (context.mounted) Toast.show(context, t.resetDone);
                },
              ),
              AoButton(
                label: t.clearAll,
                icon: 'trash',
                kind: BtnKind.danger,
                onTap: () async {
                  if (!await confirmDialog(context, title: t.clearAll, message: t.clearAllQ, ok: t.clearAll, danger: true)) return;
                  await clearShopData(db);
                  await seedCategories(db);
                  if (context.mounted) Toast.show(context, t.clearDone);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
