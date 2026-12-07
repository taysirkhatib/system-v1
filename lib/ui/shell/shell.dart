import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common.dart';
import '../widgets/alerts_list.dart';
import 'command_palette.dart';

/// Sidebar folded or open. Set right away when the button is pressed (then saved), so the
/// animation starts without waiting for the database.
final sideCollapsedProvider = StateProvider<bool?>((ref) => null);

const _sideOpen = 264.0, _sideFolded = 84.0;

/// App frame: sidebar on the start side, then the canvas panel with the top bar and the page.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.view, required this.child});
  final String view;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> with SingleTickerProviderStateMixin {
  late final AnimationController _side = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  late final Animation<double> _sideCurve = CurvedAnimation(parent: _side, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
  bool? _target;

  /// Whether the sidebar shows its full content (true from the first frame of opening until the
  /// last frame of folding). Changes twice per slide, so the sidebar is rebuilt only then.
  final _open = ValueNotifier<bool>(true);

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    _side.addListener(() => _open.value = _side.value > 0);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _side.dispose();
    _open.dispose();
    super.dispose();
  }

  /// 1 = open, 0 = folded. Jumps on the first build, animates afterwards.
  void _syncSide(bool collapsed) {
    if (_target == collapsed) return;
    final first = _target == null;
    _target = collapsed;
    if (first) {
      _side.value = collapsed ? 0 : 1;
    } else if (collapsed) {
      _side.reverse();
    } else {
      _side.forward();
    }
  }

  bool _onKey(KeyEvent e) {
    if (e is! KeyDownEvent || !mounted) return false;
    final kb = HardwareKeyboard.instance;
    final route = ModalRoute.of(context);
    final top = route?.isCurrent ?? true;
    if (kb.isControlPressed && e.logicalKey == LogicalKeyboardKey.keyK) {
      if (top) openCommandPalette(context);
      return true;
    }
    if (kb.isAltPressed) {
      const digits = [
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.digit2,
        LogicalKeyboardKey.digit3,
        LogicalKeyboardKey.digit4,
        LogicalKeyboardKey.digit5,
        LogicalKeyboardKey.digit6,
        LogicalKeyboardKey.digit7,
        LogicalKeyboardKey.digit8,
        LogicalKeyboardKey.digit9,
      ];
      final i = digits.indexOf(e.logicalKey);
      if (i >= 0) {
        final v = pageOrder[i];
        final s = ref.read(sessionProvider);
        if (s != null && s.canPage(v)) {
          Navigator.of(context, rootNavigator: true).popUntil((r) => r is! PopupRoute);
          goPage(context, v);
        }
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final s = ref.watch(settingsProvider);
    final width = MediaQuery.sizeOf(context).width;
    final collapsed = (ref.watch(sideCollapsedProvider) ?? s.sideCollapsed) || width < 1100;
    _syncSide(collapsed);
    // Made once per build (not per frame), so the slide only moves and clips them.
    final side = ClipRect(
      child: ValueListenableBuilder<bool>(
        valueListenable: _open,
        builder: (context, open, _) => OverflowBox(
          alignment: AlignmentDirectional.topStart,
          minWidth: open ? _sideOpen : _sideFolded,
          maxWidth: open ? _sideOpen : _sideFolded,
          child: RepaintBoundary(child: Sidebar(view: widget.view, collapsed: !open)),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: c.bg,
      body: Stack(children: [
        // Soft red and amber glows behind the sidebar.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(center: const AlignmentDirectional(-1, -1).resolve(Directionality.of(context)), radius: .9, colors: [c.glowRed, c.glowRed.withValues(alpha: 0)]),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(center: const AlignmentDirectional(-1, 1).resolve(Directionality.of(context)), radius: .8, colors: [c.glowAmber, c.glowAmber.withValues(alpha: 0)]),
            ),
          ),
        ),
        // Smooth slide: per frame only the sidebar's clip and the panel's position change. The panel
        // keeps one width while sliding (the folded-sidebar width, so it always reaches the window
        // edge) and is laid out once at its final width when the slide ends: no relayout or repaint
        // of the page on every frame.
        LayoutBuilder(
          builder: (context, k) => AnimatedBuilder(
            animation: _sideCurve,
            child: RepaintBoundary(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: c.canvas,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: c.line),
                  boxShadow: const [
                    BoxShadow(color: Color(0x0A101828), blurRadius: 2, offset: Offset(0, 1)),
                    BoxShadow(color: Color(0x47101828), blurRadius: 60, offset: Offset(0, 24), spreadRadius: -32),
                  ],
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  // The full app bar (shop logo, date, search, alerts) is on the Dashboard only; other
                  // pages show just their icon and title in a slim header, leaving more height.
                  if (widget.view == 'dashboard') TopBar(view: widget.view),
                  Expanded(child: RepaintBoundary(child: widget.child)),
                ]),
              ),
            ),
            builder: (context, panel) {
              final w = _sideFolded + (_sideOpen - _sideFolded) * _sideCurve.value;
              final pw = (_side.isAnimating ? k.maxWidth - _sideFolded : k.maxWidth - w) - 12;
              return Stack(clipBehavior: Clip.hardEdge, children: [
                PositionedDirectional(
                  start: 0,
                  top: 0,
                  bottom: 0,
                  width: w,
                  child: side,
                ),
                PositionedDirectional(start: w, top: 12, bottom: 12, width: pw, child: panel!),
              ]);
            },
          ),
        ),
      ]),
    );
  }
}

class Sidebar extends ConsumerWidget {
  const Sidebar({super.key, required this.view, required this.collapsed});
  final String view;
  final bool collapsed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c, t = context.t;
    final session = ref.watch(sessionProvider);
    final res = ref.watch(reservationsProvider).valueOrNull ?? const <ResView>[];
    final active = res.where((r) => r.active).length;
    final ready = res.where((r) => r.r.status == 'ready').length;
    final shop = ref.watch(settingsProvider).shop;
    const groups = [
      ('g_ops', ['dashboard', 'pos', 'reservations']),
      ('g_money', ['invoices', 'purchases', 'accounts']),
      ('g_stock', ['inventory', 'reports']),
      ('g_sys', ['settings']),
    ];
    Widget group(String g, List<String> vs) {
      final allowed = vs.where((v) => session?.canPage(v) ?? false).toList();
      if (allowed.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        collapsed
            ? Padding(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8), child: Container(height: 1, color: c.line2))
            : Padding(
                padding: const EdgeInsets.fromLTRB(10, 14, 10, 6),
                child: Text(trKey(t, g), maxLines: 1, style: TextStyle(fontSize: 12, color: c.mut, fontWeight: FontWeight.w500)),
              ),
        for (final v in allowed) _NavItem(view: v, on: v == view, collapsed: collapsed, badge: v == 'reservations' && active > 0 ? active : null),
      ]);
    }

    return LayoutBuilder(builder: (context, cs) {
      final showCard = ready > 0 && !collapsed && cs.maxHeight >= 800;
      return Padding(
        padding: EdgeInsetsDirectional.fromSTEB(collapsed ? 14 : 16, 18, collapsed ? 10 : 14, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // brand
          SizedBox(
            height: collapsed ? 96 : 60,
            child: Flex(
              direction: collapsed ? Axis.vertical : Axis.horizontal,
              mainAxisAlignment: collapsed ? MainAxisAlignment.start : MainAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(begin: Alignment(-.4, -1), end: Alignment(.4, 1), colors: [Color(0xFFE0473D), Color(0xFFA8231D)]),
                    boxShadow: const [BoxShadow(color: Color(0xB3A8231D), blurRadius: 18, offset: Offset(0, 8), spreadRadius: -8)],
                  ),
                  alignment: Alignment.center,
                  child: const MzIcon('scale', size: 22, color: Colors.white),
                ),
                if (!collapsed) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(t.app, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -.18, height: 1.15)),
                      Text(t.tagline, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: c.mut)),
                    ]),
                  ),
                ] else
                  const SizedBox(height: 10),
                Hover(
                  tooltip: collapsed ? t.expand : t.collapse,
                  onTap: () {
                    ref.read(sideCollapsedProvider.notifier).state = !collapsed;
                    ref.read(settingsRepoProvider).set('side', collapsed ? '0' : '1');
                  },
                  builder: (context, h) => Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.line2)),
                    child: MzIcon('panel', size: 18, color: h ? c.ink : c.mut, flip: true),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
              child: CustomScrollView(slivers: [
                SliverList.list(children: [for (final g in groups.take(3)) group(g.$1, g.$2)]),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Spacer(),
                    group(groups[3].$1, groups[3].$2),
                    if (showCard) ...[const SizedBox(height: 12), _ReadyCard(count: ready)],
                  ]),
                ),
              ]),
            ),
          ),
          // account
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line2))),
            child: Row(mainAxisAlignment: collapsed ? MainAxisAlignment.center : MainAxisAlignment.start, children: [
              Tooltip(message: session?.user.displayName ?? shop, child: Avatar(session?.user.displayName ?? shop, size: 36)),
              if (!collapsed) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(session?.user.displayName ?? shop, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                    Text(session?.role.isOwner == true ? t.owner : (session?.role.name ?? ''), maxLines: 1, style: TextStyle(fontSize: 12, color: c.mut)),
                  ]),
                ),
                MzButton(icon: 'logout', kind: BtnKind.ghost, size: BtnSize.sm, tooltip: t.signOut, flipIcon: true, onTap: () => ref.read(gateProvider).signOut()),
              ],
            ]),
          ),
        ]),
      );
    });
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.view, required this.on, required this.collapsed, this.badge});
  final String view;
  final bool on, collapsed;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final label = trKey(context.t, view);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Hover(
        onTap: () => goPage(context, view),
        tooltip: collapsed ? label : null,
        pressScale: .98,
        builder: (context, h) {
          final circle = AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? null : c.card,
              gradient: on ? const LinearGradient(begin: Alignment(-.5, -1), end: Alignment(.5, 1), colors: [kRedA, kRedB]) : null,
              border: Border.all(color: on ? Colors.transparent : c.line2),
              boxShadow: on ? const [BoxShadow(color: Color(0x99B3261F), blurRadius: 10, offset: Offset(0, 4), spreadRadius: -4)] : null,
            ),
            child: MzIcon(pageIcons[view]!, size: 16, color: on ? Colors.white : c.ink2),
          );
          final badgeW = badge == null
              ? null
              : Container(
                  constraints: BoxConstraints(minWidth: collapsed ? 17 : 20),
                  height: collapsed ? 17 : 20,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.inkBtn, borderRadius: BorderRadius.circular(99)),
                  child: Text('$badge', style: TextStyle(color: c.onInkBtn, fontSize: collapsed ? 10 : 11.5, fontWeight: FontWeight.w700)),
                );
          return AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 44,
            width: collapsed ? 46 : null,
            margin: collapsed ? const EdgeInsets.symmetric(horizontal: 6) : null,
            padding: collapsed ? EdgeInsets.zero : const EdgeInsetsDirectional.fromSTEB(6, 0, 10, 0),
            decoration: BoxDecoration(
              color: on ? c.card : (h ? (c.dark ? Colors.white.withValues(alpha: .04) : Colors.white.withValues(alpha: .6)) : null),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: on ? c.line : Colors.transparent),
              boxShadow: on
                  ? const [
                      BoxShadow(color: Color(0x0D101828), blurRadius: 2, offset: Offset(0, 1)),
                      BoxShadow(color: Color(0x38101828), blurRadius: 18, offset: Offset(0, 8), spreadRadius: -10),
                    ]
                  : null,
            ),
            child: collapsed
                ? Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                    circle,
                    if (badgeW != null) PositionedDirectional(top: 0, end: -2, child: badgeW),
                  ])
                : Row(children: [
                    circle,
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, fontWeight: on ? FontWeight.w600 : FontWeight.w500, color: on ? c.ink : c.ink2)),
                    ),
                    if (badgeW != null)
                      badgeW
                    else
                      AnimatedOpacity(
                        opacity: h ? 1 : 0,
                        duration: const Duration(milliseconds: 150),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(6), border: Border.all(color: c.line2)),
                          child: Text('Alt ${pageOrder.indexOf(view) + 1}', style: TextStyle(fontSize: 11, color: c.mut, height: 1.6)),
                        ),
                      ),
                  ]),
          );
        },
      ),
    );
  }
}

class _ReadyCard extends StatelessWidget {
  const _ReadyCard({required this.count});
  final int count;
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.all(14),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(begin: Alignment(-.6, -1), end: Alignment(.6, 1), stops: [0, .62, 1], colors: [Color(0xFF3A1416), Color(0xFF7A1E1A), kRedB]),
      ),
      child: Stack(clipBehavior: Clip.none, children: [
        PositionedDirectional(
          end: -64,
          top: -74,
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Colors.white.withValues(alpha: .2), Colors.white.withValues(alpha: 0)], stops: const [0, .65])),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.readyPickup, style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 12.5)),
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 10),
            child: Text(t.ordersN('$count'), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700, height: 1.2)),
          ),
          Hover(
            onTap: () => goPage(context, 'reservations', {'tab': 'ready'}),
            builder: (context, h) => Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: h ? const Color(0xFFF5F5F7) : Colors.white, borderRadius: BorderRadius.circular(99)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(t.openOrders, style: const TextStyle(color: Color(0xFF1A1416), fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(width: 6),
                const MzIcon('arrow', size: 16, color: Color(0xFF1A1416), flip: true),
              ]),
            ),
          ),
        ]),
      ]),
    );
  }
}

/// Shop logo + name | page name and date | Search (Ctrl+K) and the alerts bell.
class TopBar extends ConsumerWidget {
  const TopBar({super.key, required this.view});
  final String view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c, t = context.t;
    final s = ref.watch(settingsProvider);
    final f = ref.watch(fmtProvider);
    final alerts = ref.watch(alertsProvider).valueOrNull?.length ?? 0;
    final words = s.shop.trim().split(RegExp(r'\s+'));
    final l1 = words.first, l2 = words.skip(1).join(' ');
    final narrow = MediaQuery.sizeOf(context).width < 1180;
    final shadow = const [
      BoxShadow(color: Color(0x0F101828), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x47101828), blurRadius: 22, offset: Offset(0, 8), spreadRadius: -12),
    ];
    return Container(
      constraints: const BoxConstraints(minHeight: 88),
      padding: const EdgeInsets.fromLTRB(28, 16, 28, 8),
      color: c.canvas,
      child: Row(children: [
        Hover(
          onTap: () => goPage(context, 'dashboard'),
          builder: (context, h) => Row(children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.card,
                border: Border.all(color: c.wordmark, width: 2),
                boxShadow: const [BoxShadow(color: Color(0x99A4231D), blurRadius: 16, offset: Offset(0, 6), spreadRadius: -10)],
              ),
              child: MzIcon('scale', size: 23, stroke: 2, color: c.wordmark),
            ),
            const SizedBox(width: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: Text(
                l2.isEmpty ? l1.toUpperCase() : '${l1.toUpperCase()}\n${l2.toUpperCase()}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, letterSpacing: .78, height: 1.02, color: c.wordmark),
              ),
            ),
          ]),
        ),
        const SizedBox(width: 18),
        Container(width: 1, height: 40, color: c.line2),
        const SizedBox(width: 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              MzIcon(pageIcons[view]!, size: 18, color: c.mut),
              const SizedBox(width: 8),
              Flexible(child: Text(trKey(t, view), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -.17))),
            ]),
            const SizedBox(height: 3),
            Text(f.longDate(DateTime.now()), maxLines: 1, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.dateRed)),
          ]),
        ),
        const SizedBox(width: 18),
        Hover(
          onTap: () => openCommandPalette(context),
          tooltip: t.searchAll,
          builder: (context, h) => AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 50,
            constraints: BoxConstraints(minWidth: narrow ? 220 : 300),
            padding: const EdgeInsetsDirectional.fromSTEB(22, 0, 18, 0),
            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(99), boxShadow: h ? c.shadowLift : shadow),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(t.search7, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.ink)),
              const SizedBox(width: 40),
              if (!narrow) ...[
                for (final k in ['Ctrl', 'K'])
                  Container(
                    margin: const EdgeInsetsDirectional.only(end: 3),
                    constraints: const BoxConstraints(minWidth: 24),
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(7), border: Border.all(color: c.line2)),
                    child: Text(k, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.mut)),
                  ),
                const SizedBox(width: 9),
              ],
              MzIcon('search', size: 20, color: c.ink),
            ]),
          ),
        ),
        const SizedBox(width: 18),
        Hover(
          onTap: () => showAlertsDialog(context),
          tooltip: t.alerts,
          builder: (context, h) => Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 50,
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.card, shape: BoxShape.circle, boxShadow: h ? c.shadowLift : shadow),
              child: MzIcon('bell', size: 21, color: c.ink),
            ),
            if (alerts > 0)
              PositionedDirectional(
                top: -3,
                end: -3,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 20),
                  height: 20,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: kRedA, borderRadius: BorderRadius.circular(99), border: Border.all(color: c.canvas, width: 2)),
                  child: Text('$alerts', style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}
