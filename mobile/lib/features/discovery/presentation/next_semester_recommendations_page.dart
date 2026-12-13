import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/discovery_repository.dart';
import 'widgets/discovery_state_views.dart';

/// Covers `03-03` (Next-Semester Auto-Match grouped by `Course Code` +
/// 1-tap `"Nhắn hỏi"` CTA) and `03-07` (`NoNextSemesterCoursesEmptyView`
/// when `selectedCourseCodes` is empty).
class NextSemesterRecommendationsPage extends StatefulWidget {
  /// Creates a [NextSemesterRecommendationsPage].
  const NextSemesterRecommendationsPage({
    super.key,
    required this.selectedCourseCodes,
    required this.courseGroups,
    this.bottomReserve = 96.0,
    this.isOffline = false,
    this.initialScrollOffset = 0.0,
    this.onRetryOffline,
    this.onScrollOffsetChanged,
    required this.onOpenCourseSettings,
    required this.onBrowseAllBooks,
    required this.onAskListing,
    required this.onListingTap,
  });

  /// Active selected `Course Code` list (`07-07` / `02-04`).
  final List<String> selectedCourseCodes;

  /// Course-grouped recommendations (`M-DISC-03`).
  final List<NextSemesterCourseGroup> courseGroups;

  /// Bottom safe-area + bottom-nav clearance.
  final double bottomReserve;

  /// Whether network is offline (`A-MED-02`).
  final bool isOffline;

  /// Saved scroll offset for `NAV-05`.
  final double initialScrollOffset;

  /// Retry callback when offline.
  final VoidCallback? onRetryOffline;

  /// Reports vertical scroll offset changes.
  final ValueChanged<double>? onScrollOffsetChanged;

  /// Opens `07-07` Course Settings (`/courses/next-semester`).
  final VoidCallback onOpenCourseSettings;

  /// Switches back to Tab 1 (`Khám phá`).
  final VoidCallback onBrowseAllBooks;

  /// Handles 1-tap `"Nhắn hỏi"` (opens `02-13` Gate `403` when unverified).
  final ValueChanged<ListingSummary> onAskListing;

  /// Opens book detail (`04-01` placeholder) when tapping a listing row.
  final ValueChanged<ListingSummary> onListingTap;

  @override
  State<NextSemesterRecommendationsPage> createState() =>
      _NextSemesterRecommendationsPageState();
}

class _NextSemesterRecommendationsPageState
    extends State<NextSemesterRecommendationsPage> {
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
  void dispose() {
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (_scrollController.hasClients) {
      widget.onScrollOffsetChanged?.call(_scrollController.offset);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return SingleChildScrollView(
      key: const ValueKey<String>('next_semester_scroll_view'),
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(
        UniBookSpacing.gutter,
        12,
        UniBookSpacing.gutter,
        widget.bottomReserve,
      ),
      child: widget.selectedCourseCodes.isEmpty
          ? NoNextSemesterCoursesEmptyView(
              onSelectCourses: widget.onOpenCourseSettings,
              onBrowseAllBooks: widget.onBrowseAllBooks,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (widget.isOffline) ...<Widget>[
                  UniBookAlertBanner.offline(
                    title: 'Đang ngoại tuyến — Hiển thị gợi ý đã lưu',
                    message:
                        'Kiểm tra kết nối mạng để cập nhật giáo trình mới cho các môn Kỳ 2.',
                    retryLabel: 'Thử lại',
                    onRetry: widget.onRetryOffline ?? widget.onBrowseAllBooks,
                  ),
                  const SizedBox(height: 12),
                ],
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: UniBookRadius.cardBorderRadius,
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Gợi ý tự động Kỳ 2',
                              style: text.sectionHeader.copyWith(fontSize: 16),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Đang theo dõi ${widget.selectedCourseCodes.length} môn học kỳ tới',
                              style: text.captionTimestamp.tabularNums.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      UniBookButton(
                        key: const ValueKey<String>(
                          'next_semester_edit_courses_button',
                        ),
                        label: 'Cài đặt môn',
                        variant: UniBookButtonVariant.secondary,
                        leadingIcon: 'tune',
                        expanded: false,
                        height: UniBookSpacing.minTouchTarget,
                        onPressed: widget.onOpenCourseSettings,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ...widget.courseGroups.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: UniBookStaggerEntrance(
                          index: entry.key,
                          child: _CourseGroupCard(
                            group: entry.value,
                            onListingTap: widget.onListingTap,
                            onAskListing: widget.onAskListing,
                            onAddCourseSettings: widget.onOpenCourseSettings,
                          ),
                        ),
                      ),
                    ),
              ],
            ),
    );
  }
}

class _CourseGroupCard extends StatelessWidget {
  const _CourseGroupCard({
    required this.group,
    required this.onListingTap,
    required this.onAskListing,
    required this.onAddCourseSettings,
  });

  final NextSemesterCourseGroup group;
  final ValueChanged<ListingSummary> onListingTap;
  final ValueChanged<ListingSummary> onAskListing;
  final VoidCallback onAddCourseSettings;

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              UniBookBadge.courseCode(group.courseCode, solid: true),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      group.courseName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.cardTitle.copyWith(fontSize: 13.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${group.listings.length} sách khóa trên',
                      style: text.captionTimestamp.tabularNums.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: tokens.borderSubtle),
          if (group.listings.isEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              'Chưa có người đăng môn ${group.courseCode}. Hệ thống sẽ tự báo ngay khi có sách mới.',
              style: text.captionTimestamp.copyWith(
                color: tokens.textSecondary,
              ),
            ),
          ] else
            ...group.listings.map(
              (item) => Padding(
                padding: const EdgeInsets.only(top: 12),
                child: InkWell(
                  key: ValueKey<String>('next_sem_listing_${item.id}'),
                  borderRadius: UniBookRadius.inputBorderRadius,
                  onTap: () => onListingTap(item),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      UniBookBookCover(
                        courseCode: item.courseCode,
                        shortTitle: item.coverShortTitle,
                        imageUrl: item.coverImageUrl,
                        paletteName: item.paletteName,
                        size: UniBookBookCoverSize.list,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.cardTitle.copyWith(fontSize: 13),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 4,
                              runSpacing: 4,
                              children: <Widget>[
                                UniBookBadge.condition(item.conditionPercent),
                                UniBookBadge.highlight(item.highlightLabel),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${item.mode == ListingExchangeMode.swap ? "Trao đổi" : item.formattedPrice} • ${item.sellerName} • ${item.sellerRating.toStringAsFixed(1)} ★',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.captionTimestamp.tabularNums.copyWith(
                                color: tokens.brandPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      UniBookButton(
                        key: ValueKey<String>('next_sem_ask_${item.id}'),
                        label: 'Nhắn hỏi',
                        expanded: false,
                        height: UniBookSpacing.minTouchTarget,
                        onPressed: () => onAskListing(item),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
