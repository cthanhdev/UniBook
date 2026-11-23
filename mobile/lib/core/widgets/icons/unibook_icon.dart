import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_theme.dart';

/// Renders an Apple HIG × UniBook SVG vector icon from `assets/icons/svg/`
/// or a fixed-palette semantic icon from `assets/icons/semantic/`.
///
/// Both `snake_case` (Material Symbol names such as `arrow_back`) and
/// `kebab-case` (`arrow-back`) are normalized to the matching `.svg` asset.
class UniBookIcon extends StatelessWidget {
  /// Creates a [UniBookIcon] for [name].
  const UniBookIcon(
    this.name, {
    super.key,
    this.size = 24,
    this.color,
    this.semantic = false,
    this.semanticsLabel,
  });

  /// Material Symbol name (`snake_case`) or SVG asset stem (`kebab-case`).
  final String name;

  /// Logical width and height of the square icon viewport. Defaults to `24`.
  final double size;

  /// Tint color applied via [BlendMode.srcIn] when [semantic] is `false`.
  ///
  /// Defaults to `context.uniTokens.textPrimary`. Ignored when [semantic] is `true`.
  final Color? color;

  /// Whether to load from `assets/icons/semantic/` without applying a tint filter.
  final bool semantic;

  /// Optional accessibility label announced by screen readers.
  final String? semanticsLabel;

  /// Normalizes [name] (`snake_case` or `kebab-case`) into a relative asset path.
  static String resolveAssetPath(String name, {bool semantic = false}) {
    var normalized = name.trim().toLowerCase();
    if (normalized.endsWith('.svg')) {
      normalized = normalized.substring(0, normalized.length - 4);
    }
    if (normalized.startsWith('assets/icons/svg/')) {
      normalized = normalized.substring('assets/icons/svg/'.length);
    } else if (normalized.startsWith('assets/icons/semantic/')) {
      normalized = normalized.substring('assets/icons/semantic/'.length);
    } else if (normalized.startsWith('svg/')) {
      normalized = normalized.substring('svg/'.length);
    } else if (normalized.startsWith('semantic/')) {
      normalized = normalized.substring('semantic/'.length);
    }
    normalized = normalized.replaceAll('_', '-').replaceAll(' ', '-');

    final folder = semantic ? 'semantic' : 'svg';
    return 'assets/icons/$folder/$normalized.svg';
  }

  @override
  Widget build(BuildContext context) {
    final assetPath = resolveAssetPath(name, semantic: semantic);
    final ColorFilter? filter = semantic
        ? null
        : ColorFilter.mode(
            color ?? context.uniTokens.textPrimary,
            BlendMode.srcIn,
          );

    return SvgPicture.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      colorFilter: filter,
      semanticsLabel: semanticsLabel,
      excludeFromSemantics: semanticsLabel == null,
    );
  }
}
