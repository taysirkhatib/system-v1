import 'dart:async';

/// Where a weight comes from. Today it is the on-screen keypad; a serial/USB digital scale
/// can be added later by implementing this and streaming readings in grams.
abstract class WeightSource {
  Stream<int> get grams;
  Future<void> close();
}

/// A scale that never sends readings (keypad entry only).
class KeypadOnly implements WeightSource {
  @override
  Stream<int> get grams => const Stream.empty();
  @override
  Future<void> close() async {}
}

/// What a price/weight-embedded barcode label (EAN-13 from a label scale) says.
class ScaleLabel {
  const ScaleLabel({required this.plu, this.grams, this.priceCents});
  final int plu;
  final int? grams;
  final int? priceCents;

  /// Layout: 2 prefix digits | 5-digit PLU | 5-digit value | check digit.
  /// Prefix 20–27: value is weight in grams. Prefix 28–29: value is price in cents.
  static ScaleLabel? parse(String code) {
    final c = code.trim();
    if (!RegExp(r'^2\d{12}$').hasMatch(c)) return null;
    if (!_checkOk(c)) return null;
    final prefix = int.parse(c.substring(0, 2));
    final plu = int.parse(c.substring(2, 7));
    final value = int.parse(c.substring(7, 12));
    return prefix >= 28 ? ScaleLabel(plu: plu, priceCents: value) : ScaleLabel(plu: plu, grams: value);
  }

  static bool _checkOk(String c) {
    var s = 0;
    for (var i = 0; i < 12; i++) {
      s += int.parse(c[i]) * (i.isEven ? 1 : 3);
    }
    return (10 - s % 10) % 10 == int.parse(c[12]);
  }

  /// Builds a valid label code (used by tests and for printing labels later).
  static String build({required int prefix, required int plu, required int value}) {
    final b = '${prefix.toString().padLeft(2, '0')}${plu.toString().padLeft(5, '0')}${value.toString().padLeft(5, '0')}';
    var s = 0;
    for (var i = 0; i < 12; i++) {
      s += int.parse(b[i]) * (i.isEven ? 1 : 3);
    }
    return '$b${(10 - s % 10) % 10}';
  }
}
