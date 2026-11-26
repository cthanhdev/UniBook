import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/icons.dart';
import 'unibook_undo_snackbar.dart';

/// Standard UniBook modal bottom sheet container (`DESIGN.md` Sec 5 & `UX.md` Sec 3).
///
/// Renders a `surfaceCard` sheet with `rounded-t-[24px]` top corners,
/// a centered `36x4` drag handle, an optional [title] header with a `44x44`
/// close `X` button (`NAV-06`), keyboard `viewInsets.bottom` avoidance, and
/// bottom `SafeArea` padding.
///
/// Supports `Esc` key, scrim tap, and drag dismissal when [isDismissible] is
/// enabled.
class UniBookBottomSheet extends StatelessWidget {
  /// Creates a UniBook bottom sheet container.
  const UniBookBottomSheet({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.showDragHandle = true,
    this.showCloseButton = true,
    this.isDismissible = true,
    this.scrollable = false,
    this.padding = const EdgeInsets.fromLTRB(
      UniBookSpacing.gutter,
      12,
      UniBookSpacing.gutter,
      UniBookSpacing.gutter,
    ),
    this.maxHeightFactor = 0.9,
    this.onClose,
  });

  /// Main content inside the sheet body.
  final Widget child;

  /// Optional header title styled with [UniBookTypography.sectionHeader].
  final String? title;

  /// Optional helper subtitle displayed under [title].
  final String? subtitle;

  /// Whether to render the centered `36x4` pill drag handle at the top.
  final bool showDragHandle;

  /// Whether to render the `44x44` close (`X`) button in the header (`NAV-06`).
  final bool showCloseButton;

  /// Whether pressing `Esc` triggers dismissal via [onClose] or `Navigator.maybePop`.
  final bool isDismissible;

  /// Wraps [child] in a [SingleChildScrollView] when true.
  final bool scrollable;

  /// Inner padding around the sheet content (excluding handle and safe area).
  final EdgeInsetsGeometry padding;

  /// Maximum sheet height as a fraction of viewport height.
  final double maxHeightFactor;

  /// Optional custom close callback; defaults to `Navigator.of(context).maybePop()`.
  final VoidCallback? onClose;

  /// Opens a [UniBookBottomSheet] modally with `context.uniTokens.scrim`,
  /// `rounded-t-[24px]` shape, [UniBookMotionTokens.springSheet] entrance/exit,
  /// 1:1 vertical drag-to-dismiss with [UniBookMotionTokens.springRelease],
  /// and [UniBookMotionPolicy.shouldReduceMotion] fallback to
  /// [UniBookMotionTokens.fadeQuick].
  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    String? title,
    String? subtitle,
    bool showDragHandle = true,
    bool showCloseButton = true,
    bool isDismissible = true,
    bool enableDrag = true,
    bool scrollable = false,
    bool useRootNavigator = false,
    EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(
      UniBookSpacing.gutter,
      12,
      UniBookSpacing.gutter,
      UniBookSpacing.gutter,
    ),
    double maxHeightFactor = 0.9,
    RouteSettings? routeSettings,
  }) {
    UniBookUndoSnackbar.dismissCurrent();
    final tokens = context.uniTokens;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);
    final motionPolicy = UniBookMotionPolicy.maybeOf(context);
    final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
    final capturedThemes = InheritedTheme.capture(
      from: context,
      to: navigator.context,
    );
    final barrierLabel =
        MaterialLocalizations.of(context).modalBarrierDismissLabel;
    final barrierColor = tokens.scrim.a == 0 ? null : tokens.scrim;

    return navigator.push<T>(
      _UniBookBottomSheetRoute<T>(
        builder: builder,
        capturedThemes: capturedThemes,
        motionPolicy: motionPolicy,
        reduceMotion: reduceMotion,
        barrierLabel: barrierLabel,
        barrierColor: barrierColor,
        barrierDismissible: isDismissible,
        enableDrag: enableDrag && isDismissible,
        routeSettings: routeSettings,
        sheetBuilder: (sheetContext, child) => UniBookBottomSheet(
          title: title,
          subtitle: subtitle,
          showDragHandle: showDragHandle,
          showCloseButton: showCloseButton,
          isDismissible: isDismissible,
          scrollable: scrollable,
          padding: padding,
          maxHeightFactor: maxHeightFactor,
          child: child,
        ),
      ),
    );
  }

  void _handleClose(BuildContext context) {
    if (onClose != null) {
      onClose!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final isDark = context.isDarkMode;
    final surfaceCard = Theme.of(context).colorScheme.surface;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;

    final hasHeader = title != null || subtitle != null || showCloseButton;

    Widget content = child;
    if (scrollable) {
      content = SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: content,
      );
    }

    final sheetSurface = Container(
      constraints: BoxConstraints(
        maxHeight: screenHeight * maxHeightFactor,
      ),
      decoration: BoxDecoration(
        color: surfaceCard,
        borderRadius: UniBookRadius.sheetTopBorderRadius,
        border: Border(
          top: BorderSide(color: tokens.borderSubtle, width: 1),
          left: BorderSide(color: tokens.borderSubtle, width: 1),
          right: BorderSide(color: tokens.borderSubtle, width: 1),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: isDark
                ? UniBookColors.shadowInkDark
                : UniBookColors.textPrimary.withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          top: false,
          bottom: viewInsetsBottom == 0,
          child: Padding(
            padding: padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (showDragHandle)
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: tokens.borderDefault,
                        borderRadius: UniBookRadius.pillBorderRadius,
                      ),
                    ),
                  ),
                if (hasHeader) ...<Widget>[
                  Row(
                    crossAxisAlignment: subtitle != null
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.center,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            if (title != null)
                              Text(
                                title!,
                                style: text.sectionHeader,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            if (subtitle != null) ...<Widget>[
                              const SizedBox(height: 2),
                              Text(
                                subtitle!,
                                style: text.bodyRegular.copyWith(
                                  color: tokens.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (showCloseButton) ...<Widget>[
                        const SizedBox(width: 8),
                        _SheetCloseButton(
                          onPressed: () => _handleClose(context),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                Flexible(
                  fit: FlexFit.loose,
                  child: content,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        if (isDismissible)
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              _handleClose(context),
      },
      child: Focus(
        autofocus: true,
        child: AnimatedPadding(
          duration: UniBookMotionPolicy.shouldReduceMotion(context)
              ? Duration.zero
              : UniBookMotionTokens.fadeQuick,
          curve: UniBookMotionTokens.fadeQuickCurve,
          padding: EdgeInsets.only(bottom: viewInsetsBottom),
          child: sheetSurface,
        ),
      ),
    );
  }
}

class _UniBookBottomSheetRoute<T> extends PopupRoute<T> {
  _UniBookBottomSheetRoute({
    required this.builder,
    required this.sheetBuilder,
    required this.capturedThemes,
    required this.motionPolicy,
    required this.reduceMotion,
    required this.barrierLabel,
    required this.barrierColor,
    required this.barrierDismissible,
    required this.enableDrag,
    RouteSettings? routeSettings,
  }) : super(settings: routeSettings);

  final WidgetBuilder builder;
  final Widget Function(BuildContext context, Widget child) sheetBuilder;
  final CapturedThemes capturedThemes;
  final UniBookMotionPolicy? motionPolicy;
  final bool reduceMotion;
  final bool enableDrag;

  @override
  final String? barrierLabel;

  @override
  final Color? barrierColor;

  @override
  final bool barrierDismissible;

  double? _pendingDragVelocity;

  void prepareDragDismiss({
    required double progress,
    required double velocity,
  }) {
    _pendingDragVelocity = velocity;
    controller?.value = progress;
  }

  @override
  Duration get transitionDuration => UniBookMotionTokens.fadeQuick;

  @override
  Duration get reverseTransitionDuration => UniBookMotionTokens.fadeQuick;

  @override
  Simulation? createSimulation({required bool forward}) {
    if (reduceMotion) {
      return null;
    }
    if (forward) {
      return SpringSimulation(
        UniBookMotionTokens.springSheet,
        0.0,
        1.0,
        0.0,
      );
    }
    final pendingVelocity = _pendingDragVelocity;
    _pendingDragVelocity = null;
    final currentValue = controller?.value ?? 1.0;
    if (pendingVelocity != null) {
      return SpringSimulation(
        UniBookMotionTokens.springRelease,
        currentValue,
        0.0,
        pendingVelocity,
      );
    }
    return SpringSimulation(
      UniBookMotionTokens.springSheet,
      currentValue,
      0.0,
      controller?.velocity ?? 0.0,
    );
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    Widget content = _UniBookBottomSheetHost(
      route: this,
      enableDrag: enableDrag,
      reduceMotion: reduceMotion,
      child: Builder(
        builder: (sheetContext) => sheetBuilder(
          sheetContext,
          builder(sheetContext),
        ),
      ),
    );

    if (motionPolicy != null) {
      content = UniBookMotionPolicy(
        reduceMotionOverride: motionPolicy!.reduceMotionOverride,
        enableGlassBlur: motionPolicy!.enableGlassBlur,
        child: content,
      );
    }

    return capturedThemes.wrap(content);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final effectiveReduceMotion =
        reduceMotion || UniBookMotionPolicy.shouldReduceMotion(context);

    final Widget transitioned = effectiveReduceMotion
        ? FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: UniBookMotionTokens.fadeQuickCurve,
            ),
            child: child,
          )
        : FractionalTranslation(
            translation: Offset(0.0, 1.0 - animation.value),
            child: child,
          );

    return SafeArea(
      left: true,
      top: true,
      right: true,
      bottom: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: transitioned,
      ),
    );
  }
}

class _UniBookBottomSheetHost extends StatefulWidget {
  const _UniBookBottomSheetHost({
    required this.route,
    required this.enableDrag,
    required this.reduceMotion,
    required this.child,
  });

  final _UniBookBottomSheetRoute<dynamic> route;
  final bool enableDrag;
  final bool reduceMotion;
  final Widget child;

  @override
  State<_UniBookBottomSheetHost> createState() =>
      _UniBookBottomSheetHostState();
}

class _UniBookBottomSheetHostState extends State<_UniBookBottomSheetHost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dragController;
  final GlobalKey _sheetKey = GlobalKey();
  bool _isDismissing = false;

  static const double _dismissVelocityThreshold = 700.0;
  static const double _cancelUpwardVelocityThreshold = -300.0;
  static const double _maxDistanceThreshold = 160.0;

  @override
  void initState() {
    super.initState();
    _dragController = AnimationController.unbounded(
      vsync: this,
      value: 0.0,
    );
  }

  @override
  void dispose() {
    _dragController.dispose();
    super.dispose();
  }

  double _resolveSheetHeight(BuildContext context) {
    final renderBox =
        _sheetKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null && renderBox.hasSize && renderBox.size.height > 0) {
      return renderBox.size.height;
    }
    return math.max(MediaQuery.sizeOf(context).height * 0.5, 1.0);
  }

  void _handleDragStart(DragStartDetails details) {
    if (!widget.enableDrag || _isDismissing) {
      return;
    }
    _dragController.stop();
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (!widget.enableDrag || _isDismissing) {
      return;
    }
    final delta = details.primaryDelta ?? 0.0;
    _dragController.value = math.max(0.0, _dragController.value + delta);
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!widget.enableDrag || _isDismissing) {
      return;
    }
    final velocity = details.primaryVelocity ?? 0.0;
    final dragOffset = _dragController.value;
    final sheetHeight = _resolveSheetHeight(context);
    final distanceThreshold =
        math.min(sheetHeight * 0.35, _maxDistanceThreshold);
    final shouldDismiss = velocity > _dismissVelocityThreshold ||
        (dragOffset > distanceThreshold &&
            velocity >= _cancelUpwardVelocityThreshold);

    final effectiveReduceMotion =
        widget.reduceMotion || UniBookMotionPolicy.shouldReduceMotion(context);

    if (shouldDismiss) {
      _isDismissing = true;
      if (effectiveReduceMotion) {
        Navigator.of(context).maybePop();
        return;
      }
      final progress = (1.0 - (dragOffset / sheetHeight)).clamp(0.02, 1.0);
      final normalizedVelocity = -velocity / sheetHeight;
      widget.route.prepareDragDismiss(
        progress: progress,
        velocity: normalizedVelocity,
      );
      _dragController.value = 0.0;
      Navigator.of(context).pop();
      return;
    }

    if (effectiveReduceMotion) {
      _dragController.value = 0.0;
      return;
    }

    if (dragOffset == 0.0 && velocity == 0.0) {
      return;
    }

    _dragController.animateWith(
      SpringSimulation(
        UniBookMotionTokens.springRelease,
        dragOffset,
        0.0,
        velocity,
      ),
    );
  }

  void _handleDragCancel() {
    if (!widget.enableDrag || _isDismissing) {
      return;
    }
    if (_dragController.value == 0.0) {
      return;
    }
    final effectiveReduceMotion =
        widget.reduceMotion || UniBookMotionPolicy.shouldReduceMotion(context);
    if (effectiveReduceMotion) {
      _dragController.value = 0.0;
      return;
    }
    _dragController.animateWith(
      SpringSimulation(
        UniBookMotionTokens.springRelease,
        _dragController.value,
        0.0,
        0.0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sheetChild = KeyedSubtree(
      key: _sheetKey,
      child: widget.child,
    );

    if (!widget.enableDrag) {
      return sheetChild;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: _handleDragStart,
      onVerticalDragUpdate: _handleDragUpdate,
      onVerticalDragEnd: _handleDragEnd,
      onVerticalDragCancel: _handleDragCancel,
      child: IgnorePointer(
        ignoring: _isDismissing,
        child: AnimatedBuilder(
          animation: _dragController,
          builder: (context, child) {
            final dy = math.max(0.0, _dragController.value);
            return Transform.translate(
              offset: Offset(0.0, dy),
              child: child,
            );
          },
          child: sheetChild,
        ),
      ),
    );
  }
}

class _SheetCloseButton extends StatelessWidget {
  const _SheetCloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;

    return Semantics(
      button: true,
      label: 'Đóng',
      child: Material(
        color: tokens.surfaceSubtle,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: UniBookSpacing.minTouchTarget,
            height: UniBookSpacing.minTouchTarget,
            child: Center(
              child: UniBookIcon(
                'close',
                size: 20,
                color: tokens.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
