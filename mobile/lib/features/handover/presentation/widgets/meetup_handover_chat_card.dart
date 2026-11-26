import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../../domain/handover_repository.dart';

/// Covers `06-05` Confirmed Campus Meetup Card and `06-11` Seller Meetup
/// Approval & Two-Way Buyer Rating Card (`M-HAND-02`).
class MeetupHandoverChatCard extends StatelessWidget {
  /// Creates a [MeetupHandoverChatCard].
  const MeetupHandoverChatCard({
    super.key,
    required this.meetup,
    required this.onSellerAccept,
    required this.onReschedule,
    required this.onCancelRollbackActive,
    required this.onManageException,
    required this.onConfirmHandover,
    required this.onRateCounterparty,
  });

  final MeetupCardData meetup;
  final VoidCallback onSellerAccept;
  final VoidCallback onReschedule;
  final VoidCallback onCancelRollbackActive;
  final VoidCallback onManageException;
  final VoidCallback onConfirmHandover;
  final VoidCallback onRateCounterparty;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    final isCancelled = meetup.status == MeetupStatus.cancelled;
    final isNoShow = meetup.status == MeetupStatus.noShowReported;
    final isCompleted = meetup.status == MeetupStatus.completed;
    final isConfirmed = meetup.status == MeetupStatus.confirmed ||
        meetup.status == MeetupStatus.rescheduled;

    return Container(
      key: ValueKey<String>('meetup_chat_card_${meetup.meetupId}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isConfirmed || isCompleted
            ? tokens.mint.bg
            : (isCancelled || isNoShow
                ? tokens.surfaceSubtle
                : Theme.of(context).colorScheme.surface),
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(
          color: isConfirmed || isCompleted
              ? tokens.mint.accent
              : (meetup.isSellerView && meetup.status == MeetupStatus.proposed
                  ? tokens.brandPrimary
                  : tokens.borderSubtle),
          width: isConfirmed || (meetup.isSellerView && !isCancelled) ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (MediaQuery.textScalerOf(context).scale(1) > 1.35)
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                UniBookIcon(
                  'event_available',
                  size: 18,
                  color: isCancelled || isNoShow
                      ? tokens.textSecondary
                      : tokens.mint.text,
                ),
                Text(
                  meetup.isSellerView && meetup.status == MeetupStatus.proposed
                      ? 'Đề xuất lịch hẹn từ ${meetup.peerBuyerName}'
                      : 'Lịch hẹn giao sách tại trường',
                  style: text.cardTitle.copyWith(
                    color: isCancelled || isNoShow
                        ? tokens.textSecondary
                        : tokens.textPrimary,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: UniBookRadius.pillBorderRadius,
                    border: Border.all(
                      color: isCancelled || isNoShow
                          ? tokens.alert.accent
                          : tokens.mint.accent,
                    ),
                  ),
                  child: Text(
                    switch (meetup.status) {
                      MeetupStatus.proposed => 'Chờ xác nhận',
                      MeetupStatus.confirmed ||
                      MeetupStatus.rescheduled =>
                        'ĐÃ XÁC NHẬN',
                      MeetupStatus.cancelled => 'Đã hủy lịch hẹn',
                      MeetupStatus.noShowReported => 'No-show',
                      MeetupStatus.completed => 'Hoàn tất',
                    },
                    style: text.captionTimestamp.copyWith(
                      color: isCancelled || isNoShow
                          ? tokens.alert.text
                          : tokens.mint.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            )
          else
            Row(
            children: <Widget>[
              UniBookIcon(
                'event_available',
                size: 18,
                color: isCancelled || isNoShow
                    ? tokens.textSecondary
                    : tokens.mint.text,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  meetup.isSellerView && meetup.status == MeetupStatus.proposed
                      ? 'Đề xuất lịch hẹn từ ${meetup.peerBuyerName}'
                      : 'Lịch hẹn giao sách tại trường',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.cardTitle.copyWith(
                    color: isCancelled || isNoShow
                        ? tokens.textSecondary
                        : tokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: UniBookRadius.pillBorderRadius,
                  border: Border.all(
                    color: isCancelled || isNoShow
                        ? tokens.alert.accent
                        : tokens.mint.accent,
                  ),
                ),
                child: Text(
                  switch (meetup.status) {
                    MeetupStatus.proposed => 'Chờ xác nhận',
                    MeetupStatus.confirmed ||
                    MeetupStatus.rescheduled =>
                      'ĐÃ XÁC NHẬN',
                    MeetupStatus.cancelled => 'Đã hủy lịch hẹn',
                    MeetupStatus.noShowReported => 'No-show',
                    MeetupStatus.completed => 'Hoàn tất',
                  },
                  style: text.captionTimestamp.copyWith(
                    color: isCancelled || isNoShow
                        ? tokens.alert.text
                        : tokens.mint.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.inputBorderRadius,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    UniBookIcon(
                      'pin_drop',
                      size: 16,
                      color: tokens.brandPrimary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        meetup.safePointName,
                        style: text.bodyRegular,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: <Widget>[
                    UniBookIcon(
                      'schedule',
                      size: 16,
                      color: tokens.brandPrimary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        meetup.scheduledAtLabel,
                        style: text.bodyRegular.tabularNums,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: <Widget>[
                    UniBookIcon(
                      'payments',
                      size: 16,
                      color: tokens.mint.text,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        meetup.priceLabel,
                        style: text.badgeMetadata.tabularNums.copyWith(
                          color: tokens.mint.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (meetup.delayPingNote != null) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    meetup.delayPingNote!,
                    style: text.captionTimestamp.copyWith(
                      color: tokens.brandPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (isCancelled || isNoShow) ...<Widget>[
            Text(
              'Sách ${meetup.courseCode} đã tự động mở bán lại.',
              style: text.captionTimestamp.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (isCompleted) ...<Widget>[
            UniBookButton(
              key: ValueKey<String>('meetup_rate_button_${meetup.meetupId}'),
              label: meetup.isSellerView
                  ? 'Gửi đánh giá người mua (${meetup.peerBuyerName})'
                  : 'Đánh giá giao dịch 5 ★',
              leadingIcon: 'star',
              onPressed: onRateCounterparty,
            ),
          ] else if (meetup.isSellerView &&
              meetup.status == MeetupStatus.proposed) ...<Widget>[
            UniBookButton(
              key: ValueKey<String>('meetup_seller_accept_${meetup.meetupId}'),
              label: 'Chấp nhận lịch hẹn',
              leadingIcon: 'check_circle',
              onPressed: onSellerAccept,
            ),
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                Expanded(
                  child: UniBookButton(
                    key: ValueKey<String>(
                      'meetup_seller_reschedule_${meetup.meetupId}',
                    ),
                    label: 'Đổi giờ / điểm hẹn',
                    variant: UniBookButtonVariant.outline,
                    height: UniBookSpacing.minTouchTarget,
                    onPressed: onReschedule,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: UniBookButton(
                    key: ValueKey<String>(
                      'meetup_seller_cancel_${meetup.meetupId}',
                    ),
                    label: 'Hủy lịch hẹn',
                    variant: UniBookButtonVariant.destructive,
                    height: UniBookSpacing.minTouchTarget,
                    onPressed: onCancelRollbackActive,
                  ),
                ),
              ],
            ),
          ] else if (isConfirmed) ...<Widget>[
            UniBookButton(
              key: ValueKey<String>('meetup_confirm_done_${meetup.meetupId}'),
              label: 'Xác nhận đã nhận sách & Đánh giá',
              leadingIcon: 'verified_user',
              onPressed: onConfirmHandover,
            ),
            const SizedBox(height: 8),
            UniBookButton(
              key: ValueKey<String>('meetup_manage_exc_${meetup.meetupId}'),
              label: 'Quản lý / Báo sự cố',
              variant: UniBookButtonVariant.outline,
              leadingIcon: 'calendar_clock',
              onPressed: onManageException,
            ),
          ] else ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: UniBookButton(
                    key: ValueKey<String>(
                      'meetup_manage_exc_${meetup.meetupId}',
                    ),
                    label: 'Đổi giờ / Hủy lịch hẹn',
                    variant: UniBookButtonVariant.outline,
                    height: UniBookSpacing.minTouchTarget,
                    onPressed: onManageException,
                  ),
                ),
                if (kDebugMode) ...<Widget>[
                  const SizedBox(width: 8),
                  Expanded(
                    child: UniBookButton(
                      key: ValueKey<String>(
                        'meetup_buyer_confirm_accept_${meetup.meetupId}',
                      ),
                      label: 'Chấp nhận nhanh',
                      variant: UniBookButtonVariant.secondary,
                      height: UniBookSpacing.minTouchTarget,
                      onPressed: onSellerAccept,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
