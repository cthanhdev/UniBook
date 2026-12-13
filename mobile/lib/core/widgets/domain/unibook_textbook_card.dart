import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/icons.dart';
import 'unibook_badge.dart';
import 'unibook_book_cover.dart';
import 'unibook_seller_row.dart';

/// 2-column marketplace textbook card featuring an offline-first
/// [UniBookBookCover], a `>= 44×44` favorite hit target, `line-clamp-2` title,
/// `tabular-nums` price/exchange label, badge stack wrap, and [UniBookSellerRow].
class UniBookTextbookGridCard extends StatelessWidget {
  /// Creates a [UniBookTextbookGridCard].
  const UniBookTextbookGridCard({
    super.key,
    required this.courseCode,
    required this.title,
    this.coverShortTitle,
    this.coverSubtitle,
    this.coverImageUrl,
    this.paletteName = 'blue',
    this.priceLabel,
    this.isExchange = false,
    this.exchangeLabel,
    this.badges = const <Widget>[],
    this.sellerName,
    this.sellerInitials,
    this.isSellerVerified = false,
    this.sellerRating,
    this.useWarmSellerAvatar = false,
    this.isFavorite = false,
    this.showFavoriteButton = true,
    this.onFavoriteTap,
    this.onTap,
    this.opacity = 1.0,
  });

  /// Subject/course code rendered on the pastel book cover.
  final String courseCode;

  /// Textbook title clamped to 2 lines (`line-clamp-2`).
  final String title;

  /// Optional compact title inside the pastel cover (defaults to [title]).
  final String? coverShortTitle;

  /// Optional university/faculty subtitle inside the pastel cover.
  final String? coverSubtitle;

  /// Optional remote cover image URL rendered inside [UniBookBookCover] (`AUD-29`).
  final String? coverImageUrl;

  /// Cover tone (`blue`, `mint`, `peach`, `sand`, `neutral`).
  final String paletteName;

  /// Formatted price (e.g. `45.000đ`) or exchange text when [isExchange] is `true`.
  final String? priceLabel;

  /// When `true`, renders [priceLabel] as a [UniBookBadge.swap] pill.
  final bool isExchange;

  /// Optional secondary exchange pill shown next to [priceLabel].
  final String? exchangeLabel;

  /// Condition, highlight, and freebie metadata badges wrapped beneath price.
  final List<Widget> badges;

  /// Optional seller display name for the compact footer [UniBookSellerRow].
  final String? sellerName;

  /// Optional seller avatar initials override.
  final String? sellerInitials;

  /// Whether the seller displays a verified `check_circle` icon.
  final bool isSellerVerified;

  /// Optional seller star rating (`4.9 ★` with `tabular-nums`).
  final double? sellerRating;

  /// Whether the seller avatar uses the warm peach palette.
  final bool useWarmSellerAvatar;

  /// Whether the favorite heart is active.
  final bool isFavorite;

  /// Whether to show the top-right favorite button on the cover.
  final bool showFavoriteButton;

  /// Callback invoked when the favorite button (`>= 44×44` target) is tapped.
  final VoidCallback? onFavoriteTap;

  /// Callback invoked when the card is tapped.
  final VoidCallback? onTap;

  /// Optional card opacity (e.g. peeking cards).
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;
    final surface = Theme.of(context).colorScheme.surface;

    final Widget? favoriteSlot = showFavoriteButton
        ? _GridFavoriteButton(
            isFavorite: isFavorite,
            onTap: onFavoriteTap,
          )
        : null;

    Widget card = Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle, width: 1),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: context.isDarkMode
                ? UniBookColors.shadowInkDark
                : UniBookColors.shadowInkLight,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: UniBookRadius.cardBorderRadius,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                UniBookBookCover(
                  courseCode: courseCode,
                  shortTitle: coverShortTitle ?? title,
                  subtitle: coverSubtitle,
                  imageUrl: coverImageUrl,
                  paletteName: paletteName,
                  size: UniBookBookCoverSize.grid,
                  topTrailing: favoriteSlot,
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.cardTitle.copyWith(
                    fontSize: 13,
                    height: 18 / 13,
                    color: tokens.textPrimary,
                  ),
                ),
                if (priceLabel != null || exchangeLabel != null) ...<Widget>[
                  const SizedBox(height: 4),
                  _buildPriceOrExchange(context),
                ],
                if (badges.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: badges,
                  ),
                ],
                if (sellerName != null) ...<Widget>[
                  const SizedBox(height: 8),
                  UniBookSellerRow(
                    displayName: sellerName!,
                    initials: sellerInitials,
                    isVerified: isSellerVerified,
                    rating: sellerRating,
                    useWarmAvatar: useWarmSellerAvatar,
                    variant: UniBookSellerRowVariant.compact,
                    showTopDivider: true,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final clampedOpacity = opacity.clamp(0.0, 1.0);
    if (clampedOpacity < 1.0) {
      card = Opacity(opacity: clampedOpacity, child: card);
    }
    return card;
  }

  Widget _buildPriceOrExchange(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;

    if (isExchange && priceLabel != null) {
      return UniBookBadge.swap(priceLabel!);
    }

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        if (priceLabel != null)
          Text(
            priceLabel!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.priceExchange
                .copyWith(color: tokens.brandPrimary)
                .tabularNums,
          ),
        if (exchangeLabel != null) UniBookBadge.swap(exchangeLabel!),
      ],
    );
  }
}

class _GridFavoriteButton extends StatelessWidget {
  const _GridFavoriteButton({
    required this.isFavorite,
    this.onTap,
  });

  final bool isFavorite;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final surface = Theme.of(context).colorScheme.surface;
    final activeHeartColor = tokens.peach.text;

    return Semantics(
      button: true,
      toggled: isFavorite,
      label: isFavorite ? 'Bỏ yêu thích' : 'Lưu vào yêu thích',
      child: SizedBox(
        width: UniBookSpacing.minTouchTarget,
        height: UniBookSpacing.minTouchTarget,
        child: Material(
          type: MaterialType.transparency,
          child: InkResponse(
            onTap: onTap,
            radius: UniBookSpacing.minTouchTarget / 2,
            containedInkWell: true,
            customBorder: const CircleBorder(),
            child: Center(
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: surface.withValues(alpha: 0.90),
                  boxShadow: context.isDarkMode
                      ? null
                      : const <BoxShadow>[
                          BoxShadow(
                            color: UniBookColors.shadowInkLight,
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                ),
                alignment: Alignment.center,
                child: UniBookIcon(
                  'favorite',
                  size: 16,
                  color: isFavorite ? activeHeartColor : tokens.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontal textbook card for Gian hàng, Thùng rác, Favorites, Sold, and
/// Chat pinned context rows.
class UniBookTextbookListCard extends StatelessWidget {
  /// Creates a [UniBookTextbookListCard].
  const UniBookTextbookListCard({
    super.key,
    required this.courseCode,
    required this.title,
    this.coverShortTitle,
    this.coverSubtitle,
    this.coverPublisherTag,
    this.paletteName = 'blue',
    this.coverSize = UniBookBookCoverSize.list,
    this.coverOpacity = 1.0,
    this.priceLabel,
    this.isExchange = false,
    this.conditionPercent,
    this.badges = const <Widget>[],
    this.trailing,
    this.footerActions,
    this.onTap,
    this.opacity = 1.0,
  }) : assert(
          coverSize == UniBookBookCoverSize.list ||
              coverSize == UniBookBookCoverSize.compact,
          'UniBookTextbookListCard supports UniBookBookCoverSize.list or compact.',
        );

  /// Subject/course code rendered on the cover.
  final String courseCode;

  /// Textbook title clamped to 2 lines (`line-clamp-2`).
  final String title;

  /// Optional short title inside the pastel cover.
  final String? coverShortTitle;

  /// Optional subtitle inside the pastel cover (e.g. price in `compact` cover).
  final String? coverSubtitle;

  /// Optional publisher/school tag inside `list` cover (e.g. `ĐHQG`, `BK`).
  final String? coverPublisherTag;

  /// Cover tone (`blue`, `mint`, `peach`, `sand`, `neutral`).
  final String paletteName;

  /// Cover dimensions: [UniBookBookCoverSize.list] (`64×80`) or
  /// [UniBookBookCoverSize.compact] (`40×50`).
  final UniBookBookCoverSize coverSize;

  /// Optional cover opacity (e.g. `0.75` for trashed items).
  final double coverOpacity;

  /// Formatted price (e.g. `45.000đ`) or exchange label when [isExchange] is `true`.
  final String? priceLabel;

  /// Renders [priceLabel] as a warm swap badge when `true`.
  final bool isExchange;

  /// Optional condition percentage (`Mới 90%`) rendered with `tabular-nums`.
  final int? conditionPercent;

  /// Additional status/retention/highlight badges displayed below the price row.
  final List<Widget> badges;

  /// Optional trailing badge or action button (e.g. `Tạm khóa giao dịch` in chat).
  final Widget? trailing;

  /// Optional bottom action bar separated by a hairline divider (e.g. Restore / Delete).
  final Widget? footerActions;

  /// Callback invoked when the card is tapped.
  final VoidCallback? onTap;

  /// Overall card opacity.
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;
    final surface = Theme.of(context).colorScheme.surface;
    final isCompact = coverSize == UniBookBookCoverSize.compact;

    Widget card = Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle, width: 1),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: context.isDarkMode
                ? UniBookColors.shadowInkDark
                : UniBookColors.shadowInkLight,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: UniBookRadius.cardBorderRadius,
          child: Padding(
            padding: EdgeInsets.all(isCompact ? 10 : 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  crossAxisAlignment: isCompact
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: <Widget>[
                    UniBookBookCover(
                      courseCode: courseCode,
                      shortTitle: coverShortTitle,
                      subtitle: coverSubtitle,
                      publisherTag: coverPublisherTag,
                      paletteName: paletteName,
                      size: coverSize,
                      opacity: coverOpacity,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.cardTitle.copyWith(
                              fontSize: isCompact ? 13 : 14,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          if (priceLabel != null ||
                              conditionPercent != null) ...<Widget>[
                            SizedBox(height: isCompact ? 2 : 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                if (priceLabel != null)
                                  isExchange
                                      ? UniBookBadge.swap(
                                          priceLabel!,
                                          warm: true,
                                        )
                                      : Text(
                                          priceLabel!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.priceExchange
                                              .copyWith(
                                                fontSize: isCompact ? 13 : 15,
                                                color: isCompact
                                                    ? tokens.brandPrimary
                                                    : tokens.textPrimary,
                                              )
                                              .tabularNums,
                                        ),
                                if (conditionPercent != null)
                                  UniBookBadge.condition(
                                    conditionPercent!,
                                    neutral: true,
                                  ),
                              ],
                            ),
                          ],
                          if (badges.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: badges,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (trailing != null) ...<Widget>[
                      const SizedBox(width: 8),
                      trailing!,
                    ],
                  ],
                ),
                if (footerActions != null) ...<Widget>[
                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: tokens.borderSubtle,
                  ),
                  const SizedBox(height: 12),
                  footerActions!,
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final clampedOpacity = opacity.clamp(0.0, 1.0);
    if (clampedOpacity < 1.0) {
      card = Opacity(opacity: clampedOpacity, child: card);
    }
    return card;
  }
}
