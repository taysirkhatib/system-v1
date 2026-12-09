import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Design tokens: the Ember palette (light / dark).
@immutable
class AoColors extends ThemeExtension<AoColors> {
  final bool dark;
  final Color bg, canvas, card, card2, ink, ink2, mut, line, line2, inkBtn, onInkBtn;
  final Color red, redBg, ok, okBg, warn, warnBg, info, infoBg, plum, plumBg;
  final Color wordmark, dateRed, glowRed, glowAmber, rowHover;

  /// Ember accent: solid brand red, its soft chip fill and chip text, and the soft chart fill.
  final Color accent, onAccent, chip, chipInk, markSoft;

  const AoColors({
    required this.dark,
    required this.bg,
    required this.canvas,
    required this.card,
    required this.card2,
    required this.ink,
    required this.ink2,
    required this.mut,
    required this.line,
    required this.line2,
    required this.inkBtn,
    required this.onInkBtn,
    required this.red,
    required this.redBg,
    required this.ok,
    required this.okBg,
    required this.warn,
    required this.warnBg,
    required this.info,
    required this.infoBg,
    required this.plum,
    required this.plumBg,
    required this.wordmark,
    required this.dateRed,
    required this.glowRed,
    required this.glowAmber,
    required this.rowHover,
    required this.accent,
    required this.onAccent,
    required this.chip,
    required this.chipInk,
    required this.markSoft,
  });

  static const light = AoColors(
    dark: false,
    bg: Color(0xFFF7F6F5),
    canvas: Color(0xFFF7F6F5),
    card: Color(0xFFFFFFFF),
    card2: Color(0xFFF4F2F0),
    ink: Color(0xFF1C1917),
    ink2: Color(0xFF3F3B38),
    mut: Color(0xFF6B6560),
    line: Color(0xFFE9E6E3),
    line2: Color(0xFFDDD9D5),
    inkBtn: Color(0xFF1C1917),
    onInkBtn: Color(0xFFFFFFFF),
    red: Color(0xFFC8312A),
    redBg: Color(0xFFFCEBE9),
    ok: Color(0xFF0D774D),
    okBg: Color(0x170D774D),
    warn: Color(0xFF9A5600),
    warnBg: Color(0x21E59A2F),
    info: Color(0xFF2356A3),
    infoBg: Color(0x142356A3),
    plum: Color(0xFF7A2E62),
    plumBg: Color(0x147A2E62),
    wordmark: Color(0xFFA3241E),
    dateRed: Color(0xFFC8312A),
    glowRed: Color(0x00000000),
    glowAmber: Color(0x00000000),
    rowHover: Color(0xFFFAF9F8),
    accent: Color(0xFFC8312A),
    onAccent: Color(0xFFFFFFFF),
    chip: Color(0xFFFCEBE9),
    chipInk: Color(0xFFA3241E),
    markSoft: Color(0x1AC8312A),
  );

  static const darkTheme = AoColors(
    dark: true,
    bg: Color(0xFF0C0D10),
    canvas: Color(0xFF0C0D10),
    card: Color(0xFF15171C),
    card2: Color(0xFF1C1E24),
    ink: Color(0xFFF4F4F5),
    ink2: Color(0xFFD4D4D8),
    mut: Color(0xFFA1A1AA),
    line: Color(0xFF26282E),
    line2: Color(0xFF32353C),
    inkBtn: Color(0xFFF4F4F5),
    onInkBtn: Color(0xFF15171C),
    red: Color(0xFFF2877F),
    redBg: Color(0x29F2877F),
    ok: Color(0xFF5DD39E),
    okBg: Color(0x215DD39E),
    warn: Color(0xFFF2B65A),
    warnBg: Color(0x21F2B65A),
    info: Color(0xFF8DB9F0),
    infoBg: Color(0x218DB9F0),
    plum: Color(0xFFE7A9D3),
    plumBg: Color(0x21E7A9D3),
    wordmark: Color(0xFFF7A9A3),
    dateRed: Color(0xFFF2877F),
    glowRed: Color(0x00000000),
    glowAmber: Color(0x00000000),
    rowHover: Color(0x08FFFFFF),
    accent: Color(0xFFE0453D),
    onAccent: Color(0xFFFFFFFF),
    chip: Color(0x29F2877F),
    chipInk: Color(0xFFF7A9A3),
    markSoft: Color(0x24F2877F),
  );

  /// Tone name -> (foreground, background). Used by pills, swatches and icons.
  (Color, Color) tone(String t) => switch (t) {
    'red' => (red, redBg),
    'green' || 'ok' => (ok, okBg),
    'amber' || 'sun' || 'warn' => (warn, warnBg),
    'blue' || 'info' => (info, infoBg),
    'plum' => (plum, plumBg),
    _ => (mut, card2),
  };

  List<BoxShadow> get shadow => [BoxShadow(color: const Color(0x08101828), blurRadius: 2, offset: const Offset(0, 1))];
  List<BoxShadow> get shadowLift => [
    BoxShadow(color: const Color(0x0D101828), blurRadius: 2, offset: const Offset(0, 1)),
    BoxShadow(color: const Color(0x38101828), blurRadius: 18, offset: const Offset(0, 8), spreadRadius: -10),
  ];
  List<BoxShadow> get shadowDialog => [BoxShadow(color: const Color(0x59101828), blurRadius: 70, offset: const Offset(0, 30), spreadRadius: -24)];

  /// The same colours with a different caption grey (Arabic uses a darker one).
  AoColors withMut(Color m) => AoColors(
    dark: dark,
    bg: bg,
    canvas: canvas,
    card: card,
    card2: card2,
    ink: ink,
    ink2: ink2,
    mut: m,
    line: line,
    line2: line2,
    inkBtn: inkBtn,
    onInkBtn: onInkBtn,
    red: red,
    redBg: redBg,
    ok: ok,
    okBg: okBg,
    warn: warn,
    warnBg: warnBg,
    info: info,
    infoBg: infoBg,
    plum: plum,
    plumBg: plumBg,
    wordmark: wordmark,
    dateRed: dateRed,
    glowRed: glowRed,
    glowAmber: glowAmber,
    rowHover: rowHover,
    accent: accent,
    onAccent: onAccent,
    chip: chip,
    chipInk: chipInk,
    markSoft: markSoft,
  );

  @override
  AoColors copyWith() => this;

  @override
  AoColors lerp(ThemeExtension<AoColors>? other, double t) => t < .5 ? this : (other as AoColors? ?? this);
}

/// Brand reds used by gradients.
const kRedA = Color(0xFFD2382F);
const kRedB = Color(0xFFBE2D26);
const kRedDeep = Color(0xFFA1221B);
const kGreen = Color(0xFF16A36A);
const kWaGreen = Color(0xFF1FA855);
const kOkBtn = Color(0xFF12925A);
const kAmberDot = Color(0xFFE59A2F);
const kOutDot = Color(0xFFC0302A);

const brandGradient = LinearGradient(begin: Alignment(-0.6, -1), end: Alignment(0.6, 1), colors: [kRedA, kRedB]);

const tabular = [FontFeature.tabularFigures()];

ThemeData buildTheme({required bool dark, required bool arabic}) {
  final base0 = dark ? AoColors.darkTheme : AoColors.light;
  // Arabic: captions in a darker grey so the small text stays readable.
  final c = arabic ? base0.withMut(dark ? const Color(0xFFBDBDC4) : const Color(0xFF57534E)) : base0;
  final family = arabic ? 'IBMPlexSansArabic' : 'PlusJakartaSans';
  final fallback = arabic ? const ['PlusJakartaSans'] : const ['IBMPlexSansArabic'];
  final base = ThemeData(
    brightness: dark ? Brightness.dark : Brightness.light,
    useMaterial3: true,
    fontFamily: family,
    fontFamilyFallback: fallback,
    colorScheme: ColorScheme.fromSeed(
      seedColor: kRedB,
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: c.red,
      surface: c.card,
      onSurface: c.ink,
    ),
    scaffoldBackgroundColor: c.bg,
    canvasColor: c.card,
    dividerColor: c.line,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    textSelectionTheme: TextSelectionThemeData(cursorColor: c.red, selectionColor: c.red.withValues(alpha: .22), selectionHandleColor: c.red),
    scrollbarTheme: ScrollbarThemeData(thickness: WidgetStateProperty.all(6), radius: const Radius.circular(6), thumbColor: WidgetStateProperty.all(c.line2)),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: c.inkBtn, borderRadius: BorderRadius.circular(8)),
      textStyle: TextStyle(color: c.onInkBtn, fontSize: 12, fontWeight: FontWeight.w600, fontFamily: family),
      waitDuration: const Duration(milliseconds: 400),
    ),
    extensions: [c],
  );
  var tt = base.textTheme.apply(bodyColor: c.ink, displayColor: c.ink, fontFamily: family, fontFamilyFallback: fallback);
  // Arabic: one weight heavier for text that does not set its own.
  if (arabic) {
    tt = tt.copyWith(
      bodyLarge: tt.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
      bodyMedium: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
      bodySmall: tt.bodySmall?.copyWith(fontWeight: FontWeight.w500),
    );
  }
  return base.copyWith(textTheme: tt);
}

extension AoContext on BuildContext {
  AoColors get c => Theme.of(this).extension<AoColors>()!;
  S get t => S.of(this);
  bool get isAr => Localizations.localeOf(this).languageCode == 'ar';
}

/// Arabic letters read smaller than Latin ones at the same size, so in Arabic small text is drawn
/// 2 px larger (1 px for mid sizes; headings and big numbers stay as they are).
class ArabicTextScaler extends TextScaler {
  const ArabicTextScaler(this.base);
  final TextScaler base;

  @override
  double scale(double fontSize) => base.scale(fontSize + (fontSize <= 17 ? 2 : (fontSize <= 22 ? 1 : 0)));

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => base.textScaleFactor;

  @override
  bool operator ==(Object other) => other is ArabicTextScaler && other.base == base;

  @override
  int get hashCode => Object.hash(ArabicTextScaler, base);
}
