import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../domain/book_detail_repository.dart';

/// Covers `04-03` (Saved Favorites List `M-BOOK-04` with `8s` Undo `RB-02`
/// when un-hearting and Sold/Removed status awareness).
class SavedFavoritesPage extends StatelessWidget {
  /// Creates a [SavedFavoritesPage].
  const SavedFavoritesPage({
    super.key,
    required this.isLoading,
    required this.isOffline,
    required this.items,
    required this.availableCourseCodes,
    required this.selectedCourseFilter,
    required this.onBack,
    required this.onSelectCourseFilter,
    required this.onRemoveFavorite,
    required this.onRestoreLastRemoved,
    required this.onOpenBookDetail,
    required this.onBrowseExplore,
    required this.onRetry,
  });

  /// Skeleton loading state.
  final bool isLoading;

  /// Offline indicator.
  final bool isOffline;

  /// Filtered list of saved favorites.
  final List<FavoriteListingItem> items;

  /// Unique course codes across all saved items.
  final List<String> availableCourseCodes;

  /// Currently selected course filter (`null` = All).
  final String? selectedCourseFilter;

  /// Back navigation callback.
  final VoidCallback onBack;

  /// Filter chip tap callback.
  final ValueChanged<String?> onSelectCourseFilter;

  /// Un-hearts a listing ID and returns the removed item when optimistic commit succeeded.
  final Future<FavoriteListingItem?> Function(String listingId) onRemoveFavorite;

  /// Restores the last un-hearted listing (`8s` Undo `RB-02`).
  final VoidCallback onRestoreLastRemoved;

  /// Opens `04-01` (or `04-05` if Sold) for a favorite listing.
  final ValueChanged<FavoriteListingItem> onOpenBookDetail;

  /// Navigates back to Home Explore Feed.
  final VoidCallback onBrowseExplore;

  /// Retry callback when offline.
  final VoidCallback onRetry;

  Future<void> _handleUnheartWithUndo(
    BuildContext context,
    FavoriteListingItem item,
  ) async {
    final removed = await onRemoveFavorite(item.listing.id);
    if (!context.mounted || removed == null) return;
    UniBookUndoSnackbar.show(
      context,
      message: 'Đã bỏ thả tim "${item.listing.courseCode}"',
      subtitle: 'Nhấn Hoàn tác để lưu lại',
      onUndo: onRestoreLastRemoved,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: 'Sách đã thả tim (${items.length})',
        frosted: true,
        onBack: onBack,
      ),
      body: isLoading
          ? ListView(
              padding: const EdgeInsets.all(UniBookSpacing.gutter),
              children: const <Widget>[
                UniBookSkeletonCard(),
                SizedBox(height: 12),
                UniBookSkeletonCard(),
              ],
            )
          : items.isEmpty && selectedCourseFilter == null
              ? Center(
                  child: UniBookEmptyState(
                    key: const ValueKey<String>('favorites_empty_state'),
                    iconName: 'favorite',
                    headline: 'Chưa có giáo trình yêu thích',
                    body:
                        'Thả tim các cuốn sách phù hợp để theo dõi giá, ghi chú highlight và nhận gợi ý tương tự.',
                    primaryLabel: 'Khám phá giáo trình',
                    primaryIconName: 'explore',
                    onPrimaryPressed: onBrowseExplore,
                  ),
                )
              : ListView(
                  key: const ValueKey<String>('saved_favorites_list_view'),
                  padding: const EdgeInsets.all(UniBookSpacing.gutter),
                  children: <Widget>[
                    if (isOffline) ...<Widget>[
                      UniBookAlertBanner.offline(
                        title: 'Đang ngoại tuyến',
                        message:
                            'Hiển thị danh sách đã đồng bộ; thao tác bỏ thích cần mạng.',
                        retryLabel: 'Thử lại',
                        onRetry: onRetry,
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (availableCourseCodes.isNotEmpty) ...<Widget>[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: <Widget>[
                            UniBookFilterChip(
                              key: const ValueKey<String>('fav_filter_all'),
                              label: 'Tất cả',
                              selected: selectedCourseFilter == null,
                              onTap: () => onSelectCourseFilter(null),
                            ),
                            for (final code in availableCourseCodes) ...<Widget>[
                              const SizedBox(width: 8),
                              UniBookFilterChip(
                                key: ValueKey<String>('fav_filter_$code'),
                                label: code,
                                selected: selectedCourseFilter == code,
                                onTap: () => onSelectCourseFilter(code),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (items.isEmpty)
                      Text(
                        'Không có sách đã lưu cho môn $selectedCourseFilter.',
                        style: text.bodyRegular.copyWith(
                          color: tokens.textSecondary,
                        ),
                      )
                    else
                      for (final fav in items) ...<Widget>[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _FavoriteCardItem(
                            item: fav,
                            onTap: () => onOpenBookDetail(fav),
                            onUnheart: () =>
                                _handleUnheartWithUndo(context, fav),
                          ),
                        ),
                      ],
                  ],
                ),
    );
  }
}

class _FavoriteCardItem extends StatelessWidget {
  const _FavoriteCardItem({
    required this.item,
    required this.onTap,
    required this.onUnheart,
  });

  final FavoriteListingItem item;
  final VoidCallback onTap;
  final VoidCallback onUnheart;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final activeHeartColor =
        context.isDarkMode ? tokens.peach.text : tokens.peach.accent;
    final isSold = item.status == BookListingStatus.sold;

    return UniBookTextbookListCard(
      key: ValueKey<String>('favorite_book_card_${item.listing.id}'),
      courseCode: item.listing.courseCode,
      title: item.listing.title,
      coverShortTitle: item.listing.coverShortTitle,
      coverSubtitle: item.campusLabel,
      paletteName: item.listing.paletteName,
      priceLabel: item.listing.mode == ListingExchangeMode.swap
          ? (item.listing.exchangeLabel ?? 'Nhận trao đổi')
          : item.listing.formattedPrice,
      isExchange: item.listing.mode == ListingExchangeMode.swap,
      conditionPercent: item.listing.conditionPercent,
      opacity: isSold ? 0.85 : 1.0,
      badges: <Widget>[
        UniBookBadge.highlight(item.listing.highlightLabel),
        if (isSold) UniBookBadge.highlight('Đã bán • Xem gợi ý'),
      ],
      trailing: Semantics(
        button: true,
        toggled: true,
        label: 'Bỏ yêu thích ${item.listing.title}',
        child: SizedBox(
          width: UniBookSpacing.minVisualTarget,
          height: UniBookSpacing.minVisualTarget,
          child: Material(
            type: MaterialType.transparency,
            child: InkResponse(
              key: ValueKey<String>(
                'favorite_unheart_button_${item.listing.id}',
              ),
              onTap: onUnheart,
              radius: UniBookSpacing.minVisualTarget / 2,
              child: Center(
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: tokens.peach.bg,
                    shape: BoxShape.circle,
                    border: Border.all(color: tokens.peach.accent),
                  ),
                  alignment: Alignment.center,
                  child: UniBookIcon(
                    'favorite',
                    size: 18,
                    color: activeHeartColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      onTap: onTap,
    );
  }
}
