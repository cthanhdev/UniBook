import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/handover_repository.dart';

/// Covers `07-03` Rate Seller 5★ & `06-11` Two-Way Buyer Rating (`M-PROF-03`).
class RateTransactionPage extends StatefulWidget {
  /// Creates a [RateTransactionPage].
  const RateTransactionPage({
    super.key,
    required this.transactionId,
    required this.targetUserId,
    required this.targetUserName,
    required this.courseCode,
    required this.bookTitle,
    required this.priceLabel,
    this.isRatingBuyer = false,
    required this.onSubmitReview,
    required this.onDoneBack,
  });

  final String transactionId;
  final String targetUserId;
  final String targetUserName;
  final String courseCode;
  final String bookTitle;
  final String priceLabel;
  final bool isRatingBuyer;
  final Future<SubmittedReviewResult> Function(TransactionReviewPayload payload)
      onSubmitReview;
  final VoidCallback onDoneBack;

  @override
  State<RateTransactionPage> createState() => _RateTransactionPageState();
}

class _RateTransactionPageState extends State<RateTransactionPage> {
  static const List<String> _sellerTags = <String>[
    'Đúng giờ tại trường',
    'Sách đúng mô tả',
    'Đủ quà tặng kèm',
    'Nhiệt tình',
  ];

  static const List<String> _buyerTags = <String>[
    'Đúng giờ tại trường',
    'Giao tiếp lịch sự',
    'Thanh toán nhanh',
    'Nhiệt tình',
  ];

  int _stars = 5;
  final Set<String> _selectedTags = <String>{
    'Đúng giờ tại trường',
    'Sách đúng mô tả',
  };
  final TextEditingController _commentController = TextEditingController(
    text:
        'Giao sách đúng hẹn tại Thư viện Cơ sở 1, sách bọc kỹ và đủ đề cương viết tay!',
  );
  bool _submitting = false;
  SubmittedReviewResult? _result;
  String? _error;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  String get _ratingCaption => switch (_stars) {
        5 => '5.0 ★ — Rất hài lòng!',
        4 => '4.0 ★ — Giao dịch tốt',
        3 => '3.0 ★ — Bình thường',
        2 => '2.0 ★ — Cần cải thiện',
        _ => '1.0 ★ — Chưa hài lòng',
      };

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final res = await widget.onSubmitReview(
        TransactionReviewPayload(
          transactionId: widget.transactionId,
          targetUserId: widget.targetUserId,
          targetUserName: widget.targetUserName,
          isRatingBuyer: widget.isRatingBuyer,
          stars: _stars,
          quickTags: _selectedTags.toList(growable: false),
          comment: _commentController.text.trim(),
        ),
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _result = res;
      });
    } on AppApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final availableTags = widget.isRatingBuyer ? _buyerTags : _sellerTags;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: widget.isRatingBuyer ? 'Đánh giá người mua' : 'Đánh giá giao dịch',
        onBack: widget.onDoneBack,
      ),
      bottomBar: _result != null
          ? null
          : Container(
              padding: EdgeInsets.fromLTRB(
                UniBookSpacing.gutter,
                10,
                UniBookSpacing.gutter,
                MediaQuery.paddingOf(context).bottom + 12,
              ),
              child: UniBookButton(
                key: const ValueKey<String>('rate_submit_button'),
                label: _submitting
                    ? 'Đang gửi đánh giá...'
                    : 'Gửi đánh giá & Hoàn tất',
                leadingIcon: 'star',
                onPressed: _submitting ? null : _submit,
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.brandPrimarySoft,
              borderRadius: UniBookRadius.cardBorderRadius,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 54,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: UniBookRadius.inputBorderRadius,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    widget.courseCode,
                    style: text.captionTimestamp.tabularNums.copyWith(
                      color: tokens.brandPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${widget.bookTitle} • ${widget.priceLabel}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.cardTitle.tabularNums,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.targetUserName,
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
          const SizedBox(height: 14),
          if (_result != null) ...<Widget>[
            Container(
              key: const ValueKey<String>('rate_success_card'),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: tokens.mint.bg,
                borderRadius: UniBookRadius.cardBorderRadius,
                border: Border.all(color: tokens.mint.accent),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  UniBookIcon('task_alt', size: 36, color: tokens.mint.text),
                  const SizedBox(height: 10),
                  Text(
                    'Cảm ơn bạn đã gửi đánh giá $_stars ★!',
                    textAlign: TextAlign.center,
                    style: text.screenTitle.tabularNums.copyWith(
                      color: tokens.mint.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Đánh giá #${_result!.reviewId} giúp cộng đồng sinh viên giao dịch minh bạch hơn.',
                    textAlign: TextAlign.center,
                    style: text.bodyRegular,
                  ),
                  const SizedBox(height: 16),
                  UniBookButton(
                    key: const ValueKey<String>('rate_done_back_button'),
                    label: 'Quay lại UniBook',
                    onPressed: widget.onDoneBack,
                  ),
                ],
              ),
            ),
          ] else ...<Widget>[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: UniBookRadius.cardBorderRadius,
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Column(
                children: <Widget>[
                  Text(
                    widget.isRatingBuyer
                        ? 'Bạn đánh giá người mua thế nào?'
                        : 'Trải nghiệm nhận sách của bạn thế nào?',
                    style: text.cardTitle,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 4,
                    children: <Widget>[
                      for (var s = 1; s <= 5; s++)
                        UniBookSpringPressable(
                          key: ValueKey<String>('rate_star_$s'),
                          onTap: () => setState(() => _stars = s),
                          child: SizedBox(
                            width: UniBookSpacing.minVisualTarget,
                            height: UniBookSpacing.minVisualTarget,
                            child: Center(
                              child: UniBookIcon(
                                'star',
                                size: 30,
                                color: s <= _stars
                                    ? tokens.sand.accent
                                    : tokens.borderDefault,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _ratingCaption,
                    style: text.badgeMetadata.tabularNums.copyWith(
                      color: tokens.brandPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final tag in availableTags)
                          UniBookFilterChip(
                            key: ValueKey<String>('rate_tag_$tag'),
                            label: tag,
                            selected: _selectedTags.contains(tag),
                            onTap: () {
                              setState(() {
                                if (_selectedTags.contains(tag)) {
                                  _selectedTags.remove(tag);
                                } else {
                                  _selectedTags.add(tag);
                                }
                              });
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  UniBookTextField(
                    key: const ValueKey<String>('rate_comment_input'),
                    label: 'Nhận xét chi tiết',
                    controller: _commentController,
                    maxLines: 3,
                  ),
                  if (_error != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: text.captionTimestamp.copyWith(
                        color: tokens.alert.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
