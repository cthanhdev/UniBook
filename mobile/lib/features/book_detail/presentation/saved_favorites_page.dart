import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../domain/book_detail_repository.dart';

/// Covers `04-03` Saved Favorites List (`M-BOOK-04` + `8s` Undo Snackbar `RB-02`).
class SavedFavoritesPage extends StatelessWidget {
  /// Creates a [SavedFavoritesPage].
  const SavedFavoritesPage({
    super.key,
    required this.items,
    required this.allItems,
    required this.isLoading,
    required this.isOffline,
    this.selectedCourseFilter,
    this.errorMessage,
    required this.onBack,
    required this.onSelectFilter,
    required this.onRetry,
    required this.onOpenBook,
    required this.onRemoveFavorite,
    required this.onRestoreFavorite,
    required this.onChatTap,
    required this.onExploreTap,
  });

  /// Filtered list matching [selectedCourseFilter].
  final List<FavoriteListingItem> items;

  /// Unfiltered saved books list for badge counts.
  final List<FavoriteListingItem> allItems;

  /// Loading state while `M-BOOK-04` resolves.
  final bool isLoading;

  /// Offline indicator.
  final bool isOffline;

  /// Currently selected course/status chip (`null`, `AVAILABLE`, `CO2003`, ...).
  final String? selectedCourseFilter;

  /// Optional offline/action error text.
  final String? errorMessage;

  /// Navigates back cleanly.
  final VoidCallback onBack;

  /// Updates quick course/status filter chip.
  final ValueChanged<String?> onSelectFilter;

  /// Retries loading saved items when offline.
  final VoidCallback onRetry;

  /// Opens `04-01` / `04-05` / `04-07` for the chosen listing.
  final ValueChanged<FavoriteListingItem> onOpenBook;

  /// Optimistically un-hearts a textbook (`true` if not immediately rolled back).
  final Future<bool> Function(FavoriteListingItem item) onRemoveFavorite;

  /// Restores an un-hearted item when tapping Undo within `8s` (`RB-02`).
  final Future<void> Function(FavoriteListingItem item, int index)
      onRestoreFavorite;

  /// Triggers chat / Gate `403` sheet for [item].
  final ValueChanged<FavoriteListingItem> onChatTap;

  /// Routes to `/home` when the saved list is empty.
  final VoidCallback onExploreTap;

  Future<void> _handleUnfavoriteWithUndo(
    BuildContext context,
    FavoriteListingItem item,
    int index,
  ) async {
    final ok = await onRemoveFavorite(item);
    if (!ok || !context.mounted) return;
    UniBookUndoSnackbar.show(
      context,
      message: 'Đã bỏ "${item.title}" khỏi Yêu thích',
      onUndo: () => onRestoreFavorite(item, index),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final courseCodes = allItems
        .map((e) => e.courseCode.toUpperCase())
        .toSet()
        .toList(growable: false);

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: 'Sách đã thả tim (${allItems.length})',
        frosted: true,
        onBack: onBack,
      ),
      body: isLoading
          ? const Padding(
              padding: EdgeInsets.all(UniBookSpacing.gutter),
              child: Column(
                children: <Widget>[
                  UniBookSkeletonBox(height: 118, borderRadius: UniBookRadius.card),
                  SizedBox(height: 12),
                  UniBookSkeletonBox(height: 118, borderRadius: UniBookRadius.card),
                ],
              ),
            )
          : allItems.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(UniBookSpacing.gutter),
                    child: isOffline
                        ? UniBookEmptyState(
                            iconName: 'cloud_off',
                            headline: 'Chưa thể tải danh sách đã lưu',
                            body: errorMessage ??
                                'Vui lòng kiểm tra kết nối mạng rồi thử lại.',
                            primaryLabel: 'Thử lại',
                            onPrimaryPressed: onRetry,
                          )
                        : UniBookEmptyState(
                            key: const ValueKey<String>(
                              'favorites_empty_state',
                            ),
                            iconName: 'favorite',
                            headline: 'Chưa có giáo trình yêu thích',
                            body:
                                'Thả tim sách ở màn Khám phá hoặc Chi tiết sách để theo dõi giá và trạng thái còn hàng.',
                            primaryLabel: 'Khám phá giáo trình',
                            onPrimaryPressed: onExploreTap,
                          ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    UniBookSpacing.gutter,
                    10,
                    UniBookSpacing.gutter,
                    24,
                  ),
                  children: <Widget>[
                    if (isOffline) ...<Widget>[
                      UniBookAlertBanner.offline(
                        message: errorMessage ??
                            'Bạn đang ngoại tuyến. Một số thao tác cần mạng tạm khóa.',
                        retryLabel: 'Thử lại',
                        onRetry: onRetry,
                      ),
                      const SizedBox(height: 10),
                    ],
                    // Filter chips.
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        UniBookFilterChip(
                          key: const ValueKey<String>('fav_filter_all'),
                          label: 'Tất cả (${allItems.length})',
                          selected: selectedCourseFilter == null,
                          onTap: () => onSelectFilter(null),
                        ),
                        UniBookFilterChip(
                          key: const ValueKey<String>('fav_filter_available'),
                          label: 'Đang mở bán',
                          selected: selectedCourseFilter == 'AVAILABLE',
                          onTap: () => onSelectFilter('AVAILABLE'),
                        ),
                        for (final code in courseCodes)
                          UniBookFilterChip(
                            key: ValueKey<String>('fav_filter_$code'),
                            label: code,
                            selected: selectedCourseFilter == code,
                            onTap: () => onSelectFilter(code),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Helper info notice.
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.mint.bg.withValues(alpha: 0.72),
                        borderRadius: UniBookRadius.inputBorderRadius,
                        border: Border.all(
                          color: tokens.mint.accent.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          UniBookIcon(
                            'info',
                            size: 16,
                            color: tokens.mint.text,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Giáo trình được giữ trong danh sách theo thời gian thực của người bán.',
                              style: text.badgeMetadata.copyWith(
                                fontSize: 12,
                                color: tokens.mint.text,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (items.isEmpty)
                      UniBookEmptyState(
                        iconName: 'search_off',
                        headline: 'Không có sách khớp bộ lọc',
                        body:
                            'Thử chọn Tất cả để xem toàn bộ sách đã thả tim.',
                        primaryLabel: 'Xem tất cả (${allItems.length})',
                        onPrimaryPressed: () => onSelectFilter(null),
                      )
                    else
                      for (var i = 0; i < items.length; i++) ...<Widget>[
                        _buildFavoriteCard(context, items[i], i),
                        if (i + 1 < items.length) const SizedBox(height: 12),
                      ],
                  ],
                ),
    );
  }

  Widget _buildFavoriteCard(
    BuildContext context,
    FavoriteListingItem item,
    int index,
  ) {
    final tokens = context.uniTokens;
    final activeHeartColor =
        context.isDarkMode ? tokens.peach.text : tokens.peach.accent;
    final isSoldOrRemoved = item.status != BookListingStatus.available;

    return UniBookStaggerEntrance(
      index: index,
      child: UniBookTextbookListCard(
        key: ValueKey<String>('favorite_card_${item.id}'),
        courseCode: item.courseCode,
        title: item.title,
        coverShortTitle: item.coverShortTitle,
        coverSubtitle: item.coverSubtitle,
        paletteName: item.paletteName,
        priceLabel: item.formattedPrice,
        isExchange: item.mode == ListingExchangeMode.swap,
        conditionPercent: item.conditionPercent,
        opacity: isSoldOrRemoved ? 0.72 : 1.0,
        onTap: () => onOpenBook(item),
        badges: <Widget>[
          if (item.status == BookListingStatus.sold)
            UniBookBadge.highlight('Đã bán')
          else if (item.status == BookListingStatus.removed404)
            UniBookBadge.highlight('Đã gỡ')
          else
            UniBookBadge.condition(item.conditionPercent),
          UniBookBadge.highlight(item.highlightTag),
          if (item.freebieTag != null) UniBookBadge.freebie(item.freebieTag!),
        ],
        trailing: Semantics(
          button: true,
          label: 'Bỏ yêu thích ${item.title}',
          child: UniBookSpringPressable(
            key: ValueKey<String>('favorite_remove_button_${item.id}'),
            onTap: () => _handleUnfavoriteWithUndo(context, item, index),
            child: Container(
              width: UniBookSpacing.minVisualTarget,
              height: UniBookSpacing.minVisualTarget,
              decoration: BoxDecoration(
                color: tokens.peach.bg,
                shape: BoxShape.circle,
                border: Border.all(
                  color: tokens.peach.accent.withValues(alpha: 0.45),
                ),
              ),
              alignment: Alignment.center,
              child: UniBookIcon(
                'favorite',
                size: 19,
                color: activeHeartColor,
              ),
            ),
          ),
        ),
        footerActions: Row(
          children: <Widget>[
            Expanded(
              child: UniBookSellerRow(
                displayName: item.sellerName,
                initials: item.sellerInitials,
                isVerified: true,
                rating: item.sellerRating,
                variant: UniBookSellerRowVariant.compact,
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: isSoldOrRemoved ? 'Tìm thay thế' : 'Chat ngay',
              child: UniBookSpringPressable(
                key: ValueKey<String>('favorite_chat_button_${item.id}'),
                onTap: () =>
                    isSoldOrRemoved ? onOpenBook(item) : onChatTap(item),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: UniBookSpacing.minVisualTarget,
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: isSoldOrRemoved
                            ? tokens.brandPrimarySoft
                            : tokens.brandPrimary,
                        borderRadius: UniBookRadius.inputBorderRadius,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          UniBookIcon(
                            isSoldOrRemoved ? 'search' : 'chat',
                            size: 14,
                            color: isSoldOrRemoved
                                ? tokens.brandPrimary
                                : Theme.of(context).colorScheme.onPrimary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            isSoldOrRemoved ? 'Tìm khác' : 'Chat ngay',
                            style: context.uniText.badgeMetadata.copyWith(
                              fontSize: 12,
                              color: isSoldOrRemoved
                                  ? tokens.brandPrimary
                                  : Theme.of(context).colorScheme.onPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
