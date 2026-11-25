import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../../domain/handover_repository.dart';

/// Covers `06-10` Co-Inspection COD Tracking Card inside Safe Chat (`M-HAND-05`).
class CodTrackingChatCard extends StatelessWidget {
  /// Creates a [CodTrackingChatCard].
  const CodTrackingChatCard({
    super.key,
    required this.order,
    required this.onConfirmInspectionPass,
    required this.onRejectInspectionReturn0d,
    required this.onCancelBeforePickupFree,
  });

  final CodOrderCardData order;
  final VoidCallback onConfirmInspectionPass;
  final VoidCallback onRejectInspectionReturn0d;
  final VoidCallback onCancelBeforePickupFree;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    final isCancelled = order.status == CodStatus.cancelled;
    final isRejected = order.status == CodStatus.rejectedReturned;
    final isCompleted = order.status == CodStatus.completed;

    return Container(
      key: ValueKey<String>('cod_tracking_card_${order.orderId}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(
          color: isRejected
              ? tokens.alert.accent
              : (isCompleted ? tokens.mint.accent : tokens.borderSubtle),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 44,
                decoration: BoxDecoration(
                  color: tokens.surfaceSubtle,
                  borderRadius: UniBookRadius.inputBorderRadius,
                ),
                alignment: Alignment.center,
                child: Text(
                  order.courseCode,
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
                      order.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.cardTitle,
                    ),
                    Text(
                      '${order.priceVnd ~/ 1000}.000đ + ${order.shippingFeeVnd ~/ 1000}.000đ ship • Cọc 0đ',
                      style: text.captionTimestamp.tabularNums.copyWith(
                        color: tokens.brandPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isRejected
                      ? tokens.alert.bg
                      : (isCompleted ? tokens.mint.bg : tokens.brandPrimarySoft),
                  borderRadius: UniBookRadius.pillBorderRadius,
                ),
                child: Text(
                  switch (order.status) {
                    CodStatus.awaitingDropoff => 'Chờ shipper lấy',
                    CodStatus.inTransit => 'Đang giao COD',
                    CodStatus.arrivedAtDorm => 'Tới KTX • Đồng kiểm',
                    CodStatus.completed => 'Đã nhận & trả COD',
                    CodStatus.rejectedReturned => 'Hoàn hàng 0đ',
                    CodStatus.cancelled => 'Đã hủy miễn phí',
                  },
                  style: text.captionTimestamp.copyWith(
                    color: isRejected
                        ? tokens.alert.text
                        : (isCompleted ? tokens.mint.text : tokens.brandPrimary),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: tokens.surfaceSubtle,
              borderRadius: UniBookRadius.inputBorderRadius,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Mã vận đơn: ${order.trackingCode}',
                    style: text.captionTimestamp.tabularNums.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  'Thu hộ ${order.totalCodVnd ~/ 1000}k',
                  style: text.captionTimestamp.tabularNums.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (order.timeline.isNotEmpty) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                for (final step in order.timeline)
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 11,
                          backgroundColor: step.isCompleted
                              ? tokens.mint.bg
                              : (step.isActive
                                  ? tokens.brandPrimary
                                  : tokens.surfaceSubtle),
                          child: UniBookIcon(
                            step.isCompleted
                                ? 'check'
                                : (step.isActive
                                    ? 'local_shipping'
                                    : 'inventory_2'),
                            size: 13,
                            color: step.isCompleted
                                ? tokens.mint.text
                                : (step.isActive
                                    ? UniBookColors.surfaceCard
                                    : tokens.textMuted),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          step.title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.captionTimestamp.copyWith(
                            color: step.isActive
                                ? tokens.brandPrimary
                                : tokens.textSecondary,
                            fontWeight: step.isActive || step.isCompleted
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          // Crimson anti-scam guardrail reminder inside COD tracking card.
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: tokens.alert.bg,
              borderRadius: UniBookRadius.inputBorderRadius,
              border: Border.all(color: tokens.alert.accent),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                UniBookIcon(
                  'warning',
                  size: 16,
                  color: tokens.alert.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tuyệt đối không chuyển khoản ship/cọc trước — chỉ trả tiền mặt sau khi mở hộp đồng kiểm đúng trang highlight.',
                    style: text.captionTimestamp.copyWith(
                      color: tokens.alert.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!isCancelled && !isRejected && !isCompleted) ...<Widget>[
            const SizedBox(height: 10),
            UniBookButton(
              key: ValueKey<String>('cod_confirm_pass_${order.orderId}'),
              label: 'Đồng kiểm đúng → Xác nhận (06-16)',
              leadingIcon: 'verified_user',
              onPressed: onConfirmInspectionPass,
            ),
            const SizedBox(height: 8),
            UniBookButton(
              key: ValueKey<String>('cod_reject_return_${order.orderId}'),
              label: 'Từ chối nhận & Hoàn trả 0đ (06-15)',
              variant: UniBookButtonVariant.destructive,
              leadingIcon: 'warning',
              onPressed: onRejectInspectionReturn0d,
            ),
            if (order.status == CodStatus.awaitingDropoff) ...<Widget>[
              const SizedBox(height: 6),
              UniBookButton(
                key: ValueKey<String>('cod_cancel_pickup_${order.orderId}'),
                label: 'Hủy yêu cầu COD miễn phí (trước lấy hàng)',
                variant: UniBookButtonVariant.outline,
                onPressed: onCancelBeforePickupFree,
              ),
            ],
          ],
        ],
      ),
    );
  }
}
