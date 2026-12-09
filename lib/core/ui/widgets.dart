import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'icon.dart';

export 'icon.dart';

/// Hover + press feedback for custom controls.
class Hover extends StatefulWidget {
  const Hover({super.key, required this.builder, this.onTap, this.cursor = SystemMouseCursors.click, this.pressScale = .97, this.tooltip});
  final Widget Function(BuildContext context, bool hover) builder;
  final VoidCallback? onTap;
  final MouseCursor cursor;
  final double pressScale;
  final String? tooltip;

  @override
  State<Hover> createState() => _HoverState();
}

class _HoverState extends State<Hover> {
  bool _h = false, _p = false, _f = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    Widget w = FocusableActionDetector(
      enabled: enabled,
      mouseCursor: enabled ? widget.cursor : SystemMouseCursors.basic,
      onShowHoverHighlight: (v) => setState(() => _h = v),
      onShowFocusHighlight: (v) => setState(() => _f = v),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap?.call();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _p = true) : null,
        onTapUp: enabled ? (_) => setState(() => _p = false) : null,
        onTapCancel: enabled ? () => setState(() => _p = false) : null,
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _p ? widget.pressScale : 1,
          duration: const Duration(milliseconds: 120),
          child: widget.builder(context, enabled && (_h || _f)),
        ),
      ),
    );
    if (_f) {
      w = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.c.red.withValues(alpha: .45), width: 2),
        ),
        child: w,
      );
    }
    if (widget.tooltip != null) w = Tooltip(message: widget.tooltip!, child: w);
    return w;
  }
}

enum BtnKind { normal, pri, ok, wa, ghost, danger }

enum BtnSize { md, sm, xl }

class AoButton extends StatelessWidget {
  const AoButton({
    super.key,
    this.label,
    this.icon,
    this.onTap,
    this.kind = BtnKind.normal,
    this.size = BtnSize.md,
    this.block = false,
    this.tooltip,
    this.flipIcon = false,
    this.trailing,
  });

  final String? label;
  final String? icon;
  final VoidCallback? onTap;
  final BtnKind kind;
  final BtnSize size;
  final bool block;
  final String? tooltip;
  final bool flipIcon;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final h = switch (size) {
      BtnSize.sm => 34.0,
      BtnSize.md => 42.0,
      BtnSize.xl => 54.0,
    };
    final fs = switch (size) {
      BtnSize.sm => 13.0,
      BtnSize.md => 14.0,
      BtnSize.xl => 16.0,
    };
    final iconOnly = label == null;
    final radius = size == BtnSize.xl ? 14.0 : 11.0;
    return Opacity(
      opacity: onTap == null ? .5 : 1,
      child: Hover(
        onTap: onTap,
        tooltip: tooltip,
        builder: (context, hov) {
          late Color bg, fg, border;
          List<BoxShadow> sh = const [BoxShadow(color: Color(0x0D101828), blurRadius: 2, offset: Offset(0, 1))];
          switch (kind) {
            case BtnKind.normal:
            case BtnKind.danger:
              bg = hov ? c.card2 : c.card;
              fg = kind == BtnKind.danger ? c.red : c.ink;
              border = c.line2;
            case BtnKind.pri:
              bg = hov ? Color.lerp(c.accent, Colors.black, .1)! : c.accent;
              fg = c.onAccent;
              border = bg;
              sh = [BoxShadow(color: c.accent.withValues(alpha: .35), blurRadius: 12, offset: const Offset(0, 4), spreadRadius: -6)];
            case BtnKind.ok:
              bg = hov ? const Color(0xFF0F8250) : kOkBtn;
              fg = Colors.white;
              border = bg;
              sh = const [BoxShadow(color: Color(0x9912925A), blurRadius: 16, offset: Offset(0, 6), spreadRadius: -8)];
            case BtnKind.wa:
              bg = hov ? const Color(0xFF1A964B) : kWaGreen;
              fg = Colors.white;
              border = bg;
              sh = const [];
            case BtnKind.ghost:
              bg = hov ? c.card2 : Colors.transparent;
              fg = c.ink;
              border = hov ? c.line : Colors.transparent;
              sh = const [];
          }
          final iconW = icon == null ? null : AoIcon(icon!, size: size == BtnSize.sm ? 16 : 18, color: fg, flip: flipIcon);
          return AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: h,
            width: iconOnly ? h : (block ? double.infinity : null),
            padding: iconOnly ? EdgeInsets.zero : EdgeInsetsDirectional.only(start: size == BtnSize.sm ? 13 : 18, end: size == BtnSize.sm ? 13 : 18),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: border),
              boxShadow: sh,
            ),
            child: Row(
              mainAxisSize: block ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ?iconW,
                if (iconW != null && !iconOnly) const SizedBox(width: 8),
                if (!iconOnly)
                  Flexible(
                    child: Text(
                      label!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: fg, fontSize: fs, fontWeight: FontWeight.w600, height: 1.2),
                    ),
                  ),
                if (trailing != null) ...[const SizedBox(width: 6), AoIcon(trailing!, size: 16, color: fg, flip: true)],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// White rounded card with a thin border and soft shadow.
class AoCard extends StatelessWidget {
  const AoCard({super.key, required this.children, this.padding = const EdgeInsets.fromLTRB(22, 20, 22, 20), this.gap = 14, this.color});
  final List<Widget> children;
  final EdgeInsets padding;
  final double gap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.line),
        boxShadow: c.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
        ],
      ),
    );
  }
}

/// Card heading: title (+ optional subtitle and icon) with something on the right.
class CardHead extends StatelessWidget {
  const CardHead(this.title, {super.key, this.sub, this.icon, this.trailing});
  final String title;
  final String? sub;
  final String? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null) ...[AoIcon(icon!, size: 20, color: c.ink2), const SizedBox(width: 8)],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -.17, color: c.ink),
              ),
              if (sub != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(sub!, style: TextStyle(fontSize: 13, color: c.mut)),
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.icon});
  final String text;
  final String? icon;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (icon != null) ...[AoIcon(icon!, color: context.c.ink2), const SizedBox(width: 8)],
      Flexible(
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -.17)),
      ),
    ],
  );
}

/// Status pill.
class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, required this.tone});
  final String label;
  final String tone;

  /// paid/ready/partial/... -> tone
  static String toneFor(String status) => switch (status) {
    'paid' || 'ready' => 'ok',
    'partial' || 'preparing' || 'low' => 'warn',
    'unpaid' || 'cancelled' || 'late' || 'out' => 'red',
    'pending' || 'open' => 'info',
    _ => 'mut',
  };

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = context.c.tone(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg, height: 1.35),
      ),
    );
  }
}

/// Filter chip (dark when selected).
class AoChip extends StatelessWidget {
  const AoChip(this.label, {super.key, this.on = false, this.onTap, this.count, this.icon, this.dot});
  final String label;
  final bool on;
  final VoidCallback? onTap;
  final int? count;
  final String? icon;

  /// Small coloured dot before the label (category colour).
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Hover(
      onTap: onTap,
      builder: (context, h) {
        final fg = on ? c.onInkBtn : c.ink2;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: on ? c.inkBtn : (h ? c.card2 : c.card),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: on ? c.inkBtn : c.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[AoIcon(icon!, size: 16, color: fg), const SizedBox(width: 6)],
              if (dot != null) ...[
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(color: on ? c.onInkBtn : dot, shape: BoxShape.circle),
                ),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                style: TextStyle(fontSize: 13.5, fontWeight: dot != null ? FontWeight.w600 : FontWeight.w500, color: fg, fontFeatures: tabular),
              ),
              if (count != null) ...[
                const SizedBox(width: 8),
                Text(
                  '$count',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: fg.withValues(alpha: .65)),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Horizontal scrolling row of chips.
class ChipRow extends StatelessWidget {
  const ChipRow({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.all(2),
    child: Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(width: 8), children[i]],
      ],
    ),
  );
}

class SegItem<T> {
  const SegItem(this.value, this.label, {this.icon});
  final T value;
  final String label;
  final String? icon;
}

/// Segmented control on a grey track (also used for the dashboard's Daily/Weekly/Monthly tabs).
class Seg<T> extends StatelessWidget {
  const Seg({super.key, required this.items, required this.value, required this.onChanged, this.small = false});
  final List<SegItem<T>> items;
  final T value;
  final ValueChanged<T> onChanged;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.card2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.line),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: Hover(
                onTap: () => onChanged(items[i].value),
                pressScale: 1,
                builder: (context, h) {
                  final on = items[i].value == value;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: small ? 30 : 36,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: on ? c.card : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: on ? c.line : Colors.transparent),
                      boxShadow: on
                          ? const [
                              BoxShadow(color: Color(0x0F101828), blurRadius: 2, offset: Offset(0, 1)),
                              BoxShadow(color: Color(0x1A101828), blurRadius: 6, offset: Offset(0, 2), spreadRadius: -2),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (items[i].icon != null) ...[AoIcon(items[i].icon!, size: 18, color: on ? c.red : c.mut), const SizedBox(width: 7)],
                        Flexible(
                          child: Text(
                            items[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: small ? 13 : 14, fontWeight: FontWeight.w600, color: on ? c.ink : (h ? c.ink2 : c.mut)),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Initials avatar with one of six soft colours picked from the name.
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 36, this.brand = false});
  final String name;
  final double size;
  final bool brand;

  static String initials(String s) {
    final w = s.trim().split(RegExp(r'\s+')).where((x) => x.isNotEmpty).take(2).map((x) => x.characters.first).join();
    return w.toUpperCase();
  }

  static const _pal = [
    (Color(0xFFFDECEB), Color(0xFFC4302B), Color(0xFF3A1C1C), Color(0xFFF28B85)),
    (Color(0xFFFFF3E0), Color(0xFFB4650A), Color(0xFF3A2A14), Color(0xFFF2B65A)),
    (Color(0xFFE8F7EF), Color(0xFF12925A), Color(0xFF143022), Color(0xFF5DD39E)),
    (Color(0xFFE8F1FC), Color(0xFF1F64B8), Color(0xFF172538), Color(0xFF8DB9F0)),
    (Color(0xFFF3EAFB), Color(0xFF8A3CB5), Color(0xFF2C1C38), Color(0xFFD2A3EE)),
    (Color(0xFFE6F7F6), Color(0xFF0C8A84), Color(0xFF122E2C), Color(0xFF62D6CD)),
  ];

  @override
  Widget build(BuildContext context) {
    var h = 0;
    for (final ch in name.codeUnits) {
      h = (h * 31 + ch) & 0xFFFFFFFF;
    }
    final p = _pal[h % 6];
    final dark = context.c.dark;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: brand ? null : (dark ? p.$3 : p.$1), gradient: brand ? brandGradient : null),
      child: Text(
        initials(name),
        style: TextStyle(fontSize: size * .35, fontWeight: FontWeight.w700, letterSpacing: .3, color: brand ? Colors.white : (dark ? p.$4 : p.$2)),
      ),
    );
  }
}

/// Coloured letter square for items and categories.
class Swatch extends StatelessWidget {
  const Swatch(this.letter, {super.key, required this.tone, this.size = 36});
  final String letter;
  final String tone;
  final double size;
  @override
  Widget build(BuildContext context) {
    final (fg, bg) = context.c.tone(tone);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size / 3),
        border: Border.all(color: fg.withValues(alpha: .16)),
      ),
      child: Text(
        letter,
        style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: size * .42),
      ),
    );
  }
}

/// Round icon with a tinted background (alerts, list items).
class ToneIcon extends StatelessWidget {
  const ToneIcon(this.icon, {super.key, required this.tone, this.size = 34, this.round = false});
  final String icon;
  final String tone;
  final double size;
  final bool round;
  @override
  Widget build(BuildContext context) {
    final (fg, bg) = context.c.tone(tone);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: round ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: round ? null : BorderRadius.circular(11),
        border: Border.all(color: fg.withValues(alpha: .14)),
      ),
      child: AoIcon(icon, size: 18, color: fg),
    );
  }
}

/// Plain outlined icon square (clist rows, command palette).
class OutlineIcon extends StatelessWidget {
  const OutlineIcon(this.icon, {super.key, this.size = 38});
  final String icon;
  final double size;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: c.line2),
      ),
      child: AoIcon(icon, size: 18, color: c.ink2),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.icon, this.text, {super.key});
  final String icon, text;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.card2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.line),
            ),
            child: AoIcon(icon, size: 34, stroke: 1.4, color: c.mut),
          ),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: c.mut, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

class Note extends StatelessWidget {
  const Note(this.text, {super.key, this.icon = 'box'});
  final String text, icon;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      AoIcon(icon, size: 18, color: context.c.mut),
      const SizedBox(width: 8),
      Expanded(
        child: Text(text, style: TextStyle(fontSize: 12.5, color: context.c.mut)),
      ),
    ],
  );
}

/// Label above a control.
class Field extends StatelessWidget {
  const Field(this.label, {super.key, required this.child, this.hint});
  final String label;
  final Widget child;
  final String? hint;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: context.c.ink2),
      ),
      const SizedBox(height: 6),
      child,
      if (hint != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(hint!, style: TextStyle(fontSize: 12.5, color: context.c.mut)),
        ),
    ],
  );
}

/// Text input styled like the prototype (.in), with a red focus ring.
class AoInput extends StatefulWidget {
  const AoInput({
    super.key,
    this.controller,
    this.initial,
    this.hint,
    this.onChanged,
    this.onSubmitted,
    this.suffix,
    this.prefixIcon,
    this.number = false,
    this.decimal = true,
    this.autofocus = false,
    this.obscure = false,
    this.maxLines = 1,
    this.textAlign = TextAlign.start,
    this.dir,
    this.focusNode,
    this.height = 44,
    this.enabled = true,
    this.fontSize = 16,
  });

  final TextEditingController? controller;
  final String? initial;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? suffix;
  final String? prefixIcon;
  final bool number;
  final bool decimal;
  final bool autofocus;
  final bool obscure;
  final int maxLines;
  final TextAlign textAlign;
  final TextDirection? dir;
  final FocusNode? focusNode;
  final double height;
  final bool enabled;
  final double fontSize;

  @override
  State<AoInput> createState() => _AoInputState();
}

class _AoInputState extends State<AoInput> {
  late final FocusNode _f = widget.focusNode ?? FocusNode();
  late final TextEditingController _c = widget.controller ?? TextEditingController(text: widget.initial ?? '');
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _f.addListener(() {
      if (mounted) setState(() => _focused = _f.hasFocus);
    });
  }

  @override
  void didUpdateWidget(AoInput old) {
    super.didUpdateWidget(old);
    if (widget.controller == null && widget.initial != null && widget.initial != old.initial && !_f.hasFocus && widget.initial != _c.text) {
      _c.text = widget.initial!;
    }
  }

  @override
  void dispose() {
    if (widget.focusNode == null) _f.dispose();
    if (widget.controller == null) _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final multi = widget.maxLines > 1;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      constraints: BoxConstraints(minHeight: widget.height),
      padding: EdgeInsets.symmetric(horizontal: 13, vertical: multi ? 10 : 0),
      decoration: BoxDecoration(
        color: widget.enabled ? c.card : c.card2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _focused ? c.red.withValues(alpha: .6) : c.line2),
        boxShadow: _focused ? [BoxShadow(color: c.red.withValues(alpha: .14), spreadRadius: 4)] : null,
      ),
      child: Row(
        crossAxisAlignment: multi ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          if (widget.prefixIcon != null) ...[AoIcon(widget.prefixIcon!, color: c.mut), const SizedBox(width: 10)],
          Expanded(
            child: TextField(
              controller: _c,
              focusNode: _f,
              autofocus: widget.autofocus,
              enabled: widget.enabled,
              obscureText: widget.obscure,
              maxLines: widget.maxLines,
              minLines: multi ? widget.maxLines : 1,
              textAlign: widget.textAlign,
              textDirection: widget.dir,
              onChanged: widget.onChanged,
              onSubmitted: widget.onSubmitted,
              keyboardType: widget.number ? TextInputType.numberWithOptions(decimal: widget.decimal) : (multi ? TextInputType.multiline : TextInputType.text),
              inputFormatters: widget.number ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩.,٫]'))] : null,
              style: TextStyle(fontSize: widget.fontSize, color: c.ink, fontFeatures: widget.number ? tabular : null),
              decoration: InputDecoration.collapsed(
                hintText: widget.hint,
                hintStyle: TextStyle(color: c.mut.withValues(alpha: .8), fontSize: widget.fontSize),
              ).copyWith(isDense: true),
            ),
          ),
          if (widget.suffix != null) ...[const SizedBox(width: 8), Text(widget.suffix!, style: TextStyle(fontSize: 13, color: c.mut))],
        ],
      ),
    );
  }
}

/// Dropdown styled like an input.
class AoSelect<T> extends StatelessWidget {
  const AoSelect({super.key, required this.value, required this.items, required this.onChanged, this.hint});
  final T? value;
  final List<(T, String)> items;
  final ValueChanged<T?>? onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.line2),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: items.any((e) => e.$1 == value) ? value : null,
          isExpanded: true,
          hint: hint == null ? null : Text(hint!, style: TextStyle(color: c.mut, fontSize: 15)),
          dropdownColor: c.card,
          borderRadius: BorderRadius.circular(12),
          focusColor: Colors.transparent,
          icon: AoIcon('chev', size: 16, color: c.mut),
          style: TextStyle(fontSize: 15, color: c.ink, fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily),
          items: [
            for (final it in items)
              DropdownMenuItem<T>(
                value: it.$1,
                child: Text(it.$2, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

/// On/off switch row (.tg).
class AoToggle extends StatelessWidget {
  const AoToggle({super.key, required this.label, required this.value, required this.onChanged});
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Hover(
      onTap: () => onChanged(!value),
      pressScale: 1,
      builder: (context, h) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 46,
              height: 28,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                color: value ? c.accent : (c.dark ? Colors.white.withValues(alpha: .18) : const Color(0x26101828)),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 150),
                alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Color(0x4D000000), blurRadius: 3, offset: Offset(0, 1))],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stock level dot.
class LevelDot extends StatelessWidget {
  const LevelDot(this.level, {super.key});
  final String level;
  @override
  Widget build(BuildContext context) => Container(
    width: 7,
    height: 7,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: level == 'out'
          ? kOutDot
          : level == 'low'
          ? kAmberDot
          : kGreen,
    ),
  );
}

/// Thin stock meter.
class Meter extends StatelessWidget {
  const Meter(this.fraction, this.level, {super.key});
  final double fraction;
  final String level;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: Container(
      height: 4,
      color: context.c.dark ? Colors.white.withValues(alpha: .08) : const Color(0x12101828),
      alignment: AlignmentDirectional.centerStart,
      child: FractionallySizedBox(
        widthFactor: fraction.clamp(.03, 1.0),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: level == 'out'
                ? kOutDot
                : level == 'low'
                ? kAmberDot
                : kGreen,
          ),
        ),
      ),
    ),
  );
}

/// Grid that fits as many columns of [minWidth] as possible (CSS auto-fit / auto-fill).
class AutoGrid extends StatelessWidget {
  const AutoGrid({super.key, required this.minWidth, required this.children, this.gap = 14, this.maxColumns = 99});
  final double minWidth;
  final List<Widget> children;
  final double gap;
  final int maxColumns;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, cs) {
      var n = ((cs.maxWidth + gap) / (minWidth + gap)).floor().clamp(1, maxColumns);
      final w = (cs.maxWidth - gap * (n - 1)) / n;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final ch in children) SizedBox(width: w, child: ch)],
      );
    },
  );
}

/// Two columns side by side when there is room, stacked otherwise.
class TwoCol extends StatelessWidget {
  const TwoCol({super.key, required this.a, required this.b, this.flexA = 1, this.flexB = 1, this.breakAt = 900, this.gap = 18});
  final Widget a, b;
  final int flexA, flexB;
  final double breakAt, gap;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, cs) {
      if (cs.maxWidth < breakAt) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            a,
            SizedBox(height: gap),
            b,
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: flexA, child: a),
          SizedBox(width: gap),
          Expanded(flex: flexB, child: b),
        ],
      );
    },
  );
}

/// List row with a top divider (.li).
class ListRow extends StatelessWidget {
  const ListRow({super.key, required this.children, this.onTap, this.first = false});
  final List<Widget> children;
  final VoidCallback? onTap;
  final bool first;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget row(bool h) => Container(
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: onTap != null ? 8 : 4),
      decoration: BoxDecoration(
        color: h ? c.card2 : null,
        borderRadius: onTap != null ? BorderRadius.circular(12) : null,
        border: first ? null : Border(top: BorderSide(color: c.line)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(width: 12), children[i]],
        ],
      ),
    );
    if (onTap == null) return row(false);
    return Hover(onTap: onTap, pressScale: 1, builder: (context, h) => row(h));
  }
}

/// Title + subtitle column that fills the space in a row.
class TitleSub extends StatelessWidget {
  const TitleSub(this.title, this.sub, {super.key, this.titleWidget, this.sub2, this.subColor});
  final String title;
  final String? sub;
  final String? sub2;
  final Widget? titleWidget;
  final Color? subColor;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          titleWidget ??
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
              ),
          if (sub != null && sub!.isNotEmpty)
            Text(
              sub!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: subColor ?? c.mut),
            ),
          if (sub2 != null && sub2!.isNotEmpty)
            Text(
              sub2!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: c.mut),
            ),
        ],
      ),
    );
  }
}

/// Bold tabular number.
class Num extends StatelessWidget {
  const Num(this.text, {super.key, this.size = 14.5, this.weight = FontWeight.w700, this.color});
  final String text;
  final double size;
  final FontWeight weight;
  final Color? color;
  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    softWrap: false,
    style: TextStyle(fontSize: size, fontWeight: weight, color: color ?? context.c.ink, fontFeatures: tabular),
  );
}

/// Total row: label on one side, amount on the other (.tot).
class TotRow extends StatelessWidget {
  const TotRow(this.label, this.value, {super.key, this.big = false, this.valueColor, this.labelWidget});
  final String label;
  final String value;
  final bool big;
  final Color? valueColor;
  final Widget? labelWidget;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final row = Row(
      children: [
        Expanded(
          child:
              labelWidget ??
              Text(
                label,
                style: TextStyle(
                  color: big ? c.ink : c.mut,
                  fontSize: big ? 26 : 15,
                  fontWeight: big ? FontWeight.w800 : FontWeight.w400,
                  letterSpacing: big ? -.5 : 0,
                ),
              ),
        ),
        Num(value, size: big ? 26 : 15, weight: big ? FontWeight.w800 : FontWeight.w500, color: valueColor),
      ],
    );
    if (!big) return row;
    return Container(
      padding: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: c.line2, style: BorderStyle.solid),
        ),
      ),
      child: row,
    );
  }
}

/// Three figures side by side: total / paid / remaining (.money3).
class Money3 extends StatelessWidget {
  const Money3(this.cells, {super.key});
  final List<(String, String, bool)> cells;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: c.dark ? Colors.white.withValues(alpha: .04) : const Color(0x09101828),
        border: Border.all(color: c.line),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          for (final x in cells)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(x.$1, style: TextStyle(fontSize: 12, color: c.mut)),
                  Num(x.$2, size: 15, color: x.$3 ? c.warn : c.ink),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Columns of a [AoTable].
class AoCol {
  const AoCol(this.label, {this.flex = 1, this.end = false, this.width});
  final String label;
  final double flex;
  final bool end;
  final double? width;
}

class AoRow {
  const AoRow(this.cells, {this.onTap});
  final List<Widget> cells;
  final VoidCallback? onTap;
}

/// Table in a rounded card with a grey header row.
class AoTable extends StatelessWidget {
  const AoTable({super.key, required this.cols, required this.rows, this.minWidth = 0});
  final List<AoCol> cols;
  final List<AoRow> rows;
  final double minWidth;

  Widget _cells(List<Widget> cells) => Row(
    children: [
      for (var i = 0; i < cols.length; i++)
        cols[i].width != null
            ? SizedBox(
                width: cols[i].width,
                child: Align(alignment: cols[i].end ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart, child: cells[i]),
              )
            : Expanded(
                flex: (cols[i].flex * 100).round(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Align(alignment: cols[i].end ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart, child: cells[i]),
                ),
              ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: c.card2,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
          child: _cells([
            for (final col in cols)
              Text(
                col.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: c.mut, fontWeight: FontWeight.w600),
              ),
          ]),
        ),
        for (var i = 0; i < rows.length; i++)
          Hover(
            onTap: rows[i].onTap,
            pressScale: 1,
            cursor: rows[i].onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
            builder: (context, h) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
              decoration: BoxDecoration(
                color: h ? c.rowHover : null,
                border: Border(top: BorderSide(color: c.line)),
              ),
              child: DefaultTextStyle.merge(style: const TextStyle(fontSize: 14.5), child: _cells(rows[i].cells)),
            ),
          ),
      ],
    );
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.line),
        boxShadow: c.shadow,
      ),
      child: minWidth > 0
          ? LayoutBuilder(
              builder: (context, cs) => cs.maxWidth >= minWidth
                  ? body
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(width: minWidth, child: body),
                    ),
            )
          : body,
    );
  }
}

/// Muted small text.
class Mut extends StatelessWidget {
  const Mut(this.text, {super.key, this.size = 13, this.maxLines = 2});
  final String text;
  final double size;
  final int maxLines;
  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(fontSize: size, color: context.c.mut),
  );
}

/// "View details →" underlined link.
class ViewDetails extends StatelessWidget {
  const ViewDetails(this.label, {super.key, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Hover(
      onTap: onTap,
      builder: (context, h) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: c.ink,
              decoration: TextDecoration.underline,
              decorationColor: h ? c.ink : c.line2,
            ),
          ),
          const SizedBox(width: 6),
          AoIcon('arrow', size: 14, color: c.ink, flip: true),
        ],
      ),
    );
  }
}

/// Trend arrow with percentage (green up, red down) and an optional caption.
class Trend extends StatelessWidget {
  const Trend({super.key, required this.cur, required this.prev, required this.upText, required this.downText});
  final int cur, prev;
  final String upText, downText;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (prev == 0) return const SizedBox.shrink();
    final p = ((cur - prev) / prev * 1000).round() / 10;
    final up = p >= 0;
    final col = up ? c.ok : c.red;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 5,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AoIcon(up ? 'trup' : 'trdn', size: 15, stroke: 2.2, color: col),
            const SizedBox(width: 4),
            Text(
              '${p.abs()}%',
              style: TextStyle(color: col, fontWeight: FontWeight.w600, fontSize: 12.5, fontFeatures: tabular),
            ),
          ],
        ),
        Text(up ? upText : downText, style: TextStyle(fontSize: 12.5, color: c.mut)),
      ],
    );
  }
}

/// Summary card: round icon + big value, label, sub line and an optional "View details" link.
class KpiCard extends StatelessWidget {
  const KpiCard({super.key, required this.icon, required this.value, required this.label, this.sub, this.subText, this.onDetails, this.detailsLabel});
  final String icon;
  final String value;
  final String label;
  final Widget? sub;
  final String? subText;
  final VoidCallback? onDetails;
  final String? detailsLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.line),
        boxShadow: c.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.card,
                  border: Border.all(color: c.line2),
                ),
                child: AoIcon(icon, size: 19, color: c.ink2),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -.9, height: 1.1, fontFeatures: tabular),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -.15)),
          if (sub != null) Padding(padding: const EdgeInsets.only(top: 3), child: sub!),
          if (subText != null && subText!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Mut(subText!, size: 12.5)),
          if (onDetails != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ViewDetails(detailsLabel ?? '', onTap: onDetails!),
            ),
        ],
      ),
    );
  }
}

/// Grid of KPI cards (.kpis).
class KpiGrid extends StatelessWidget {
  const KpiGrid(this.cards, {super.key});
  final List<Widget> cards;
  @override
  Widget build(BuildContext context) => AutoGrid(minWidth: 220, gap: 16, maxColumns: cards.length, children: cards);
}

/// Column with gaps.
class Gap extends StatelessWidget {
  const Gap({super.key, required this.children, this.gap = 18, this.cross = CrossAxisAlignment.stretch});
  final List<Widget> children;
  final double gap;
  final CrossAxisAlignment cross;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: cross,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: gap), children[i]],
    ],
  );
}

/// Row with gaps.
class HGap extends StatelessWidget {
  const HGap({super.key, required this.children, this.gap = 10, this.cross = CrossAxisAlignment.center, this.main = MainAxisAlignment.start});
  final List<Widget> children;
  final double gap;
  final CrossAxisAlignment cross;
  final MainAxisAlignment main;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: cross,
    mainAxisAlignment: main,
    children: [
      for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(width: gap), children[i]],
    ],
  );
}
