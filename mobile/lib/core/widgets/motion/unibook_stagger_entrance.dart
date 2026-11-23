import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_motion.dart';

/// Non-blocking staggered entrance for the first `6–8` visible list/grid items
/// (`DESIGN.md` Sec 10.3, `PT-04`).
///
/// Delays each item by `35ms * index` (total sequence `< 400ms`), animates only
/// `Transform.translate` and `Opacity`, never blocks touch or scroll input, and
/// skips animation for items beyond [maxAnimatedItems] or under Reduce Motion.
class UniBookStaggerEntrance extends StatefulWidget {
  /// Creates a [UniBookStaggerEntrance].
  const UniBookStaggerEntrance({
    super.key,
    required this.index,
    required this.child,
    this.maxAnimatedItems = 8,
    this.stepDelay = const Duration(milliseconds: 35),
    this.itemDuration = const Duration(milliseconds: 150),
    this.offsetY = 12.0,
  });

  /// Zero-based item index in the visible list or grid.
  final int index;

  /// Child widget to reveal.
  final Widget child;

  /// Maximum number of leading items (`6–8`) that animate on initial mount.
  final int maxAnimatedItems;

  /// Delay per item index (`35ms` default; `7 * 35ms + 150ms = 395ms < 400ms`).
  final Duration stepDelay;

  /// Per-item fade & slide duration (`150ms` default).
  final Duration itemDuration;

  /// Vertical slide-in starting offset in logical pixels.
  final double offsetY;

  @override
  State<UniBookStaggerEntrance> createState() => _UniBookStaggerEntranceState();
}

class _UniBookStaggerEntranceState extends State<UniBookStaggerEntrance>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Timer? _delayTimer;
  bool _started = false;

  bool get _shouldAnimate =>
      widget.index >= 0 && widget.index < widget.maxAnimatedItems;

  @override
  void initState() {
    super.initState();
    if (_shouldAnimate) {
      _controller = AnimationController(
        vsync: this,
        duration: widget.itemDuration,
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || _controller == null) return;
    _started = true;

    if (UniBookMotionPolicy.shouldReduceMotion(context)) {
      _controller!.value = 1.0;
      return;
    }

    final delay = widget.stepDelay * widget.index;
    if (delay <= Duration.zero) {
      _controller!.forward();
    } else {
      _delayTimer = Timer(delay, () {
        if (mounted) {
          _controller?.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null || UniBookMotionPolicy.shouldReduceMotion(context)) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final t = UniBookMotionTokens.fadeQuickCurve.transform(controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, widget.offsetY * (1.0 - t)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
