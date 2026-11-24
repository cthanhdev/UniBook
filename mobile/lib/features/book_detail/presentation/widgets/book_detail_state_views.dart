import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../../domain/book_detail_repository.dart';

/// `CLS = 0` loading skeleton matching `04-01` proportions (`04-04`).
class BookDetailSkeletonView extends StatelessWidget {
  /// Creates a [BookDetailSkeletonView].
  const BookDetailSkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;

    return SingleChildScrollView(
      key: const ValueKey<String>('book_detail_skeleton_view'),
      padding: const EdgeInsets.all(UniBookSpacing.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                UniBookSkeletonBox(width: 124, height: 164, borderRadius: 12),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      UniBookSkeletonBox(height: 18, width: 92),
                      SizedBox(height: 10),
                      UniBookSkeletonBox(height: 14),
                      SizedBox(height: 6),
                      UniBookSkeletonBox(height: 14, width: 132),
                      SizedBox(height: 14),
                      UniBookSkeletonBox(height: 54, borderRadius: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const UniBookSkeletonCard(),
          const SizedBox(height: 12),
          const UniBookSkeletonCard(),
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
                      UniBookSkeletonBox(height: 14, width: 140),
                      SizedBox(height: 6),
                      UniBookSkeletonBox(height: 12, width: 190),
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

/// Same-course alternative textbooks section shown on Sold (`04-05`) and `404`
/// (`04-07`) views (`M-BOOK-02`).
class BookAlternativesSection extends StatelessWidget {
  /// Creates a [BookAlternativesSection].
  const BookAlternativesSection({
    super.key,
    required this.courseCode,
    required this.alternatives,
    required this.isLoading,
    required this.onSelectAlternative,
    this.errorMessage,
    this.onRetry,
  });

  /// Target course code (`'CO2003'`).
  final String courseCode;

  /// Suggested available alternatives.
  final List<BookAlternativeItem> alternatives;

  /// Whether alternatives are currently fetching.
  final bool isLoading;

  /// Callback when a student picks an alternative textbook.
  final ValueChanged<BookAlternativeItem> onSelectAlternative;

  /// Optional partial error message (`ST-07`).
  final String? errorMessage;

  /// Optional retry callback when [errorMessage] is present.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Column(
      key: const ValueKey<String>('book_alternatives_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          'Giáo trình cùng mã môn $courseCode còn sẵn',
          style: text.sectionHeader,
        ),
        const SizedBox(height: 4),
        Text(
          'Gợi ý tương đương để bạn không bị gián đoạn tìm sách.',
          style: text.captionTimestamp.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: 10),
        if (isLoading) ...<Widget>[
          const UniBookSkeletonCard(),
          const SizedBox(height: 10),
          const UniBookSkeletonCard(),
        ] else if (errorMessage != null) ...<Widget>[
          PartialSellerErrorCard(
            title: 'Chưa tải được danh sách sách tương tự',
            message: errorMessage!,
            onRetry: onRetry,
          ),
        ] else if (alternatives.isEmpty) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Text(
              'Hiện chưa có cuốn $courseCode khác đang mở bán tại cơ sở của bạn.',
              style: text.bodyRegular.copyWith(
                fontSize: 13,
                color: tokens.textSecondary,
              ),
            ),
          ),
        ] else
          for (final item in alternatives) ...<Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: UniBookTextbookListCard(
                key: ValueKey<String>('alternative_book_${item.id}'),
                courseCode: item.courseCode,
                title: item.title,
                coverShortTitle: item.courseCode,
                coverSubtitle: item.campusLabel,
                paletteName: item.paletteName,
                priceLabel: item.priceLabel,
                isExchange: item.priceLabel.toLowerCase().contains('đổi'),
                conditionPercent: item.conditionPercent,
                badges: <Widget>[
                  UniBookBadge.highlight(item.highlightLabel),
                ],
                trailing: UniBookSpringPressable(
                  onTap: () => onSelectAlternative(item),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.brandPrimarySoft,
                      borderRadius: UniBookRadius.inputBorderRadius,
                    ),
                    child: Text(
                      'Xem ngay',
                      style: text.badgeMetadata.copyWith(
                        color: tokens.brandPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                onTap: () => onSelectAlternative(item),
              ),
            ),
          ],
      ],
    );
  }
}

/// Centered `404` Recovery view (`04-07`, `ST-10`) preventing dead ends when a
/// textbook listing was removed.
class BookRemoved404View extends StatelessWidget {
  /// Creates a [BookRemoved404View].
  const BookRemoved404View({
    super.key,
    required this.message,
    required this.alternatives,
    required this.isLoadingAlternatives,
    required this.onSelectAlternative,
    required this.onBackToExplore,
    this.alternativesError,
    this.onRetryAlternatives,
  });

  /// Human-readable 404 explanation.
  final String message;

  /// Fallback alternatives (`M-BOOK-02`).
  final List<BookAlternativeItem> alternatives;

  /// Loading indicator for alternatives.
  final bool isLoadingAlternatives;

  /// Alternative selection callback.
  final ValueChanged<BookAlternativeItem> onSelectAlternative;

  /// Back to Home Explore callback.
  final VoidCallback onBackToExplore;

  /// Optional error loading alternatives.
  final String? alternativesError;

  /// Retry callback for alternatives.
  final VoidCallback? onRetryAlternatives;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return SingleChildScrollView(
      key: const ValueKey<String>('book_removed_404_view'),
      padding: const EdgeInsets.all(UniBookSpacing.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              children: <Widget>[
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: tokens.alert.bg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: tokens.alert.accent),
                  ),
                  alignment: Alignment.center,
                  child: UniBookIcon(
                    'menu_book',
                    size: 30,
                    color: tokens.alert.text,
                  ),
                ),
                const SizedBox(height: 12),
                UniBookBadge.highlight('404 • Không còn hiển thị'),
                const SizedBox(height: 10),
                Text(
                  'Giáo trình này đã được gỡ bỏ',
                  textAlign: TextAlign.center,
                  style: text.screenTitle.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: text.bodyRegular.copyWith(
                    fontSize: 13.5,
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                UniBookButton(
                  key: const ValueKey<String>('book_404_home_button'),
                  label: 'Về Khám phá giáo trình',
                  leadingIcon: 'explore',
                  onPressed: onBackToExplore,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          BookAlternativesSection(
            courseCode: 'CO2003',
            alternatives: alternatives,
            isLoading: isLoadingAlternatives,
            errorMessage: alternativesError,
            onRetry: onRetryAlternatives,
            onSelectAlternative: onSelectAlternative,
          ),
        ],
      ),
    );
  }
}

/// Non-fatal partial error card (`ST-07`, `04-07`) allowing localized retry
/// without wiping out main textbook transparency data.
class PartialSellerErrorCard extends StatelessWidget {
  /// Creates a [PartialSellerErrorCard].
  const PartialSellerErrorCard({
    super.key,
    required this.message,
    this.title = 'Không tải được độ tin cậy người bán',
    this.isRetrying = false,
    this.onRetry,
  });

  /// Short headline.
  final String title;

  /// Descriptive fallback copy.
  final String message;

  /// Loading indicator during retry.
  final bool isRetrying;

  /// Retry tap callback.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Container(
      key: const ValueKey<String>('book_partial_seller_error_card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.alert.bg,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: tokens.alert.accent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              UniBookIcon('warning', size: 18, color: tokens.alert.text),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: text.cardTitle.copyWith(
                    fontSize: 13.5,
                    color: tokens.alert.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: text.bodyRegular.copyWith(
              fontSize: 12.5,
              color: tokens.alert.text,
            ),
          ),
          if (onRetry != null) ...<Widget>[
            const SizedBox(height: 10),
            UniBookButton(
              key: const ValueKey<String>('partial_error_retry_button'),
              label: isRetrying ? 'Đang thử lại...' : 'Thử lại tải thông tin',
              variant: UniBookButtonVariant.destructive,
              leadingIcon: 'refresh',
              isLoading: isRetrying,
              onPressed: onRetry,
            ),
          ],
        ],
      ),
    );
  }
}
