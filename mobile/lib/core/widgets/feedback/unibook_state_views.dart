import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/icons.dart';

/// Fixed-dimension shimmer skeleton primitive (`CLS = 0`) matching Light/Dark
/// `surfaceSubtle` tokens (`DESIGN.md` Sec 10.2 & 10.3).
///
/// Honors `MediaQuery.disableAnimationsOf(context)` (`ACC-01`) by rendering
/// a static `surfaceSubtle` placeholder when Reduce Motion is enabled.
class UniBookSkeletonBox extends StatefulWidget {
  /// Creates a fixed-size shimmer placeholder box.
  const UniBookSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius,
    this.isCircle = false,
    this.color,
    this.child,
  });

  /// Fixed width; when null, expands to parent constraints.
  final double? width;

  /// Fixed height preventing Cumulative Layout Shift (`CLS = 0`).
  final double height;

  /// Corner radius when [isCircle] is false. Defaults to `UniBookRadius.input` (`12`).
  final double? borderRadius;

  /// Renders a circular placeholder (e.g. avatar skeletons) when true.
  final bool isCircle;

  /// Optional base color override; defaults to `context.uniTokens.surfaceSubtle`.
  final Color? color;

  /// Optional centered placeholder glyph (e.g. cover `image` icon).
  final Widget? child;

  @override
  State<UniBookSkeletonBox> createState() => _UniBookSkeletonBoxState();
}

class _UniBookSkeletonBoxState extends State<UniBookSkeletonBox>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller?.dispose();
      _controller = null;
    } else {
      _controller ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1500),
      )..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final baseColor = widget.color ?? tokens.surfaceSubtle;
    final highlightColor = tokens.borderSubtle;
    final radius = widget.borderRadius ?? UniBookRadius.input;

    Widget buildBox(Color fillColor) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: fillColor,
          shape: widget.isCircle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius:
              widget.isCircle ? null : BorderRadius.circular(radius),
        ),
        child: widget.child,
      );
    }

    final controller = _controller;
    if (controller == null) {
      return buildBox(baseColor);
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(controller.value);
        final color = Color.lerp(baseColor, highlightColor, t * 0.65) ?? baseColor;
        return buildBox(color);
      },
    );
  }
}

/// `CLS = 0` skeleton card matching the 2-column UniBook textbook card geometry
/// (`03-discovery-recommendations/05-home-loading-skeleton.html`).
class UniBookSkeletonCard extends StatelessWidget {
  /// Creates a textbook card shimmer skeleton.
  const UniBookSkeletonCard({
    super.key,
    this.coverHeight = 120,
    this.showAvatarRow = true,
  });

  /// Fixed height of the book cover placeholder (`120dp` default).
  final double coverHeight;

  /// Whether to show the bottom seller avatar + name placeholder row.
  final bool showAvatarRow;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final isDark = context.isDarkMode;
    final surfaceCard = Theme.of(context).colorScheme.surface;

    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: surfaceCard,
          borderRadius: UniBookRadius.cardBorderRadius,
          border: Border.all(color: tokens.borderSubtle, width: 1),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: isDark
                  ? UniBookColors.shadowInkDark
                  : UniBookColors.shadowInkLight,
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            UniBookSkeletonBox(
              width: double.infinity,
              height: coverHeight,
              borderRadius: UniBookRadius.input,
              child: Center(
                child: UniBookIcon(
                  'image',
                  size: 28,
                  color: tokens.borderDefault,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const UniBookSkeletonBox(
              width: double.infinity,
              height: 14,
              borderRadius: 6,
            ),
            const SizedBox(height: 6),
            const FractionallySizedBox(
              widthFactor: 0.72,
              child: UniBookSkeletonBox(
                width: double.infinity,
                height: 14,
                borderRadius: 6,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                UniBookSkeletonBox(
                  width: 56,
                  height: 20,
                  borderRadius: UniBookRadius.pill,
                  color: tokens.mint.bg,
                ),
                const SizedBox(width: 6),
                UniBookSkeletonBox(
                  width: 48,
                  height: 20,
                  borderRadius: UniBookRadius.pill,
                  color: tokens.peach.bg,
                ),
              ],
            ),
            if (showAvatarRow) ...<Widget>[
              const SizedBox(height: 12),
              const Row(
                children: <Widget>[
                  UniBookSkeletonBox(
                    width: 24,
                    height: 24,
                    isCircle: true,
                  ),
                  SizedBox(width: 8),
                  UniBookSkeletonBox(
                    width: 68,
                    height: 12,
                    borderRadius: 6,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Centered empty-state layout (`DESIGN.md` Sec 5 & `07-no-next-semester-courses-empty.html`).
///
/// Renders an `80x80` `r22` pastel squircle icon tile, headline, body text,
/// and optional primary (`48dp`) & secondary (`>= 44dp`) actions styled directly
/// with `context.uniTokens`.
class UniBookEmptyState extends StatelessWidget {
  /// Creates a UniBook empty state view.
  const UniBookEmptyState({
    super.key,
    required this.headline,
    required this.body,
    this.iconName = 'menu_book',
    this.icon,
    this.tileColor,
    this.iconColor,
    this.primaryLabel,
    this.primaryIconName,
    this.onPrimaryPressed,
    this.secondaryLabel,
    this.secondaryIconName,
    this.onSecondaryPressed,
    this.footer,
    this.maxWidth = 310,
  });

  /// Concise empty-state title.
  final String headline;

  /// Helpful explanation telling the student what happened and what to do next.
  final String body;

  /// [UniBookIcon] stem shown inside the `80x80 r22` squircle when [icon] is null.
  final String iconName;

  /// Custom illustration widget placed inside the `80x80 r22` squircle tile.
  final Widget? icon;

  /// Squircle background color; defaults to `context.uniTokens.brandPrimarySoft`.
  final Color? tileColor;

  /// Icon tint color; defaults to `context.uniTokens.brandPrimary`.
  final Color? iconColor;

  /// Optional primary CTA button label (`48dp` height, `r14`).
  final String? primaryLabel;

  /// Optional leading icon for the primary CTA.
  final String? primaryIconName;

  /// Callback for the primary CTA button.
  final VoidCallback? onPrimaryPressed;

  /// Optional secondary action label (`>= 44dp` touch target).
  final String? secondaryLabel;

  /// Optional trailing icon for the secondary action (e.g. `'arrow_forward'`).
  final String? secondaryIconName;

  /// Callback for the secondary action.
  final VoidCallback? onSecondaryPressed;

  /// Optional highlight card or helper widget rendered beneath the actions.
  final Widget? footer;

  /// Maximum width of text and CTA buttons (`310dp` default).
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final isDark = context.isDarkMode;

    final resolvedTileBg = tileColor ?? tokens.brandPrimarySoft;
    final resolvedIconColor = iconColor ?? tokens.brandPrimary;

    return Center(
      child: Padding(
        padding: UniBookSpacing.screenHorizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: resolvedTileBg,
                  borderRadius: BorderRadius.circular(
                    UniBookRadius.emptySquircle,
                  ),
                  border: Border.all(color: tokens.borderSubtle, width: 1),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: isDark
                          ? UniBookColors.shadowInkDark
                          : UniBookColors.shadowInkLight,
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: icon ??
                      UniBookIcon(
                        iconName,
                        size: 36,
                        color: resolvedIconColor,
                      ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                headline,
                textAlign: TextAlign.center,
                style: text.sectionHeader.copyWith(
                  fontSize: 18,
                  height: 24 / 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: text.bodyRegular.copyWith(
                  color: tokens.textSecondary,
                  height: 21 / 14,
                ),
              ),
              if (primaryLabel != null && onPrimaryPressed != null) ...<Widget>[
                const SizedBox(height: 20),
                _EmptyPrimaryButton(
                  label: primaryLabel!,
                  iconName: primaryIconName,
                  onPressed: onPrimaryPressed!,
                ),
              ],
              if (secondaryLabel != null &&
                  onSecondaryPressed != null) ...<Widget>[
                const SizedBox(height: 8),
                _EmptySecondaryButton(
                  label: secondaryLabel!,
                  iconName: secondaryIconName,
                  onPressed: onSecondaryPressed!,
                ),
              ],
              if (footer != null) ...<Widget>[
                const SizedBox(height: 16),
                footer!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyPrimaryButton extends StatelessWidget {
  const _EmptyPrimaryButton({
    required this.label,
    required this.onPressed,
    this.iconName,
  });

  final String label;
  final String? iconName;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Material(
      color: tokens.brandCta,
      borderRadius: UniBookRadius.buttonBorderRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        splashColor: tokens.brandCtaPressed.withValues(alpha: 0.35),
        highlightColor: tokens.brandCtaPressed,
        child: SizedBox(
          width: double.infinity,
          height: UniBookSpacing.controlHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (iconName != null) ...<Widget>[
                  UniBookIcon(
                    iconName!,
                    size: 20,
                    color: UniBookColors.surfaceCard,
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: text.buttonPrimary.copyWith(
                      color: UniBookColors.surfaceCard,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptySecondaryButton extends StatelessWidget {
  const _EmptySecondaryButton({
    required this.label,
    required this.onPressed,
    this.iconName,
  });

  final String label;
  final String? iconName;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Material(
      color: Colors.transparent,
      borderRadius: UniBookRadius.buttonBorderRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: UniBookSpacing.minVisualTarget,
          ),
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      label,
                      style: text.cardTitle.copyWith(
                        color: tokens.brandPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (iconName != null) ...<Widget>[
                    const SizedBox(width: 6),
                    UniBookIcon(
                      iconName!,
                      size: 16,
                      color: tokens.brandPrimary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Configuration for a single row inside [UniBookMenuListCard].
@immutable
class UniBookMenuListItem {
  /// Creates a menu list row specification.
  const UniBookMenuListItem({
    required this.title,
    this.subtitle,
    this.badge,
    this.badgeColors,
    this.iconName,
    this.iconColor,
    this.leading,
    this.trailing,
    this.showChevron = true,
    this.onTap,
    this.enabled = true,
    this.semanticsLabel,
  });

  /// Primary row title.
  final String title;

  /// Optional helper subtitle beneath [title].
  final String? subtitle;

  /// Optional status/count pill badge rendered before the chevron.
  final String? badge;

  /// Optional semantic palette for [badge]; defaults to `brandPrimarySoft` / `brandPrimary`.
  final UniBookColorPair? badgeColors;

  /// Leading [UniBookIcon] stem when [leading] is null.
  final String? iconName;

  /// Leading icon tint; defaults to `context.uniTokens.brandPrimary`.
  final Color? iconColor;

  /// Custom leading widget replacing [iconName].
  final Widget? leading;

  /// Custom trailing widget replacing the default `chevron_right`.
  final Widget? trailing;

  /// Whether to show `chevron_right` when [trailing] is null.
  final bool showChevron;

  /// Tap callback for this row.
  final VoidCallback? onTap;

  /// Whether the row accepts taps (`enabled == false` dims to `0.5` opacity).
  final bool enabled;

  /// Optional accessibility label for screen readers.
  final String? semanticsLabel;
}

/// Grouped `surfaceCard r16` menu container with hairline `borderSubtle`
/// dividers and `>= 48dp` tappable rows (`07-profile-reputation-safety/01-student-profile-hub.html`).
class UniBookMenuListCard extends StatelessWidget {
  /// Creates a grouped menu list card.
  const UniBookMenuListCard({
    super.key,
    required this.items,
    this.dividerIndent = 12,
  });

  /// Rows rendered inside this card.
  final List<UniBookMenuListItem> items;

  /// Horizontal inset applied to hairline dividers between rows.
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final isDark = context.isDarkMode;
    final surfaceCard = Theme.of(context).colorScheme.surface;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: surfaceCard,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle, width: 1),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: isDark
                ? UniBookColors.shadowInkDark
                : UniBookColors.shadowInkLight,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < items.length; i++) ...<Widget>[
              _UniBookMenuListRow(item: items[i]),
              if (i < items.length - 1)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: dividerIndent,
                  endIndent: dividerIndent,
                  color: tokens.borderSubtle,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UniBookMenuListRow extends StatelessWidget {
  const _UniBookMenuListRow({required this.item});

  final UniBookMenuListItem item;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    final badgeBg = item.badgeColors?.bg ?? tokens.brandPrimarySoft;
    final badgeFg = item.badgeColors?.text ?? tokens.brandPrimary;

    final rowContent = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: UniBookSpacing.minTouchTarget,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: <Widget>[
            if (item.leading != null) ...<Widget>[
              item.leading!,
              const SizedBox(width: 10),
            ] else if (item.iconName != null) ...<Widget>[
              UniBookIcon(
                item.iconName!,
                size: 20,
                color: item.iconColor ?? tokens.brandPrimary,
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.title,
                    style: text.bodyRegular.copyWith(
                      fontSize: 13.5,
                      height: 18 / 13.5,
                      color: tokens.textPrimary,
                    ).tabularNums,
                  ),
                  if (item.subtitle != null &&
                      item.subtitle!.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle!,
                      style: text.captionTimestamp.copyWith(
                        color: tokens.textSecondary,
                      ).tabularNums,
                    ),
                  ],
                ],
              ),
            ),
            if (item.badge != null && item.badge!.isNotEmpty) ...<Widget>[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: UniBookRadius.pillBorderRadius,
                ),
                child: Text(
                  item.badge!,
                  style: text.captionTimestamp.copyWith(
                    fontWeight: FontWeight.w700,
                    color: badgeFg,
                  ).tabularNums,
                ),
              ),
            ],
            if (item.trailing != null) ...<Widget>[
              const SizedBox(width: 6),
              item.trailing!,
            ] else if (item.showChevron) ...<Widget>[
              const SizedBox(width: 6),
              UniBookIcon(
                'chevron_right',
                size: 18,
                color: tokens.textMuted,
              ),
            ],
          ],
        ),
      ),
    );

    final interactive = Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: item.enabled ? item.onTap : null,
        splashColor: tokens.surfaceSubtle,
        highlightColor: tokens.surfaceSubtle.withValues(alpha: 0.7),
        child: item.enabled
            ? rowContent
            : Opacity(opacity: 0.5, child: rowContent),
      ),
    );

    if (item.semanticsLabel != null) {
      return Semantics(
        button: item.onTap != null && item.enabled,
        enabled: item.enabled,
        label: item.semanticsLabel,
        child: interactive,
      );
    }

    return interactive;
  }
}
