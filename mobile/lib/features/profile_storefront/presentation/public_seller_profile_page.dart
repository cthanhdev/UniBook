import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/profile_storefront_repository.dart';

/// Covers `07-06` Public Seller Profile (`M-PROF-02`).
class PublicSellerProfilePage extends StatelessWidget {
  /// Creates a [PublicSellerProfilePage].
  const PublicSellerProfilePage({
    super.key,
    required this.isLoading,
    this.isNotFound404 = false,
    this.errorMessage,
    this.profile,
    required this.onBack,
    required this.onGoHome,
    required this.onRetry,
    required this.onReportSeller,
    required this.onOpenListing,
    required this.onChatListing,
    required this.onOpenAllReviews,
  });

  final bool isLoading;
  final bool isNotFound404;
  final String? errorMessage;
  final PublicSellerProfileData? profile;

  final VoidCallback onBack;
  final VoidCallback onGoHome;
  final VoidCallback onRetry;
  final VoidCallback onReportSeller;
  final ValueChanged<String> onOpenListing;
  final ValueChanged<String> onChatListing;
  final VoidCallback onOpenAllReviews;

  String _formatVnd(int vnd) {
    final digits = vnd.toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final rem = digits.length - i;
      buf.write(digits[i]);
      if (rem > 1 && rem % 3 == 1) {
        buf.write('.');
      }
    }
    buf.write('đ');
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: 'Hồ sơ người bán',
        frosted: true,
        onBack: onBack,
        trailing: profile == null
            ? null
            : Semantics(
                button: true,
                label: 'Báo cáo người bán',
                child: UniBookSpringPressable(
                  key: const ValueKey<String>('seller_profile_report_button'),
                  onTap: onReportSeller,
                  child: Container(
                    width: UniBookSpacing.minTouchTarget,
                    height: UniBookSpacing.minTouchTarget,
                    decoration: BoxDecoration(
                      color: tokens.alert.bg,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: UniBookIcon(
                      'flag',
                      size: 20,
                      color: tokens.alert.text,
                    ),
                  ),
                ),
              ),
      ),
      body: _buildBody(context, tokens, text),
    );
  }

  Widget _buildBody(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
  ) {
    if (isLoading) {
      return ListView(
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        children: const <Widget>[
          UniBookSkeletonBox(height: 120, borderRadius: UniBookRadius.card),
          SizedBox(height: 14),
          UniBookSkeletonBox(height: 92, borderRadius: UniBookRadius.card),
          SizedBox(height: 14),
          UniBookSkeletonBox(height: 160, borderRadius: UniBookRadius.card),
        ],
      );
    }

    if (isNotFound404) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(UniBookSpacing.gutter),
          child: UniBookEmptyState(
            key: const ValueKey<String>('seller_profile_404_state'),
            iconName: 'person_off',
            headline: 'Hồ sơ người bán không còn khả dụng',
            body:
                'Tài khoản này đã khóa hoặc ngừng hoạt động. Hãy quay lại Khám phá để tìm giáo trình phù hợp.',
            primaryLabel: 'Về trang Khám phá',
            onPrimaryPressed: onGoHome,
          ),
        ),
      );
    }

    if (errorMessage != null && profile == null) {
      return Padding(
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        child: UniBookAlertBanner.offline(
          message: errorMessage!,
          retryLabel: 'Thử lại',
          onRetry: onRetry,
        ),
      );
    }

    final data = profile!;
    return ListView(
      key: const ValueKey<String>('public_seller_profile_scroll'),
      padding: const EdgeInsets.fromLTRB(
        UniBookSpacing.gutter,
        12,
        UniBookSpacing.gutter,
        28,
      ),
      children: <Widget>[
        // Seller Hero Card (`07-06`).
        Container(
          padding: const EdgeInsets.all(16),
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
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: tokens.mint.bg,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: UniBookIcon(
                      'face',
                      size: 34,
                      color: tokens.mint.text,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          data.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.screenTitle,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.mint.bg,
                            borderRadius: UniBookRadius.pillBorderRadius,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              UniBookIcon(
                                'verified_user',
                                size: 13,
                                color: tokens.mint.text,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  data.campusCohortBadge,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.captionTimestamp.copyWith(
                                    color: tokens.mint.text,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.sand.bg,
                        borderRadius: UniBookRadius.pillBorderRadius,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          UniBookIcon('star', size: 14, color: tokens.sand.text),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${data.ratingAvg.toStringAsFixed(1)} ★ (${data.reviewCount} đánh giá)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.badgeMetadata.tabularNums.copyWith(
                                color: tokens.sand.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        UniBookIcon(
                          'handshake',
                          size: 16,
                          color: tokens.brandPrimary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${data.completedDealsCount} giao dịch thành công',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.captionTimestamp.tabularNums.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Expanded(
              child: Text(
                'Sách đang đăng bán (${data.activeListings.length})',
                style: text.sectionHeader.tabularNums,
              ),
            ),
            Text(
              data.updatedAgoLabel,
              style: text.captionTimestamp.tabularNums.copyWith(
                color: tokens.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < data.activeListings.length; i++) ...<Widget>[
          _buildSellerListingRow(context, tokens, text, data.activeListings[i]),
          if (i + 1 < data.activeListings.length) const SizedBox(height: 10),
        ],
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Expanded(
              child: Text(
                'Đánh giá từ sinh viên (${data.reviewCount})',
                style: text.sectionHeader.tabularNums,
              ),
            ),
            UniBookSpringPressable(
              key: const ValueKey<String>('seller_open_all_reviews_button'),
              onTap: onOpenAllReviews,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: UniBookSpacing.minTouchTarget,
                  minHeight: UniBookSpacing.minTouchTarget,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    child: Text(
                      'Xem tất cả →',
                      style: text.cardTitle.copyWith(color: tokens.brandPrimary),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final rev in data.recentReviews.take(2)) ...<Widget>[
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: tokens.brandPrimarySoft,
                      child: Text(
                        rev.reviewerInitials,
                        style: text.captionTimestamp.copyWith(
                          color: tokens.brandPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            rev.reviewerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.cardTitle,
                          ),
                          Text(
                            '${rev.rating.toStringAsFixed(1)} ★',
                            style: text.captionTimestamp.tabularNums.copyWith(
                              color: tokens.sand.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.mint.bg,
                        borderRadius: UniBookRadius.pillBorderRadius,
                      ),
                      child: Text(
                        rev.handoffBadgeLabel,
                        style: text.captionTimestamp.copyWith(
                          color: tokens.mint.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  rev.comment,
                  style: text.bodyRegular.copyWith(color: tokens.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSellerListingRow(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    StorefrontListingItem item,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          InkWell(
            key: ValueKey<String>('seller_listing_open_${item.id}'),
            onTap: () => onOpenListing(item.id),
            child: Container(
              width: 52,
              height: 64,
              decoration: BoxDecoration(
                color: tokens.brandPrimarySoft,
                borderRadius: UniBookRadius.inputBorderRadius,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  UniBookIcon('menu_book', size: 18, color: tokens.brandPrimary),
                  const SizedBox(height: 2),
                  Text(
                    item.courseCode,
                    style: text.captionTimestamp.copyWith(
                      color: tokens.brandPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: () => onOpenListing(item.id),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.cardTitle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatVnd(item.priceVnd),
                    style: text.priceExchange.tabularNums.copyWith(
                      color: tokens.brandPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: <Widget>[
                      UniBookBadge.condition(item.conditionPercent),
                      if (item.freebieSummary != null)
                        UniBookBadge.freebie(item.freebieSummary!),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          UniBookButton(
            key: ValueKey<String>('seller_listing_chat_${item.id}'),
            label: 'Nhắn hỏi',
            leadingIcon: 'chat',
            expanded: false,
            height: UniBookSpacing.minTouchTarget,
            onPressed: () => onChatListing(item.id),
          ),
        ],
      ),
    );
  }
}
