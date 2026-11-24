import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../domain/book_detail_repository.dart';
import 'widgets/book_detail_state_views.dart';

/// Covers `04-01` (Transparent Book Detail), `04-04` (`CLS = 0` Skeleton),
/// `04-05` (Sold + `M-BOOK-02` Alternatives), `04-06` (Offline Read-only Cache),
/// and `04-07` (`404` Recovery + `ST-07` Partial Error Retry).
class BookDetailPage extends StatefulWidget {
  /// Creates a [BookDetailPage].
  const BookDetailPage({
    super.key,
    required this.isLoading,
    required this.isOffline,
    required this.isNotFound404,
    required this.onBack,
    required this.onOpenHighlightInspector,
    required this.onToggleFavorite,
    required this.onPrimaryChatOrSwap,
    required this.onSelectAlternative,
    required this.onRetryFullLoad,
    required this.onRetryPartialSeller,
    required this.onReportMismatch,
    this.detail,
    this.alternatives = const <BookAlternativeItem>[],
    this.isLoadingAlternatives = false,
    this.alternativesError,
    this.isPartialSellerError = false,
    this.isRetryingSeller = false,
    this.errorMessage,
    this.onBackToExplore,
  });

  /// `04-04` loading skeleton state.
  final bool isLoading;

  /// `04-06` offline cache state.
  final bool isOffline;

  /// `04-07` 404 removed listing state.
  final bool isNotFound404;

  /// Loaded detail payload.
  final BookDetailData? detail;

  /// `M-BOOK-02` alternative textbooks.
  final List<BookAlternativeItem> alternatives;

  /// Loading indicator for alternatives.
  final bool isLoadingAlternatives;

  /// Optional alternatives error message.
  final String? alternativesError;

  /// `ST-07` seller partial error flag.
  final bool isPartialSellerError;

  /// Retry busy flag on partial error card.
  final bool isRetryingSeller;

  /// Error message for `404` or offline no-cache.
  final String? errorMessage;

  /// Back callback preserving `NAV-05` scroll & filter in `03-01`.
  final VoidCallback onBack;

  /// Opens `04-02` Highlight Page Inspector at highlight index.
  final ValueChanged<int> onOpenHighlightInspector;

  /// Optimistic favorite toggle callback (`springBouncySoft`).
  final VoidCallback onToggleFavorite;

  /// Primary CTA callback (*"Nhắn hỏi / Đề xuất đổi"* -> Gate `403`).
  final VoidCallback onPrimaryChatOrSwap;

  /// Navigates to an alternative textbook from `04-05` / `04-07`.
  final ValueChanged<BookAlternativeItem> onSelectAlternative;

  /// Retries full load (e.g. from offline mode `Thử lại`).
  final VoidCallback onRetryFullLoad;

  /// Retries seller section (`ST-07`).
  final VoidCallback onRetryPartialSeller;

  /// Triggered when tapping report/flag (`flag`).
  final VoidCallback onReportMismatch;

  /// Navigates directly to Explore feed when `404` recovery button is pressed.
  final VoidCallback? onBackToExplore;

  @override
  State<BookDetailPage> createState() => _BookDetailPageState();
}

class _BookDetailPageState extends State<BookDetailPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _heartController;

  @override
  void initState() {
    super.initState();
    _heartController = AnimationController.unbounded(
      vsync: this,
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _heartController.dispose();
    super.dispose();
  }

  void _triggerHeartBounce() {
    widget.onToggleFavorite();
    if (!mounted || UniBookMotionPolicy.shouldReduceMotion(context)) {
      _heartController.value = 1.0;
      return;
    }
    UniBookHaptics.lightImpact();
    _heartController.value = 0.82;
    _heartController.animateWith(
      SpringSimulation(
        UniBookMotionTokens.springBouncySoft,
        0.82,
        1.0,
        2.2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);
    final detail = widget.detail;

    final String viewKey = widget.isLoading
        ? 'skeleton'
        : widget.isNotFound404
            ? 'not-found-404'
            : detail == null
                ? 'offline-no-cache'
                : 'detail';

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: detail?.courseCode ??
            (widget.isNotFound404 ? 'Chi tiết giáo trình' : 'Chi tiết sách'),
        frosted: true,
        onBack: widget.onBack,
        trailing: detail == null || widget.isNotFound404
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _TopHeartButton(
                    key: const ValueKey<String>('book_detail_top_heart_button'),
                    scaleListenable: _heartController,
                    isFavorite: detail.isFavorite,
                    enabled: !widget.isOffline,
                    onTap: _triggerHeartBounce,
                  ),
                  Semantics(
                    button: true,
                    label: 'Báo cáo thông tin sai lệch',
                    child: SizedBox(
                      width: UniBookSpacing.minVisualTarget,
                      height: UniBookSpacing.minVisualTarget,
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkResponse(
                          key: const ValueKey<String>(
                            'book_detail_report_button',
                          ),
                          onTap: widget.isOffline
                              ? null
                              : widget.onReportMismatch,
                          radius: UniBookSpacing.minVisualTarget / 2,
                          child: Center(
                            child: UniBookIcon(
                              'flag',
                              size: 20,
                              color: widget.isOffline
                                  ? tokens.textMuted
                                  : tokens.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
      body: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : UniBookMotionTokens.fadeStandard,
        switchInCurve: UniBookMotionTokens.fadeStandardCurve,
        switchOutCurve: UniBookMotionTokens.fadeStandardCurve,
        child: switch (viewKey) {
          'skeleton' => const BookDetailSkeletonView(),
          'not-found-404' => BookRemoved404View(
              message: widget.errorMessage ??
                  'Giáo trình này đã được gỡ bỏ hoặc không còn tồn tại.',
              alternatives: widget.alternatives,
              isLoadingAlternatives: widget.isLoadingAlternatives,
              alternativesError: widget.alternativesError,
              onSelectAlternative: widget.onSelectAlternative,
              onBackToExplore: widget.onBackToExplore ?? widget.onBack,
              onRetryAlternatives: widget.onRetryFullLoad,
            ),
          'offline-no-cache' => Center(
              child: UniBookEmptyState(
                iconName: 'wifi_off',
                headline: 'Không có bản lưu ngoại tuyến',
                body: widget.errorMessage ??
                    'Bạn đang ngoại tuyến và cuốn sách này chưa được lưu cục bộ.',
                primaryLabel: 'Thử kết nối lại',
                primaryIconName: 'refresh',
                onPrimaryPressed: widget.onRetryFullLoad,
                secondaryLabel: 'Quay lại Khám phá',
                onSecondaryPressed: widget.onBackToExplore ?? widget.onBack,
              ),
            ),
          _ => _buildDetailBody(context, detail!),
        },
      ),
    );
  }

  Widget _buildDetailBody(BuildContext context, BookDetailData detail) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final isSold = detail.status == BookListingStatus.sold;

    return Column(
      key: ValueKey<String>('book_detail_content_${detail.id}'),
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              UniBookSpacing.gutter,
              12,
              UniBookSpacing.gutter,
              16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (widget.isOffline) ...<Widget>[
                  UniBookAlertBanner.offline(
                    key: const ValueKey<String>('book_detail_offline_banner'),
                    title: 'Chế độ ngoại tuyến (Chỉ đọc)',
                    message:
                        'Bạn vẫn xem được ảnh bìa và trang highlight đã lưu; chat & thả tim tạm khóa.',
                    retryLabel: 'Thử lại',
                    onRetry: widget.onRetryFullLoad,
                  ),
                  const SizedBox(height: 12),
                ],
                if (isSold) ...<Widget>[
                  Container(
                    key: const ValueKey<String>('book_detail_sold_banner'),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: tokens.sand.bg,
                      borderRadius: UniBookRadius.cardBorderRadius,
                      border: Border.all(color: tokens.sand.accent),
                    ),
                    child: Row(
                      children: <Widget>[
                        UniBookIcon(
                          'check_circle',
                          size: 20,
                          color: tokens.sand.text,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Giáo trình này đã được bán',
                                style: text.cardTitle.copyWith(
                                  fontSize: 13.5,
                                  color: tokens.sand.text,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Xem ngay các cuốn ${detail.courseCode} tương tự bên dưới để không lỡ kỳ học.',
                                style: text.captionTimestamp.copyWith(
                                  color: tokens.sand.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _HeroTransparencyHeaderCard(
                  detail: detail,
                  isSold: isSold,
                  onOpenHighlightInspector: widget.onOpenHighlightInspector,
                ),
                const SizedBox(height: 12),
                _ConditionAndHighlightCard(
                  detail: detail,
                  onInspectHighlightPage: widget.onOpenHighlightInspector,
                ),
                if (detail.freebies.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  _FreebiesCard(freebies: detail.freebies),
                ],
                const SizedBox(height: 12),
                Opacity(
                  opacity: widget.isOffline ? 0.55 : 1.0,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: UniBookRadius.cardBorderRadius,
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Ghi chú từ sinh viên đăng sách',
                          style: text.cardTitle.copyWith(fontSize: 13.5),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          detail.sellerNote,
                          style: text.bodyRegular.copyWith(
                            fontSize: 13,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (widget.isPartialSellerError)
                  PartialSellerErrorCard(
                    message:
                        'Kết nối tạm gián đoạn khi tải đánh giá sao của người bán. Bạn vẫn xem đầy đủ chi tiết sách ở trên.',
                    isRetrying: widget.isRetryingSeller,
                    onRetry: widget.onRetryPartialSeller,
                  )
                else
                  _SellerTrustCard(
                    seller: detail.sellerSummary,
                    dimmed: widget.isOffline,
                  ),
                if (isSold) ...<Widget>[
                  const SizedBox(height: 16),
                  BookAlternativesSection(
                    courseCode: detail.courseCode,
                    alternatives: widget.alternatives,
                    isLoading: widget.isLoadingAlternatives,
                    errorMessage: widget.alternativesError,
                    onRetry: widget.onRetryFullLoad,
                    onSelectAlternative: widget.onSelectAlternative,
                  ),
                ],
              ],
            ),
          ),
        ),
        _StickyBottomActionBar(
          detail: detail,
          isOffline: widget.isOffline,
          isSold: isSold,
          scaleListenable: _heartController,
          onToggleFavorite: _triggerHeartBounce,
          onPrimaryPressed: widget.onPrimaryChatOrSwap,
          onOpenHighlight: () => widget.onOpenHighlightInspector(0),
        ),
      ],
    );
  }
}

class _HeroTransparencyHeaderCard extends StatelessWidget {
  const _HeroTransparencyHeaderCard({
    required this.detail,
    required this.isSold,
    required this.onOpenHighlightInspector,
  });

  final BookDetailData detail;
  final bool isSold;
  final ValueChanged<int> onOpenHighlightInspector;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final firstHighlight = detail.highlightPages.isNotEmpty
        ? detail.highlightPages.first
        : null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Hero(
                tag: 'book-highlight-${detail.id}-0',
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    key: const ValueKey<String>('book_detail_hero_cover'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onOpenHighlightInspector(0),
                    child: Stack(
                      children: <Widget>[
                        Opacity(
                          opacity: isSold ? 0.65 : 1.0,
                          child: UniBookBookCover(
                            courseCode: detail.courseCode,
                            shortTitle: detail.coverShortTitle,
                            subtitle: detail.coverSubtitle,
                            paletteName: detail.paletteName,
                            size: UniBookBookCoverSize.hero,
                          ),
                        ),
                        Positioned(
                          left: 6,
                          right: 6,
                          bottom: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: UniBookColors.darkSurfaceSubtle
                                  .withValues(alpha: 0.90),
                              borderRadius: UniBookRadius.pillBorderRadius,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                const UniBookIcon(
                                  'zoom_in',
                                  size: 13,
                                  color: UniBookColors.darkTextPrimary,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Soi 1.5×',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.captionTimestamp.copyWith(
                                      color: UniBookColors.darkTextPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        UniBookBadge.courseCode(detail.courseCode),
                        if (isSold)
                          UniBookBadge.highlight('Đã bán')
                        else
                          UniBookBadge.verifiedStudent(
                            'Mới ${detail.conditionPercent}%',
                            showIcon: false,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      detail.title,
                      style: text.cardTitle.copyWith(fontSize: 15.5),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      detail.mode == ListingExchangeMode.swap
                          ? (detail.exchangeLabel ?? 'Nhận trao đổi 1–1')
                          : detail.formattedPrice,
                      style: text.priceExchange.copyWith(
                        fontSize: 18,
                        color: detail.mode == ListingExchangeMode.swap
                            ? tokens.peach.text
                            : tokens.brandPrimary,
                      ),
                    ),
                    if (firstHighlight != null) ...<Widget>[
                      const SizedBox(height: 8),
                      UniBookSpringPressable(
                        key: const ValueKey<String>(
                          'book_detail_inspect_15x_pill',
                        ),
                        onTap: () => onOpenHighlightInspector(0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.brandPrimarySoft,
                            borderRadius: UniBookRadius.inputBorderRadius,
                            border: Border.all(
                              color: tokens.brandPrimary.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              UniBookIcon(
                                'ink_highlighter',
                                size: 15,
                                color: tokens.brandPrimary,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Soi nét ${firstHighlight.pageRangeLabel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.badgeMetadata.copyWith(
                                    color: tokens.brandPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConditionAndHighlightCard extends StatelessWidget {
  const _ConditionAndHighlightCard({
    required this.detail,
    required this.onInspectHighlightPage,
  });

  final BookDetailData detail;
  final ValueChanged<int> onInspectHighlightPage;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Đánh giá minh bạch & Trang highlight',
                  style: text.cardTitle.copyWith(fontSize: 14),
                ),
              ),
              UniBookBadge.highlight(detail.highlightSummaryLabel),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            detail.conditionSummary,
            style: text.bodyRegular.copyWith(
              fontSize: 13,
              color: tokens.textSecondary,
            ),
          ),
          if (detail.highlightPages.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            for (var i = 0; i < detail.highlightPages.length; i++) ...<Widget>[
              Padding(
                padding: EdgeInsets.only(
                  bottom: i + 1 < detail.highlightPages.length ? 8 : 0,
                ),
                child: _HighlightRowTile(
                  index: i,
                  page: detail.highlightPages[i],
                  onTap: () => onInspectHighlightPage(i),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _HighlightRowTile extends StatelessWidget {
  const _HighlightRowTile({
    required this.index,
    required this.page,
    required this.onTap,
  });

  final int index;
  final HighlightPageDetail page;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final tone = page.markerTone == 'peach' ? tokens.peach : tokens.sand;

    return UniBookSpringPressable(
      key: ValueKey<String>('highlight_breakdown_row_$index'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: tokens.surfaceSubtle,
          borderRadius: UniBookRadius.inputBorderRadius,
          border: Border.all(color: tokens.borderSubtle),
        ),
        child: Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: tone.bg,
                borderRadius: UniBookRadius.pillBorderRadius,
                border: Border.all(color: tone.accent),
              ),
              child: Text(
                page.pageRangeLabel,
                style: text.captionTimestamp.tabularNums.copyWith(
                  color: tone.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    page.chapterTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyRegular.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Chạm để soi nét phóng to 1.5×',
                    style: text.captionTimestamp.copyWith(
                      color: tokens.brandPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            UniBookIcon('zoom_in', size: 18, color: tokens.brandPrimary),
          ],
        ),
      ),
    );
  }
}

class _FreebiesCard extends StatelessWidget {
  const _FreebiesCard({required this.freebies});

  final List<String> freebies;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.mint.bg,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.mint.accent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              UniBookIcon(
                'card_giftcard',
                size: 18,
                color: tokens.mint.text,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tài liệu & Quà tặng kèm',
                  style: text.cardTitle.copyWith(
                    fontSize: 13.5,
                    color: tokens.mint.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final item in freebies) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '• ',
                    style: text.bodyRegular.copyWith(color: tokens.mint.text),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: text.bodyRegular.copyWith(
                        fontSize: 13,
                        color: tokens.mint.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SellerTrustCard extends StatelessWidget {
  const _SellerTrustCard({
    required this.seller,
    this.dimmed = false,
  });

  final BookSellerSummary seller;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Opacity(
      opacity: dimmed ? 0.55 : 1.0,
      child: Container(
        key: const ValueKey<String>('book_detail_seller_card'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: UniBookRadius.cardBorderRadius,
          border: Border.all(color: tokens.borderSubtle),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: seller.useWarmAvatar
                    ? tokens.peach.bg
                    : tokens.brandPrimarySoft,
                shape: BoxShape.circle,
                border: Border.all(color: tokens.borderSubtle),
              ),
              alignment: Alignment.center,
              child: Text(
                seller.initials,
                style: text.cardTitle.copyWith(
                  fontSize: 14,
                  color: seller.useWarmAvatar
                      ? tokens.peach.text
                      : tokens.brandPrimary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Text(
                        seller.displayName,
                        style: text.cardTitle.copyWith(fontSize: 14),
                      ),
                      if (seller.isVerifiedStudent)
                        UniBookBadge.verifiedStudent('Verified Student'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${seller.campusLabel} • ${seller.responseRateLabel}',
                    style: text.captionTimestamp.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: <Widget>[
                      UniBookIcon('star', size: 14, color: tokens.sand.accent),
                      const SizedBox(width: 4),
                      Text(
                        '${seller.ratingAvg.toStringAsFixed(1)} (${seller.reviewCount} đánh giá)',
                        style: text.captionTimestamp.tabularNums.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopHeartButton extends StatelessWidget {
  const _TopHeartButton({
    super.key,
    required this.scaleListenable,
    required this.isFavorite,
    required this.enabled,
    required this.onTap,
  });

  final Animation<double> scaleListenable;
  final bool isFavorite;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final activeHeartColor =
        context.isDarkMode ? tokens.peach.text : tokens.peach.accent;

    return Semantics(
      button: true,
      toggled: isFavorite,
      label: isFavorite ? 'Bỏ thả tim' : 'Thả tim sách',
      child: SizedBox(
        width: UniBookSpacing.minVisualTarget,
        height: UniBookSpacing.minVisualTarget,
        child: Material(
          type: MaterialType.transparency,
          child: InkResponse(
            onTap: enabled ? onTap : null,
            radius: UniBookSpacing.minVisualTarget / 2,
            child: Center(
              child: ScaleTransition(
                scale: scaleListenable,
                child: UniBookIcon(
                  'favorite',
                  size: 20,
                  color: !enabled
                      ? tokens.textMuted
                      : (isFavorite ? activeHeartColor : tokens.textSecondary),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StickyBottomActionBar extends StatelessWidget {
  const _StickyBottomActionBar({
    required this.detail,
    required this.isOffline,
    required this.isSold,
    required this.scaleListenable,
    required this.onToggleFavorite,
    required this.onPrimaryPressed,
    required this.onOpenHighlight,
  });

  final BookDetailData detail;
  final bool isOffline;
  final bool isSold;
  final Animation<double> scaleListenable;
  final VoidCallback onToggleFavorite;
  final VoidCallback onPrimaryPressed;
  final VoidCallback onOpenHighlight;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final activeHeartColor =
        context.isDarkMode ? tokens.peach.text : tokens.peach.accent;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          10,
          UniBookSpacing.gutter,
          12,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(top: BorderSide(color: tokens.borderSubtle)),
        ),
        child: Row(
          children: <Widget>[
            Semantics(
              button: true,
              toggled: detail.isFavorite,
              label: detail.isFavorite ? 'Bỏ yêu thích' : 'Lưu yêu thích',
              child: InkWell(
                key: const ValueKey<String>('book_detail_bottom_heart_button'),
                borderRadius: UniBookRadius.buttonBorderRadius,
                onTap: onToggleFavorite,
                child: Container(
                  height: UniBookSpacing.controlHeight,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: detail.isFavorite
                        ? tokens.peach.bg
                        : tokens.surfaceSubtle,
                    borderRadius: UniBookRadius.buttonBorderRadius,
                    border: Border.all(
                      color: detail.isFavorite
                          ? tokens.peach.accent
                          : tokens.borderDefault,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      ScaleTransition(
                        scale: scaleListenable,
                        child: UniBookIcon(
                          'favorite',
                          size: 18,
                          color: detail.isFavorite
                              ? activeHeartColor
                              : tokens.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${detail.favoriteCount}',
                        style: text.badgeMetadata.tabularNums.copyWith(
                          color: detail.isFavorite
                              ? tokens.peach.text
                              : tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: isOffline
                  ? UniBookButton(
                      key: const ValueKey<String>(
                        'book_detail_offline_inspect_button',
                      ),
                      label: 'Soi highlight đã lưu',
                      variant: UniBookButtonVariant.secondary,
                      leadingIcon: 'zoom_in',
                      onPressed: onOpenHighlight,
                    )
                  : UniBookButton(
                      key: const ValueKey<String>(
                        'book_detail_primary_cta_button',
                      ),
                      label: isSold
                          ? 'Giáo trình đã bán'
                          : (detail.mode == ListingExchangeMode.swap
                              ? 'Đề xuất đổi 1–1'
                              : 'Nhắn hỏi người bán'),
                      leadingIcon: isSold
                          ? 'check_circle'
                          : (detail.mode == ListingExchangeMode.swap
                              ? 'swap_horiz'
                              : 'chat_bubble'),
                      onPressed: isSold ? null : onPrimaryPressed,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
