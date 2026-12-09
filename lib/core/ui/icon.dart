import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'icon_paths.dart';

/// The prototype's stroke icons (24x24, round caps), drawn from the same SVG paths.
class AoIcon extends StatelessWidget {
  const AoIcon(this.name, {super.key, this.size = 20, this.color, this.stroke = 1.75, this.flip = false});

  final String name;
  final double size;
  final Color? color;
  final double stroke;

  /// Mirror in right-to-left layouts (arrows, chevrons).
  final bool flip;

  static final _cache = <String, String>{};

  @override
  Widget build(BuildContext context) {
    final col = color ?? IconTheme.of(context).color ?? DefaultTextStyle.of(context).style.color ?? Colors.black;
    final key = '$name@$stroke';
    final svg = _cache.putIfAbsent(
      key,
      () => '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#000" '
          'stroke-width="$stroke" stroke-linecap="round" stroke-linejoin="round">${kIconPaths[name] ?? ''}</svg>',
    );
    Widget w = SvgPicture.string(
      svg,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(col, BlendMode.srcIn),
    );
    if (flip && Directionality.of(context) == TextDirection.rtl) {
      w = Transform.flip(flipX: true, child: w);
    }
    return ExcludeSemantics(child: w);
  }
}
