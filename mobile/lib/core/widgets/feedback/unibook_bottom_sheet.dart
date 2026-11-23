import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/icons.dart';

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
  /// `rounded-t-[24px]` shape, and `Reduce Motion` awareness.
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
    final tokens = context.uniTokens;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: useRootNavigator,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: tokens.scrim,
      elevation: 0,
      routeSettings: routeSettings,
      sheetAnimationStyle: disableAnimations
          ? const AnimationStyle(
              duration: Duration(milliseconds: 150),
              reverseDuration: Duration(milliseconds: 120),
            )
          : const AnimationStyle(
              duration: Duration(milliseconds: 360),
              reverseDuration: Duration(milliseconds: 260),
            ),
      builder: (sheetContext) {
        return UniBookBottomSheet(
          title: title,
          subtitle: subtitle,
          showDragHandle: showDragHandle,
          showCloseButton: showCloseButton,
          isDismissible: isDismissible,
          scrollable: scrollable,
          padding: padding,
          maxHeightFactor: maxHeightFactor,
          child: builder(sheetContext),
        );
      },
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
      child: SafeArea(
        top: false,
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
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(bottom: viewInsetsBottom),
          child: sheetSurface,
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
            width: UniBookSpacing.minVisualTarget,
            height: UniBookSpacing.minVisualTarget,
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
