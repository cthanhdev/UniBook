import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_motion.dart';

/// Damped horizontal error shake (`3` oscillations in `< 300ms`, zero bouncy
/// overshoot per `PHY-03`) paired with [UniBookHaptics.warningShake].
///
/// Triggers whenever [triggerCount] increments or [shakeKey] changes to a new
/// non-null value. Skips translation when Reduce Motion is enabled.
class UniBookErrorShake extends StatefulWidget {
  /// Creates a [UniBookErrorShake].
  const UniBookErrorShake({
    super.key,
    required this.child,
    this.triggerCount = 0,
    this.shakeKey,
    this.amplitude = 8.0,
    this.duration = UniBookMotionTokens.errorShakeDuration,
    this.enableHaptic = true,
  });

  /// Widget to shake horizontally on validation or submission errors.
  final Widget child;

  /// Monotonically increasing counter; incrementing triggers a shake.
  final int triggerCount;

  /// Optional error token/message key; changing to a new non-null value
  /// triggers a shake.
  final Object? shakeKey;

  /// Peak horizontal displacement in logical pixels before damping.
  final double amplitude;

  /// Total shake duration (`260ms` default, `< 300ms`).
  final Duration duration;

  /// Whether to emit [UniBookHaptics.warningShake] when triggered.
  final bool enableHaptic;

  @override
  State<UniBookErrorShake> createState() => _UniBookErrorShakeState();
}

class _UniBookErrorShakeState extends State<UniBookErrorShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    if (widget.triggerCount > 0 || widget.shakeKey != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _triggerShake();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant UniBookErrorShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
    }

    final countIncremented = widget.triggerCount > oldWidget.triggerCount;
    final keyChanged =
        widget.shakeKey != null && widget.shakeKey != oldWidget.shakeKey;

    if (countIncremented || keyChanged) {
      _triggerShake();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _triggerShake() {
    if (widget.enableHaptic) {
      UniBookHaptics.warningShake();
    }
    if (UniBookMotionPolicy.shouldReduceMotion(context)) {
      _controller.reset();
      return;
    }
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);
    if (reduceMotion) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        // 3 damped sine oscillations (6 * pi) tapering linearly to 0 at t = 1.
        final dx = _controller.isAnimating
            ? math.sin(t * math.pi * 6) * (1.0 - t) * widget.amplitude
            : 0.0;
        return Transform.translate(
          offset: Offset(dx, 0),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
