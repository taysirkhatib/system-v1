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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: labelH),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final k in [4, 3, 2, 1, 0])
                  Text(
                    widget.axis(top * k ~/ 4),
                    style: TextStyle(fontSize: 11.5, color: c.mut, fontFeatures: tabular),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, cs) {
                final plotH = cs.maxHeight - labelH;
                final gap = widget.dense ? 3.0 : (cs.maxWidth / d.length * .18).clamp(3.0, 12.0);
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // grid lines
                    for (var k = 0; k <= 4; k++)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: plotH * k / 4,
                        child: Container(height: 1, color: c.line),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < d.length; i++) ...[
                          if (i > 0) SizedBox(width: gap),
                          Expanded(
                            child: MouseRegion(
                              onEnter: (_) => setState(() => _hover = i),
                              onExit: (_) => setState(() => _hover = null),
                              child: Tooltip(
                                message: '${d[i].$1} · ${widget.money(d[i].$2)}',
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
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
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (d.isNotEmpty && d[active].$2 > 0)
                      _TipPositioned(
                        index: active,
                        count: d.length,
                        gap: gap,
                        width: cs.maxWidth,
                        bottom: labelH + plotH * d[active].$2 / top + 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: c.card,
                            border: Border.all(color: c.line2),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: c.shadow,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Num(widget.money(d[active].$2), size: 13),
                              Text(active == best ? widget.bestLabel : d[active].$1, style: TextStyle(fontSize: 10.5, color: c.mut)),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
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
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _GaugePainter(pct, c.line2))),
            Positioned(
              left: 0,
              right: 0,
              bottom: 4,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$pct',
                          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -1),
                        ),
                        const TextSpan(
                          text: '%',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    style: const TextStyle(fontFeatures: tabular),
                  ),
                  Text(label, style: TextStyle(fontSize: 12.5, color: c.mut)),
                ],
              ),
            ),
          ],
        ),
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
      canvas.drawLine(Offset((cx + r * math.cos(a)) * s, (cy - r * math.sin(a)) * s), Offset((cx + R * math.cos(a)) * s, (cy - R * math.sin(a)) * s), p);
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: label),
              Num(value),
            ],
          ),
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
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: const LinearGradient(colors: [Color(0xFFE0473D), kRedB]),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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
      child: Wrap(
        spacing: 3,
        runSpacing: 3,
        children: [
          for (var i = 0; i < 24; i++)
            Container(
              width: 5,
              height: 13,
              decoration: BoxDecoration(color: i < on ? color : off, borderRadius: BorderRadius.circular(2)),
            ),
        ],
      ),
    );
  }
}

/// Smooth path through [ys] (0..1, 0 = bottom) across [size].
Path _smooth(List<double> ys, Size size, double pad) {
  final p = Path();
  if (ys.isEmpty) return p;
  final h = size.height - 2 * pad;
  Offset pt(int i) => Offset(ys.length == 1 ? size.width / 2 : i * size.width / (ys.length - 1), pad + (1 - ys[i]) * h);
  p.moveTo(pt(0).dx, pt(0).dy);
  for (var i = 1; i < ys.length; i++) {
    final a = pt(i - 1), b = pt(i), cx = (a.dx + b.dx) / 2;
    p.cubicTo(cx, a.dy, cx, b.dy, b.dx, b.dy);
  }
  return p;
}

List<double> _norm(List<int> vs, {bool zero = false}) {
  if (vs.isEmpty) return const [];
  final mx = vs.reduce(math.max).toDouble(), mn = zero ? 0.0 : vs.reduce(math.min).toDouble();
  final r = mx - mn;
  return [for (final v in vs) r == 0 ? (mx == 0 ? 0 : .5) : (v - mn) / r];
}

/// Small line with a soft area under it, for KPI cards.
class Sparkline extends StatelessWidget {
  const Sparkline(this.values, {super.key, this.height = 34});
  final List<int> values;
  final double height;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _SparkPainter(_norm(values), c.accent, c.markSoft)),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.ys, this.line, this.fill);
  final List<double> ys;
  final Color line, fill;
  @override
  void paint(Canvas canvas, Size size) {
    if (ys.length < 2) return;
    final p = _smooth(ys, size, 3);
    final area = Path.from(p)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = fill);
    canvas.drawPath(
      p,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.75
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter o) => o.ys != ys || o.line != line;
}

/// Smooth revenue line with an area fill, dashed grid lines and a hover label.
/// [label] gives the label's two lines for a point.
class LineAreaChart extends StatefulWidget {
  const LineAreaChart({super.key, required this.values, required this.label, required this.axis});
  final List<int> values;
  final (String, String) Function(int i) label;

  /// Labels under the chart, spread evenly.
  final List<String> axis;
  @override
  State<LineAreaChart> createState() => _LineAreaChartState();
}

class _LineAreaChartState extends State<LineAreaChart> {
  int? _hover;

  @override
  void didUpdateWidget(LineAreaChart old) {
    super.didUpdateWidget(old);
    if (old.values.length != widget.values.length) _hover = null;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final vs = widget.values;
    var best = 0;
    for (var i = 0; i < vs.length; i++) {
      if (vs[i] > vs[best]) best = i;
    }
    final int at = (_hover ?? best).clamp(0, math.max(0, vs.length - 1)).toInt();
    final ys = _norm(vs, zero: true);
    const pad = 14.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, k) {
              final w = k.maxWidth, h = k.maxHeight;
              double xOf(int i) => vs.length <= 1 ? w / 2 : i * w / (vs.length - 1);
              final x = vs.isEmpty ? 0.0 : xOf(at);
              final y = vs.isEmpty ? 0.0 : pad + (1 - ys[at]) * (h - 2 * pad);
              final (l1, l2) = vs.isEmpty ? ('', '') : widget.label(at);
              const tipW = 168.0;
              final rtl = Directionality.of(context) == TextDirection.rtl;
              // Tooltip to the left of the point when there is room, else to the right.
              final tipLeft = x - tipW - 12 >= 0 ? x - tipW - 12 : math.min(x + 12, w - tipW);
              return MouseRegion(
                onHover: (e) {
                  if (vs.isEmpty) return;
                  final i = ((e.localPosition.dx / math.max(1, w)) * (vs.length - 1)).round().clamp(0, vs.length - 1);
                  if (i != _hover) setState(() => _hover = i);
                },
                onExit: (_) => setState(() => _hover = null),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(child: CustomPaint(painter: _LinePainter(ys, pad, c.accent, c.markSoft, c.line, vs.isEmpty ? null : x, c.mut))),
                    if (vs.isNotEmpty) ...[
                      Positioned(
                        left: x - 6,
                        top: y - 6,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: c.card,
                            shape: BoxShape.circle,
                            border: Border.all(color: c.accent, width: 3),
                          ),
                        ),
                      ),
                      Positioned(
                        left: tipLeft,
                        top: 2,
                        width: tipW,
                        child: IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(color: c.ink, borderRadius: BorderRadius.circular(10)),
                            child: Column(
                              crossAxisAlignment: rtl ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l1,
                                  style: TextStyle(color: c.bg, fontSize: 12, fontWeight: FontWeight.w700, height: 1.45),
                                ),
                                Text(
                                  l2,
                                  style: TextStyle(color: c.bg, fontSize: 12, height: 1.45, fontFeatures: tabular),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final a in widget.axis)
                Text(
                  a,
                  style: TextStyle(fontSize: 11, color: c.mut, fontFeatures: tabular),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.ys, this.pad, this.line, this.fill, this.grid, this.hoverX, this.mut);
  final List<double> ys;
  final double pad;
  final Color line, fill, grid, mut;
  final double? hoverX;

  void _dashed(Canvas canvas, Offset a, Offset b, Paint p, double on, double off) {
    final len = (b - a).distance;
    final dir = (b - a) / len;
    for (var d = 0.0; d < len; d += on + off) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + on, len), p);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final g = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final f in [.25, .5, .75]) {
      _dashed(canvas, Offset(0, size.height * f), Offset(size.width, size.height * f), g, 2, 3);
    }
    if (ys.isEmpty) return;
    final p = _smooth(ys, size, pad);
    if (ys.length > 1) {
      final area = Path.from(p)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(area, Paint()..color = fill);
    }
    if (hoverX != null) {
      _dashed(canvas, Offset(hoverX!, 0), Offset(hoverX!, size.height), Paint()..color = mut.withValues(alpha: .5), 3, 3);
    }
    canvas.drawPath(
      p,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.25
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LinePainter o) => o.ys != ys || o.hoverX != hoverX || o.line != line;
}

/// A thin light that runs round a card's border (Magic UI "border beam").
class BorderBeam extends StatefulWidget {
  const BorderBeam({super.key, required this.child, this.radius = 16, this.duration = const Duration(seconds: 5)});
  final Widget child;
  final double radius;
  final Duration duration;
  @override
  State<BorderBeam> createState() => _BorderBeamState();
}

class _BorderBeamState extends State<BorderBeam> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: widget.duration);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _a.stop();
    } else if (!_a.isAnimating) {
      _a.repeat();
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final col = context.c.accent;
    return CustomPaint(foregroundPainter: _BeamPainter(_a, col, widget.radius), child: widget.child);
  }
}

class _BeamPainter extends CustomPainter {
  _BeamPainter(this.a, this.color, this.radius) : super(repaint: a);
  final Animation<double> a;
  final Color color;
  final double radius;
  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)).deflate(.75);
    final shader = SweepGradient(
      transform: GradientRotation(a.value * 2 * math.pi),
      colors: [color.withValues(alpha: 0), color.withValues(alpha: 0), color, color.withValues(alpha: 0)],
      stops: const [0, .78, .9, 1],
    ).createShader(Offset.zero & size);
    canvas.drawRRect(
      r,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_BeamPainter o) => o.color != color;
}

/// A soft white sheen that sweeps across a button (Magic UI "shimmer").
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child, this.radius = 11});
  final Widget child;
  final double radius;
  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _a.stop();
    } else if (!_a.isAnimating) {
      _a.repeat();
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(foregroundPainter: _ShimmerPainter(_a, widget.radius), child: widget.child);
}

class _ShimmerPainter extends CustomPainter {
  _ShimmerPainter(this.a, this.radius) : super(repaint: a);
  final Animation<double> a;
  final double radius;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final x = -w * .6 + (w * 2.2) * a.value;
    final rect = Rect.fromLTWH(x - w * .3, 0, w * .6, size.height);
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-1, -.3),
          end: const Alignment(1, .3),
          colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: .28), Colors.white.withValues(alpha: 0)],
        ).createShader(rect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShimmerPainter o) => false;
}
