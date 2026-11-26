import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../domain/listing_wizard_repository.dart';

/// Covers `05-03` Listing Published Success & Next-Semester Auto-Match (`M-LIST-03`,
/// `UniBookMotionTokens.springBouncySoft`).
class ListingSuccessPage extends StatefulWidget {
  /// Creates a [ListingSuccessPage].
  const ListingSuccessPage({
    super.key,
    required this.result,
    required this.onViewListing,
    required this.onBackHome,
  });

  /// Published textbook summary & auto-matched student count.
  final PublishListingResult result;

  /// Routes to `/books/:id` (`04-01`) to inspect the live post.
  final VoidCallback onViewListing;

  /// Returns to `/home` (`03-01` Explore Feed).
  final VoidCallback onBackHome;

  @override
  State<ListingSuccessPage> createState() => _ListingSuccessPageState();
}

class _ListingSuccessPageState extends State<ListingSuccessPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _badgeController;

  @override
  void initState() {
    super.initState();
    _badgeController = AnimationController(
      vsync: this,
      duration: UniBookMotionTokens.maxBlockingDuration,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (UniBookMotionPolicy.shouldReduceMotion(context)) {
        _badgeController.value = 1.0;
      } else {
        _badgeController.forward();
      }
    });
  }

  @override
  void dispose() {
    _badgeController.dispose();
    super.dispose();
  }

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
    final draft = widget.result.draft;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);

    final priceDisplay = switch (draft.mode) {
      ListingExchangeMode.freebie => 'Tặng 0đ sinh viên',
      ListingExchangeMode.swap => 'Đổi lấy ${draft.swapTargetCourse}',
      _ => _formatVnd(draft.priceVnd ?? 45000),
    };

    return UniBookScaffold(
      ambientGlow: true,
      bottomBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            UniBookSpacing.gutter,
            10,
            UniBookSpacing.gutter,
            12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              UniBookButton(
                key: const ValueKey<String>('listing_success_view_post_button'),
                label: 'Xem tin đăng giáo trình của tôi',
                leadingIcon: 'menu_book',
                onPressed: widget.onViewListing,
              ),
              const SizedBox(height: 8),
              UniBookButton(
                key: const ValueKey<String>('listing_success_home_button'),
                label: 'Về trang chủ Khám phá',
                variant: UniBookButtonVariant.outline,
                onPressed: widget.onBackHome,
              ),
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          24,
          UniBookSpacing.gutter,
          24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: AnimatedBuilder(
                animation: _badgeController,
                builder: (context, child) {
                  final scale = reduceMotion
                      ? 1.0
                      : (0.85 +
                          0.15 *
                              Curves.easeOutBack
                                  .transform(_badgeController.value));
                  return Transform.scale(scale: scale, child: child);
                },
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: tokens.mint.bg,
                    shape: BoxShape.circle,
                    border: Border.all(color: tokens.mint.accent),
                  ),
                  alignment: Alignment.center,
                  child: UniBookIcon(
                    'menu_book',
                    size: 40,
                    color: tokens.mint.text,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Đăng sách thành công!',
              textAlign: TextAlign.center,
              style: text.displayHero.copyWith(fontSize: 22),
            ),
            const SizedBox(height: 10),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: tokens.brandPrimarySoft,
                  borderRadius: UniBookRadius.pillBorderRadius,
                ),
                child: Text(
                  'Đã tự động gửi gợi ý tới ${widget.result.autoMatchedStudentsCount} sinh viên sắp học môn ${draft.courseCode}',
                  textAlign: TextAlign.center,
                  style: text.badgeMetadata.tabularNums.copyWith(
                    color: tokens.brandPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            // Preview Card.
            Container(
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      UniBookBookCover(
                        courseCode: draft.courseCode,
                        shortTitle: draft.title,
                        subtitle: 'ĐHQG TP.HCM',
                        paletteName: 'mint',
                        size: UniBookBookCoverSize.list,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            UniBookBadge.courseCode(draft.courseCode),
                            const SizedBox(height: 6),
                            Text(
                              draft.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.cardTitle,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              priceDisplay,
                              style: text.priceExchange.tabularNums.copyWith(
                                color: tokens.brandPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      UniBookBadge.condition(draft.conditionPercent),
                      if (draft.highlightTags.isNotEmpty)
                        UniBookBadge.highlight(
                          'Đánh dấu ${draft.highlightTags.length} mục',
                        ),
                      if (draft.freebieDescription.trim().isNotEmpty)
                        UniBookBadge.freebie('Có đồ tặng kèm'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      UniBookIcon(
                        'school',
                        size: 16,
                        color: tokens.brandPrimary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          widget.result.campusLabel,
                          style: text.badgeMetadata.copyWith(
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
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
