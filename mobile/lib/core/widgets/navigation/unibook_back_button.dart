import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_colors.dart';
import '../../theme/unibook_spacing.dart';
import '../../theme/unibook_theme.dart';
import '../icons/unibook_icon.dart';

/// Visual glyph variants for [UniBookBackButton].
enum UniBookBackButtonVariant {
  /// Standard subpage back arrow (`arrow_back`).
  back,

  /// Modal/flow close action (`close`).
  close,
}

/// Canonical circular navigation button (`44x44` visual container inside a
/// `48x48dp` interactive touch target) matching DESIGN.md Sec 6 & UX.md Sec 1.2.
class UniBookBackButton extends StatefulWidget {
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

  @override
  State<UniBookBackButton> createState() => _UniBookBackButtonState();
}

class _UniBookBackButtonState extends State<UniBookBackButton> {
  bool _pressed = false;

  void _handleTap() {
    if (!widget.enabled) {
      return;
    }
    if (widget.onPressed != null) {
      widget.onPressed!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final isDark = context.isDarkMode;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final surfaceCard = Theme.of(context).colorScheme.surface;

    final isClose = widget.variant == UniBookBackButtonVariant.close;
    final iconName = isClose ? 'close' : 'arrow_back';
    final label = widget.semanticsLabel ?? (isClose ? 'Đóng' : 'Quay lại');

    final visualButton = AnimatedScale(
      scale: _pressed && !reduceMotion ? 0.95 : 1.0,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      child: Container(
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
          color: widget.enabled ? tokens.textPrimary : tokens.textMuted,
        ),
      ),
    );

    final interactive = Semantics(
      button: true,
      enabled: widget.enabled,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? _handleTap : null,
        onTapDown: widget.enabled
            ? (_) => setState(() => _pressed = true)
            : null,
        onTapUp: widget.enabled
            ? (_) => setState(() => _pressed = false)
            : null,
        onTapCancel: widget.enabled
            ? () => setState(() => _pressed = false)
            : null,
        child: SizedBox(
          width: UniBookSpacing.minTouchTarget,
          height: UniBookSpacing.minTouchTarget,
          child: Center(child: visualButton),
        ),
      ),
    );

    if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
      return Tooltip(
        message: widget.tooltip,
        child: interactive,
      );
    }
    return interactive;
  }
}
