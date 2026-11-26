import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../../domain/safe_chat_repository.dart';

/// Covers `06-13` Bidirectional 1-1 Textbook Swap Card in Chat across 5+ states:
/// Pending, Accepted, Counter-Offered, Withdrawn, Expired 24h, and Conflict
/// Unavailable (`RB-05` fallback to reopen `05-08`).
class SwapProposalChatCard extends StatelessWidget {
  /// Creates a [SwapProposalChatCard].
  const SwapProposalChatCard({
    super.key,
    required this.card,
    required this.onAccept,
    required this.onCounterOffer,
    required this.onReject,
    required this.onWithdraw,
    required this.onPickAlternativeBook,
    required this.onOpenMeetupPicker,
  });

  final SwapProposalCardData card;
  final VoidCallback onAccept;
  final ValueChanged<int> onCounterOffer;
  final VoidCallback onReject;
  final VoidCallback onWithdraw;
  final VoidCallback onPickAlternativeBook;
  final VoidCallback onOpenMeetupPicker;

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

  String _deltaBannerText(int delta) {
    if (delta == 0) return 'Đổi ngang 1–1 • Không bù trừ tiền mặt';
    final formatted = _formatVndDots(delta);
    if (delta > 0) {
      return 'Bù trừ chênh lệch: +$formattedđ (Người đề xuất bù thêm)';
    }
    return 'Bù trừ chênh lệch: -$formattedđ (Người nhận bù thêm)';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);

    final isConflict = card.status == SwapProposalStatus.conflictUnavailable;
    final isRejected = card.status == SwapProposalStatus.rejected;
    final isWithdrawn = card.status == SwapProposalStatus.withdrawn;
    final isExpired = card.status == SwapProposalStatus.expired24h;
    final isAccepted = card.status == SwapProposalStatus.accepted;
    final isInactive = isConflict || isWithdrawn || isExpired;

    return AnimatedSize(
      duration: reduceMotion ? Duration.zero : UniBookMotionTokens.fadeStandard,
      curve: UniBookMotionTokens.fadeStandardCurve,
      child: Opacity(
        opacity: isInactive ? 0.85 : 1.0,
        child: Container(
          key: ValueKey<String>('swap_chat_card_${card.proposalId}'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: UniBookRadius.cardBorderRadius,
            border: Border.all(
              color: isConflict
                  ? tokens.alert.accent
                  : (isAccepted ? tokens.mint.accent : tokens.borderSubtle),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  UniBookIcon(
                    'swap_horiz',
                    size: 18,
                    color: isConflict ? tokens.alert.accent : tokens.brandPrimary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      card.isSenderMe
                          ? 'Đề xuất đổi 1–1 bạn đã gửi'
                          : 'Đề xuất đổi giáo trình 1–1',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.cardTitle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isAccepted
                          ? tokens.mint.bg
                          : (isConflict ? tokens.alert.bg : tokens.sand.bg),
                      borderRadius: UniBookRadius.pillBorderRadius,
                    ),
                    child: Text(
                      switch (card.status) {
                        SwapProposalStatus.accepted => 'Đã chốt đổi',
                        SwapProposalStatus.counterOffered => 'Đang bù lại',
                        SwapProposalStatus.rejected => 'Đã từ chối',
                        SwapProposalStatus.withdrawn => 'Đã thu hồi',
                        SwapProposalStatus.expired24h => 'Hết hạn 24h',
                        SwapProposalStatus.conflictUnavailable => 'Không khả dụng',
                        SwapProposalStatus.pending => card.remainingTtlLabel,
                      },
                      style: text.captionTimestamp.tabularNums.copyWith(
                        color: isAccepted
                            ? tokens.mint.text
                            : (isConflict ? tokens.alert.text : tokens.sand.text),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Side-by-side comparison.
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: tokens.surfaceSubtle,
                  borderRadius: UniBookRadius.inputBorderRadius,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: tokens.mint.bg,
                          borderRadius: UniBookRadius.inputBorderRadius,
                        ),
                        child: Column(
                          children: <Widget>[
                            Text(
                              card.offeredTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.captionTimestamp.tabularNums
                                  .copyWith(
                                color: tokens.mint.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Mới ${card.offeredConditionPercent}%',
                              style: text.captionTimestamp.tabularNums
                                  .copyWith(color: tokens.mint.text),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: UniBookIcon(
                        'swap_horiz',
                        size: 18,
                        color: tokens.brandPrimary,
                      ),
                    ),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: tokens.brandPrimarySoft,
                          borderRadius: UniBookRadius.inputBorderRadius,
                        ),
                        child: Column(
                          children: <Widget>[
                            Text(
                              card.targetTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.captionTimestamp.tabularNums
                                  .copyWith(
                                color: tokens.brandPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Mới ${card.targetConditionPercent}%',
                              style: text.captionTimestamp.tabularNums
                                  .copyWith(color: tokens.brandPrimary),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: tokens.peach.bg,
                  borderRadius: UniBookRadius.inputBorderRadius,
                ),
                child: Text(
                  _deltaBannerText(card.deltaVnd),
                  textAlign: TextAlign.center,
                  style: text.captionTimestamp.tabularNums.copyWith(
                    color: tokens.peach.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (isConflict) ...<Widget>[
                Text(
                  'Một trong hai cuốn vừa có giao dịch khác. Hai bên đều không bị mất lượt.',
                  style: text.captionTimestamp.copyWith(color: tokens.alert.text),
                ),
                const SizedBox(height: 8),
                UniBookButton(
                  key: ValueKey<String>('swap_conflict_reselect_${card.proposalId}'),
                  label: 'Chọn cuốn khác từ Gian hàng',
                  variant: UniBookButtonVariant.outline,
                  height: UniBookSpacing.minVisualTarget,
                  onPressed: onPickAlternativeBook,
                ),
              ] else if (isAccepted) ...<Widget>[
                UniBookButton(
                  key: ValueKey<String>('swap_accepted_meetup_${card.proposalId}'),
                  label: 'Chọn điểm hẹn Campus Meetup (06-04)',
                  leadingIcon: 'calendar_month',
                  height: UniBookSpacing.minVisualTarget,
                  onPressed: onOpenMeetupPicker,
                ),
              ] else if (isWithdrawn || isExpired || isRejected) ...<Widget>[
                Text(
                  isRejected
                      ? 'Đề xuất đã bị từ chối. Cả hai cuốn sách đã tự động mở lại trạng thái Đang mở bán (RB-05).'
                      : 'Cả hai cuốn sách đã tự động mở lại trạng thái Đang mở bán (RB-05).',
                  style: text.captionTimestamp.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ] else if (card.isSenderMe) ...<Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: UniBookButton(
                        key: ValueKey<String>(
                          'swap_edit_delta_${card.proposalId}',
                        ),
                        label: 'Sửa mức bù',
                        variant: UniBookButtonVariant.secondary,
                        height: UniBookSpacing.minVisualTarget,
                        onPressed: () =>
                            onCounterOffer(card.deltaVnd == 0 ? 15000 : 0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: UniBookButton(
                        key: ValueKey<String>(
                          'swap_withdraw_${card.proposalId}',
                        ),
                        label: 'Thu hồi đề xuất',
                        variant: UniBookButtonVariant.destructive,
                        height: UniBookSpacing.minVisualTarget,
                        onPressed: onWithdraw,
                      ),
                    ),
                  ],
                ),
              ] else ...<Widget>[
                UniBookButton(
                  key: ValueKey<String>('swap_accept_${card.proposalId}'),
                  label: 'Chấp nhận đổi 1–1',
                  height: UniBookSpacing.minVisualTarget,
                  onPressed: onAccept,
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: UniBookButton(
                        key: ValueKey<String>(
                          'swap_counter_${card.proposalId}',
                        ),
                        label: 'Đề xuất bù khác',
                        variant: UniBookButtonVariant.outline,
                        height: UniBookSpacing.minVisualTarget,
                        onPressed: () => onCounterOffer(0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: UniBookButton(
                        key: ValueKey<String>(
                          'swap_reject_${card.proposalId}',
                        ),
                        label: 'Từ chối',
                        variant: UniBookButtonVariant.destructive,
                        height: UniBookSpacing.minVisualTarget,
                        onPressed: onReject,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
