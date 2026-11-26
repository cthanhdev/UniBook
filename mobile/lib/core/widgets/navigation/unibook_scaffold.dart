import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_motion.dart';
import '../../theme/unibook_theme.dart';

/// Base screen scaffold for UniBook Mobile enforcing real-device [SafeArea],
/// predictive-back [PopScope], optional soft ambient pastel glow, edge-to-edge
/// transparent status bar styling, and consistent top/bottom bar slots without
/// hardcoded status-bar or home-indicator heights.
class UniBookScaffold extends StatelessWidget {
  /// Creates a [UniBookScaffold].
  const UniBookScaffold({
    super.key,
    required this.body,
    this.topBar,
    this.bottomNavigationBar,
    this.bottomBar,
    this.floatingActionButton,
    this.backgroundColor,
    this.ambientGlow = false,
    this.canPop = true,
    this.onPopInvokedWithResult,
    this.safeAreaTop = true,
    this.safeAreaBottom = true,
    this.resizeToAvoidBottomInset,
    this.extendBody,
  });

  /// Primary screen content placed below [topBar] (when present).
  final Widget body;

  /// Optional top navigation bar (e.g. [UniBookTopBar]).
  ///
  /// When provided, [UniBookScaffold] extends [topBar] edge-to-edge into the
  /// top status bar area so frosted/translucent surfaces blend cleanly from
  /// `y = 0`, while [topBar] pads its own inner row using [MediaQuery.paddingOf].
  final Widget? topBar;

  /// Optional persistent bottom navigation (e.g. [UniBookBottomNav5Tab]).
  final Widget? bottomNavigationBar;

  /// Optional sticky bottom action or composer bar (e.g. [UniBookStickyBottomBar]).
  final Widget? bottomBar;

  /// Optional floating action button forwarded to [Scaffold].
  final Widget? floatingActionButton;

  /// Optional canvas background override. Defaults to
  /// `Theme.of(context).scaffoldBackgroundColor`.
  final Color? backgroundColor;

  /// Whether to render two soft top ambient pastel radial glows
  /// (DESIGN.md Sec 3.4 Level 0 & Sec 8.3).
  final bool ambientGlow;

  /// Forwarded to [PopScope.canPop] for predictive-back handling.
  final bool canPop;

  /// Forwarded to [PopScope.onPopInvokedWithResult].
  final PopInvokedWithResultCallback<Object?>? onPopInvokedWithResult;

  /// Whether top system insets are respected via [SafeArea] or inside [topBar].
  final bool safeAreaTop;

  /// Whether bottom system insets are respected when neither
  /// [bottomNavigationBar] nor [bottomBar] manages bottom insets itself.
  final bool safeAreaBottom;

  /// Forwarded to [Scaffold.resizeToAvoidBottomInset].
  final bool? resizeToAvoidBottomInset;

  /// Forwarded to [Scaffold.extendBody]. Defaults to `true` when
  /// [bottomNavigationBar] is provided so content flows cleanly behind glass.
  final bool? extendBody;

  Widget? _buildResolvedBottomBar(BuildContext context) {
    if (bottomBar == null && bottomNavigationBar == null) {
      return null;
    }
    if (bottomBar != null && bottomNavigationBar != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: bottomBar!,
          ),
          bottomNavigationBar!,
        ],
      );
    }
    return bottomBar ?? bottomNavigationBar;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final resolvedBottom = _buildResolvedBottomBar(context);
    final hasManagedBottomInset = resolvedBottom != null;

    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );

    final Widget contentArea = topBar == null
        ? SafeArea(
            top: safeAreaTop,
            bottom: safeAreaBottom && !hasManagedBottomInset,
            child: body,
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (safeAreaTop)
                topBar!
              else
                MediaQuery.removePadding(
                  context: context,
                  removeTop: true,
                  child: topBar!,
                ),
              Expanded(
                child: SafeArea(
                  top: false,
                  bottom: safeAreaBottom && !hasManagedBottomInset,
                  child: body,
                ),
              ),
            ],
          );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: PopScope<Object?>(
        canPop: canPop,
        onPopInvokedWithResult: onPopInvokedWithResult,
        child: Scaffold(
          backgroundColor:
              backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
          resizeToAvoidBottomInset: resizeToAvoidBottomInset,
          extendBody: extendBody ?? (bottomNavigationBar != null),
          floatingActionButton: floatingActionButton,
          bottomNavigationBar: resolvedBottom,
          body: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (ambientGlow) const _AmbientPastelGlow(),
              contentArea,
            ],
          ),
        ),
      ),
    );
  }
}

class _AmbientPastelGlow extends StatelessWidget {
  const _AmbientPastelGlow();

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final isDark = context.isDarkMode;
    final enableBlur = UniBookMotionPolicy.of(context).enableGlassBlur;

    final primaryGlow =
        tokens.brandPrimary.withValues(alpha: isDark ? 0.075 : 0.13);
    final peachGlow =
        tokens.peach.accent.withValues(alpha: isDark ? 0.045 : 0.10);

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Positioned(
            top: isDark ? -150 : -130,
            left: isDark ? -110 : -95,
            child: _SoftGlowOrb(
              diameter: isDark ? 380 : 340,
              color: primaryGlow,
              enableBlur: enableBlur,
            ),
          ),
          Positioned(
            top: isDark ? -115 : -95,
            right: isDark ? -120 : -105,
            child: _SoftGlowOrb(
              diameter: isDark ? 340 : 300,
              color: peachGlow,
              enableBlur: enableBlur,
            ),
          ),
        ],
      ),
    );
  }
}

class _SoftGlowOrb extends StatelessWidget {
  const _SoftGlowOrb({
    required this.diameter,
    required this.color,
    required this.enableBlur,
  });

  final double diameter;
  final Color color;
  final bool enableBlur;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: diameter,
        height: diameter,
        child: CustomPaint(
          painter: _SoftGlowOrbPainter(
            color: color,
            enableBlur: enableBlur,
          ),
        ),
      ),
    );
  }
}

class _SoftGlowOrbPainter extends CustomPainter {
  const _SoftGlowOrbPainter({
    required this.color,
    required this.enableBlur,
  });

  final Color color;
  final bool enableBlur;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final gradient = RadialGradient(
      colors: <Color>[
        color,
        color.withValues(alpha: color.a * 0.45),
        color.withValues(alpha: color.a * 0.12),
        color.withValues(alpha: 0),
      ],
      stops: const <double>[0.0, 0.35, 0.70, 1.0],
    );

    final paint = Paint()..shader = gradient.createShader(rect);
    if (enableBlur) {
      paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 36);
    }

    canvas.drawCircle(center, radius * 0.85, paint);
  }

  @override
  bool shouldRepaint(covariant _SoftGlowOrbPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.enableBlur != enableBlur;
  }
}
