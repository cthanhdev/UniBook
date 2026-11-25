import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/profile_storefront_repository.dart';

/// Covers `08-04` All Student Reviews (`M-PROF-04` + `ST-07` Partial Error Retry).
class AllStudentReviewsPage extends StatelessWidget {
  /// Creates an [AllStudentReviewsPage].
  const AllStudentReviewsPage({
    super.key,
    required this.isLoading,
    required this.selectedFilter,
    this.data,
    required this.filteredItems,
    this.errorMessage,
    required this.onBack,
    required this.onSelectFilter,
    required this.onRetryReviewsList,
  });

  final bool isLoading;
  final ReviewRoleFilter selectedFilter;
  final StudentReviewsData? data;
  final List<StudentReviewItem> filteredItems;
  final String? errorMessage;

  final VoidCallback onBack;
  final ValueChanged<ReviewRoleFilter> onSelectFilter;
  final VoidCallback onRetryReviewsList;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final summary = data;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: summary != null
            ? 'Đánh giá từ sinh viên (${summary.totalCount})'
            : 'Đánh giá từ sinh viên',
        frosted: true,
        onBack: onBack,
      ),
      body: isLoading && summary == null
          ? ListView(
              padding: const EdgeInsets.all(UniBookSpacing.gutter),
              children: const <Widget>[
                UniBookSkeletonBox(height: 112, borderRadius: UniBookRadius.card),
                SizedBox(height: 12),
                UniBookSkeletonBox(height: 128, borderRadius: UniBookRadius.card),
                SizedBox(height: 12),
                UniBookSkeletonBox(height: 128, borderRadius: UniBookRadius.card),
              ],
            )
          : ListView(
              key: const ValueKey<String>('all_student_reviews_scroll'),
              padding: const EdgeInsets.fromLTRB(
                UniBookSpacing.gutter,
                10,
                UniBookSpacing.gutter,
                28,
              ),
              children: <Widget>[
                if (summary != null) _buildOverviewCard(context, tokens, text, summary),
                const SizedBox(height: 12),
                if (summary != null)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: <Widget>[
                        UniBookFilterChip(
                          key: const ValueKey<String>('review_filter_all'),
                          label: 'Tất cả',
                          count: summary.totalCount,
                          selected: selectedFilter == ReviewRoleFilter.all,
                          onTap: () => onSelectFilter(ReviewRoleFilter.all),
                        ),
                        const SizedBox(width: 8),
                        UniBookFilterChip(
                          key: const ValueKey<String>('review_filter_seller'),
                          label: 'Vai trò Người bán',
                          count: summary.sellerRoleCount,
                          selected: selectedFilter == ReviewRoleFilter.asSeller,
                          onTap: () => onSelectFilter(ReviewRoleFilter.asSeller),
                        ),
                        const SizedBox(width: 8),
                        UniBookFilterChip(
                          key: const ValueKey<String>('review_filter_buyer'),
                          label: 'Vai trò Người mua',
                          count: summary.buyerRoleCount,
                          selected: selectedFilter == ReviewRoleFilter.asBuyer,
                          onTap: () => onSelectFilter(ReviewRoleFilter.asBuyer),
                        ),
                        const SizedBox(width: 8),
                        UniBookFilterChip(
                          key: const ValueKey<String>('review_filter_swap'),
                          label: 'Đổi sách',
                          count: summary.swapCount,
                          selected: selectedFilter == ReviewRoleFilter.swapOnly,
                          onTap: () => onSelectFilter(ReviewRoleFilter.swapOnly),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                if (summary?.partialErrorMessage != null)
                  UniBookAlertBanner.partialError(
                    key: const ValueKey<String>('reviews_partial_error_banner'),
                    message: summary!.partialErrorMessage!,
                    retryLabel: 'Thử tải lại mục này',
                    onRetry: onRetryReviewsList,
                  )
                else if (errorMessage != null)
                  UniBookAlertBanner.offline(
                    message: errorMessage!,
                    retryLabel: 'Thử lại',
                    onRetry: onRetryReviewsList,
                  )
                else if (filteredItems.isEmpty)
                  UniBookEmptyState(
                    iconName: 'grade',
                    headline: 'Chưa có đánh giá ở bộ lọc này',
                    body: 'Chọn "Tất cả" để xem toàn bộ nhận xét từ sinh viên.',
                    primaryLabel: 'Xem tất cả',
                    onPrimaryPressed: () => onSelectFilter(ReviewRoleFilter.all),
                  )
                else
                  for (var i = 0; i < filteredItems.length; i++) ...<Widget>[
                    _buildReviewCard(context, tokens, text, filteredItems[i]),
                    if (i + 1 < filteredItems.length) const SizedBox(height: 10),
                  ],
              ],
            ),
    );
  }

  Widget _buildOverviewCard(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    StudentReviewsData summary,
  ) {
    final total = summary.totalCount > 0 ? summary.totalCount : 1;
    return Container(
      key: const ValueKey<String>('reviews_overview_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        summary.ratingAvg.toStringAsFixed(1),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.sectionHeader.tabularNums,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '★ / 5.0',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.badgeMetadata.tabularNums.copyWith(
                          color: tokens.sand.accent,
                        ),
                      ),
                    ),
                  ],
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
                  child: Text(
                    '100% giao dịch thật tại trường',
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
          const SizedBox(width: 12),
          Expanded(
            flex: 5,
            child: Column(
              children: <Widget>[
                _StarProgressBar(
                  label: '5★',
                  count: summary.fiveStarCount,
                  ratio: summary.fiveStarCount / total,
                ),
                const SizedBox(height: 6),
                _StarProgressBar(
                  label: '4★',
                  count: summary.fourStarCount,
                  ratio: summary.fourStarCount / total,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    StudentReviewItem rev,
  ) {
    return Container(
      key: ValueKey<String>('review_card_${rev.id}'),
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
                radius: 18,
                backgroundColor: tokens.brandPrimarySoft,
                child: Text(
                  rev.reviewerInitials,
                  style: text.badgeMetadata.copyWith(
                    color: tokens.brandPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            rev.reviewerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.cardTitle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.mint.bg,
                              borderRadius: UniBookRadius.pillBorderRadius,
                            ),
                            child: Text(
                              rev.reviewerCohortBadge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.captionTimestamp.copyWith(
                                color: tokens.mint.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      rev.timeAgoLabel,
                      style: text.captionTimestamp.tabularNums.copyWith(
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${rev.rating.toStringAsFixed(1)} ★',
                style: text.badgeMetadata.tabularNums.copyWith(
                  color: tokens.sand.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              UniBookBadge.courseCode(rev.courseCode),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: rev.isSwap ? tokens.peach.bg : tokens.mint.bg,
                  borderRadius: UniBookRadius.pillBorderRadius,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    UniBookIcon(
                      rev.isSwap ? 'sync_alt' : 'location_on',
                      size: 12,
                      color: rev.isSwap ? tokens.peach.text : tokens.mint.text,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      rev.handoffBadgeLabel,
                      style: text.captionTimestamp.copyWith(
                        color:
                            rev.isSwap ? tokens.peach.text : tokens.mint.text,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(rev.comment, style: text.bodyRegular),
        ],
      ),
    );
  }
}

class _StarProgressBar extends StatelessWidget {
  const _StarProgressBar({
    required this.label,
    required this.count,
    required this.ratio,
  });

  final String label;
  final int count;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Row(
      children: <Widget>[
        SizedBox(
          width: 24,
          child: Text(
            label,
            style: text.captionTimestamp.tabularNums.copyWith(
              color: tokens.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: UniBookRadius.pillBorderRadius,
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: tokens.surfaceSubtle,
              color: tokens.brandPrimary,
            ),
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 22,
          child: Text(
            '$count',
            textAlign: TextAlign.end,
            style: text.captionTimestamp.tabularNums.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
