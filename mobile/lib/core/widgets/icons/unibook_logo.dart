import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_spacing.dart';

/// Standard UniBook brand logo sizes from DESIGN.md Sec 1 & Sec 5.
enum UniBookLogoSize {
  /// Navigation header squircle (`36 × 36`, radius `10`).
  header36(dimension: 36, borderRadius: UniBookRadius.logoSmall),

  /// Welcome / Onboarding hero squircle (`80 × 80`, radius `20`).
  hero80(dimension: 80, borderRadius: 20),

  /// Animated splash squircle (`96 × 96`, radius `22`).
  splash96(dimension: 96, borderRadius: UniBookRadius.emptySquircle);

  const UniBookLogoSize({
    required this.dimension,
    required this.borderRadius,
  });

  /// Square width and height in logical pixels.
  final double dimension;

  /// Corner radius in logical pixels matching the squircle geometry.
  final double borderRadius;
}

/// Renders the official UniBook brand squircle SVG, automatically switching
/// between Light (`unibook-logo.svg`) and Dark (`unibook-logo-dark.svg`)
/// based on `Theme.of(context).brightness`.
class UniBookLogo extends StatelessWidget {
  /// Creates a brightness-aware [UniBookLogo].
  const UniBookLogo({
    super.key,
    this.size = UniBookLogoSize.header36,
    this.semanticsLabel,
  });

  /// Preset squircle dimensions and corner radius.
  final UniBookLogoSize size;

  /// Optional accessibility label. Defaults to `'UniBook'`.
  final String? semanticsLabel;

  /// Light mode brand logo SVG asset path.
  static const String lightAssetPath = 'assets/brand/unibook-logo.svg';

  /// Dark mode brand logo SVG asset path.
  static const String darkAssetPath = 'assets/brand/unibook-logo-dark.svg';

  /// Resolves the brand asset path for [brightness].
  static String assetForBrightness(Brightness brightness) {
    return brightness == Brightness.dark ? darkAssetPath : lightAssetPath;
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final assetPath = assetForBrightness(brightness);

    return ClipRRect(
      borderRadius: BorderRadius.circular(size.borderRadius),
      child: SvgPicture.asset(
        assetPath,
        width: size.dimension,
        height: size.dimension,
        fit: BoxFit.contain,
        semanticsLabel: semanticsLabel ?? 'UniBook',
      ),
    );
  }
}
