import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../common.dart';

const railWidth = 96.0;

/// App frame: the touch rail on the start side, then the page.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.view, required this.child});
  final String view;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  bool _onKey(KeyEvent e) {
    if (e is! KeyDownEvent || !mounted) return false;
    final kb = HardwareKeyboard.instance;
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
    return Scaffold(
      backgroundColor: c.canvas,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RepaintBoundary(child: TouchRail(view: widget.view)),
          Expanded(
            child: RepaintBoundary(
              child: ColoredBox(color: c.canvas, child: widget.child),
            ),
          ),
        ],
      ),
    );
  }
}

/// 96 px rail of big icon tiles with labels under them, built for touch screens at the counter.
/// The page you are on is the one solid red tile.
class TouchRail extends ConsumerWidget {
  const TouchRail({super.key, required this.view});
  final String view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c, t = context.t;
    final session = ref.watch(sessionProvider);
    final res = ref.watch(reservationsProvider).valueOrNull ?? const <ResView>[];
    final open = res.where((r) => r.active).length;
    final items = ref.watch(itemsProvider).valueOrNull ?? const <ItemView>[];
    final low = items.where((i) => i.item.active && i.level != 'ok').length;
    final shop = ref.watch(settingsProvider).shop;
    final pages = pageOrder.where((v) => session?.canPage(v) ?? false).toList();
    int? badge(String v) => switch (v) {
      'reservations' when open > 0 => open,
      'inventory' when low > 0 => low,
      _ => null,
    };
    final name = session?.user.displayName ?? shop;
    return Container(
      width: railWidth,
      decoration: BoxDecoration(
        color: c.card,
        border: BorderDirectional(end: BorderSide(color: c.line)),
      ),
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              // Tiles are 64 px; on a short window they shrink (to 50 px) so every page still fits.
              builder: (context, k) => ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final v in pages)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: RailTile(
                          icon: pageIcons[v]!,
                          label: trKey(t, 'rl_$v'),
                          on: v == view,
                          badge: badge(v),
                          tooltip: '${trKey(t, v)} · Alt ${pageOrder.indexOf(v) + 1}',
                          onTap: () => goPage(context, v),
                          height: pages.isEmpty ? 64 : (k.maxHeight / pages.length - 4).clamp(50, 64).toDouble(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Container(height: 1, margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 6), color: c.line),
          Center(
            child: Hover(tooltip: name, onTap: () => _showAccount(context, ref, name), builder: (context, h) => Avatar(name, size: 38)),
          ),
        ],
      ),
    );
  }

  void _showAccount(BuildContext context, WidgetRef ref, String name) {
    final session = ref.read(sessionProvider);
    showMz(context, (ctx) {
      final t = ctx.t, c = ctx.c;
      return DialogShell(
        title: name,
        body: [
          Row(
            children: [
              Avatar(name, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    Text(session?.role.isOwner == true ? t.owner : (session?.role.name ?? ''), style: TextStyle(fontSize: 13, color: c.mut)),
                  ],
                ),
              ),
            ],
          ),
        ],
        actions: [
          AoButton(label: t.cancel, onTap: () => Navigator.pop(ctx)),
          AoButton(
            label: t.signOut,
            icon: 'logout',
            flipIcon: true,
            kind: BtnKind.danger,
            onTap: () {
              Navigator.pop(ctx);
              ref.read(gateProvider).signOut();
            },
          ),
        ],
      );
    });
  }
}

/// One rail tile: icon over a short label, 64 px high.
class RailTile extends StatelessWidget {
  const RailTile({super.key, required this.icon, required this.label, required this.on, required this.onTap, this.badge, this.tooltip, this.height = 64});
  final double height;
  final String icon, label;
  final bool on;
  final int? badge;
  final String? tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Hover(
      onTap: onTap,
      tooltip: tooltip,
      pressScale: .97,
      builder: (context, h) {
        final fg = on ? c.onAccent : (h ? c.ink : c.ink2);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: height,
          decoration: BoxDecoration(color: on ? c.accent : (h ? c.card2 : Colors.transparent), borderRadius: BorderRadius.circular(14)),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AoIcon(icon, size: 22, color: fg),
                    SizedBox(height: height < 58 ? 3 : 5),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg, height: 1.1),
                      ),
                    ),
                  ],
                ),
              ),
              if (badge != null)
                PositionedDirectional(
                  top: 6,
                  end: 10,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 16),
                    height: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: on ? c.onAccent : c.accent, borderRadius: BorderRadius.circular(99)),
                    child: Text(
                      '$badge',
                      style: TextStyle(color: on ? c.accent : c.onAccent, fontSize: 10, fontWeight: FontWeight.w700, height: 1.1, fontFeatures: tabular),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
