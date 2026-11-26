import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_colors.dart';
import '../../theme/unibook_motion.dart';
import '../../theme/unibook_spacing.dart';
import '../../theme/unibook_theme.dart';
import '../icons/unibook_icon.dart';
import '../motion/unibook_spring_pressable.dart';

/// Visual hierarchy variants for [UniBookButton] matching DESIGN.md Sec 6.
enum UniBookButtonVariant {
  /// Solid `#596CAD` primary action (`48dp`, `r14`).
  primary,

  /// Soft `#E8ECF7` / `#202945` secondary action (`48dp`, `r14`).
  secondary,

  /// Surface-filled outlined action with `1.5px` border (`48dp`, `r14`).
  outline,

  /// Soft alert-tinted destructive/report action (`44dp` visual inside `48dp` tap area, `r14`).
  destructive,
}

/// Standardized UniBook action button with `r14` corners, `isLoading` spinner,
/// enforced `48dp` minimum touch target, and single-flight tap lock (`FLOW-12`).
class UniBookButton extends StatefulWidget {
  /// Creates a [UniBookButton].
  const UniBookButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = UniBookButtonVariant.primary,
    this.isLoading = false,
    this.expanded = true,
    this.leadingIcon,
    this.trailingIcon,
    this.height,
    this.singleFlightCooldown = const Duration(milliseconds: 220),
    this.semanticsLabel,
  });

  /// Button text label.
  final String label;

  /// Synchronous or asynchronous tap callback.
  ///
  /// When returning a [Future], the button automatically engages its
  /// single-flight lock (`FLOW-12`) and shows a loading spinner until resolved.
  final FutureOr<void> Function()? onPressed;

  /// Visual button variant (`primary`, `secondary`, `outline`, `destructive`).
  final UniBookButtonVariant variant;

  /// External loading state override. Disables taps and displays a spinner.
  final bool isLoading;

  /// Whether the button stretches to fill available horizontal width.
  final bool expanded;

  /// Optional leading [UniBookIcon] asset/symbol name.
  final String? leadingIcon;

  /// Optional trailing [UniBookIcon] asset/symbol name.
  final String? trailingIcon;

  /// Optional visual height override. Defaults to `44dp` for
  /// [UniBookButtonVariant.destructive] and `48dp` for all other variants.
  final double? height;

  /// Minimum cooldown after a synchronous tap to prevent accidental double-fire.
  final Duration singleFlightCooldown;

  /// Optional accessibility label override.
  final String? semanticsLabel;

  @override
  State<UniBookButton> createState() => _UniBookButtonState();
}

class _UniBookButtonState extends State<UniBookButton> {
  bool _pressed = false;
  bool _inFlight = false;
  Timer? _cooldownTimer;

  bool get _effectiveLoading => widget.isLoading || _inFlight;
  bool get _isInteractive => widget.onPressed != null && !_effectiveLoading;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (!_isInteractive) {
      return;
    }

    final callback = widget.onPressed;
    if (callback == null) {
      return;
    }

    setState(() => _inFlight = true);
    try {
      final result = callback();
      if (result is Future<void>) {
        await result;
        if (mounted) {
          setState(() => _inFlight = false);
        }
      } else {
        _cooldownTimer?.cancel();
        _cooldownTimer = Timer(widget.singleFlightCooldown, () {
          if (mounted) {
            setState(() => _inFlight = false);
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _inFlight = false);
      }
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final surfaceCard = Theme.of(context).colorScheme.surface;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);

    final isEnabled = widget.onPressed != null;
    final visualHeight = widget.height ??
        (widget.variant == UniBookButtonVariant.destructive
            ? UniBookSpacing.minVisualTarget
            : UniBookSpacing.controlHeight);

    final style = _resolveStyle(
      tokens: tokens,
      text: text,
      surfaceCard: surfaceCard,
      isEnabled: isEnabled,
    );

    final Widget content = AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : UniBookMotionTokens.fadeQuick,
      switchInCurve: UniBookMotionTokens.fadeQuickCurve,
      switchOutCurve: UniBookMotionTokens.fadeQuickCurve,
      child: _effectiveLoading
          ? SizedBox(
              key: const ValueKey<String>('loading'),
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                valueColor: AlwaysStoppedAnimation<Color>(style.foreground),
              ),
            )
          : Row(
              key: const ValueKey<String>('label'),
              mainAxisSize:
                  widget.expanded ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (widget.leadingIcon != null) ...<Widget>[
                  UniBookIcon(
                    widget.leadingIcon!,
                    size: 18,
                    color: style.foreground,
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style.textStyle.copyWith(color: style.foreground),
                  ),
                ),
                if (widget.trailingIcon != null) ...<Widget>[
                  const SizedBox(width: 8),
                  UniBookIcon(
                    widget.trailingIcon!,
                    size: 18,
                    color: style.foreground,
                  ),
                ],
              ],
            ),
    );

    final Widget visualButton = AnimatedContainer(
      duration: reduceMotion ? Duration.zero : UniBookMotionTokens.fadeQuick,
      curve: UniBookMotionTokens.fadeQuickCurve,
      constraints: BoxConstraints(minHeight: visualHeight),
      width: widget.expanded ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: _pressed && _isInteractive
            ? style.pressedBackground
            : style.background,
        borderRadius: UniBookRadius.buttonBorderRadius,
        border: style.border,
        boxShadow: style.shadow,
      ),
      child: Align(
        alignment: Alignment.center,
        widthFactor: widget.expanded ? null : 1,
        heightFactor: 1,
        child: content,
      ),
    );

    return Semantics(
      button: true,
      enabled: _isInteractive,
      label: widget.semanticsLabel ?? widget.label,
      child: UniBookSpringPressable(
        enabled: _isInteractive,
        pressedScale: UniBookMotionTokens.pressScaleButton,
        spring: UniBookMotionTokens.springSnappy,
        enableHaptic: true,
        onTap: _isInteractive ? _handleTap : null,
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: _isInteractive
              ? (_) => setState(() => _pressed = true)
              : null,
          onPointerUp: (_) {
            if (_pressed) {
              setState(() => _pressed = false);
            }
          },
          onPointerCancel: (_) {
            if (_pressed) {
              setState(() => _pressed = false);
            }
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: UniBookSpacing.minTouchTarget,
              minHeight: UniBookSpacing.minTouchTarget,
            ),
            child: Center(
              widthFactor: widget.expanded ? null : 1,
              heightFactor: 1,
              child: visualButton,
            ),
          ),
        ),
      ),
    );
  }

  _ResolvedButtonStyle _resolveStyle({
    required UniBookSemanticTokens tokens,
    required dynamic text,
    required Color surfaceCard,
    required bool isEnabled,
  }) {
    switch (widget.variant) {
      case UniBookButtonVariant.primary:
        final bg = isEnabled
            ? tokens.brandCta
            : tokens.brandCta.withValues(alpha: 0.45);
        return _ResolvedButtonStyle(
          background: bg,
          pressedBackground: tokens.brandCtaPressed,
          foreground: UniBookColors.surfaceCard,
          textStyle: text.buttonPrimary as TextStyle,
          shadow: isEnabled
              ? <BoxShadow>[
                  BoxShadow(
                    color: tokens.brandCta.withValues(alpha: 0.22),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        );
      case UniBookButtonVariant.secondary:
        final bg = isEnabled
            ? tokens.brandPrimarySoft
            : tokens.surfaceSubtle;
        return _ResolvedButtonStyle(
          background: bg,
          pressedBackground: tokens.brandPrimarySoft.withValues(alpha: 0.8),
          foreground: isEnabled ? tokens.textPrimary : tokens.textMuted,
          textStyle: text.buttonPrimary as TextStyle,
        );
      case UniBookButtonVariant.outline:
        return _ResolvedButtonStyle(
          background: isEnabled ? surfaceCard : tokens.surfaceSubtle,
          pressedBackground: tokens.surfaceSubtle,
          foreground: isEnabled ? tokens.textPrimary : tokens.textMuted,
          textStyle: text.buttonPrimary as TextStyle,
          border: Border.all(
            color: isEnabled ? tokens.borderDefault : tokens.borderSubtle,
            width: 1.5,
          ),
        );
      case UniBookButtonVariant.destructive:
        return _ResolvedButtonStyle(
          background: isEnabled
              ? tokens.alert.bg
              : tokens.surfaceSubtle,
          pressedBackground: tokens.alert.bg.withValues(alpha: 0.82),
          foreground: isEnabled ? tokens.alert.text : tokens.textMuted,
          textStyle: text.buttonDestructive as TextStyle,
          border: Border.all(
            color: isEnabled ? tokens.alert.accent : tokens.borderSubtle,
            width: 1,
          ),
        );
    }
  }
}

class _ResolvedButtonStyle {
  const _ResolvedButtonStyle({
    required this.background,
    required this.pressedBackground,
    required this.foreground,
    required this.textStyle,
    this.border,
    this.shadow,
  });

  final Color background;
  final Color pressedBackground;
  final Color foreground;
  final TextStyle textStyle;
  final Border? border;
  final List<BoxShadow>? shadow;
}
