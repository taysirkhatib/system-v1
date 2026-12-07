import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';
import 'widgets.dart';

/// Bar chart with a y-axis, grid lines and the best bar highlighted with a tooltip.
class SalesChart extends StatefulWidget {
  const SalesChart({super.key, required this.data, required this.money, required this.axis, required this.bestLabel, this.dense = false, this.height = 250});
  final List<(String, int)> data;
  final String Function(int cents) money;
  final String Function(int cents) axis;
  final String bestLabel;
  final bool dense;
  final double height;

  @override
  State<SalesChart> createState() => _SalesChartState();
}

class _SalesChartState extends State<SalesChart> {
  int? _hover;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final d = widget.data;
    final mx = d.fold<int>(1, (m, e) => math.max(m, e.$2));
    final step = math.pow(10, (math.log(mx) / math.ln10).floor()).toInt();
    final top = ((mx / step).ceil() * step).clamp(1, 1 << 62);
    var best = 0;
    for (var i = 0; i < d.length; i++) {
      if (d[i].$2 > d[best].$2) best = i;
    }
    const labelH = 24.0;
    final active = _hover ?? best;
    return SizedBox(
      height: widget.height,
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.only(bottom: labelH),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [for (final k in [4, 3, 2, 1, 0]) Text(widget.axis(top * k ~/ 4), style: TextStyle(fontSize: 11.5, color: c.mut, fontFeatures: tabular))],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: LayoutBuilder(builder: (context, cs) {
            final plotH = cs.maxHeight - labelH;
            final gap = widget.dense ? 3.0 : (cs.maxWidth / d.length * .18).clamp(3.0, 12.0);
            return Stack(clipBehavior: Clip.none, children: [
              // grid lines
              for (var k = 0; k <= 4; k++)
                Positioned(left: 0, right: 0, top: plotH * k / 4, child: Container(height: 1, color: c.line)),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (var i = 0; i < d.length; i++) ...[
                  if (i > 0) SizedBox(width: gap),
                  Expanded(
                    child: MouseRegion(
                      onEnter: (_) => setState(() => _hover = i),
                      onExit: (_) => setState(() => _hover = null),
                      child: Tooltip(
                        message: '${d[i].$1} · ${widget.money(d[i].$2)}',
                        child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                          Center(
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 46),
                              height: math.max(3, plotH * d[i].$2 / top),
                              decoration: BoxDecoration(
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(9), bottom: Radius.circular(3)),
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: i == best && d[i].$2 > 0
                                      ? [kRedA, kRedA.withValues(alpha: .3)]
                                      : [kRedA.withValues(alpha: i == _hover ? .45 : .32), kRedA.withValues(alpha: .06)],
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: labelH,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                widget.dense && i % 5 != 0 ? '' : d[i].$1,
                                maxLines: 1,
                                overflow: TextOverflow.clip,
                                style: TextStyle(fontSize: widget.dense ? 10 : 11.5, color: c.mut),
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ],
              ]),
              if (d.isNotEmpty && d[active].$2 > 0)
                _TipPositioned(
                  index: active,
                  count: d.length,
                  gap: gap,
                  width: cs.maxWidth,
                  bottom: labelH + plotH * d[active].$2 / top + 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: c.card, border: Border.all(color: c.line2), borderRadius: BorderRadius.circular(10), boxShadow: c.shadow),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Num(widget.money(d[active].$2), size: 13),
                      Text(active == best ? widget.bestLabel : d[active].$1, style: TextStyle(fontSize: 10.5, color: c.mut)),
                    ]),
                  ),
                ),
            ]);
          }),
        ),
      ]),
    );
  }
}

class _TipPositioned extends StatelessWidget {
  const _TipPositioned({required this.index, required this.count, required this.gap, required this.width, required this.bottom, required this.child});
  final int index, count;
  final double gap, width, bottom;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final bw = (width - gap * (count - 1)) / count;
    var cx = index * (bw + gap) + bw / 2;
    if (Directionality.of(context) == TextDirection.rtl) cx = width - cx;
    return Positioned(
      bottom: bottom,
      left: cx - 70,
      width: 140,
      child: IgnorePointer(child: Center(child: child)),
    );
  }
}

/// Half-circle gauge made of ticks, coloured red -> green.
class Gauge extends StatelessWidget {
  const Gauge({super.key, required this.pct, required this.label});
  final int pct;
  final String label;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: AspectRatio(
        aspectRatio: 240 / 124,
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: _GaugePainter(pct, c.line2))),
          Positioned(
            left: 0,
            right: 0,
            bottom: 4,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: '$pct', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1)),
                  const TextSpan(text: '%', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ]),
                style: const TextStyle(fontFeatures: tabular),
              ),
              Text(label, style: TextStyle(fontSize: 12.5, color: c.mut)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.pct, this.off);
  final int pct;
  final Color off;
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 240;
    const n = 38, cx = 120.0, cy = 116.0, R = 104.0, r = 82.0;
    final p = Paint()
      ..strokeWidth = 6 * s
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i++) {
      final f = i / (n - 1), a = math.pi * (1 - f), on = f <= pct / 100 + 1e-9;
      p.color = on ? HSLColor.fromAHSL(1, (4 + f * 140), .68, .5).toColor() : off;
      canvas.drawLine(
        Offset((cx + r * math.cos(a)) * s, (cy - r * math.sin(a)) * s),
        Offset((cx + R * math.cos(a)) * s, (cy - R * math.sin(a)) * s),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_GaugePainter o) => o.pct != pct || o.off != off;
}

/// Horizontal bar with label and value (best sellers, payment mix).
class HBar extends StatelessWidget {
  const HBar({super.key, required this.label, required this.value, required this.pct, this.sub});
  final Widget label;
  final String value;
  final double pct;
  final String? sub;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [Expanded(child: label), Num(value)]),
        if (sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Mut(sub!)),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 8,
            color: c.dark ? Colors.white.withValues(alpha: .07) : const Color(0x0F101828),
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: (pct / 100).clamp(.02, 1.0),
              child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), gradient: const LinearGradient(colors: [Color(0xFFE0473D), kRedB]))),
            ),
          ),
        ),
      ]),
    );
  }
}

/// 12x2 grid of tiny bars used in the reservation stat strip.
class MiniBars extends StatelessWidget {
  const MiniBars({super.key, required this.on, required this.color});
  final int on; // out of 24
  final Color color;
  @override
  Widget build(BuildContext context) {
    final off = context.c.dark ? Colors.white.withValues(alpha: .14) : const Color(0x1F101828);
    return SizedBox(
      width: 12 * 5 + 11 * 3,
      height: 13 * 2 + 3,
      child: Wrap(spacing: 3, runSpacing: 3, children: [
        for (var i = 0; i < 24; i++) Container(width: 5, height: 13, decoration: BoxDecoration(color: i < on ? color : off, borderRadius: BorderRadius.circular(2))),
      ]),
    );
  }
}
