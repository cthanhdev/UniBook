import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/discovery_repository.dart';
import 'widgets/discovery_state_views.dart';

/// Covers `03-01` (Home Explore Feed), `03-04` (Search Empty + Notify),
/// `03-05` (`CLS=0` Skeleton), `03-06` (New Campus Empty), and `03-08`
/// (Offline Cache with 100% cached / 50% dimmed uncached items).
class HomeExplorePage extends StatefulWidget {
  /// Creates a [HomeExplorePage].
  const HomeExplorePage({
    super.key,
    required this.filter,
    required this.feedResult,
    required this.favoriteIds,
    required this.subscribedAlerts,
    required this.isLoading,
    required this.isOffline,
    required this.isVerifiedStudent,
    required this.isIdCardPending24h,
    this.initialScrollOffset = 0.0,
    this.bottomReserve = 96.0,
    this.isLoadingMore = false,
    this.onLoadMore,
    required this.onScrollOffsetChanged,
    required this.onOpenSearchFilter,
    required this.onQuickModeSelected,
    required this.onToggleCondition85,
    required this.onToggleFreebie,
    required this.onRetryFeed,
    required this.onOpenNextSemesterTab,
    required this.onListingTap,
    required this.onFavoriteTap,
    required this.onSubscribeCourseAlert,
    required this.onClearAllFilters,
    required this.onRemoveSingleChip,
    required this.onSelectSuggestedCourse,
    required this.onPostFirstBook,
    required this.onInviteClassmates,
    required this.onVerifyStudentTap,
    required this.onOpenGate403Demo,
  });

  /// Active search & filter criteria (`03-01`, `03-02`).
  final DiscoveryFilter filter;

  /// Loaded or offline-cached feed result (`M-DISC-01`).
  final DiscoveryFeedResult feedResult;

  /// Current favorite listing IDs (`Optimistic UI <100ms`).
  final Set<String> favoriteIds;

  /// Subscribed course codes for new listing alerts (`M-DISC-04`).
  final Set<String> subscribedAlerts;

  /// Shows `03-05` `CLS = 0` Skeleton during initial load.
  final bool isLoading;

  /// Shows `03-08` Offline Cache UI (`ST-08`).
  final bool isOffline;

  /// Verified status badge displayed in the account status strip.
  final bool isVerifiedStudent;

  /// Pending 24h ID card badge displayed in the account status strip.
  final bool isIdCardPending24h;

  /// Saved vertical scroll offset restored on Back (`NAV-05`).
  final double initialScrollOffset;

  /// Bottom safe-area + bottom-nav clearance.
  final double bottomReserve;

  /// True while loading the next Explore Feed page (`AUD-09`).
  final bool isLoadingMore;

  /// Triggered near bottom of feed when `feedResult.hasNext == true` (`AUD-09`).
  final VoidCallback? onLoadMore;

  /// Reports vertical scroll offset changes (`NAV-05`).
  final ValueChanged<double> onScrollOffsetChanged;

  /// Opens Search & Filter Bottom Sheet (`03-02`).
  final VoidCallback onOpenSearchFilter;

  /// Quick mode chip selection.
  final ValueChanged<ListingExchangeMode> onQuickModeSelected;

  /// Quick chip toggle for `Mới >= 85%`.
  final VoidCallback onToggleCondition85;

  /// Quick chip toggle for `Có đồ tặng kèm`.
  final VoidCallback onToggleFreebie;

  /// Retry callback for `03-08` Offline and `ST-07` Partial Banner Error.
  final VoidCallback onRetryFeed;

  /// Navigates to Tab 2 (`03-03` Next-Semester Recommendations).
  final VoidCallback onOpenNextSemesterTab;

  /// Opens Book Detail (`04-01` / `/books/:id`) preserving scroll & filter (`NAV-05`).
  final ValueChanged<ListingSummary> onListingTap;

  /// Toggles favorite heart (`< 100ms` Optimistic + rollback `RB-06`).
  final ValueChanged<ListingSummary> onFavoriteTap;

  /// Subscribes to course alerts (`03-04`, `M-DISC-04`).
  final VoidCallback onSubscribeCourseAlert;

  /// Resets all filters (`RB-01`, `03-04`).
  final VoidCallback onClearAllFilters;

  /// Removes a single filter chip (`03-04`).
  final ValueChanged<String> onRemoveSingleChip;

  /// Searches by a suggested related course code (`03-04`).
  final ValueChanged<String> onSelectSuggestedCourse;

  /// Triggers `"Đăng cuốn sách đầu tiên"` (`03-06` -> Gate `403` if unverified).
  final VoidCallback onPostFirstBook;

  /// Invites classmates (`03-06`).
  final VoidCallback onInviteClassmates;

  /// Opens `.edu.vn` verification or 24h pending progress.
  final VoidCallback onVerifyStudentTap;

  /// Opens Gate `403` (`02-13`) preview from unverified home banner.
  final VoidCallback onOpenGate403Demo;

  @override
  State<HomeExplorePage> createState() => _HomeExplorePageState();
}

class _HomeExplorePageState extends State<HomeExplorePage> {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController(
      initialScrollOffset: widget.initialScrollOffset,
    );
    _scrollController.addListener(_handleScroll);
  }

  @override
  void didUpdateWidget(covariant HomeExplorePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldF = oldWidget.filter;
    final newF = widget.filter;
    final filterChanged = oldF.query != newF.query ||
        oldF.mode != newF.mode ||
        oldF.minCondition85 != newF.minCondition85 ||
        oldF.hasFreebie != newF.hasFreebie ||
        oldF.lowHighlight != newF.lowHighlight ||
        oldF.campusId != newF.campusId ||
        oldF.courseCodeFilter != newF.courseCodeFilter;
    if (filterChanged && _scrollController.hasClients) {
      _scrollController.jumpTo(0.0);
      widget.onScrollOffsetChanged(0.0);
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    widget.onScrollOffsetChanged(_scrollController.offset);
    final position = _scrollController.position;
    if (widget.feedResult.hasNext &&
        !widget.isLoadingMore &&
        !widget.isOffline &&
        position.pixels >= position.maxScrollExtent - 240) {
      widget.onLoadMore?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);

    final String viewKey = widget.isLoading
        ? 'skeleton'
        : widget.feedResult.isNewCampusEmpty && !widget.isOffline
            ? 'new-campus-empty'
            : (widget.feedResult.items.isEmpty && !widget.isOffline)
                ? 'search-empty'
                : 'feed';

    return SingleChildScrollView(
      key: const ValueKey<String>('home_explore_scroll_view'),
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(
        UniBookSpacing.gutter,
        12,
        UniBookSpacing.gutter,
        widget.bottomReserve,
      ),
      child: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : UniBookMotionTokens.fadeStandard,
        switchInCurve: UniBookMotionTokens.fadeStandardCurve,
        switchOutCurve: UniBookMotionTokens.fadeStandardCurve,
        child: switch (viewKey) {
          'skeleton' => const KeyedSubtree(
              key: ValueKey<String>('explore_skeleton_view'),
              child: DiscoverySkeletonView(),
            ),
          _ => Column(
              key: ValueKey<String>('explore_content_$viewKey'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _AccountStatusStrip(
                  isVerified: widget.isVerifiedStudent,
                  isIdCardPending24h: widget.isIdCardPending24h,
                  onVerifyTap: widget.onVerifyStudentTap,
                  onGate403Tap: widget.onOpenGate403Demo,
                ),
                const SizedBox(height: 10),
                if (widget.isOffline) ...<Widget>[
                  UniBookAlertBanner.offline(
                    key: const ValueKey<String>('discovery_offline_banner'),
                    title: 'Bạn đang ngoại tuyến • Hiển thị dữ liệu đã lưu',
                    message:
                        'Các sách đã lưu cục bộ vẫn xem được rõ nét; tìm kiếm và lọc tạm khóa.',
                    retryLabel: 'Thử lại',
                    onRetry: widget.onRetryFeed,
                  ),
                  const SizedBox(height: 10),
                ],
                IgnorePointer(
                  ignoring: widget.isOffline,
                  child: Opacity(
                    opacity: widget.isOffline ? 0.5 : 1.0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        UniBookSearchBar.trigger(
                          key: const ValueKey<String>(
                            'explore_search_bar_trigger',
                          ),
                          hintText: widget.filter.query.trim().isNotEmpty
                              ? widget.filter.query.trim()
                              : 'Tìm giáo trình, mã môn CO2003...',
                          activeFilterCount: widget.filter.activeFilterCount,
                          onTap: widget.onOpenSearchFilter,
                          onFilterTap: widget.onOpenSearchFilter,
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: <Widget>[
                              UniBookFilterChip(
                                key: const ValueKey<String>('quick_chip_all'),
                                label: 'Tất cả',
                                selected: widget.filter.mode ==
                                        ListingExchangeMode.all &&
                                    !widget.filter.minCondition85 &&
                                    !widget.filter.hasFreebie,
                                onTap: () => widget.onQuickModeSelected(
                                  ListingExchangeMode.all,
                                ),
                              ),
                              const SizedBox(width: 8),
                              UniBookFilterChip(
                                key: const ValueKey<String>('quick_chip_sell'),
                                label: 'Bán lại',
                                selected:
                                    widget.filter.mode == ListingExchangeMode.sell,
                                onTap: () => widget.onQuickModeSelected(
                                  ListingExchangeMode.sell,
                                ),
                              ),
                              const SizedBox(width: 8),
                              UniBookFilterChip(
                                key: const ValueKey<String>('quick_chip_swap'),
                                label: 'Trao đổi 1-1',
                                selected:
                                    widget.filter.mode == ListingExchangeMode.swap,
                                onTap: () => widget.onQuickModeSelected(
                                  ListingExchangeMode.swap,
                                ),
                              ),
                              const SizedBox(width: 8),
                              UniBookFilterChip(
                                key: const ValueKey<String>(
                                  'quick_chip_freebie',
                                ),
                                label: 'Tặng 0đ',
                                selected: widget.filter.mode ==
                                    ListingExchangeMode.freebie,
                                onTap: () => widget.onQuickModeSelected(
                                  ListingExchangeMode.freebie,
                                ),
                              ),
                              const SizedBox(width: 8),
                              UniBookFilterChip(
                                key: const ValueKey<String>('quick_chip_cond85'),
                                label: 'Mới >= 85%',
                                selected: widget.filter.minCondition85,
                                onTap: widget.onToggleCondition85,
                              ),
                              const SizedBox(width: 8),
                              UniBookFilterChip(
                                key: const ValueKey<String>(
                                  'quick_chip_gift',
                                ),
                                label: 'Có tặng kèm',
                                selected: widget.filter.hasFreebie,
                                onTap: widget.onToggleFreebie,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (viewKey == 'new-campus-empty')
                  NewCampusEmptyView(
                    campusDomainHint: 'Chỉ sinh viên @ueh.edu.vn được tham gia',
                    onPostFirstBook: widget.onPostFirstBook,
                    onInviteClassmates: widget.onInviteClassmates,
                  )
                else if (viewKey == 'search-empty')
                  SearchEmptyNotifyView(
                    filter: widget.filter,
                    isAlertSubscribed: widget.subscribedAlerts.contains(
                      widget.filter.query.trim().toUpperCase(),
                    ),
                    onSubscribeAlert: widget.onSubscribeCourseAlert,
                    onClearAllFilters: widget.onClearAllFilters,
                    onRemoveSingleChip: widget.onRemoveSingleChip,
                    onSelectSuggestedCourse: widget.onSelectSuggestedCourse,
                  )
                else ...<Widget>[
                  if (!widget.isOffline) ...<Widget>[
                    if (widget.feedResult.hasPartialBannerError)
                      UniBookAlertBanner.partialError(
                        key: const ValueKey<String>(
                          'discovery_partial_banner_error',
                        ),
                        title: 'Không thể tải gợi ý Kỳ 2 lúc này',
                        message:
                            'Lưới giáo trình bên dưới vẫn hoạt động bình thường. Bạn có thể thử tải lại khối này.',
                        onRetry: widget.onRetryFeed,
                      )
                    else
                      _NextSemesterBannerCard(
                        matchCount: widget.feedResult.nextSemesterMatchCount,
                        onTap: widget.onOpenNextSemesterTab,
                      ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          widget.isOffline
                              ? '${widget.feedResult.items.where((e) => e.isCachedOffline).length} giáo trình sẵn sàng xem offline'
                              : '${widget.feedResult.items.length} giáo trình phù hợp',
                          style: text.captionTimestamp.tabularNums.copyWith(
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (widget.isOffline)
                        UniBookBadge.verifiedStudent(
                          'Local Cache',
                          showIcon: false,
                        )
                      else if (widget.filter.hasActiveFilters)
                        UniBookSpringPressable(
                          key: const ValueKey<String>(
                            'explore_clear_filters_inline',
                          ),
                          onTap: widget.onClearAllFilters,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: UniBookSpacing.minTouchTarget,
                              minHeight: UniBookSpacing.minTouchTarget,
                            ),
                            child: Center(
                              widthFactor: 1,
                              heightFactor: 1,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                child: Text(
                                  'Xóa bộ lọc',
                                  style: text.captionTimestamp.copyWith(
                                    color: tokens.brandPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildTwoColumnGrid(context),
                ],
              ],
            ),
        },
      ),
    );
  }

  Widget _buildTwoColumnGrid(BuildContext context) {
    final items = widget.feedResult.items;
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      final left = items[i];
      final right = i + 1 < items.length ? items[i + 1] : null;
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < items.length ? 12 : 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: _buildListingCard(context, left, i)),
              const SizedBox(width: 12),
              Expanded(
                child: right == null
                    ? const SizedBox.shrink()
                    : _buildListingCard(context, right, i + 1),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  Widget _buildListingCard(
    BuildContext context,
    ListingSummary item,
    int index,
  ) {
    final isFav = widget.favoriteIds.contains(item.id);
    final isOfflineDimmed = widget.isOffline && !item.isCachedOffline;
    final badges = <Widget>[
      UniBookBadge.condition(item.conditionPercent),
      UniBookBadge.highlight(item.highlightLabel),
      if (item.freebieLabel != null && item.freebieLabel!.isNotEmpty)
        UniBookBadge.freebie(item.freebieLabel!),
      if (widget.isOffline && item.isCachedOffline)
        UniBookBadge.verifiedStudent('Đã lưu', showIcon: false),
    ];

    final card = UniBookTextbookGridCard(
      key: ValueKey<String>('explore_book_card_${item.id}'),
      courseCode: item.courseCode,
      title: item.title,
      coverShortTitle: item.coverShortTitle,
      coverSubtitle: item.coverSubtitle,
      coverImageUrl: item.coverImageUrl,
      paletteName: item.paletteName,
      priceLabel: item.mode == ListingExchangeMode.swap
          ? (item.exchangeLabel ?? 'Nhận trao đổi')
          : item.formattedPrice,
      isExchange: item.mode == ListingExchangeMode.swap,
      badges: badges,
      sellerName: item.sellerName,
      sellerInitials: item.sellerInitials,
      isSellerVerified: item.isSellerVerified,
      sellerRating: item.sellerRating,
      useWarmSellerAvatar: item.useWarmSellerAvatar,
      isFavorite: isFav,
      showFavoriteButton: !widget.isOffline,
      opacity: isOfflineDimmed ? 0.5 : 1.0,
      onFavoriteTap: () => widget.onFavoriteTap(item),
      onTap: isOfflineDimmed ? null : () => widget.onListingTap(item),
    );

    return UniBookStaggerEntrance(
      index: index,
      child: card,
    );
  }
}

class _AccountStatusStrip extends StatelessWidget {
  const _AccountStatusStrip({
    required this.isVerified,
    required this.isIdCardPending24h,
    required this.onVerifyTap,
    required this.onGate403Tap,
  });

  final bool isVerified;
  final bool isIdCardPending24h;
  final VoidCallback onVerifyTap;
  final VoidCallback onGate403Tap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                if (isVerified)
                  UniBookBadge.verifiedStudent('Verified Student')
                else if (isIdCardPending24h)
                  UniBookBadge.highlight('Đang duyệt Thẻ SV (24h)')
                else
                  UniBookBadge.highlight('Guest Read-Only'),
                Text(
                  isVerified
                      ? 'Sẵn sàng mua bán & đổi 1-1'
                      : isIdCardPending24h
                          ? 'Đang xem trước giáo trình'
                          : 'Chỉ đọc • Xác minh để chat & đăng',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.captionTimestamp.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (!isVerified) ...<Widget>[
            const SizedBox(width: 8),
            UniBookSpringPressable(
              key: const ValueKey<String>('home_test_gate_403_button'),
              onTap: onGate403Tap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: UniBookSpacing.minTouchTarget,
                  minHeight: UniBookSpacing.minTouchTarget,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.brandPrimarySoft,
                      borderRadius: UniBookRadius.pillBorderRadius,
                    ),
                    child: Text(
                      'Xác minh',
                      style: text.captionTimestamp.copyWith(
                        color: tokens.brandPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NextSemesterBannerCard extends StatelessWidget {
  const _NextSemesterBannerCard({
    required this.matchCount,
    required this.onTap,
  });

  final int matchCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return UniBookSpringPressable(
      key: const ValueKey<String>('explore_next_semester_banner'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.brandPrimarySoft,
          borderRadius: UniBookRadius.cardBorderRadius,
          border: Border.all(
            color: tokens.brandPrimary.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: UniBookIcon(
                'auto_awesome',
                size: 20,
                color: tokens.brandPrimary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Gợi ý tự động theo môn Kỳ 2',
                    style: text.cardTitle.copyWith(fontSize: 13.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$matchCount giáo trình khớp các mã môn bạn đã chọn',
                    style: text.captionTimestamp.tabularNums.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            UniBookIcon(
              'arrow_forward',
              size: 18,
              color: tokens.brandPrimary,
            ),
          ],
        ),
      ),
    );
  }
}
