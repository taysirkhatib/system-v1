import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Design tokens from preview 7 (light / dark).
@immutable
class MzColors extends ThemeExtension<MzColors> {
  final bool dark;
  final Color bg, canvas, card, card2, ink, ink2, mut, line, line2, inkBtn, onInkBtn;
  final Color red, redBg, ok, okBg, warn, warnBg, info, infoBg, plum, plumBg;
  final Color wordmark, dateRed, glowRed, glowAmber, rowHover;

  const MzColors({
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
  });

  static const light = MzColors(
    dark: false,
    bg: Color(0xFFE9EAEC),
    canvas: Color(0xFFF6F6F7),
    card: Color(0xFFFFFFFF),
    card2: Color(0xFFF5F5F7),
    ink: Color(0xFF121418),
    ink2: Color(0xFF3A3F4A),
    mut: Color(0xFF6B7080),
    line: Color(0xFFECECEF),
    line2: Color(0xFFE1E2E6),
    inkBtn: Color(0xFF15171C),
    onInkBtn: Color(0xFFFFFFFF),
    red: Color(0xFFBE2E27),
    redBg: Color(0x14BE2E27),
    ok: Color(0xFF0D774D),
    okBg: Color(0x170D774D),
    warn: Color(0xFF9A5600),
    warnBg: Color(0x21E59A2F),
    info: Color(0xFF2356A3),
    infoBg: Color(0x142356A3),
    plum: Color(0xFF7A2E62),
    plumBg: Color(0x147A2E62),
    wordmark: Color(0xFF8E1F1A),
    dateRed: Color(0xFFA4231D),
    glowRed: Color(0x21D63A30),
    glowAmber: Color(0x24ECA63E),
    rowHover: Color(0x99FFFFFF),
  );

  static const darkTheme = MzColors(
    dark: true,
    bg: Color(0xFF0B0909),
    canvas: Color(0xFF141112),
    card: Color(0xFF1D1819),
    card2: Color(0xFF252021),
    ink: Color(0xFFF4EFEE),
    ink2: Color(0xFFD8CFCE),
    mut: Color(0xFFA69C9E),
    line: Color(0x14FFFFFF),
    line2: Color(0x24FFFFFF),
    inkBtn: Color(0xFFF4EFEE),
    onInkBtn: Color(0xFF15171C),
    red: Color(0xFFF07A72),
    redBg: Color(0x24F07A72),
    ok: Color(0xFF5DD39E),
    okBg: Color(0x215DD39E),
    warn: Color(0xFFF2B65A),
    warnBg: Color(0x21F2B65A),
    info: Color(0xFF8DB9F0),
    infoBg: Color(0x218DB9F0),
    plum: Color(0xFFE7A9D3),
    plumBg: Color(0x21E7A9D3),
    wordmark: Color(0xFFF28B85),
    dateRed: Color(0xFFF28B85),
    glowRed: Color(0x29D63A30),
    glowAmber: Color(0x12ECA63E),
    rowHover: Color(0x08FFFFFF),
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

  List<BoxShadow> get shadow => [
        BoxShadow(color: const Color(0x0A101828), blurRadius: 2, offset: const Offset(0, 1)),
        BoxShadow(color: const Color(0x14101828), blurRadius: 14, offset: const Offset(0, 4), spreadRadius: -6),
      ];
  List<BoxShadow> get shadowLift => [
        BoxShadow(color: const Color(0x0D101828), blurRadius: 2, offset: const Offset(0, 1)),
        BoxShadow(color: const Color(0x38101828), blurRadius: 18, offset: const Offset(0, 8), spreadRadius: -10),
      ];
  List<BoxShadow> get shadowDialog => [
        BoxShadow(color: const Color(0x59101828), blurRadius: 70, offset: const Offset(0, 30), spreadRadius: -24),
      ];

  @override
  MzColors copyWith() => this;

  @override
  MzColors lerp(ThemeExtension<MzColors>? other, double t) => t < .5 ? this : (other as MzColors? ?? this);
}

/// Brand reds used by gradients.
const kRedA = Color(0xFFE5483F);
const kRedB = Color(0xFFB3261F);
const kRedDeep = Color(0xFFA1221B);
const kGreen = Color(0xFF16A36A);
const kWaGreen = Color(0xFF1FA855);
const kOkBtn = Color(0xFF12925A);
const kAmberDot = Color(0xFFE59A2F);
const kOutDot = Color(0xFFC0302A);

const brandGradient = LinearGradient(
  begin: Alignment(-0.6, -1),
  end: Alignment(0.6, 1),
  colors: [kRedA, kRedB],
);

const tabular = [FontFeature.tabularFigures()];

ThemeData buildTheme({required bool dark, required bool arabic}) {
  final c = dark ? MzColors.darkTheme : MzColors.light;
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
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.red,
      selectionColor: c.red.withValues(alpha: .22),
      selectionHandleColor: c.red,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: WidgetStateProperty.all(6),
      radius: const Radius.circular(6),
      thumbColor: WidgetStateProperty.all(c.line2),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: c.inkBtn, borderRadius: BorderRadius.circular(8)),
      textStyle: TextStyle(color: c.onInkBtn, fontSize: 12, fontWeight: FontWeight.w600, fontFamily: family),
      waitDuration: const Duration(milliseconds: 400),
    ),
    extensions: [c],
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: c.ink, displayColor: c.ink, fontFamily: family, fontFamilyFallback: fallback),
  );
}

extension MzContext on BuildContext {
  MzColors get c => Theme.of(this).extension<MzColors>()!;
  S get t => S.of(this);
  bool get isAr => Localizations.localeOf(this).languageCode == 'ar';
}
