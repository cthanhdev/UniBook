import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/icons.dart';

enum _UniBookBadgeKind {
  courseCode,
  condition,
  highlight,
  freebie,
  swap,
  verifiedStudent,
  rating,
  alert,
}

/// Semantic pill badge for UniBook textbook metadata, status, and safety tags.
///
/// Resolves Light and Dark tokens via [UniBookSemanticTokens] and enforces
/// `tabular-nums` on numerical badges such as `.condition`, `.rating`, and
/// `.courseCode`.
class UniBookBadge extends StatelessWidget {
  const UniBookBadge._(
    this._kind, {
    super.key,
    required this.label,
    this.iconName,
    this.tabularNums = false,
    this.solid = false,
    this.neutral = false,
    this.warm = false,
    this.showBorder = false,
    this.compact = true,
  });

  /// Subject/course code badge (e.g. `CO2003`, `MT1005`).
  factory UniBookBadge.courseCode(
    String code, {
    Key? key,
    bool solid = false,
    bool compact = true,
  }) {
    return UniBookBadge._(
      _UniBookBadgeKind.courseCode,
      key: key,
      label: code,
      tabularNums: true,
      solid: solid,
      compact: compact,
    );
  }

  /// Textbook condition percentage badge (e.g. `Mới 92%`) with `tabular-nums`.
  factory UniBookBadge.condition(
    int percent, {
    Key? key,
    String prefix = 'Mới',
    bool showIcon = false,
    bool neutral = false,
    bool compact = true,
  }) {
    final clamped = percent.clamp(0, 100);
    return UniBookBadge._(
      _UniBookBadgeKind.condition,
      key: key,
      label: '$prefix $clamped%',
      iconName: showIcon ? 'check_circle' : null,
      tabularNums: true,
      neutral: neutral,
      compact: compact,
    );
  }

  /// Highlight / notes indicator badge (Sand semantic pair).
  factory UniBookBadge.highlight(
    String label, {
    Key? key,
    String? iconName,
    bool showBorder = false,
    bool compact = true,
  }) {
    return UniBookBadge._(
      _UniBookBadgeKind.highlight,
      key: key,
      label: label,
      iconName: iconName,
      tabularNums: true,
      showBorder: showBorder,
      compact: compact,
    );
  }

  /// Bundled freebie / study gift badge (Peach semantic pair).
  factory UniBookBadge.freebie(
    String label, {
    Key? key,
    bool showIcon = false,
    bool compact = true,
  }) {
    return UniBookBadge._(
      _UniBookBadgeKind.freebie,
      key: key,
      label: label,
      iconName: showIcon ? 'featured_seasonal_and_gifts' : null,
      tabularNums: true,
      compact: compact,
    );
  }

  /// 1-on-1 textbook swap badge (`Nhận trao đổi`, `Đổi lấy ...`).
  factory UniBookBadge.swap(
    String label, {
    Key? key,
    bool showIcon = false,
    bool warm = false,
    bool compact = true,
  }) {
    return UniBookBadge._(
      _UniBookBadgeKind.swap,
      key: key,
      label: label,
      iconName: showIcon ? 'swap_horiz' : null,
      warm: warm,
      showBorder: warm,
      compact: compact,
    );
  }

  /// Verified campus student badge (Mint semantic pair + optional `verified_user`).
  factory UniBookBadge.verifiedStudent(
    String label, {
    Key? key,
    bool showIcon = true,
    bool compact = true,
  }) {
    return UniBookBadge._(
      _UniBookBadgeKind.verifiedStudent,
      key: key,
      label: label,
      iconName: showIcon ? 'verified_user' : null,
      compact: compact,
    );
  }

  /// Seller star rating badge (e.g. `4.9 ★`) with `tabular-nums`.
  factory UniBookBadge.rating(
    double score, {
    Key? key,
    bool compact = true,
  }) {
    return UniBookBadge._(
      _UniBookBadgeKind.rating,
      key: key,
      label: '${score.toStringAsFixed(1)} ★',
      tabularNums: true,
      compact: compact,
    );
  }

  /// Safety / lock / warning status badge (Alert semantic pair).
  factory UniBookBadge.alert(
    String label, {
    Key? key,
    String? iconName,
    bool showBorder = false,
    bool compact = true,
  }) {
    return UniBookBadge._(
      _UniBookBadgeKind.alert,
      key: key,
      label: label,
      iconName: iconName,
      tabularNums: true,
      showBorder: showBorder,
      compact: compact,
    );
  }

  /// Visible badge text.
  final String label;

  final _UniBookBadgeKind _kind;

  /// Optional SVG icon name rendered before [label].
  final String? iconName;

  /// Whether `FontFeature.tabularFigures` is applied to [label].
  final bool tabularNums;

  /// Solid filled brand styling for `.courseCode`.
  final bool solid;

  /// Subtle neutral styling for `.condition`.
  final bool neutral;

  /// Warm peach styling for `.swap`.
  final bool warm;

  /// Whether to render a hairline semantic border.
  final bool showBorder;

  /// Compact (`10.5px`) vs standard (`12px`) pill sizing.
  final bool compact;

  ({Color bg, Color fg, Color? border, BorderRadius radius}) _resolveStyle(
    BuildContext context,
  ) {
    final tokens = context.uniTokens;

    switch (_kind) {
      case _UniBookBadgeKind.courseCode:
        return (
          bg: solid ? tokens.brandCta : tokens.brandPrimarySoft,
          fg: solid ? UniBookColors.surfaceCard : tokens.brandPrimary,
          border: null,
          radius: BorderRadius.circular(6),
        );
      case _UniBookBadgeKind.condition:
        if (neutral) {
          return (
            bg: tokens.surfaceSubtle,
            fg: tokens.textSecondary,
            border: null,
            radius: BorderRadius.circular(6),
          );
        }
        return (
          bg: tokens.mint.bg,
          fg: tokens.mint.text,
          border: showBorder ? tokens.mint.accent : null,
          radius: UniBookRadius.pillBorderRadius,
        );
      case _UniBookBadgeKind.highlight:
        return (
          bg: tokens.sand.bg,
          fg: tokens.sand.text,
          border: showBorder ? tokens.sand.accent.withValues(alpha: 0.7) : null,
          radius: UniBookRadius.pillBorderRadius,
        );
      case _UniBookBadgeKind.freebie:
        return (
          bg: tokens.peach.bg,
          fg: tokens.peach.text,
          border: showBorder ? tokens.peach.accent.withValues(alpha: 0.7) : null,
          radius: UniBookRadius.pillBorderRadius,
        );
      case _UniBookBadgeKind.swap:
        if (warm) {
          return (
            bg: tokens.peach.bg,
            fg: tokens.peach.text,
            border: showBorder ? tokens.peach.accent : null,
            radius: UniBookRadius.pillBorderRadius,
          );
        }
        return (
          bg: tokens.brandPrimarySoft,
          fg: tokens.brandPrimary,
          border: null,
          radius: UniBookRadius.pillBorderRadius,
        );
      case _UniBookBadgeKind.verifiedStudent:
        return (
          bg: tokens.mint.bg,
          fg: tokens.mint.text,
          border: showBorder ? tokens.mint.accent : null,
          radius: UniBookRadius.pillBorderRadius,
        );
      case _UniBookBadgeKind.rating:
        return (
          bg: tokens.brandPrimarySoft,
          fg: tokens.brandPrimary,
          border: null,
          radius: UniBookRadius.pillBorderRadius,
        );
      case _UniBookBadgeKind.alert:
        return (
          bg: tokens.alert.bg,
          fg: tokens.alert.text,
          border: showBorder ? tokens.alert.accent : null,
          radius: UniBookRadius.pillBorderRadius,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolved = _resolveStyle(context);
    final baseStyle = context.uniText.badgeMetadata.copyWith(
      fontSize: compact ? 10.5 : 12,
      height: compact ? 14 / 10.5 : 16 / 12,
      fontWeight: FontWeight.w600,
      color: resolved.fg,
    );
    final textStyle = tabularNums ? baseStyle.tabularNums : baseStyle;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 2.5 : 4,
      ),
      decoration: BoxDecoration(
        color: resolved.bg,
        borderRadius: resolved.radius,
        border: resolved.border != null
            ? Border.all(color: resolved.border!, width: 1)
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (iconName != null) ...<Widget>[
            UniBookIcon(
              iconName!,
              size: compact ? 12 : 14,
              color: resolved.fg,
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle,
            ),
          ),
        ],
      ),
    );
  }
}
