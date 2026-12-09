// Draws the AtreaOS app icon (the Layers mark on a dark rounded tile, so it reads on light and dark
// taskbars) and writes windows/runner/resources/app_icon.ico and design/app_icon.png.
//
//   flutter test tool/make_icon.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:atreaos/core/ui/brand.dart';

Future<img.Image> _draw(int size) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  final s = size.toDouble();
  final tile = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, s, s), Radius.circular(s * .22));
  canvas.drawRRect(
    tile,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF23262E), Color(0xFF15171C)],
      ).createShader(tile.outerRect),
  );
  // The mark's 48 grid already has a margin; small sizes use more of the tile and thicker lines.
  final small = size <= 32;
  final m = s * (small ? 1.04 : .92);
  canvas.save();
  canvas.translate((s - m) / 2, (s - m) / 2 + s * .01);
  BrandPainter(dark: true, stroke: small ? 4.6 : 3.8).paint(canvas, Size.square(m));
  canvas.restore();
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
