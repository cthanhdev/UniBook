import 'dart:async';

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';

/// Animated Brand Splash (`01-01`) and Calm Brand Launch (`01-02`) screen for
/// UniBook Campus Exchange.
///
/// - When [isCheckingSession] is `false` (`01-01`), plays a two-phase
///   Apple-Spring entrance (`springSmooth` wordmark slide-up followed by a
///   single soft `springBouncySoft` logo drop-and-settle) that completes in
///   `<= 900ms`.
/// - When [isCheckingSession] is `true` (`01-02`), renders the calm settled
///   brand lockup with a soft gradient halo and subtle session-check indicator.
/// - Honors [UniBookMotionPolicy.shouldReduceMotion] by collapsing positional
///   drop/bounce motion to [UniBookMotionTokens.fadeQuick] (`180ms`).
/// - Always exposes a `>= 44x44` skip/continue target (`PT-06`).
class SplashPage extends StatefulWidget {
  /// Creates a [SplashPage].
  const SplashPage({
    super.key,
    this.isCheckingSession = false,
    this.onAnimationComplete,
    this.onSkipPressed,
    this.showReplayButton = false,
  });

  /// Shows the calm launch state (`01-02`) with a subtle session-checking
  /// indicator when `true`, or plays the `01-01` spring entrance when `false`.
  final bool isCheckingSession;

  /// Invoked once when the entrance sequence finishes (`<= 900ms`, or `180ms`
  /// under Reduce Motion) or immediately if the user skips.
  final VoidCallback? onAnimationComplete;

  /// Invoked when the user taps the `>= 44x44` skip/continue action (`PT-06`).
  final VoidCallback? onSkipPressed;

  /// Displays the unobtrusive replay button at the bottom safe area (`01-01`)
  /// for developer/showcase inspection. Defaults to `false`.
  final bool showReplayButton;

  /// Maximum total entrance sequence duration (`<= 900ms`, `DESIGN.md` Sec 10.2).
  static const Duration totalSequenceDuration = Duration(milliseconds: 900);

  /// Delay between Phase 1 (wordmark entrance) and Phase 2 (logo drop).
  static const Duration logoDropDelay = Duration(milliseconds: 160);

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  late final AnimationController _wordmarkController;
  late final AnimationController _logoController;
  late final AnimationController _fadeController;

  Timer? _phase2Timer;
  Timer? _completionTimer;
  bool _hasStarted = false;
  bool _hasCompleted = false;
  bool _lastReduceMotion = false;

  @override
  void initState() {
    super.initState();
    _wordmarkController = AnimationController.unbounded(vsync: this, value: 0);
    _logoController = AnimationController.unbounded(vsync: this, value: 0);
    _fadeController = AnimationController(
      vsync: this,
      duration: UniBookMotionTokens.fadeQuick,
      value: 0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);

    if (!_hasStarted) {
      _hasStarted = true;
      _lastReduceMotion = reduceMotion;
      _startPresentation(reduceMotion: reduceMotion);
      return;
    }

    if (_lastReduceMotion != reduceMotion) {
      _lastReduceMotion = reduceMotion;
      if (reduceMotion) {
        _snapToSettled(notifyComplete: !widget.isCheckingSession);
      }
    }
  }

  @override
  void didUpdateWidget(covariant SplashPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isCheckingSession == widget.isCheckingSession) {
      return;
    }

    if (widget.isCheckingSession) {
      _snapToSettled(notifyComplete: false);
    } else {
      _notifyAnimationComplete();
    }
  }

  @override
  void dispose() {
    _cancelTimers();
    _wordmarkController.dispose();
    _logoController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _cancelTimers() {
    _phase2Timer?.cancel();
    _phase2Timer = null;
    _completionTimer?.cancel();
    _completionTimer = null;
  }

  void _startPresentation({required bool reduceMotion}) {
    _cancelTimers();
    _hasCompleted = false;

    if (widget.isCheckingSession) {
      _wordmarkController.value = 1.0;
      _logoController.value = 1.0;
      if (reduceMotion) {
        _fadeController.value = 1.0;
      } else {
        _fadeController.forward(from: 0.0);
      }
      return;
    }

    if (reduceMotion) {
      _wordmarkController.value = 1.0;
      _logoController.value = 1.0;
      _fadeController.forward(from: 0.0);
      _completionTimer = Timer(
        UniBookMotionTokens.fadeQuick,
        _notifyAnimationComplete,
      );
      return;
    }

    _fadeController.value = 1.0;
    _wordmarkController.value = 0.0;
    _logoController.value = 0.0;

    // Phase 1: Wordmark slides gently up with critically-damped springSmooth.
    _wordmarkController.animateWith(
      SpringSimulation(UniBookMotionTokens.springSmooth, 0.0, 1.0, 0.0),
    );

    // Phase 2: Logo drops from above and settles with 1 soft bounce.
    _phase2Timer = Timer(SplashPage.logoDropDelay, () {
      if (!mounted || widget.isCheckingSession) {
        return;
      }
      _logoController.animateWith(
        SpringSimulation(UniBookMotionTokens.springBouncySoft, 0.0, 1.0, 0.0),
      );
    });

    _completionTimer = Timer(
      SplashPage.totalSequenceDuration,
      _notifyAnimationComplete,
    );
  }

  void _snapToSettled({required bool notifyComplete}) {
    _cancelTimers();
    _wordmarkController.stop();
    _logoController.stop();
    _fadeController.stop();

    _wordmarkController.value = 1.0;
    _logoController.value = 1.0;
    _fadeController.value = 1.0;

    if (notifyComplete) {
      _notifyAnimationComplete();
    }
  }

  void _notifyAnimationComplete() {
    if (!mounted || _hasCompleted) {
      return;
    }
    _hasCompleted = true;
    widget.onAnimationComplete?.call();
  }

  void _handleSkip() {
    _snapToSettled(notifyComplete: false);
    widget.onSkipPressed?.call();
    _notifyAnimationComplete();
  }

  void _handleReplay() {
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);
    _startPresentation(reduceMotion: reduceMotion);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final isDark = context.isDarkMode;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);
    final useCalmOrReduced = widget.isCheckingSession || reduceMotion;

    final Widget logoWidget = _SplashLogoLockup(
      isCheckingSession: widget.isCheckingSession,
      tokens: tokens,
      isDark: isDark,
    );

    final Widget wordmarkWidget = Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          'UniBook',
          textAlign: TextAlign.center,
          style: text.displayHero.copyWith(
            fontSize: 34,
            height: 40 / 34,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.025 * 34,
            color: widget.isCheckingSession
                ? tokens.textPrimary
                : tokens.brandPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Campus Exchange',
          textAlign: TextAlign.center,
          style: text.bodyRegular.copyWith(
            fontSize: 15,
            height: 20 / 15,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.2,
            color: tokens.textSecondary,
          ),
        ),
      ],
    );

    final Widget brandLockup = Semantics(
      container: true,
      label: widget.isCheckingSession
          ? 'UniBook Campus Exchange, đang kiểm tra phiên đăng nhập'
          : 'UniBook Campus Exchange',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (useCalmOrReduced)
            logoWidget
          else
            AnimatedBuilder(
              animation: _logoController,
              builder: (context, child) {
                final t = _logoController.value;
                final dy = -90.0 * (1.0 - t);
                final scale = (0.92 + 0.08 * t).clamp(
                  UniBookMotionTokens.minScaleFloor,
                  1.04,
                );
                final opacity = (t * 1.8).clamp(0.0, 1.0);
                return Opacity(
                  opacity: opacity,
                  child: Transform.translate(
                    offset: Offset(0, dy),
                    child: Transform.scale(scale: scale, child: child),
                  ),
                );
              },
              child: logoWidget,
            ),
          const SizedBox(height: 16),
          if (useCalmOrReduced)
            wordmarkWidget
          else
            AnimatedBuilder(
              animation: _wordmarkController,
              builder: (context, child) {
                final t = _wordmarkController.value;
                final dy = 22.0 * (1.0 - t);
                final opacity = t.clamp(0.0, 1.0);
                return Opacity(
                  opacity: opacity,
                  child: Transform.translate(
                    offset: Offset(0, dy),
                    child: child,
                  ),
                );
              },
              child: wordmarkWidget,
            ),
          if (widget.isCheckingSession) ...<Widget>[
            const SizedBox(height: 24),
            _SessionCheckIndicator(tokens: tokens, text: text),
          ],
        ],
      ),
    );

    final Widget animatedBrandContent = useCalmOrReduced
        ? AnimatedBuilder(
            animation: _fadeController,
            builder: (context, child) {
              final opacity = reduceMotion
                  ? _fadeController.value
                  : UniBookMotionTokens.fadeQuickCurve.transform(
                      _fadeController.value,
                    );
              return Opacity(opacity: opacity.clamp(0.0, 1.0), child: child);
            },
            child: brandLockup,
          )
        : brandLockup;

    return UniBookScaffold(
      ambientGlow: true,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          LayoutBuilder(
            builder: (context, constraints) {
              final minCenteredHeight =
                  (constraints.maxHeight - 112).clamp(0.0, double.infinity);
              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: UniBookSpacing.gutter,
                  vertical: 56,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: minCenteredHeight),
                  child: Center(child: animatedBrandContent),
                ),
              );
            },
          ),
          Positioned(
            top: 4,
            right: UniBookSpacing.gutter,
            child: _SplashSkipButton(
              label: widget.isCheckingSession ? 'Tiếp tục' : 'Bỏ qua',
              onTap: _handleSkip,
            ),
          ),
          if (widget.showReplayButton)
            Positioned(
              bottom: 8,
              left: 0,
              right: 0,
              child: Center(
                child: _SplashReplayButton(onTap: _handleReplay),
              ),
            ),
        ],
      ),
    );
  }
}

class _SplashLogoLockup extends StatelessWidget {
  const _SplashLogoLockup({
    required this.isCheckingSession,
    required this.tokens,
    required this.isDark,
  });

  final bool isCheckingSession;
  final UniBookSemanticTokens tokens;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final shadowColor = isDark
        ? UniBookColors.shadowInkDark
        : tokens.brandPrimary.withValues(alpha: isCheckingSession ? 0.18 : 0.10);

    final Widget logo = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(UniBookLogoSize.splash96.borderRadius),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: shadowColor,
            blurRadius: isCheckingSession ? 24 : 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const UniBookLogo(
        size: UniBookLogoSize.splash96,
        semanticsLabel: 'Logo UniBook',
      ),
    );

    if (!isCheckingSession) {
      return logo;
    }

    // Soft pastel/slate halo matching 02-brand-splash-launch.html (Light & Dark).
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: <Color>[
            tokens.brandPrimarySoft.withValues(alpha: isDark ? 0.85 : 0.75),
            tokens.peach.bg.withValues(alpha: isDark ? 0.85 : 0.75),
          ],
        ),
      ),
      child: logo,
    );
  }
}

class _SessionCheckIndicator extends StatelessWidget {
  const _SessionCheckIndicator({
    required this.tokens,
    required this.text,
  });

  final UniBookSemanticTokens tokens;
  final UniBookTypography text;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;

    return Semantics(
      liveRegion: true,
      label: 'Đang kiểm tra phiên đăng nhập',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: surface.withValues(alpha: 0.82),
          borderRadius: UniBookRadius.pillBorderRadius,
          border: Border.all(color: tokens.borderSubtle, width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    tokens.brandPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Đang kiểm tra phiên...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.captionTimestamp.copyWith(
                    fontSize: 12,
                    color: tokens.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SplashSkipButton extends StatelessWidget {
  const _SplashSkipButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final isDark = context.isDarkMode;
    final surface = Theme.of(context).colorScheme.surface;

    return Semantics(
      button: true,
      label: '$label màn hình khởi động',
      child: UniBookSpringPressable(
        onTap: onTap,
        enableHaptic: true,
        pressedScale: UniBookMotionTokens.pressScaleButton,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: UniBookSpacing.minVisualTarget,
            minHeight: UniBookSpacing.minVisualTarget,
          ),
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: surface.withValues(alpha: isDark ? 0.72 : 0.86),
                borderRadius: UniBookRadius.pillBorderRadius,
                border: Border.all(color: tokens.borderSubtle, width: 1),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      label,
                      style: text.badgeMetadata.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    UniBookIcon(
                      'arrow_forward',
                      size: 14,
                      color: tokens.brandPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashReplayButton extends StatelessWidget {
  const _SplashReplayButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;

    return Semantics(
      button: true,
      label: 'Phát lại hiệu ứng',
      child: Tooltip(
        message: 'Phát lại hiệu ứng',
        child: UniBookSpringPressable(
          onTap: onTap,
          enableHaptic: true,
          pressedScale: UniBookMotionTokens.pressScaleButton,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: UniBookSpacing.minVisualTarget,
              minHeight: UniBookSpacing.minVisualTarget,
            ),
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.brandPrimary.withValues(alpha: 0.10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: UniBookIcon(
                    'refresh',
                    size: 16,
                    color: tokens.brandPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
