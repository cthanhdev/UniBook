import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../../domain/safe_chat_repository.dart';

/// Covers `05-08` Propose 1-1 Textbook Swap Bottom Sheet (`M-LIST-03`,
/// `UniBookBottomSheet` + Empty Storefront quick-create 30s fallback `ST-03`).
class ProposeBookSwapSheet extends StatefulWidget {
  /// Creates a [ProposeBookSwapSheet].
  const ProposeBookSwapSheet({
    super.key,
    required this.targetCourseCode,
    required this.targetTitle,
    required this.targetConditionPercent,
    required this.peerDisplayName,
    required this.peerRating,
    required this.candidates,
    required this.onSubmitSwap,
    required this.onQuickCreateBook,
  });

  /// Opens `05-08` as an Apple-Spring `UniBookBottomSheet`.
  static Future<void> show(
    BuildContext context, {
    required String targetCourseCode,
    required String targetTitle,
    required int targetConditionPercent,
    required String peerDisplayName,
    required double peerRating,
    required List<SwapOfferCandidate> candidates,
    required Future<bool> Function({
      required SwapOfferCandidate offered,
      required int deltaVnd,
      String? note,
    }) onSubmitSwap,
    required VoidCallback onQuickCreateBook,
  }) {
    return UniBookBottomSheet.show<void>(
      context: context,
      builder: (_) => ProposeBookSwapSheet(
        targetCourseCode: targetCourseCode,
        targetTitle: targetTitle,
        targetConditionPercent: targetConditionPercent,
        peerDisplayName: peerDisplayName,
        peerRating: peerRating,
        candidates: candidates,
        onSubmitSwap: onSubmitSwap,
        onQuickCreateBook: onQuickCreateBook,
      ),
    );
  }

  final String targetCourseCode;
  final String targetTitle;
  final int targetConditionPercent;
  final String peerDisplayName;
  final double peerRating;
  final List<SwapOfferCandidate> candidates;
  final Future<bool> Function({
    required SwapOfferCandidate offered,
    required int deltaVnd,
    String? note,
  }) onSubmitSwap;
  final VoidCallback onQuickCreateBook;

  @override
  State<ProposeBookSwapSheet> createState() => _ProposeBookSwapSheetState();
}

class _ProposeBookSwapSheetState extends State<ProposeBookSwapSheet> {
  int _selectedIdx = 0;
  int _deltaVnd = 0;
  bool _submitting = false;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(
      text: 'Sách mình bọc bìa kỹ, tặng kèm đề cương viết tay nhé!',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String _formatVndDots(int amount) {
    final digits = amount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final rem = digits.length - i;
      buf.write(digits[i]);
      if (rem > 1 && rem % 3 == 1) {
        buf.write('.');
      }
    }
    return buf.toString();
  }

  String _deltaLabel(int v) {
    if (v == 0) return 'Đổi ngang 0đ';
    final prefix = v > 0 ? '+' : '-';
    return '$prefix${_formatVndDots(v)}đ';
  }

  void _handleSend() {
    if (_submitting || widget.candidates.isEmpty) return;
    final candidate = widget.candidates[_selectedIdx];
    setState(() => _submitting = true);
    Future<void>.microtask(() async {
      final ok = await widget.onSubmitSwap(
        offered: candidate,
        deltaVnd: _deltaVnd,
        note: _noteController.text.trim(),
      );
      if (!mounted) return;
      setState(() => _submitting = false);
      if (ok) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Material(
      type: MaterialType.transparency,
      child: SingleChildScrollView(
        key: const ValueKey<String>('propose_swap_sheet_scroll'),
        padding: EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          4,
          UniBookSpacing.gutter,
          bottomInset + 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'Đề xuất đổi giáo trình 1–1',
              style: text.screenTitle,
            ),
            const SizedBox(height: 12),
            if (widget.candidates.isEmpty) ...<Widget>[
              UniBookEmptyState(
                key: const ValueKey<String>('swap_empty_storefront_state'),
                iconName: 'add_circle',
                headline: 'Gian hàng của bạn chưa có sách để đổi',
                body:
                    'Đăng nhanh 1 cuốn giáo trình cũ trong 30 giây (giữ nguyên ngữ cảnh cuốn ${widget.targetCourseCode}) để gửi đề xuất đổi 1–1.',
                primaryLabel: 'Đăng nhanh cuốn sách (30s)',
                onPrimaryPressed: () {
                  Navigator.of(context).pop();
                  widget.onQuickCreateBook();
                },
              ),
            ] else ...<Widget>[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.surfaceSubtle,
                  borderRadius: UniBookRadius.cardBorderRadius,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 44,
                          height: 52,
                          decoration: BoxDecoration(
                            color: tokens.brandPrimarySoft,
                            borderRadius: UniBookRadius.inputBorderRadius,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            widget.targetCourseCode,
                            style: text.captionTimestamp.tabularNums.copyWith(
                              color: tokens.brandPrimary,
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
                                'Sách của ${widget.peerDisplayName} • ${widget.peerRating.toStringAsFixed(1)} ★',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.captionTimestamp.tabularNums
                                    .copyWith(color: tokens.textSecondary),
                              ),
                              Text(
                                '${widget.targetCourseCode} • ${widget.targetTitle}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.cardTitle,
                              ),
                              const SizedBox(height: 4),
                              UniBookBadge.condition(
                                widget.targetConditionPercent,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: <Widget>[
                          Expanded(child: Divider(color: tokens.borderDefault)),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.brandPrimarySoft,
                              borderRadius: UniBookRadius.pillBorderRadius,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                UniBookIcon(
                                  'swap_vert',
                                  size: 14,
                                  color: tokens.brandPrimary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Đổi 1–1',
                                  style: text.captionTimestamp.copyWith(
                                    color: tokens.brandPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(child: Divider(color: tokens.borderDefault)),
                        ],
                      ),
                    ),
                    // Selected book from user storefront.
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: UniBookRadius.inputBorderRadius,
                        border: Border.all(color: tokens.brandPrimary),
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 42,
                            height: 50,
                            decoration: BoxDecoration(
                              color: tokens.mint.bg,
                              borderRadius: UniBookRadius.inputBorderRadius,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              widget.candidates[_selectedIdx].courseCode,
                              style: text.captionTimestamp.tabularNums.copyWith(
                                color: tokens.mint.text,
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
                                  'Sách đang đăng của bạn',
                                  style: text.captionTimestamp.copyWith(
                                    color: tokens.brandPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  widget.candidates[_selectedIdx].title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.cardTitle,
                                ),
                                const SizedBox(height: 4),
                                UniBookBadge.condition(
                                  widget.candidates[_selectedIdx].conditionPercent,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          UniBookIcon(
                            'check_circle',
                            size: 20,
                            color: tokens.brandPrimary,
                          ),
                        ],
                      ),
                    ),
                    if (widget.candidates.length > 1) ...<Widget>[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: <Widget>[
                          for (var i = 0; i < widget.candidates.length; i++)
                            UniBookFilterChip(
                              key: ValueKey<String>(
                                'swap_candidate_${widget.candidates[i].listingId}',
                              ),
                              label: widget.candidates[i].title,
                              selected: _selectedIdx == i,
                              onTap: () => setState(() => _selectedIdx = i),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Bù trừ chênh lệch tối đa ±15.000đ',
                style: text.badgeMetadata.tabularNums,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: const <int>[-15000, 0, 15000].map((v) {
                  return UniBookFilterChip(
                    key: ValueKey<String>('swap_sheet_delta_$v'),
                    label: _deltaLabel(v),
                    selected: _deltaVnd == v,
                    onTap: () => setState(() => _deltaVnd = v),
                  );
                }).toList(growable: false),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: tokens.sand.bg,
                  borderRadius: UniBookRadius.inputBorderRadius,
                ),
                child: Row(
                  children: <Widget>[
                    UniBookIcon(
                      'compare_arrows',
                      size: 18,
                      color: tokens.sand.text,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'So sánh tình trạng: Đủ điều kiện đổi 1–1 • Bù trừ: ${_deltaLabel(_deltaVnd)}',
                        style: text.captionTimestamp.tabularNums.copyWith(
                          color: tokens.sand.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              UniBookTextField(
                key: const ValueKey<String>('swap_sheet_note_input'),
                label: 'Lời nhắn kèm đề xuất',
                controller: _noteController,
                maxLines: 2,
              ),
              const SizedBox(height: 14),
              UniBookButton(
                key: const ValueKey<String>('swap_sheet_submit_button'),
                label: _submitting
                    ? 'Đang gửi đề xuất...'
                    : 'Gửi thẻ đề xuất đổi sách vào Chat',
                leadingIcon: 'send',
                onPressed: _submitting ? null : _handleSend,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
