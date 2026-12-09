import 'package:flutter/material.dart';

/// The AtreaOS mark ("Layers"): a red diamond resting on two stacked layers.
/// Drawn on a 48x48 grid, the same paths as the chosen logo.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 48, this.dark});

  final double size;

  /// Light strokes for dark backgrounds. Follows the theme when null.
  final bool? dark;

  @override
  Widget build(BuildContext context) {
    final d = dark ?? Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(
      size: Size.square(size),
      painter: BrandPainter(dark: d),
    );
  }
}

class BrandPainter extends CustomPainter {
  const BrandPainter({this.dark = false, this.stroke});

  final bool dark;

  /// Layer line width on the 48 grid. Defaults to 3.2 (light) or 3.6 (dark).
  final double? stroke;

  static const red = Color(0xFFC8312A), redOnDark = Color(0xFFE5483F), ink = Color(0xFF1C1917);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 48, size.height / 48);
    final top = Path()
      ..moveTo(24, 7)
      ..lineTo(41, 15.5)
      ..lineTo(24, 24)
      ..lineTo(7, 15.5)
      ..close();
    canvas.drawPath(top, Paint()..color = dark ? redOnDark : red);
    final layers = Path();
    for (final y in [23.5, 31.5]) {
      layers
        ..moveTo(7, y)
        ..lineTo(24, y + 8.5)
        ..lineTo(41, y);
    }
    canvas.drawPath(
      layers,
      Paint()
        ..color = dark ? const Color(0xFFFFFFFF) : ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke ?? (dark ? 3.6 : 3.2)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(BrandPainter old) => old.dark != dark || old.stroke != stroke;
}
