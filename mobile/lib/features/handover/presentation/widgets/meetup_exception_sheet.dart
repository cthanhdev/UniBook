import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../../domain/handover_repository.dart';

/// Covers `06-14` Meetup Exception & Anti-Stuck Escape Sheet (`FLOW-07`, `M-HAND-03`).
///
/// Tier 3 risk actions (`Hủy lịch hẹn`, `No-show >= 20m`): **no bouncy overshoot
/// (`PHY-03`)**; locks No-show with clear helper (`ST-11`) when `< 20` minutes.
class MeetupExceptionSheet extends StatelessWidget {
  /// Creates a [MeetupExceptionSheet].
  const MeetupExceptionSheet({
    super.key,
    required this.meetup,
    required this.onPingDelay10m,
    required this.onReschedule,
    required this.onCancelRollbackActive,
    required this.onReportNoShow,
  });

  /// Shows `06-14` as an Apple-Spring `UniBookBottomSheet`.
  static Future<void> show(
    BuildContext context, {
    required MeetupCardData meetup,
    required VoidCallback onPingDelay10m,
    required VoidCallback onReschedule,
    required VoidCallback onCancelRollbackActive,
    required VoidCallback onReportNoShow,
  }) {
    return UniBookBottomSheet.show<void>(
      context: context,
      builder: (_) => MeetupExceptionSheet(
        meetup: meetup,
        onPingDelay10m: onPingDelay10m,
        onReschedule: onReschedule,
        onCancelRollbackActive: onCancelRollbackActive,
        onReportNoShow: onReportNoShow,
      ),
    );
  }

  final MeetupCardData meetup;
  final VoidCallback onPingDelay10m;
  final VoidCallback onReschedule;
  final VoidCallback onCancelRollbackActive;
  final VoidCallback onReportNoShow;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final canReportNoShow = meetup.waitedMinutes >= 20;

    return Material(
      type: MaterialType.transparency,
      child: SingleChildScrollView(
        key: const ValueKey<String>('meetup_exception_sheet_scroll'),
        padding: EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          4,
          UniBookSpacing.gutter,
          MediaQuery.paddingOf(context).bottom + 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                UniBookIcon(
                  'calendar_clock',
                  size: 20,
                  color: tokens.brandPrimary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Quản lý lịch hẹn tại trường',
                    style: text.screenTitle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: tokens.surfaceSubtle,
                borderRadius: UniBookRadius.inputBorderRadius,
              ),
              child: Text(
                '${meetup.courseCode} • ${meetup.safePointName} • ${meetup.scheduledAtLabel}',
                style: text.badgeMetadata.tabularNums.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 12),
            // 1: Ping delay 10m
            UniBookSpringPressable(
              key: const ValueKey<String>('meetup_exc_ping_delay_button'),
              onTap: () {
                Navigator.of(context).pop();
                onPingDelay10m();
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.brandPrimarySoft,
                  borderRadius: UniBookRadius.cardBorderRadius,
                ),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: tokens.brandCta,
                      child: const UniBookIcon(
                        'schedule',
                        size: 16,
                        color: UniBookColors.surfaceCard,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Báo mình đang tới (trễ ~10 phút)',
                            style: text.cardTitle.tabularNums.copyWith(
                              color: tokens.brandPrimary,
                            ),
                          ),
                          Text(
                            'Gửi thông báo nhanh tức thì để đối phương yên tâm chờ',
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
            const SizedBox(height: 10),
            // 2: Reschedule
            UniBookSpringPressable(
              key: const ValueKey<String>('meetup_exc_reschedule_button'),
              onTap: () {
                Navigator.of(context).pop();
                onReschedule();
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.surfaceSubtle,
                  borderRadius: UniBookRadius.cardBorderRadius,
                  border: Border.all(color: tokens.borderSubtle),
                ),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      child: UniBookIcon(
                        'edit_calendar',
                        size: 16,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Đề xuất đổi giờ hoặc điểm hẹn',
                            style: text.cardTitle,
                          ),
                          Text(
                            'Chọn lại khung giờ và điểm an toàn trong bán kính 2km',
                            style: text.captionTimestamp.tabularNums.copyWith(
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
            const SizedBox(height: 10),
            // 3: Cancel with atomic RB-05 rollback to ACTIVE
            UniBookSpringPressable(
              key: const ValueKey<String>('meetup_exc_cancel_button'),
              onTap: () {
                Navigator.of(context).pop();
                onCancelRollbackActive();
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.sand.bg,
                  borderRadius: UniBookRadius.cardBorderRadius,
                  border: Border.all(color: tokens.sand.accent),
                ),
                child: Row(
                  children: <Widget>[
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: tokens.sand.accent,
                      child: UniBookIcon(
                        'event_busy',
                        size: 16,
                        color: tokens.sand.text,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Hủy lịch hẹn (Mở bán lại sách)',
                            style: text.cardTitle.copyWith(
                              color: tokens.sand.text,
                            ),
                          ),
                          Text(
                            'Sách ${meetup.courseCode} tự động khôi phục trạng thái Đang mở bán (RB-05)',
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
            const SizedBox(height: 10),
            // 4: Report No-Show (locked < 20 min, unlocked >= 20 min, ZERO bouncy spring)
            Opacity(
              opacity: canReportNoShow ? 1.0 : 0.65,
              child: InkWell(
                key: const ValueKey<String>('meetup_exc_noshow_button'),
                borderRadius: UniBookRadius.cardBorderRadius,
                onTap: canReportNoShow
                    ? () {
                        Navigator.of(context).pop();
                        onReportNoShow();
                      }
                    : null,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.alert.bg,
                    borderRadius: UniBookRadius.cardBorderRadius,
                    border: Border.all(color: tokens.alert.accent),
                  ),
                  child: Row(
                    children: <Widget>[
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Theme.of(context).colorScheme.error,
                        child: const UniBookIcon(
                          'person_off',
                          size: 16,
                          color: UniBookColors.surfaceCard,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Báo không gặp đối phương (No-show)',
                              style: text.cardTitle.copyWith(
                                color: tokens.alert.text,
                              ),
                            ),
                            Text(
                              canReportNoShow
                                  ? 'Đã chờ ${meetup.waitedMinutes} phút (đạt ngưỡng 20 phút) • Bấm để mở khóa sách'
                                  : 'Đang khóa: Cần chờ đủ 20 phút tại điểm hẹn (mới chờ ${meetup.waitedMinutes}/20 phút)',
                              style: text.captionTimestamp.tabularNums.copyWith(
                                color: tokens.alert.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            UniBookButton(
              key: const ValueKey<String>('meetup_exc_dismiss_button'),
              label: 'Giữ nguyên lịch hẹn',
              variant: UniBookButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
