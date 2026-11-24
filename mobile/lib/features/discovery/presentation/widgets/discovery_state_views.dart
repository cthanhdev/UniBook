import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../../domain/discovery_repository.dart';

/// Covers `03-05`: `CLS = 0` 2-column Home Explore Skeleton (`ST-01`).
class DiscoverySkeletonView extends StatelessWidget {
  /// Creates a [DiscoverySkeletonView].
  const DiscoverySkeletonView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const UniBookSkeletonBox(height: 48, borderRadius: UniBookRadius.input),
        const SizedBox(height: 12),
        Row(
          children: const <Widget>[
            UniBookSkeletonBox(
              width: 72,
              height: 32,
              borderRadius: UniBookRadius.pill,
            ),
            SizedBox(width: 8),
            UniBookSkeletonBox(
              width: 84,
              height: 32,
              borderRadius: UniBookRadius.pill,
            ),
            SizedBox(width: 8),
            UniBookSkeletonBox(
              width: 96,
              height: 32,
              borderRadius: UniBookRadius.pill,
            ),
          ],
        ),
        const SizedBox(height: 14),
        const UniBookSkeletonBox(
          height: 68,
          borderRadius: UniBookRadius.card,
        ),
        const SizedBox(height: 14),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: UniBookSkeletonCard()),
            SizedBox(width: 12),
            Expanded(child: UniBookSkeletonCard()),
          ],
        ),
        const SizedBox(height: 12),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: UniBookSkeletonCard()),
            SizedBox(width: 12),
            Expanded(child: UniBookSkeletonCard()),
          ],
        ),
      ],
    );
  }
}

/// Covers `03-06`: Newly launched campus empty state (`ST-03`) encouraging
/// the first listing or classmate invite, distinct from search/network errors.
class NewCampusEmptyView extends StatelessWidget {
  /// Creates a [NewCampusEmptyView].
  const NewCampusEmptyView({
    super.key,
    required this.campusDomainHint,
    required this.onPostFirstBook,
    required this.onInviteClassmates,
  });

  /// Campus verification pill hint (e.g. `'Chỉ sinh viên @ueh.edu.vn được tham gia'`).
  final String campusDomainHint;

  /// Primary CTA (`Đăng cuốn sách đầu tiên`, guarded by `403` Gate if needed).
  final VoidCallback onPostFirstBook;

  /// Secondary CTA (`Mời bạn cùng lớp tham gia`).
  final VoidCallback onInviteClassmates;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Padding(
      key: const ValueKey<String>('discovery_new_campus_empty'),
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: UniBookEmptyState(
        iconName: 'add_circle',
        tileColor: tokens.peach.bg,
        iconColor: tokens.brandPrimary,
        headline: 'Trường bạn vừa mở cổng UniBook!',
        body:
            'Hãy là những sinh viên đầu tiên đăng giáo trình cũ để bán lại hoặc trao đổi với bạn cùng trường.',
        primaryLabel: 'Đăng cuốn sách đầu tiên',
        primaryIconName: 'add_circle',
        onPrimaryPressed: onPostFirstBook,
        secondaryLabel: 'Mời bạn cùng lớp tham gia',
        secondaryIconName: 'share',
        onSecondaryPressed: onInviteClassmates,
        footer: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: tokens.sand.bg,
            borderRadius: UniBookRadius.pillBorderRadius,
            border: Border.all(
              color: tokens.sand.accent.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              UniBookIcon('verified_user', size: 15, color: tokens.sand.text),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  campusDomainHint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.captionTimestamp.copyWith(
                    color: tokens.sand.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Covers `03-07`: Empty State when the student hasn't picked any next-semester
/// courses yet (`ST-03`), with CTAs to open `07-07` or browse all listings.
class NoNextSemesterCoursesEmptyView extends StatelessWidget {
  /// Creates a [NoNextSemesterCoursesEmptyView].
  const NoNextSemesterCoursesEmptyView({
    super.key,
    required this.onSelectCourses,
    required this.onBrowseAllBooks,
  });

  /// Primary CTA opening `07-07` (`Chọn môn học kỳ tới`).
  final VoidCallback onSelectCourses;

  /// Secondary CTA returning to Explore Feed (`Khám phá tất cả sách đang đăng`).
  final VoidCallback onBrowseAllBooks;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Padding(
      key: const ValueKey<String>('discovery_no_courses_empty'),
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: UniBookEmptyState(
        iconName: 'bookmark_add',
        headline: 'Chưa có môn học kỳ tới',
        body:
            'Thêm các môn bạn sắp học kỳ sau để UniBook tự động gửi tin nhắn gợi ý sách từ khóa trên ngay khi có người đăng.',
        primaryLabel: 'Chọn môn học kỳ tới',
        primaryIconName: 'bookmark_add',
        onPrimaryPressed: onSelectCourses,
        secondaryLabel: 'Khám phá tất cả sách đang đăng',
        secondaryIconName: 'arrow_forward',
        onSecondaryPressed: onBrowseAllBooks,
        footer: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: UniBookRadius.inputBorderRadius,
            border: Border.all(color: tokens.borderSubtle),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              UniBookIcon(
                'auto_awesome',
                size: 20,
                color: tokens.brandPrimary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Tiết kiệm đến 70% ngân sách',
                      style: text.badgeMetadata.tabularNums,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hệ thống ghép nối trực tiếp sinh viên khóa trên vừa thi xong môn đó.',
                      style: text.captionTimestamp.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Covers `03-04`: Search/Filter returned 0 matches (`ST-04`), offering 1-tap
/// individual chip removal + `"Xóa toàn bộ bộ lọc"` (`RB-01`), course alert
/// subscription with 8s Undo (`M-DISC-04`, `RB-02`), and related course chips.
class SearchEmptyNotifyView extends StatelessWidget {
  /// Creates a [SearchEmptyNotifyView].
  const SearchEmptyNotifyView({
    super.key,
    required this.filter,
    required this.isAlertSubscribed,
    required this.onSubscribeAlert,
    required this.onClearAllFilters,
    required this.onRemoveSingleChip,
    required this.onSelectSuggestedCourse,
  });

  /// Active filter causing zero matches.
  final DiscoveryFilter filter;

  /// Whether alert is already subscribed for the searched term/course.
  final bool isAlertSubscribed;

  /// Primary CTA (`M-DISC-04` + Undo 8s).
  final VoidCallback onSubscribeAlert;

  /// Clears all active filters (`RB-01`).
  final VoidCallback onClearAllFilters;

  /// Removes a single active filter dimension (`query`, `mode`, `cond85`, `freebie`, `highlight`, `campus`).
  final ValueChanged<String> onRemoveSingleChip;

  /// Taps a suggested related course code chip (`CO2003`, `MT2013`, `CO2007`).
  final ValueChanged<String> onSelectSuggestedCourse;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final targetTerm = filter.query.trim().isNotEmpty
        ? filter.query.trim().toUpperCase()
        : (filter.courseCodeFilter ?? 'môn bạn tìm');

    final activeChips = <({String key, String label})>[
      if (filter.query.trim().isNotEmpty)
        (key: 'query', label: 'Từ khóa: "${filter.query.trim()}" ×'),
      if (filter.mode != ListingExchangeMode.all)
        (
          key: 'mode',
          label: switch (filter.mode) {
            ListingExchangeMode.sell => 'Bán lại ×',
            ListingExchangeMode.swap => 'Trao đổi ×',
            ListingExchangeMode.freebie => 'Tặng 0đ ×',
            ListingExchangeMode.all => '',
          },
        ),
      if (filter.minCondition85) (key: 'cond85', label: 'Mới >= 85% ×'),
      if (filter.hasFreebie) (key: 'freebie', label: 'Có tặng kèm ×'),
      if (filter.lowHighlight) (key: 'highlight', label: 'Ít đánh dấu ×'),
      if (filter.campusId != 'all')
        (key: 'campus', label: 'Theo cơ sở ×'),
    ];

    return Column(
      key: const ValueKey<String>('discovery_search_empty_notify'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (activeChips.isNotEmpty) ...<Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: activeChips
                .map(
                  (chip) => UniBookFilterChip(
                    key: ValueKey<String>('search_empty_chip_${chip.key}'),
                    label: chip.label,
                    selected: true,
                    onTap: () => onRemoveSingleChip(chip.key),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 8),
        ],
        UniBookEmptyState(
          iconName: 'search_off',
          headline: 'Chưa tìm thấy giáo trình này',
          body:
              'Sinh viên khóa trên chưa đăng sách khớp "$targetTerm". Bật thông báo để UniBook nhắn ngay khi có người đăng nhé!',
          primaryLabel: isAlertSubscribed
              ? 'Đã bật thông báo cho $targetTerm'
              : 'Nhận thông báo khi có sách',
          primaryIconName: isAlertSubscribed ? 'check' : 'add_alert',
          onPrimaryPressed: onSubscribeAlert,
          secondaryLabel: 'Xóa toàn bộ bộ lọc',
          onSecondaryPressed: onClearAllFilters,
          footer: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.inputBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'MÔN CÙNG KHOA CÓ THỂ BẠN QUAN TÂM:',
                  style: text.captionTimestamp.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <String>['CO2003', 'MT2013', 'CO2007']
                      .map(
                        (code) => UniBookFilterChip(
                          key: ValueKey<String>('suggested_course_chip_$code'),
                          label: code,
                          selected: false,
                          onTap: () => onSelectSuggestedCourse(code),
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
