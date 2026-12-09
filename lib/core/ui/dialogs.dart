import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme.dart';
import 'widgets.dart';

/// Opens a dialog with the prototype's blurred backdrop and slide-up animation.
Future<T?> showMz<T>(BuildContext context, WidgetBuilder builder, {bool top = false}) {
  final c = context.c;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (ctx, a, b) => Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: ColoredBox(color: c.dark ? Colors.black.withValues(alpha: .5) : const Color(0x42141821)),
            ),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: top ? const Alignment(0, -0.75) : Alignment.center,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Builder(builder: builder),
            ),
          ),
        ),
      ],
    ),
    transitionBuilder: (ctx, a, b, child) {
      final curve = CurvedAnimation(parent: a, curve: const Cubic(.2, .8, .2, 1));
      return FadeTransition(
        opacity: a,
        child: AnimatedBuilder(
          animation: curve,
          builder: (ctx, ch) => Transform.translate(
            offset: Offset(0, 18 * (1 - curve.value)),
            child: Transform.scale(scale: .985 + .015 * curve.value, child: ch),
          ),
          child: child,
        ),
      );
    },
  );
}

/// Dialog frame: sticky header with title and close button, scrolling body, sticky footer.
class DialogShell extends StatelessWidget {
  const DialogShell({
    super.key,
    required this.title,
    this.leading,
    required this.body,
    this.actions = const [],
    this.wide = false,
    this.maxWidth,
    this.bodyPadding,
    this.scroll = true,
  });
  final String title;
  final Widget? leading;
  final List<Widget> body;
  final List<Widget> actions;
  final bool wide;
  final double? maxWidth;
  final EdgeInsets? bodyPadding;

  /// False: the body never scrolls; a Flexible child in it takes the height that is left
  /// (the weighing keypad shrinks its keys to fit instead).
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final h = MediaQuery.sizeOf(context).height;
    return Material(
      type: MaterialType.transparency,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth ?? (wide ? 780 : 560), maxHeight: h * .92),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.line2),
          boxShadow: c.shadowDialog,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(22, 14, 14, 14),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.line)),
              ),
              child: Row(
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 10)],
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                  ),
                  AoButton(icon: 'x', kind: BtnKind.ghost, tooltip: context.t.close, onTap: () => Navigator.of(context).pop()),
                ],
              ),
            ),
            Flexible(
              child: scroll
                  ? SingleChildScrollView(
                      padding: bodyPadding ?? const EdgeInsets.fromLTRB(22, 18, 22, 18),
                      child: Gap(gap: 14, children: body),
                    )
                  : Padding(
                      padding: bodyPadding ?? const EdgeInsets.fromLTRB(22, 18, 22, 18),
                      child: Gap(gap: 14, children: body),
                    ),
            ),
            if (actions.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.line)),
                ),
                child: Wrap(alignment: WrapAlignment.end, spacing: 10, runSpacing: 10, children: actions),
              ),
          ],
        ),
      ),
    );
  }
}

/// Yes/no question. Returns true when confirmed.
Future<bool> confirmDialog(BuildContext context, {required String title, required String message, required String ok, bool danger = false}) async {
  final r = await showMz<bool>(
    context,
    (ctx) => DialogShell(
      title: title,
      body: [Text(message, style: const TextStyle(fontSize: 15))],
      actions: [
        AoButton(label: ctx.t.cancel, onTap: () => Navigator.pop(ctx, false)),
        AoButton(label: ok, kind: danger ? BtnKind.danger : BtnKind.pri, onTap: () => Navigator.pop(ctx, true)),
      ],
    ),
  );
  return r == true;
}

/// Bottom toast message (dark, or red for problems).
class Toast {
  static OverlayEntry? _e;
  static Timer? _t;
  static final _key = GlobalKey<_ToastViewState>();

  static void show(BuildContext context, String msg, {bool bad = false}) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _t?.cancel();
    _e?.remove();
    _e = OverlayEntry(
      builder: (_) => _ToastView(key: _key, msg: msg, bad: bad),
    );
    overlay.insert(_e!);
    _t = Timer(const Duration(milliseconds: 2800), () async {
      await _key.currentState?.hide();
      _e?.remove();
      _e = null;
    });
  }
}

class _ToastView extends StatefulWidget {
  const _ToastView({super.key, required this.msg, required this.bad});
  final String msg;
  final bool bad;
  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 250))..forward();

  Future<void> hide() => _a.reverse();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: 0,
    right: 0,
    bottom: 28,
    child: IgnorePointer(
      child: AnimatedBuilder(
        animation: _a,
        builder: (context, ch) => Opacity(
          opacity: _a.value,
          child: Transform.translate(offset: Offset(0, 20 * (1 - _a.value)), child: ch),
        ),
        child: Center(
          child: Material(
            type: MaterialType.transparency,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 460),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: widget.bad ? const Color(0xEBAA221C) : const Color(0xE015171C),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: .12)),
                boxShadow: const [BoxShadow(color: Color(0x73000000), blurRadius: 40, offset: Offset(0, 16), spreadRadius: -12)],
              ),
              child: Text(
                widget.msg,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 14),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
