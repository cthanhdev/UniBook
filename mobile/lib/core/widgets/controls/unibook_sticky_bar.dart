import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_colors.dart';
import '../../theme/unibook_motion.dart';
import '../../theme/unibook_spacing.dart';
import '../../theme/unibook_theme.dart';

/// Frosted sticky bottom container with `stickyGlass` fill, `borderSubtle`
/// top hairline, upward ink-tinted shadow, and dynamic bottom [SafeArea]
/// padding. Supports arbitrary composer children, a single CTA, or a 2-button row.
class UniBookStickyBottomBar extends StatelessWidget {
  /// Creates a sticky bottom bar wrapping a custom [child] (e.g. chat composer).
  const UniBookStickyBottomBar({
    super.key,
    required Widget this.child,
    this.padding,
    this.enableBlur = true,
  })  : _mode = _StickyBarMode.custom,
        primary = null,
        secondary = null,
        helperText = null,
        gap = UniBookSpacing.gridGap,
        primaryFlex = 1,
        secondaryFlex = 1;

  /// Convenience constructor for a pinned single primary CTA with optional
  /// helper caption underneath.
  const UniBookStickyBottomBar.singleCta({
    super.key,
    required Widget button,
    this.helperText,
    this.padding,
    this.enableBlur = true,
  })  : _mode = _StickyBarMode.singleCta,
        child = null,
        primary = button,
        secondary = null,
        gap = UniBookSpacing.gridGap,
        primaryFlex = 1,
        secondaryFlex = 1;

  /// Convenience constructor for a two-button bottom action row
  /// (e.g. `[secondary] [primary]`).
  const UniBookStickyBottomBar.actions({
    super.key,
    required Widget this.primary,
    required Widget this.secondary,
    this.gap = UniBookSpacing.gridGap,
    this.primaryFlex = 1,
    this.secondaryFlex = 1,
    this.padding,
    this.enableBlur = true,
  })  : _mode = _StickyBarMode.dualActions,
        child = null,
        helperText = null;

  final _StickyBarMode _mode;

  /// Custom child widget when using the default constructor.
  final Widget? child;

  /// Primary CTA button for [UniBookStickyBottomBar.singleCta] or
  /// [UniBookStickyBottomBar.actions].
  final Widget? primary;

  /// Secondary button for [UniBookStickyBottomBar.actions].
  final Widget? secondary;

  /// Optional helper caption displayed under [primary] in
  /// [UniBookStickyBottomBar.singleCta].
  final String? helperText;

  /// Horizontal gap between [secondary] and [primary] in
  /// [UniBookStickyBottomBar.actions].
  final double gap;

  /// Flex factor for [primary] in [UniBookStickyBottomBar.actions].
  final int primaryFlex;

  /// Flex factor for [secondary] in [UniBookStickyBottomBar.actions].
  final int secondaryFlex;

  /// Inner content padding above the dynamic bottom safe area.
  /// Defaults to `EdgeInsets.fromLTRB(16, 12, 16, 0)`.
  final EdgeInsetsGeometry? padding;

  /// Enables `BackdropFilter` blur on the glass surface (`PERF-05`).
  final bool enableBlur;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final isDark = context.isDarkMode;

    final Widget innerContent = switch (_mode) {
      _StickyBarMode.custom => child!,
      _StickyBarMode.singleCta => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            primary!,
            if (helperText != null && helperText!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                helperText!,
                textAlign: TextAlign.center,
                style: text.captionTimestamp,
              ),
            ],
          ],
        ),
      _StickyBarMode.dualActions => Row(
          children: <Widget>[
            Expanded(flex: secondaryFlex, child: secondary!),
            SizedBox(width: gap),
            Expanded(flex: primaryFlex, child: primary!),
          ],
        ),
    };

    final barContent = Container(
      decoration: BoxDecoration(
        color: tokens.stickyGlass,
        border: Border(
          top: BorderSide(color: tokens.borderSubtle, width: 1),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: isDark
                ? UniBookColors.shadowInkDark
                : UniBookColors.shadowInkLight,
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        left: false,
        right: false,
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: padding ??
              const EdgeInsets.fromLTRB(
                UniBookSpacing.gutter,
                12,
                UniBookSpacing.gutter,
                0,
              ),
          child: innerContent,
        ),
      ),
    );

    final useBlur =
        enableBlur && UniBookMotionPolicy.of(context).enableGlassBlur;
    if (!useBlur) {
      return barContent;
    }

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: barContent,
      ),
    );
  }
}

enum _StickyBarMode { custom, singleCta, dualActions }
