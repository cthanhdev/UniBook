import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../theme/unibook_motion.dart';
import '../../theme/unibook_spacing.dart';
import '../../theme/unibook_theme.dart';
import '../icons/unibook_icon.dart';
import '../icons/unibook_logo.dart';
import 'unibook_back_button.dart';

enum _TopBarVariant { home, subpage, tabTitle }

/// Standardized UniBook top navigation bar with three structural constructors:
/// - [UniBookTopBar.home]: Logo (`header36`) + campus selector pill + notification bell.
/// - [UniBookTopBar.subpage]: [UniBookBackButton] + screen title + optional trailing.
/// - [UniBookTopBar.tabTitle]: Logo (`header36`) + screen title + optional trailing.
class UniBookTopBar extends StatelessWidget {
  /// Home-feed top bar with [UniBookLogo], campus selector pill, and
  /// notification bell with optional unread dot.
  const UniBookTopBar.home({
    super.key,
    required this.campusLabel,
    this.onCampusTap,
    this.onNotificationTap,
    this.hasUnreadNotifications = false,
    this.isCampusVerified = true,
    this.onLogoTap,
    this.frosted = false,
    this.includeTopSafeArea = true,
    this.padding,
  })  : _variant = _TopBarVariant.home,
        title = null,
        trailing = null,
        onBack = null,
        backVariant = UniBookBackButtonVariant.back,
        centerTitle = true;

  /// Subpage top bar with [UniBookBackButton], screen title, and optional
  /// trailing widget.
  const UniBookTopBar.subpage({
    super.key,
    required String this.title,
    this.onBack,
    this.backVariant = UniBookBackButtonVariant.back,
    this.trailing,
    this.centerTitle = true,
    this.frosted = false,
    this.includeTopSafeArea = true,
    this.padding,
  })  : _variant = _TopBarVariant.subpage,
        campusLabel = null,
        onCampusTap = null,
        onNotificationTap = null,
        hasUnreadNotifications = false,
        isCampusVerified = true,
        onLogoTap = null;

  /// Top-level tab header with [UniBookLogo] (`header36`), screen title,
  /// and optional trailing action.
  const UniBookTopBar.tabTitle({
    super.key,
    required String this.title,
    this.trailing,
    this.centerTitle = true,
    this.onLogoTap,
    this.frosted = false,
    this.includeTopSafeArea = true,
    this.padding,
  })  : _variant = _TopBarVariant.tabTitle,
        campusLabel = null,
        onCampusTap = null,
        onNotificationTap = null,
        hasUnreadNotifications = false,
        isCampusVerified = true,
        onBack = null,
        backVariant = UniBookBackButtonVariant.back;

  final _TopBarVariant _variant;

  /// Displayed title for [UniBookTopBar.subpage] and [UniBookTopBar.tabTitle].
  final String? title;

  /// Optional trailing action widget on subpage / tab-title bars.
  final Widget? trailing;

  /// Optional override callback for the back button on subpages.
  final VoidCallback? onBack;

  /// Back glyph variant (`back` or `close`) on subpages.
  final UniBookBackButtonVariant backVariant;

  /// Whether [title] is centered between leading and trailing slots.
  final bool centerTitle;

  /// Active campus label shown in the home campus selector pill.
  final String? campusLabel;

  /// Callback when the home campus selector pill is tapped.
  final VoidCallback? onCampusTap;

  /// Callback when the notification bell is tapped.
  final VoidCallback? onNotificationTap;

  /// Whether to render the unread notification indicator dot on the bell.
  final bool hasUnreadNotifications;

  /// Whether the campus selector pill renders the verified-student badge icon.
  final bool isCampusVerified;

  /// Optional callback when tapping the header brand logo.
  final VoidCallback? onLogoTap;

  /// Whether to apply `stickyGlass` translucent blur backdrop.
  final bool frosted;

  /// Whether to pad top safe-area insets inside the bar surface so frosted
  /// headers extend seamlessly edge-to-edge under the status bar.
  final bool includeTopSafeArea;

  /// Optional inner padding. Defaults to horizontal `UniBookSpacing.gutter`.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final isDark = context.isDarkMode;
    final topInset =
        includeTopSafeArea ? MediaQuery.paddingOf(context).top : 0.0;
    final basePadding = padding ?? UniBookSpacing.screenHorizontal;
    final resolvedPadding = EdgeInsets.only(top: topInset).add(basePadding);

    final Widget content = switch (_variant) {
      _TopBarVariant.home => _buildHomeRow(context),
      _TopBarVariant.subpage => _buildSubpageRow(context),
      _TopBarVariant.tabTitle => _buildTabTitleRow(context),
    };

    final useBlur = frosted && UniBookMotionPolicy.of(context).enableGlassBlur;

    final Widget bar = Container(
      constraints: BoxConstraints(
        minHeight: UniBookSpacing.topBarHeight + topInset,
      ),
      padding: resolvedPadding,
      decoration: frosted
          ? BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  tokens.stickyGlass.withValues(
                    alpha: useBlur
                        ? (isDark ? 0.84 : 0.86)
                        : (isDark ? 0.94 : 0.96),
                  ),
                  tokens.stickyGlass.withValues(
                    alpha: useBlur
                        ? (isDark ? 0.72 : 0.76)
                        : (isDark ? 0.90 : 0.92),
                  ),
                ],
              ),
              border: Border(
                bottom: BorderSide(
                  color: tokens.borderSubtle.withValues(alpha: 0.6),
                  width: 1,
                ),
              ),
            )
          : null,
      child: content,
    );

    if (!useBlur) {
      return bar;
    }

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: bar,
      ),
    );
  }

  Widget _buildLogoButton() {
    const logo = UniBookLogo(size: UniBookLogoSize.header36);
    if (onLogoTap == null) {
      return logo;
    }
    return Semantics(
      button: true,
      label: 'UniBook',
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: UniBookSpacing.minTouchTarget,
          minHeight: UniBookSpacing.minTouchTarget,
        ),
        child: InkWell(
          onTap: onLogoTap,
          borderRadius: BorderRadius.circular(UniBookRadius.logoSmall),
          child: const Center(child: logo),
        ),
      ),
    );
  }

  Widget _buildHomeRow(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final surfaceCard = Theme.of(context).colorScheme.surface;
    final label = campusLabel ?? '';

    return Row(
      children: <Widget>[
        _buildLogoButton(),
        const SizedBox(width: 8),
        Expanded(
          child: Center(
            child: Semantics(
              button: true,
              label: 'Chọn cơ sở: $label',
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: UniBookSpacing.minTouchTarget,
                ),
                child: InkWell(
                  onTap: onCampusTap,
                  borderRadius: UniBookRadius.pillBorderRadius,
                  child: Center(
                    widthFactor: 1,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.mint.bg,
                        borderRadius: UniBookRadius.pillBorderRadius,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (isCampusVerified) ...<Widget>[
                            UniBookIcon(
                              'verified_user',
                              size: 15,
                              color: tokens.mint.text,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.badgeMetadata.copyWith(
                                color: tokens.mint.text,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          UniBookIcon(
                            'arrow_drop_down',
                            size: 14,
                            color: tokens.mint.text,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: hasUnreadNotifications
              ? 'Thông báo, có tin chưa đọc'
              : 'Thông báo',
          child: InkResponse(
            onTap: onNotificationTap,
            radius: UniBookSpacing.minTouchTarget / 2,
            child: SizedBox(
              width: UniBookSpacing.minTouchTarget,
              height: UniBookSpacing.minTouchTarget,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  UniBookIcon(
                    'notifications',
                    size: 24,
                    color: tokens.textPrimary,
                  ),
                  if (hasUnreadNotifications)
                    Positioned(
                      top: 9,
                      right: 9,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: tokens.peach.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: surfaceCard, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubpageRow(BuildContext context) {
    final text = context.uniText;
    final leading = UniBookBackButton(
      onPressed: onBack,
      variant: backVariant,
    );

    final Widget titleWidget = Text(
      title ?? '',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: centerTitle ? TextAlign.center : TextAlign.start,
      style: text.screenTitle,
    );

    final Widget rightSlot = trailing ??
        (centerTitle
            ? const SizedBox(width: UniBookSpacing.minTouchTarget)
            : const SizedBox.shrink());

    return Row(
      children: <Widget>[
        leading,
        const SizedBox(width: 8),
        Expanded(child: titleWidget),
        const SizedBox(width: 8),
        rightSlot,
      ],
    );
  }

  Widget _buildTabTitleRow(BuildContext context) {
    final text = context.uniText;
    final leading = _buildLogoButton();

    final Widget titleWidget = Text(
      title ?? '',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: centerTitle ? TextAlign.center : TextAlign.start,
      style: text.screenTitle,
    );

    final Widget rightSlot = trailing ??
        (centerTitle
            ? SizedBox(width: UniBookLogoSize.header36.dimension)
            : const SizedBox.shrink());

    return Row(
      children: <Widget>[
        leading,
        const SizedBox(width: 12),
        Expanded(child: titleWidget),
        const SizedBox(width: 12),
        rightSlot,
      ],
    );
  }
}
