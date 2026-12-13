import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../domain/book_detail_repository.dart';

/// Covers Cluster 5 textbook detail screens (`04-01` Transparent Detail,
/// `04-04` CLS=0 Loading Skeleton, `04-05` Sold + Alternatives,
/// `04-06` Offline Read-only Cache, `04-07` `404` Recovery + `ST-07` Partial Error).
class BookDetailPage extends StatefulWidget {
  /// Creates a [BookDetailPage].
  const BookDetailPage({
    super.key,
    required this.listingId,
    required this.isLoading,
    required this.isOffline,
    required this.isNotFound404,
    this.detail,
    this.alternatives = const <BookAlternativeItem>[],
    this.errorMessage,
    required this.onBack,
    required this.onGoHome,
    required this.onRetryLoad,
    required this.onRetrySellerSection,
    required this.onToggleFavorite,
    required this.onOpenHighlightInspector,
    required this.onPrimaryChatTap,
    required this.onAlternativeTap,
    required this.onSearchSameCourse,
    required this.onReportIssue,
    this.onShareTap,
    this.onSellerTap,
  });

  /// Active listing identifier.
  final String listingId;

  /// Displays `04-04` CLS=0 skeleton while true.
  final bool isLoading;

  /// True when displaying `04-06` offline read-only cache or network error.
  final bool isOffline;

  /// True when listing returned `404` (`04-07`).
  final bool isNotFound404;

  /// Full textbook detail payload when loaded or cached.
  final BookDetailData? detail;

  /// Same-course replacement suggestions (`M-BOOK-02`) for `04-05` / `04-07`.
  final List<BookAlternativeItem> alternatives;

  /// Optional error copy shown when neither remote nor cache loaded.
  final String? errorMessage;

  /// Back navigation preserving `NAV-05` scroll & filter in `03-01`.
  final VoidCallback onBack;

  /// Home recovery navigation (`04-07`).
  final VoidCallback onGoHome;

  /// Full reload action (`04-06` reconnect / error recovery).
  final VoidCallback onRetryLoad;

  /// Localized `ST-07` seller-block retry action (`04-07`).
  final VoidCallback onRetrySellerSection;

  /// Optimistic `<100ms` favorite toggle (`M-BOOK-03`, `RB-06`).
  final VoidCallback onToggleFavorite;

  /// Opens `04-02` Highlight Inspector with Hero animation at selected page index.
  final ValueChanged<int> onOpenHighlightInspector;

  /// Primary sticky CTA (`Liên hệ qua Chat` / Gate `403`).
  final VoidCallback onPrimaryChatTap;

  /// Opens a recommended replacement listing (`04-05` / `04-07`).
  final ValueChanged<BookAlternativeItem> onAlternativeTap;

  /// Searches Explore Feed filtered to [courseCode] (`04-07`).
  final ValueChanged<String> onSearchSameCourse;

  /// Reports inaccurate photo or listing condition (`flag`).
  final VoidCallback onReportIssue;

  /// Optional share trigger.
  final VoidCallback? onShareTap;

  /// Optional tap handler opening seller public profile (`07-06`).
  final VoidCallback? onSellerTap;

  @override
  State<BookDetailPage> createState() => _BookDetailPageState();
}

class _BookDetailPageState extends State<BookDetailPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _heartController;
  int _selectedSlideIndex = 0;

  @override
  void initState() {
    super.initState();
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void didUpdateWidget(covariant BookDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldFav = oldWidget.detail?.isFavorite ?? false;
    final newFav = widget.detail?.isFavorite ?? false;
    if (!oldFav && newFav) {
      if (UniBookMotionPolicy.shouldReduceMotion(context)) {
        _heartController.value = 1.0;
      } else {
        _heartController.forward(from: 0.0);
      }
    }
    if (oldWidget.listingId != widget.listingId) {
      _selectedSlideIndex = 0;
    }
  }

  @override
  void dispose() {
    _heartController.dispose();
    super.dispose();
  }

  void _handleHeartTap() {
    if (!widget.isOffline && !UniBookMotionPolicy.shouldReduceMotion(context)) {
      _heartController.forward(from: 0.0);
    }
    widget.onToggleFavorite();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return UniBookScaffold(
        ambientGlow: true,
        topBar: UniBookTopBar.subpage(
          title: 'Đang tải giáo trình...',
          frosted: true,
          onBack: widget.onBack,
        ),
        body: const BookDetailSkeletonView(
          key: ValueKey<String>('book_detail_skeleton_view'),
        ),
      );
    }

    if (widget.isNotFound404) {
      final courseCode =
          widget.listingId.toUpperCase().contains('MT') ? 'MT2013' : 'CO2003';
      return UniBookScaffold(
        ambientGlow: true,
        topBar: UniBookTopBar.subpage(
          title: 'Chi tiết giáo trình',
          frosted: true,
          onBack: widget.onBack,
          trailing: _HomeQuickButton(onPressed: widget.onGoHome),
        ),
        body: _BookRemoved404View(
          key: const ValueKey<String>('book_detail_404_view'),
          courseCode: courseCode,
          message: widget.errorMessage ??
              'Người bán có thể đã gỡ tin hoặc sách đã được xử lý xong. Bạn vẫn có thể xem các cuốn cùng môn $courseCode bên dưới.',
          alternatives: widget.alternatives,
          onSearchSameCourse: () => widget.onSearchSameCourse(courseCode),
          onGoHome: widget.onGoHome,
          onAlternativeTap: widget.onAlternativeTap,
        ),
      );
    }

    final detail = widget.detail;
    if (detail == null) {
      return UniBookScaffold(
        ambientGlow: true,
        topBar: UniBookTopBar.subpage(
          title: 'Chi tiết giáo trình',
          frosted: true,
          onBack: widget.onBack,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(UniBookSpacing.gutter),
            child: UniBookEmptyState(
              iconName: 'cloud_off',
              headline: 'Chưa thể tải thông tin sách',
              body: widget.errorMessage ??
                  'Không có bản lưu ngoại tuyến cho giáo trình này. Vui lòng thử kết nối lại.',
              primaryLabel: 'Thử lại',
              onPrimaryPressed: widget.onRetryLoad,
              secondaryLabel: 'Quay lại Khám phá',
              onSecondaryPressed: widget.onBack,
            ),
          ),
        ),
      );
    }

    final isSold = detail.status == BookListingStatus.sold;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);
    final tokens = context.uniTokens;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: widget.isOffline
            ? 'Đã lưu ngoại tuyến'
            : '${detail.courseCode} • Chi tiết sách',
        frosted: true,
        onBack: widget.onBack,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (widget.onShareTap != null)
              _HeaderCircleAction(
                key: const ValueKey<String>('book_detail_share_button'),
                iconName: 'share',
                semanticsLabel: 'Chia sẻ tin sách',
                onPressed: widget.onShareTap!,
              ),
            const SizedBox(width: 6),
            if (!widget.isOffline && !isSold)
              _HeaderReportPill(
                key: const ValueKey<String>('book_detail_report_button'),
                onPressed: widget.onReportIssue,
              ),
          ],
        ),
      ),
      bottomBar: _buildStickyBottomBar(
        context,
        detail: detail,
        isSold: isSold,
        isOffline: widget.isOffline,
        reduceMotion: reduceMotion,
      ),
      body: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : UniBookMotionTokens.fadeStandard,
        switchInCurve: UniBookMotionTokens.fadeStandardCurve,
        child: isSold
            ? _BookSoldView(
                key: ValueKey<String>('book_sold_view_${detail.id}'),
                detail: detail,
                alternatives: widget.alternatives,
                onAlternativeTap: widget.onAlternativeTap,
              )
            : _BookTransparentBody(
                key: ValueKey<String>(
                  'book_detail_body_${detail.id}_${widget.isOffline}',
                ),
                detail: detail,
                isOffline: widget.isOffline,
                selectedSlideIndex: _selectedSlideIndex,
                onSlideChanged: (idx) => setState(() => _selectedSlideIndex = idx),
                onInspectPage: widget.onOpenHighlightInspector,
                onRetryLoad: widget.onRetryLoad,
                onRetrySellerSection: widget.onRetrySellerSection,
                onSellerTap: widget.onSellerTap,
                surfaceBackground: Theme.of(context).colorScheme.surface,
                borderSubtle: tokens.borderSubtle,
              ),
      ),
    );
  }

  Widget _buildStickyBottomBar(
    BuildContext context, {
    required BookDetailData detail,
    required bool isSold,
    required bool isOffline,
    required bool reduceMotion,
  }) {
    final tokens = context.uniTokens;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final favHeartColor = tokens.peach.text;

    return Container(
      padding: EdgeInsets.fromLTRB(
        UniBookSpacing.gutter,
        12,
        UniBookSpacing.gutter,
        12 + bottomSafe,
      ),
      decoration: BoxDecoration(
        color: tokens.stickyGlass,
        border: Border(top: BorderSide(color: tokens.borderSubtle)),
        boxShadow: context.isDarkMode
            ? null
            : const <BoxShadow>[
                BoxShadow(
                  color: UniBookColors.shadowInkLight,
                  blurRadius: 14,
                  offset: Offset(0, -4),
                ),
              ],
      ),
      child: isSold
          ? UniBookButton(
              key: const ValueKey<String>('book_sold_disabled_cta'),
              label: 'Sách đã kết thúc giao dịch',
              leadingIcon: 'lock',
              variant: UniBookButtonVariant.secondary,
              onPressed: null,
            )
          : isOffline
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Cần kết nối mạng để mở chat với người bán.',
                        textAlign: TextAlign.center,
                        style: context.uniText.captionTimestamp.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: UniBookButton(
                            key: const ValueKey<String>(
                              'book_offline_reconnect_button',
                            ),
                            label: 'Thử kết nối lại',
                            leadingIcon: 'sync',
                            variant: UniBookButtonVariant.outline,
                            onPressed: widget.onRetryLoad,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: UniBookButton(
                            key: const ValueKey<String>(
                              'book_offline_chat_disabled',
                            ),
                            label: 'Liên hệ qua Chat',
                            leadingIcon: 'chat_bubble_outline',
                            onPressed: null,
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Row(
                  children: <Widget>[
                    Semantics(
                      button: true,
                      toggled: detail.isFavorite,
                      label: detail.isFavorite
                          ? 'Bỏ yêu thích'
                          : 'Thả tim giáo trình',
                      child: UniBookSpringPressable(
                        key: const ValueKey<String>(
                          'book_detail_favorite_button',
                        ),
                        onTap: _handleHeartTap,
                        child: AnimatedBuilder(
                          animation: _heartController,
                          builder: (context, child) {
                            final scale = _heartController.isAnimating &&
                                    !reduceMotion
                                ? 1.0 +
                                    0.18 *
                                        Curves.easeOutBack.transform(
                                          _heartController.value,
                                        )
                                : 1.0;
                            return Transform.scale(scale: scale, child: child);
                          },
                          child: Container(
                            width: UniBookSpacing.controlHeight,
                            height: UniBookSpacing.controlHeight,
                            decoration: BoxDecoration(
                              color: detail.isFavorite
                                  ? tokens.peach.bg
                                  : tokens.surfaceSubtle,
                              borderRadius: UniBookRadius.inputBorderRadius,
                              border: Border.all(
                                color: detail.isFavorite
                                    ? tokens.peach.accent
                                    : tokens.borderDefault,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: UniBookIcon(
                              'favorite',
                              size: 22,
                              color: detail.isFavorite
                                  ? favHeartColor
                                  : tokens.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: UniBookButton(
                        key: const ValueKey<String>(
                          'book_detail_primary_chat_cta',
                        ),
                        label: detail.mode == ListingExchangeMode.swap
                            ? 'Đề xuất đổi 1–1'
                            : 'Liên hệ qua Chat',
                        leadingIcon: detail.mode == ListingExchangeMode.swap
                            ? 'swap_horiz'
                            : 'chat_bubble',
                        onPressed: widget.onPrimaryChatTap,
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _BookTransparentBody extends StatelessWidget {
  const _BookTransparentBody({
    super.key,
    required this.detail,
    required this.isOffline,
    required this.selectedSlideIndex,
    required this.onSlideChanged,
    required this.onInspectPage,
    required this.onRetryLoad,
    required this.onRetrySellerSection,
    this.onSellerTap,
    required this.surfaceBackground,
    required this.borderSubtle,
  });

  final BookDetailData detail;
  final bool isOffline;
  final int selectedSlideIndex;
  final ValueChanged<int> onSlideChanged;
  final ValueChanged<int> onInspectPage;
  final VoidCallback onRetryLoad;
  final VoidCallback onRetrySellerSection;
  final VoidCallback? onSellerTap;
  final Color surfaceBackground;
  final Color borderSubtle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final pages = detail.highlightPages;
    final clampedIdx =
        selectedSlideIndex < pages.length ? selectedSlideIndex : 0;
    final activePage = pages.isEmpty ? null : pages[clampedIdx];
    final originalFormatted = detail.formattedOriginalPrice;

    return SingleChildScrollView(
      key: const ValueKey<String>('book_detail_scroll_view'),
      padding: const EdgeInsets.fromLTRB(
        UniBookSpacing.gutter,
        12,
        UniBookSpacing.gutter,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (isOffline) ...<Widget>[
            UniBookAlertBanner.offline(
              key: const ValueKey<String>('book_detail_offline_banner'),
              title: 'Bạn đang ngoại tuyến',
              message: 'Hiển thị thông tin sách đã lưu trên bộ nhớ máy (chế độ chỉ đọc).',
              retryLabel: 'Thử lại',
              onRetry: onRetryLoad,
            ),
            const SizedBox(height: 12),
          ],
          // Hero Cover & Highlight Peek Showcase (`04-01` -> `04-02`).
          _HeroBookShowcase(
            detail: detail,
            activePage: activePage,
            selectedIndex: clampedIdx,
            totalSlides: pages.length,
            isOffline: isOffline,
            onSlideChanged: onSlideChanged,
            onInspectTap: () => onInspectPage(clampedIdx),
          ),
          const SizedBox(height: 14),
          // Course Code + Condition + Timestamp row.
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              UniBookBadge.courseCode(detail.courseCode),
              UniBookBadge.condition(detail.conditionPercent),
              Text(
                detail.postedAgoLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.captionTimestamp.copyWith(
                  color: tokens.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            detail.title,
            style: text.screenTitle.copyWith(fontSize: 18, height: 24 / 18),
          ),
          const SizedBox(height: 10),
          // Price + Swap pill row.
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                detail.formattedPrice,
                style: text.displayHero.tabularNums.copyWith(
                  fontSize: 22,
                  color: tokens.brandPrimary,
                ),
              ),
              if (originalFormatted != null && detail.priceVnd > 0)
                Text(
                  originalFormatted,
                  style: text.badgeMetadata.tabularNums.copyWith(
                    color: tokens.textMuted,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              if (detail.exchangeTargetLabel != null)
                UniBookBadge.swap(detail.exchangeTargetLabel!),
            ],
          ),
          const SizedBox(height: 14),
          // Condition & Highlight Breakdown + Freebie Card.
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surfaceBackground,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    UniBookIcon(
                      'menu_book',
                      size: 18,
                      color: tokens.brandPrimary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Minh bạch tình trạng sách',
                        style: text.cardTitle,
                      ),
                    ),
                    if (isOffline)
                      UniBookBadge.verifiedStudent(
                        'Đã lưu cục bộ',
                        showIcon: false,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  detail.conditionDescription,
                  style: text.bodyRegular.copyWith(
                    fontSize: 13.5,
                    color: tokens.textSecondary,
                  ),
                ),
                if (pages.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Divider(height: 1, color: borderSubtle),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      UniBookIcon(
                        'edit_note',
                        size: 16,
                        color: tokens.peach.text,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Những trang đã đánh dấu:',
                          style: text.cardTitle.copyWith(fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: UniBookSpringPressable(
                          key: const ValueKey<String>(
                            'book_detail_inspect_pages_link',
                          ),
                          onTap: () => onInspectPage(
                            pages.indexWhere((p) => !p.isCover) >= 0
                                ? pages.indexWhere((p) => !p.isCover)
                                : 0,
                          ),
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
                                  horizontal: 6,
                                  vertical: 6,
                                ),
                                child: Text(
                                  'Soi trang 1.5× →',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.badgeMetadata.copyWith(
                                    color: tokens.brandPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: pages.asMap().entries.map((entry) {
                      final pageIdx = entry.key;
                      final p = entry.value;
                      return InkWell(
                        key: ValueKey<String>('highlight_chip_${p.id}'),
                        borderRadius: UniBookRadius.pillBorderRadius,
                        onTap: () => onInspectPage(pageIdx),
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
                                vertical: 8,
                              ),
                          decoration: BoxDecoration(
                            color: tokens.sand.bg,
                            borderRadius: UniBookRadius.inputBorderRadius,
                            border: Border.all(
                              color: tokens.sand.accent.withValues(alpha: 0.7),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              UniBookIcon(
                                'draw',
                                size: 13,
                                color: tokens.sand.text,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  p.chipSummary,
                                  style: text.badgeMetadata.tabularNums
                                      .copyWith(
                                    fontSize: 11.5,
                                    color: tokens.sand.text,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                          ),
                        ),
                      );
                    }).toList(growable: false),
                  ),
                ],
                if (detail.freebieDescription != null &&
                    detail.freebieDescription!.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: tokens.peach.bg,
                      borderRadius: UniBookRadius.inputBorderRadius,
                      border: Border.all(
                        color: tokens.peach.accent.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        UniBookIcon(
                          'featured_seasonal_and_gifts',
                          size: 19,
                          color: tokens.peach.text,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Đồ tặng kèm theo giáo trình:',
                                style: text.cardTitle.copyWith(
                                  fontSize: 12.5,
                                  color: tokens.peach.text,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                detail.freebieDescription!,
                                style: text.bodyRegular.tabularNums.copyWith(
                                  fontSize: 12,
                                  color: tokens.peach.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Seller card OR localized ST-07 Partial Error Retry Card (`04-07`).
          if (detail.partialSellerErrorMessage != null || detail.seller == null)
            UniBookAlertBanner.partialError(
              key: const ValueKey<String>('book_detail_partial_error_card'),
              title: 'Khối thành phần: Đánh giá người bán liên quan',
              message: detail.partialSellerErrorMessage ??
                  'Không thể tải thông tin người bán lúc này.',
              errorCode: 'ST-07',
              retryLabel: 'Thử tải lại mục này',
              onRetry: onRetrySellerSection,
            )
          else
            Opacity(
              opacity: isOffline ? 0.55 : 1.0,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: surfaceBackground,
                  borderRadius: UniBookRadius.cardBorderRadius,
                  border: Border.all(color: borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    UniBookSellerRow(
                      displayName: detail.seller!.displayName,
                      initials: detail.seller!.initials,
                      isVerified: detail.seller!.isVerified,
                      rating: detail.seller!.rating,
                      ratingCount: detail.seller!.ratingCount,
                      subtitle: isOffline
                          ? 'Cần kết nối mạng để gửi tin nhắn mới'
                          : detail.seller!.responseRateLabel,
                      campusBadgeLabel: detail.seller!.campusCohortBadge,
                      variant: UniBookSellerRowVariant.detailed,
                      useWarmAvatar: detail.seller!.useWarmAvatar,
                      onTap: isOffline ? null : onSellerTap,
                    ),
                    const SizedBox(height: 10),
                    Divider(height: 1, color: borderSubtle),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: detail.seller!.handoffSpots.map((spot) {
                        final isCod = spot.toLowerCase().contains('cod');
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isCod
                                ? tokens.surfaceSubtle
                                : tokens.brandPrimarySoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              UniBookIcon(
                                isCod ? 'local_shipping' : 'location_on',
                                size: 14,
                                color: isCod
                                    ? tokens.textSecondary
                                    : tokens.brandPrimary,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  spot,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.badgeMetadata.copyWith(
                                    fontSize: 11.5,
                                    color: isCod
                                        ? tokens.textSecondary
                                        : tokens.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(growable: false),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeroBookShowcase extends StatelessWidget {
  const _HeroBookShowcase({
    required this.detail,
    required this.activePage,
    required this.selectedIndex,
    required this.totalSlides,
    required this.isOffline,
    required this.onSlideChanged,
    required this.onInspectTap,
  });

  final BookDetailData detail;
  final HighlightPageDetail? activePage;
  final int selectedIndex;
  final int totalSlides;
  final bool isOffline;
  final ValueChanged<int> onSlideChanged;
  final VoidCallback onInspectTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final pageTagId = activePage?.id ?? 'cover';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GestureDetector(
          key: const ValueKey<String>('book_detail_hero_preview'),
          onTap: onInspectTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 204),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  tokens.brandPrimarySoft,
                  Theme.of(context).colorScheme.surface,
                  tokens.peach.bg.withValues(alpha: 0.7),
                ],
              ),
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Hero(
                      tag: 'book-highlight-${detail.id}-$pageTagId',
                      child: Material(
                        type: MaterialType.transparency,
                        child: _HeroPageVisual(
                          detail: detail,
                          activePage: activePage,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.sand.bg,
                              borderRadius: UniBookRadius.pillBorderRadius,
                              border: Border.all(color: tokens.sand.accent),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                UniBookIcon(
                                  'zoom_in',
                                  size: 13,
                                  color: tokens.sand.text,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Soi 1.5×',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.captionTimestamp.copyWith(
                                      color: tokens.sand.text,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            activePage?.chapterLabel ?? 'Bìa & Trang ghi chú',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.cardTitle.copyWith(fontSize: 13),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Chạm để phóng to nét mực thực tế',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.captionTimestamp.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surface
                          .withValues(alpha: 0.92),
                      borderRadius: UniBookRadius.pillBorderRadius,
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: Text(
                      isOffline
                          ? 'Đã lưu offline'
                          : '${selectedIndex + 1}/${totalSlides == 0 ? 1 : totalSlides} ảnh',
                      style: text.captionTimestamp.tabularNums.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (detail.highlightPages.length > 1) ...<Widget>[
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: detail.highlightPages.asMap().entries.map((entry) {
                final idx = entry.key;
                final page = entry.value;
                final isSelected = idx == selectedIndex;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InkWell(
                    key: ValueKey<String>('book_slide_tab_${page.id}'),
                    borderRadius: UniBookRadius.inputBorderRadius,
                    onTap: () => onSlideChanged(idx),
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: UniBookSpacing.minTouchTarget,
                        minHeight: UniBookSpacing.minTouchTarget,
                      ),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? tokens.brandPrimarySoft
                            : Theme.of(context).colorScheme.surface,
                        borderRadius: UniBookRadius.inputBorderRadius,
                        border: Border.all(
                          color: isSelected
                              ? tokens.brandPrimary
                              : tokens.borderDefault,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        page.pageNumberLabel,
                        style: text.captionTimestamp.tabularNums.copyWith(
                          color: isSelected
                              ? tokens.brandPrimary
                              : tokens.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(growable: false),
            ),
          ),
        ],
      ],
    );
  }
}

class _HeroPageVisual extends StatelessWidget {
  const _HeroPageVisual({
    required this.detail,
    required this.activePage,
  });

  final BookDetailData detail;
  final HighlightPageDetail? activePage;

  @override
  Widget build(BuildContext context) {
    final fallback = activePage != null && !activePage!.isCover
        ? _MiniHighlightedPagePreview(page: activePage!)
        : UniBookBookCover(
            courseCode: detail.courseCode,
            shortTitle: detail.coverShortTitle,
            subtitle: detail.coverSubtitle,
            paletteName: detail.paletteName,
            size: UniBookBookCoverSize.hero,
          );

    final imageUrl = activePage?.imageUrl;
    if (imageUrl == null || imageUrl.isEmpty) {
      return fallback;
    }

    return ClipRRect(
      borderRadius: UniBookRadius.inputBorderRadius,
      child: SizedBox(
        width: 124,
        height: 164,
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
      ),
    );
  }
}

class _MiniHighlightedPagePreview extends StatelessWidget {
  const _MiniHighlightedPagePreview({required this.page});

  final HighlightPageDetail page;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Container(
      width: 124,
      height: 164,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: tokens.sand.bg,
        borderRadius: UniBookRadius.inputBorderRadius,
        border: Border.all(color: tokens.sand.accent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(
            page.pageNumberLabel.toUpperCase(),
            style: text.captionTimestamp.tabularNums.copyWith(
              color: tokens.sand.text,
              fontWeight: FontWeight.w700,
            ),
          ),
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: tokens.peach.bg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: tokens.peach.accent),
            ),
            child: Text(
              page.highlightNotePeach,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: text.captionTimestamp.copyWith(
                fontSize: 11,
                color: tokens.peach.text,
              ),
            ),
          ),
          Text(
            page.highlightFormulaSand,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.captionTimestamp.copyWith(
              fontSize: 11,
              color: tokens.sand.text,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BookSoldView extends StatelessWidget {
  const _BookSoldView({
    super.key,
    required this.detail,
    required this.alternatives,
    required this.onAlternativeTap,
  });

  final BookDetailData detail;
  final List<BookAlternativeItem> alternatives;
  final ValueChanged<BookAlternativeItem> onAlternativeTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        UniBookSpacing.gutter,
        12,
        UniBookSpacing.gutter,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.brandPrimarySoft,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(
                color: tokens.brandPrimary.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: tokens.brandPrimary,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: UniBookIcon(
                    'check_circle',
                    size: 18,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Sách này đã có sinh viên nhận',
                        style: text.cardTitle,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Người bán đã hoàn tất giao dịch. Bạn có thể xem các cuốn cùng môn ${detail.courseCode} bên dưới.',
                        style: text.badgeMetadata.copyWith(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Opacity(
            opacity: 0.65,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: UniBookRadius.cardBorderRadius,
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Row(
                children: <Widget>[
                  Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      UniBookBookCover(
                        courseCode: detail.courseCode,
                        shortTitle: detail.coverShortTitle,
                        subtitle: detail.coverSubtitle,
                        paletteName: detail.paletteName,
                        size: UniBookBookCoverSize.list,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.textPrimary.withValues(alpha: 0.88),
                          borderRadius: UniBookRadius.pillBorderRadius,
                        ),
                        child: Text(
                          'Đã bán',
                          style: text.captionTimestamp.copyWith(
                            color: Theme.of(context).colorScheme.surface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Môn học ${detail.courseCode}',
                          style: text.captionTimestamp.copyWith(
                            color: tokens.brandPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          detail.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.cardTitle,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          detail.formattedPrice,
                          style: text.captionTimestamp.tabularNums.copyWith(
                            color: tokens.textMuted,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          _AlternativesSection(
            heading: 'Sách cùng môn ${detail.courseCode} đang mở bán',
            alternatives: alternatives,
            onAlternativeTap: onAlternativeTap,
          ),
        ],
      ),
    );
  }
}

class _BookRemoved404View extends StatelessWidget {
  const _BookRemoved404View({
    super.key,
    required this.courseCode,
    required this.message,
    required this.alternatives,
    required this.onSearchSameCourse,
    required this.onGoHome,
    required this.onAlternativeTap,
  });

  final String courseCode;
  final String message;
  final List<BookAlternativeItem> alternatives;
  final VoidCallback onSearchSameCourse;
  final VoidCallback onGoHome;
  final ValueChanged<BookAlternativeItem> onAlternativeTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        UniBookSpacing.gutter,
        14,
        UniBookSpacing.gutter,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              children: <Widget>[
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: tokens.sand.bg,
                    borderRadius: UniBookRadius.cardBorderRadius,
                    border: Border.all(color: tokens.sand.accent),
                  ),
                  alignment: Alignment.center,
                  child: UniBookIcon(
                    'search_off',
                    size: 28,
                    color: tokens.sand.text,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Tin giáo trình này không còn tồn tại',
                  textAlign: TextAlign.center,
                  style: text.screenTitle.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: text.bodyRegular.tabularNums.copyWith(
                    fontSize: 13,
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: UniBookButton(
                        key: const ValueKey<String>(
                          'book_404_search_course_button',
                        ),
                        label: 'Tìm $courseCode',
                        onPressed: onSearchSameCourse,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: UniBookButton(
                        key: const ValueKey<String>('book_404_go_home_button'),
                        label: 'Về trang chủ',
                        variant: UniBookButtonVariant.outline,
                        onPressed: onGoHome,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _AlternativesSection(
            heading: 'Gợi ý thay thế cùng môn $courseCode',
            alternatives: alternatives,
            onAlternativeTap: onAlternativeTap,
          ),
        ],
      ),
    );
  }
}

class _AlternativesSection extends StatelessWidget {
  const _AlternativesSection({
    required this.heading,
    required this.alternatives,
    required this.onAlternativeTap,
  });

  final String heading;
  final List<BookAlternativeItem> alternatives;
  final ValueChanged<BookAlternativeItem> onAlternativeTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                heading,
                style: text.sectionHeader.copyWith(fontSize: 15),
              ),
            ),
            const SizedBox(width: 8),
            UniBookBadge.verifiedStudent(
              '${alternatives.length} tin còn bán',
              showIcon: false,
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final alt in alternatives) ...<Widget>[
          UniBookTextbookListCard(
            key: ValueKey<String>('alternative_book_card_${alt.id}'),
            courseCode: alt.courseCode,
            title: alt.title,
            coverShortTitle: alt.coverShortTitle,
            coverSubtitle: alt.coverSubtitle,
            coverPublisherTag: alt.publisherTag,
            paletteName: alt.paletteName,
            priceLabel: alt.formattedPrice,
            isExchange: alt.mode == ListingExchangeMode.swap,
            conditionPercent: alt.conditionPercent,
            badges: <Widget>[
              UniBookBadge.condition(alt.conditionPercent),
              UniBookBadge.highlight(alt.highlightTag),
              if (alt.freebieTag != null) UniBookBadge.freebie(alt.freebieTag!),
            ],
            onTap: () => onAlternativeTap(alt),
            footerActions: Row(
              children: <Widget>[
                UniBookIcon('star', size: 15, color: tokens.sand.text),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${alt.sellerName} • ${alt.sellerRating.toStringAsFixed(1)} ★ • ${alt.campusLocation}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.captionTimestamp.tabularNums.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                UniBookButton(
                  label: 'Xem sách',
                  expanded: false,
                  height: UniBookSpacing.minTouchTarget,
                  trailingIcon: 'chevron_right',
                  onPressed: () => onAlternativeTap(alt),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// Exact `CLS = 0` loading skeleton mirroring `04-01` slots (`04-04`).
class BookDetailSkeletonView extends StatelessWidget {
  /// Creates a [BookDetailSkeletonView].
  const BookDetailSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(UniBookSpacing.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const UniBookSkeletonBox(height: 204, borderRadius: UniBookRadius.card),
          const SizedBox(height: 14),
          const Row(
            children: <Widget>[
              UniBookSkeletonBox(width: 76, height: 24, borderRadius: 12),
              SizedBox(width: 8),
              UniBookSkeletonBox(width: 88, height: 24, borderRadius: 12),
            ],
          ),
          const SizedBox(height: 10),
          const UniBookSkeletonBox(height: 22),
          const SizedBox(height: 6),
          const UniBookSkeletonBox(width: 190, height: 18),
          const SizedBox(height: 10),
          const UniBookSkeletonBox(width: 120, height: 28),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                UniBookSkeletonBox(width: 150, height: 16),
                SizedBox(height: 12),
                UniBookSkeletonBox(height: 14),
                SizedBox(height: 6),
                UniBookSkeletonBox(width: 220, height: 14),
                SizedBox(height: 12),
                UniBookSkeletonBox(height: 44),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: const Row(
              children: <Widget>[
                UniBookSkeletonBox(width: 44, height: 44, borderRadius: 22),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      UniBookSkeletonBox(width: 130, height: 14),
                      SizedBox(height: 6),
                      UniBookSkeletonBox(width: 170, height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCircleAction extends StatelessWidget {
  const _HeaderCircleAction({
    super.key,
    required this.iconName,
    required this.semanticsLabel,
    required this.onPressed,
  });

  final String iconName;
  final String semanticsLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: UniBookSpringPressable(
        onTap: onPressed,
        child: Container(
          width: UniBookSpacing.minTouchTarget,
          height: UniBookSpacing.minTouchTarget,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            shape: BoxShape.circle,
            border: Border.all(color: tokens.borderSubtle),
          ),
          alignment: Alignment.center,
          child: UniBookIcon(iconName, size: 19, color: tokens.textPrimary),
        ),
      ),
    );
  }
}

class _HomeQuickButton extends StatelessWidget {
  const _HomeQuickButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return _HeaderCircleAction(
      iconName: 'home',
      semanticsLabel: 'Về trang chủ',
      onPressed: onPressed,
    );
  }
}

class _HeaderReportPill extends StatelessWidget {
  const _HeaderReportPill({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Semantics(
      button: true,
      label: 'Báo lỗi tin đăng',
      child: UniBookSpringPressable(
        onTap: onPressed,
        child: Container(
          height: UniBookSpacing.minTouchTarget,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: tokens.alert.bg,
            borderRadius: UniBookRadius.pillBorderRadius,
            border: Border.all(
              color: tokens.alert.accent.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              UniBookIcon('flag', size: 15, color: tokens.alert.text),
              const SizedBox(width: 4),
              Text(
                'Báo lỗi',
                style: text.captionTimestamp.copyWith(
                  color: tokens.alert.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
