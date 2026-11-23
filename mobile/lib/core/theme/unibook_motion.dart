import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Centralized Apple-Spring physics, fade durations, and scale bounds for
/// UniBook Design System v2.0 (`DESIGN.md` Sec 10.2).
///
/// All spring descriptions use unit mass (`mass = 1.0`) so transitions remain
/// interruptible and velocity-preserving across gestures and state updates.
abstract final class UniBookMotionTokens {
  /// Snappy spring (`stiffness: 500, ratio: 0.88`) for buttons, toggles,
  /// filter chips, checkboxes, and anchored popovers.
  static final SpringDescription springSnappy =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 500,
    ratio: 0.88,
  );

  /// Smooth critically-damped spring (`stiffness: 224, ratio: 1.0`) for
  /// layout transitions, list removals, tab switches, and serious alerts.
  static final SpringDescription springSmooth =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 224,
    ratio: 1.0,
  );

  /// Sheet spring (`stiffness: 171, ratio: 0.88`) for bottom sheets,
  /// 8s undo snackbars, and banners.
  static final SpringDescription springSheet =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 171,
    ratio: 0.88,
  );

  /// Soft bouncy spring (`stiffness: 171, ratio: 0.70`) reserved strictly for
  /// celebratory moments (likes, verification success, listing published).
  ///
  /// Never use for errors, Anti-Scam alerts, or Tier 3 destructive flows.
  static final SpringDescription springBouncySoft =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 171,
    ratio: 0.70,
  );

  /// Gesture release spring (`stiffness: 300, ratio: 0.85`) for inheriting
  /// pointer fling velocity when releasing sheets, cards, or predictive back.
  static final SpringDescription springRelease =
      SpringDescription.withDampingRatio(
    mass: 1.0,
    stiffness: 300,
    ratio: 0.85,
  );

  /// Quick fade duration (`180ms`) for tab cross-fades, press tint, and
  /// Reduce Motion fallback transitions.
  static const Duration fadeQuick = Duration(milliseconds: 180);

  /// Curve paired with [fadeQuick].
  static const Curve fadeQuickCurve = Curves.easeOut;

  /// Standard fade duration (`240ms`) for skeleton-to-content cross-fades and
  /// image fade-ins.
  static const Duration fadeStandard = Duration(milliseconds: 240);

  /// Curve paired with [fadeStandard].
  static const Curve fadeStandardCurve = Curves.easeInOut;

  /// Linear curve for continuous progress indicators and skeleton shimmers
  /// (never used for positional motion).
  static const Curve linearProgress = Curves.linear;

  /// Shimmer sweep cycle duration (`1500ms`) for `CLS=0` loading skeletons.
  static const Duration shimmerCycle = Duration(milliseconds: 1500);

  /// Maximum duration (`600ms`) any non-skippable transition may block input.
  static const Duration maxBlockingDuration = Duration(milliseconds: 600);

  /// Default pressed scale for primary/secondary buttons (`0.97`).
  static const double pressScaleButton = 0.97;

  /// Default pressed scale for textbook cards and list tiles (`0.98`).
  static const double pressScaleCard = 0.98;

  /// Minimum allowed press scale floor (`0.92`) per `PHY-01`.
  static const double minScaleFloor = 0.92;

  /// Duration (`260ms`, `< 300ms`) for damped horizontal error shakes.
  static const Duration errorShakeDuration = Duration(milliseconds: 260);
}

/// Inherited motion & graphics policy controlling Reduce Motion overrides and
/// hardware-friendly glass blur degradation (`ACC-01`, `PERF-05`).
class UniBookMotionPolicy extends InheritedWidget {
  /// Creates a [UniBookMotionPolicy].
  const UniBookMotionPolicy({
    super.key,
    this.reduceMotionOverride = false,
    this.enableGlassBlur = true,
    required super.child,
  });

  /// Forces Reduce Motion behavior even when the OS setting is off.
  final bool reduceMotionOverride;

  /// Controls whether `BackdropFilter` blur is active on sticky surfaces.
  ///
  /// Set to `false` on low-tier / battery-saver devices (`PERF-05`) to fall
  /// back to solid semi-transparent surfaces.
  final bool enableGlassBlur;

  static const UniBookMotionPolicy _defaultPolicy = UniBookMotionPolicy(
    child: SizedBox.shrink(),
  );

  /// Returns the nearest [UniBookMotionPolicy] ancestor, or `null` if none.
  static UniBookMotionPolicy? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<UniBookMotionPolicy>();
  }

  /// Returns the nearest [UniBookMotionPolicy] ancestor, falling back to
  /// default policy values if not mounted above [context].
  static UniBookMotionPolicy of(BuildContext context) {
    return maybeOf(context) ?? _defaultPolicy;
  }

  /// Returns `true` when animations should be reduced due to OS accessibility
  /// settings (`MediaQuery.disableAnimationsOf`) or [reduceMotionOverride].
  static bool shouldReduceMotion(BuildContext context) {
    final policy = of(context);
    return MediaQuery.disableAnimationsOf(context) ||
        policy.reduceMotionOverride;
  }

  @override
  bool updateShouldNotify(covariant UniBookMotionPolicy oldWidget) {
    return reduceMotionOverride != oldWidget.reduceMotionOverride ||
        enableGlassBlur != oldWidget.enableGlassBlur;
  }
}

/// Semantic haptic feedback helpers aligned with `DESIGN.md` Sec 10.3.
abstract final class UniBookHaptics {
  /// Light tactile confirmation for button presses, likes, and card taps.
  static Future<void> lightImpact() => HapticFeedback.lightImpact();

  /// Subtle selection tick for filter chips, segmented tabs, and toggles.
  static Future<void> selectionClick() => HapticFeedback.selectionClick();

  /// Distinct warning pulse paired with horizontal input/OTP error shakes.
  static Future<void> warningShake() => HapticFeedback.vibrate();
}
