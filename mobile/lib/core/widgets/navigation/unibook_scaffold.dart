import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_theme.dart';

/// Base screen scaffold for UniBook Mobile enforcing real-device [SafeArea],
/// predictive-back [PopScope], optional ambient pastel glow, and consistent
/// top/bottom bar slots without hardcoded status-bar or home-indicator heights.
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

  /// Whether to render two subtle top ambient pastel radial glows
  /// (DESIGN.md Sec 3.4 Level 0).
  final bool ambientGlow;

  /// Forwarded to [PopScope.canPop] for predictive-back handling.
  final bool canPop;

  /// Forwarded to [PopScope.onPopInvokedWithResult].
  final PopInvokedWithResultCallback<Object?>? onPopInvokedWithResult;

  /// Whether top system insets are respected via [SafeArea].
  final bool safeAreaTop;

  /// Whether bottom system insets are respected when neither
  /// [bottomNavigationBar] nor [bottomBar] manages bottom insets itself.
  final bool safeAreaBottom;

  /// Forwarded to [Scaffold.resizeToAvoidBottomInset].
  final bool? resizeToAvoidBottomInset;

  /// Forwarded to [Scaffold.extendBody]. Defaults to `true` when
  /// [bottomNavigationBar] is provided so content flows cleanly behind glass.
  final bool? extendBody;

  Widget? _buildResolvedBottomBar() {
    if (bottomBar == null && bottomNavigationBar == null) {
      return null;
    }
    if (bottomBar != null && bottomNavigationBar != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          bottomBar!,
          bottomNavigationBar!,
        ],
      );
    }
    return bottomBar ?? bottomNavigationBar;
  }

  @override
  Widget build(BuildContext context) {
    final resolvedBottom = _buildResolvedBottomBar();
    final hasManagedBottomInset = resolvedBottom != null;

    return PopScope<Object?>(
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
            SafeArea(
              top: safeAreaTop,
              bottom: safeAreaBottom && !hasManagedBottomInset,
              child: topBar == null
                  ? body
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        topBar!,
                        Expanded(child: body),
                      ],
                    ),
            ),
          ],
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

    final primaryGlow = tokens.brandPrimary.withValues(alpha: isDark ? 0.14 : 0.15);
    final peachGlow = tokens.peach.accent.withValues(alpha: isDark ? 0.08 : 0.12);

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Positioned(
            top: -80,
            left: -60,
            child: _RadialOrb(
              diameter: 260,
              color: primaryGlow,
            ),
          ),
          Positioned(
            top: -40,
            right: -70,
            child: _RadialOrb(
              diameter: 220,
              color: peachGlow,
            ),
          ),
        ],
      ),
    );
  }
}

class _RadialOrb extends StatelessWidget {
  const _RadialOrb({
    required this.diameter,
    required this.color,
  });

  final double diameter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: diameter,
      height: diameter,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: <Color>[
              color,
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
