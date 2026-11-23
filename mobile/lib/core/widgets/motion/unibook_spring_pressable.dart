import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_motion.dart';

/// Interruptible Apple-Spring press wrapper using `Transform.scale` only.
///
/// Responds immediately on pointer down, cleanly interrupts mid-flight on
/// `PointerUp` / `PointerCancel` (including scroll takeover), clamps scale at
/// [UniBookMotionTokens.minScaleFloor], and respects
/// [UniBookMotionPolicy.shouldReduceMotion].
class UniBookSpringPressable extends StatefulWidget {
  /// Creates a [UniBookSpringPressable].
  const UniBookSpringPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.pressedScale = UniBookMotionTokens.pressScaleButton,
    this.spring,
    this.enableHaptic = false,
    this.alignment = Alignment.center,
    this.behavior = HitTestBehavior.opaque,
  });

  /// Widget scaled during press interactions.
  final Widget child;

  /// Optional tap callback. When both [onTap] and [onLongPress] are `null`,
  /// pointer events pass through to child gesture detectors while still
  /// animating press feedback when [enabled] is `true`.
  final VoidCallback? onTap;

  /// Optional long-press callback.
  final VoidCallback? onLongPress;

  /// Whether press scale and callbacks are active.
  final bool enabled;

  /// Target scale when pressed; clamped to `[minScaleFloor, 1.0]`.
  final double pressedScale;

  /// Spring physics used for press and release transitions; defaults to
  /// [UniBookMotionTokens.springSnappy].
  final SpringDescription? spring;

  /// Whether to emit [UniBookHaptics.lightImpact] upon tap completion.
  final bool enableHaptic;

  /// Alignment origin for [Transform.scale].
  final Alignment alignment;

  /// Hit test behavior for tap recognition.
  final HitTestBehavior behavior;

  @override
  State<UniBookSpringPressable> createState() => _UniBookSpringPressableState();
}

class _UniBookSpringPressableState extends State<UniBookSpringPressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _isPressed = false;

  double get _targetPressedScale =>
      widget.pressedScale.clamp(UniBookMotionTokens.minScaleFloor, 1.0);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this, value: 1.0);
  }

  @override
  void didUpdateWidget(covariant UniBookSpringPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _isPressed) {
      _isPressed = false;
      _animateTo(1.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    if (!mounted) return;
    if (UniBookMotionPolicy.shouldReduceMotion(context)) {
      _controller.value = 1.0;
      return;
    }
    final simulation = SpringSimulation(
      widget.spring ?? UniBookMotionTokens.springSnappy,
      _controller.value,
      target,
      _controller.velocity,
    );
    _controller.animateWith(simulation);
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (!widget.enabled) return;
    _isPressed = true;
    _animateTo(_targetPressedScale);
  }

  void _handlePointerEnd({bool fromPointerUp = false}) {
    if (!_isPressed) return;
    _isPressed = false;
    _animateTo(1.0);
    if (fromPointerUp &&
        widget.enabled &&
        widget.enableHaptic &&
        widget.onTap == null &&
        widget.onLongPress == null) {
      UniBookHaptics.lightImpact();
    }
  }

  void _handleTap() {
    if (!widget.enabled) return;
    if (widget.enableHaptic) {
      UniBookHaptics.lightImpact();
    }
    widget.onTap?.call();
  }

  void _handleLongPress() {
    if (!widget.enabled) return;
    if (widget.enableHaptic) {
      UniBookHaptics.lightImpact();
    }
    widget.onLongPress?.call();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);
    final hasCallbacks = widget.onTap != null || widget.onLongPress != null;

    Widget content = AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final double scale = reduceMotion
            ? 1.0
            : _controller.value.clamp(UniBookMotionTokens.minScaleFloor, 1.03);
        return Transform.scale(
          scale: scale,
          alignment: widget.alignment,
          child: child,
        );
      },
      child: widget.child,
    );

    if (hasCallbacks) {
      content = GestureDetector(
        behavior: widget.behavior,
        onTap: widget.enabled && widget.onTap != null ? _handleTap : null,
        onLongPress:
            widget.enabled && widget.onLongPress != null ? _handleLongPress : null,
        child: content,
      );
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _handlePointerDown,
      onPointerUp: (_) => _handlePointerEnd(fromPointerUp: true),
      onPointerCancel: (_) => _handlePointerEnd(),
      child: content,
    );
  }
}
