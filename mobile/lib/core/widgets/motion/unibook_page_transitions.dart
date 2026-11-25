import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_motion.dart';

/// Standardized `GoRouter` [CustomTransitionPage] builders aligned with
/// `DESIGN.md` Sec 10.3 (`PT-01..07`) and Reduce Motion accessibility.
abstract final class UniBookPageTransitions {
  /// Hierarchical push/pop transition with horizontal slide and subtle
  /// background parallax (`03-01` -> `04-01` / `06-02` / `08-02`).
  ///
  /// Falls back to [UniBookMotionTokens.fadeQuick] when Reduce Motion is active.
  static CustomTransitionPage<T> hierarchical<T>({
    LocalKey? key,
    String? name,
    Object? arguments,
    String? restorationId,
    required Widget child,
    bool maintainState = true,
    Duration transitionDuration = const Duration(milliseconds: 350),
    Duration reverseTransitionDuration = const Duration(milliseconds: 300),
  }) {
    return CustomTransitionPage<T>(
      key: key,
      name: name,
      arguments: arguments,
      restorationId: restorationId,
      maintainState: maintainState,
      transitionDuration: transitionDuration,
      reverseTransitionDuration: reverseTransitionDuration,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (UniBookMotionPolicy.shouldReduceMotion(context)) {
          return _buildReducedFade(animation, child);
        }

        final primarySlide = Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        );

        final secondaryParallax = Tween<Offset>(
          begin: Offset.zero,
          end: const Offset(-0.24, 0.0),
        ).animate(
          CurvedAnimation(
            parent: secondaryAnimation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        );

        return SlideTransition(
          position: secondaryParallax,
          child: SlideTransition(
            position: primarySlide,
            child: child,
          ),
        );
      },
    );
  }

  /// Peer-level tab cross-fade (`180ms` [UniBookMotionTokens.fadeQuick]) for
  /// bottom navigation branches (`03-01` <-> `03-03` <-> `06-01` <-> `07-01`).
  static CustomTransitionPage<T> tabCrossFade<T>({
    LocalKey? key,
    String? name,
    Object? arguments,
    String? restorationId,
    required Widget child,
    bool maintainState = true,
  }) {
    return CustomTransitionPage<T>(
      key: key,
      name: name,
      arguments: arguments,
      restorationId: restorationId,
      maintainState: maintainState,
      transitionDuration: UniBookMotionTokens.fadeQuick,
      reverseTransitionDuration: UniBookMotionTokens.fadeQuick,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: UniBookMotionTokens.fadeQuickCurve,
          ),
          child: child,
        );
      },
    );
  }

  /// Modal scale-and-fade transition (`0.94 -> 1.0`) respecting
  /// [UniBookMotionTokens.minScaleFloor] and Reduce Motion fallback.
  static CustomTransitionPage<T> modalScaleFade<T>({
    LocalKey? key,
    String? name,
    Object? arguments,
    String? restorationId,
    required Widget child,
    bool maintainState = true,
    bool fullscreenDialog = true,
    bool opaque = true,
    bool barrierDismissible = false,
    Color? barrierColor,
    String? barrierLabel,
    Duration transitionDuration = const Duration(milliseconds: 280),
    Duration reverseTransitionDuration = const Duration(milliseconds: 220),
  }) {
    return CustomTransitionPage<T>(
      key: key,
      name: name,
      arguments: arguments,
      restorationId: restorationId,
      maintainState: maintainState,
      fullscreenDialog: fullscreenDialog,
      opaque: opaque,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      barrierLabel: barrierLabel,
      transitionDuration: transitionDuration,
      reverseTransitionDuration: reverseTransitionDuration,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (UniBookMotionPolicy.shouldReduceMotion(context)) {
          return _buildReducedFade(animation, child);
        }

        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        final scale = Tween<double>(
          begin: 0.94,
          end: 1.0,
        ).animate(curved);

        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: scale,
            child: child,
          ),
        );
      },
    );
  }

  /// Bottom-up modal sheet transition (`Offset(0, 1) -> Offset.zero`) with
  /// translucent scrim behind so drag-down-to-dismiss reveals the underlying
  /// route cleanly. Falls back to [UniBookMotionTokens.fadeQuick] when Reduce
  /// Motion is active.
  static CustomTransitionPage<T> modalBottomUp<T>({
    LocalKey? key,
    String? name,
    Object? arguments,
    String? restorationId,
    required Widget child,
    bool maintainState = true,
    bool fullscreenDialog = true,
    bool opaque = true,
    bool barrierDismissible = false,
    Color? barrierColor,
    String? barrierLabel,
    Duration transitionDuration = const Duration(milliseconds: 350),
    Duration reverseTransitionDuration = const Duration(milliseconds: 280),
  }) {
    return CustomTransitionPage<T>(
      key: key,
      name: name,
      arguments: arguments,
      restorationId: restorationId,
      maintainState: maintainState,
      fullscreenDialog: fullscreenDialog,
      opaque: opaque,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      barrierLabel: barrierLabel,
      transitionDuration: transitionDuration,
      reverseTransitionDuration: reverseTransitionDuration,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (UniBookMotionPolicy.shouldReduceMotion(context)) {
          return _buildReducedFade(animation, child);
        }

        final primarySlide = Tween<Offset>(
          begin: const Offset(0.0, 1.0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        );

        return SlideTransition(
          position: primarySlide,
          child: child,
        );
      },
    );
  }

  static Widget _buildReducedFade(Animation<double> animation, Widget child) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: const Interval(
          0.0,
          0.6,
          curve: UniBookMotionTokens.fadeQuickCurve,
        ),
      ),
      child: child,
    );
  }
}
