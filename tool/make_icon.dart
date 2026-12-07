// Draws the Mizan app icon (brand-red circle with the white scale mark from the prototype)
// and writes windows/runner/resources/app_icon.ico.
//
//   flutter test tool/make_icon.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Future<img.Image> _draw(int size) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  final s = size.toDouble();
  final rect = Rect.fromLTWH(0, 0, s, s);
  canvas.drawCircle(
    rect.center,
    s / 2,
    Paint()
      ..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFE5483F), Color(0xFFB3261F)]).createShader(rect),
  );
  // Scale glyph on a 24x24 grid, centred and slightly smaller than the circle.
  final k = s * .62 / 24, o = (s - 24 * k) / 2;
  Offset pt(double x, double y) => Offset(o + x * k, o + y * k + s * .01);
  final path = Path()
    ..moveTo(pt(12, 3).dx, pt(12, 3).dy)
    ..lineTo(pt(12, 20).dx, pt(12, 20).dy)
    ..moveTo(pt(7, 20).dx, pt(7, 20).dy)
    ..lineTo(pt(17, 20).dx, pt(17, 20).dy)
    ..moveTo(pt(4, 7).dx, pt(4, 7).dy)
    ..lineTo(pt(20, 7).dx, pt(20, 7).dy);
  for (final x in [4.0, 20.0]) {
    path
      ..moveTo(pt(x, 7).dx, pt(x, 7).dy)
      ..lineTo(pt(x - 2.5, 13).dx, pt(x - 2.5, 13).dy)
      ..arcToPoint(pt(x + 2.5, 13), radius: Radius.circular(3 * k), clockwise: false)
      ..close();
  }
  canvas.drawPath(
    path,
    Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size <= 24 ? 2.3 : 1.9) * k
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round,
  );
  final image = await rec.endRecording().toImage(size, size);
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  return img.Image.fromBytes(width: size, height: size, bytes: bytes.buffer, numChannels: 4, order: img.ChannelOrder.rgba);
}

void main() {
  test('write app_icon.ico', () async {
    final images = <img.Image>[];
    for (final s in [16, 20, 24, 32, 40, 48, 64, 128, 256]) {
      images.add(await _draw(s));
    }
    File('windows/runner/resources/app_icon.ico').writeAsBytesSync(img.IcoEncoder().encodeImages(images));
    File('design/app_icon.png').writeAsBytesSync(img.encodePng(images.last));
  });
}
