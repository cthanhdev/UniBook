import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_colors.dart';
import '../../theme/unibook_motion.dart';
import '../../theme/unibook_spacing.dart';
import '../../theme/unibook_theme.dart';
import '../icons/unibook_icon.dart';
import '../motion/unibook_spring_pressable.dart';

/// Visual glyph variants for [UniBookBackButton].
enum UniBookBackButtonVariant {
  /// Standard subpage back arrow (`arrow_back`).
  back,

  /// Modal/flow close action (`close`).
  close,
}

/// Canonical circular navigation button (`44x44` visual container inside a
/// `48x48dp` interactive touch target) matching DESIGN.md Sec 6 & UX.md Sec 1.2.
class UniBookBackButton extends StatelessWidget {
  /// Creates a back-navigation button (`arrow_back`).
  const UniBookBackButton({
    super.key,
    this.onPressed,
    this.variant = UniBookBackButtonVariant.back,
    this.semanticsLabel,
    this.tooltip,
    this.enabled = true,
  });

  /// Convenience constructor for modal/wizard close buttons (`close`).
  const UniBookBackButton.close({
    super.key,
    this.onPressed,
    this.semanticsLabel,
    this.tooltip,
    this.enabled = true,
  }) : variant = UniBookBackButtonVariant.close;

  /// Callback invoked on tap. Defaults to `Navigator.of(context).maybePop()`.
  final VoidCallback? onPressed;

  /// Icon glyph variant (`back` or `close`).
  final UniBookBackButtonVariant variant;

  /// Optional semantic label. Defaults to `'Quay lại'` or `'Đóng'`.
  final String? semanticsLabel;

  /// Optional tooltip shown on long press.
  final String? tooltip;

  /// Whether the button responds to interaction.
  final bool enabled;

  void _handleTap(BuildContext context) {
    if (!enabled) {
      return;
    }
    UniBookHaptics.selectionClick();
    if (onPressed != null) {
      onPressed!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final isDark = context.isDarkMode;
    final surfaceCard = Theme.of(context).colorScheme.surface;

    final isClose = variant == UniBookBackButtonVariant.close;
    final iconName = isClose ? 'close' : 'arrow_back';
    final label = semanticsLabel ?? (isClose ? 'Đóng' : 'Quay lại');

    final visualButton = Container(
      width: UniBookSpacing.minVisualTarget,
      height: UniBookSpacing.minVisualTarget,
      decoration: BoxDecoration(
        color: surfaceCard,
        shape: BoxShape.circle,
        border: Border.all(color: tokens.borderSubtle, width: 1),
        boxShadow: isDark
            ? null
            : const <BoxShadow>[
                BoxShadow(
                  color: UniBookColors.shadowInkLight,
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
      ),
      alignment: Alignment.center,
      child: UniBookIcon(
        iconName,
        size: 20,
        color: enabled ? tokens.textPrimary : tokens.textMuted,
      ),
    );

    final interactive = Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: UniBookSpringPressable(
        enabled: enabled,
        spring: UniBookMotionTokens.springSnappy,
        enableHaptic: false,
        onTap: enabled ? () => _handleTap(context) : null,
        child: SizedBox(
          width: UniBookSpacing.minTouchTarget,
          height: UniBookSpacing.minTouchTarget,
          child: Center(child: visualButton),
        ),
      ),
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(
        message: tooltip,
        child: interactive,
      );
    }
    return interactive;
  }
}
