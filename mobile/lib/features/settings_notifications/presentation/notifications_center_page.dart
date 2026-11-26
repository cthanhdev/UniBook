import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/settings_notifications_repository.dart';
import 'settings_notifications_providers.dart';

/// Covers `08-01` Notifications Center & `08-06` Empty Notifications +
/// Audit Trail Activity Log (`RB-02` 8s Undo & `RB-10`).
class NotificationsCenterPage extends StatefulWidget {
  /// Creates a [NotificationsCenterPage].
  const NotificationsCenterPage({
    super.key,
    required this.isLoading,
    required this.notifications,
    required this.logs,
    required this.unreadCount,
    required this.filterTab,
    this.initialShowActivityLog = false,
    this.errorMessage,
    this.onRetry,
    this.onMarkNotificationRead,
    required this.onBack,
    required this.onFilterChanged,
    required this.onMarkAllRead,
    required this.onUndoMarkAllRead,
    required this.onOpenDeepLink,
    required this.onExplorePressed,
  });

  final bool isLoading;
  final List<AppNotificationItem> notifications;
  final List<ActivityLogEntry> logs;
  final int unreadCount;
  final NotificationFilterTab filterTab;
  final bool initialShowActivityLog;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final ValueChanged<String>? onMarkNotificationRead;
  final VoidCallback onBack;
  final ValueChanged<NotificationFilterTab> onFilterChanged;
  final Future<bool> Function() onMarkAllRead;
  final Future<void> Function() onUndoMarkAllRead;
  final ValueChanged<String> onOpenDeepLink;
  final VoidCallback onExplorePressed;

  @override
  State<NotificationsCenterPage> createState() =>
      _NotificationsCenterPageState();
}

class _NotificationsCenterPageState extends State<NotificationsCenterPage> {
  late bool _showActivityLog = widget.initialShowActivityLog;

  Future<void> _handleMarkAllRead() async {
    final changed = await widget.onMarkAllRead();
    if (!changed || !mounted) return;
    UniBookUndoSnackbar.show(
      context,
      message: 'Đã đánh dấu đọc tất cả thông báo.',
      onUndo: widget.onUndoMarkAllRead,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: 'Thông báo & Nhật ký',
        onBack: widget.onBack,
        trailing: !_showActivityLog && widget.unreadCount > 0
            ? TextButton(
                key: const ValueKey<String>('notif_mark_all_read_button'),
                onPressed: () {
                  Future<void>.microtask(_handleMarkAllRead);
                },
                child: Text(
                  'Đọc tất cả',
                  style: text.badgeMetadata.copyWith(
                    color: tokens.brandPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            : null,
      ),
      body: ListView(
        key: const ValueKey<String>('notifications_center_scroll'),
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: UniBookFilterChip(
                  key: const ValueKey<String>('notif_tab_notifications'),
                  label: 'Thông báo (${widget.unreadCount})',
                  selected: !_showActivityLog,
                  onTap: () => setState(() => _showActivityLog = false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: UniBookFilterChip(
                  key: const ValueKey<String>('notif_tab_activity_log'),
                  label: 'Nhật ký hoạt động',
                  leadingIconName: 'history',
                  selected: _showActivityLog,
                  onTap: () => setState(() => _showActivityLog = true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (widget.errorMessage != null) ...<Widget>[
            UniBookAlertBanner.offline(
              message: widget.errorMessage!,
              retryLabel: widget.onRetry != null ? 'Thử lại' : 'Đóng',
              onRetry: widget.onRetry ?? () {},
            ),
            const SizedBox(height: 12),
          ],
          if (_showActivityLog) ...<Widget>[
            Text(
              'Nhật ký thao tác gần đây',
              style: text.cardTitle.tabularNums,
            ),
            const SizedBox(height: 10),
            if (widget.isLoading)
              const Column(
                children: <Widget>[
                  UniBookSkeletonBox(height: 72, borderRadius: 16),
                  SizedBox(height: 10),
                  UniBookSkeletonBox(height: 72, borderRadius: 16),
                ],
              )
            else if (widget.logs.isEmpty)
              UniBookEmptyState(
                key: const ValueKey<String>('activity_log_empty_state'),
                iconName: 'history',
                headline: 'Chưa có nhật ký hoạt động',
                body:
                    'Các thao tác đăng sách, lịch hẹn và bảo mật tài khoản sẽ được ghi nhận tại đây.',
                primaryLabel: 'Khám phá giáo trình ngay',
                onPrimaryPressed: widget.onExplorePressed,
              )
            else
              for (final log in widget.logs) ...<Widget>[
              InkWell(
                key: ValueKey<String>('audit_log_${log.id}'),
                borderRadius: UniBookRadius.cardBorderRadius,
                onTap: log.deepLinkRoute == null
                    ? null
                    : () => widget.onOpenDeepLink(log.deepLinkRoute!),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: UniBookRadius.cardBorderRadius,
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Row(
                    children: <Widget>[
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: tokens.mint.bg,
                        child: UniBookIcon(
                          'history',
                          size: 18,
                          color: tokens.mint.text,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              log.actionTitle,
                              style: text.badgeMetadata.tabularNums.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${log.detailLabel} • ${log.deviceLabel}',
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
            ],
          ] else ...<Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                UniBookFilterChip(
                  key: const ValueKey<String>('notif_filter_all'),
                  label: 'Tất cả',
                  selected: widget.filterTab == NotificationFilterTab.all,
                  onTap: () => widget.onFilterChanged(NotificationFilterTab.all),
                ),
                UniBookFilterChip(
                  key: const ValueKey<String>('notif_filter_unread'),
                  label: 'Chưa đọc (${widget.unreadCount})',
                  selected: widget.filterTab == NotificationFilterTab.unread,
                  onTap: () =>
                      widget.onFilterChanged(NotificationFilterTab.unread),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.isLoading)
              const Column(
                children: <Widget>[
                  UniBookSkeletonBox(height: 82, borderRadius: 16),
                  SizedBox(height: 10),
                  UniBookSkeletonBox(height: 82, borderRadius: 16),
                ],
              )
            else if (widget.notifications.isEmpty)
              UniBookEmptyState(
                key: const ValueKey<String>('notifications_empty_state'),
                iconName: 'notifications_none',
                headline: 'Bạn chưa có thông báo mới',
                body:
                    'Khi có sinh viên đăng sách khớp mã môn Kỳ 2 hoặc gửi lịch hẹn tại trường, UniBook sẽ báo ngay tại đây.',
                primaryLabel: 'Khám phá giáo trình ngay',
                onPrimaryPressed: widget.onExplorePressed,
              )
            else
              for (var i = 0; i < widget.notifications.length; i++) ...<Widget>[
                UniBookStaggerEntrance(
                  index: i < 8 ? i : 7,
                  child: _buildNotificationCard(
                    context,
                    tokens,
                    text,
                    widget.notifications[i],
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        ],
      ),
    );
  }

  Widget _buildNotificationCard(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    AppNotificationItem item,
  ) {
    final iconName = switch (item.category) {
      NotificationCategory.nextSemesterMatch => 'auto_awesome',
      NotificationCategory.campusMeetup => 'event_available',
      NotificationCategory.favoritePriceDrop => 'favorite',
      NotificationCategory.system => 'shield',
    };
    return InkWell(
      key: ValueKey<String>('notification_card_${item.id}'),
      borderRadius: UniBookRadius.cardBorderRadius,
      onTap: () {
        widget.onMarkNotificationRead?.call(item.id);
        widget.onOpenDeepLink(item.deepLinkRoute);
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: item.isRead
              ? Theme.of(context).colorScheme.surface
              : tokens.brandPrimarySoft.withValues(alpha: 0.45),
          borderRadius: UniBookRadius.cardBorderRadius,
          border: Border.all(
            color: item.isRead ? tokens.borderSubtle : tokens.brandPrimary,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            CircleAvatar(
              radius: 19,
              backgroundColor: tokens.brandPrimarySoft,
              child: UniBookIcon(
                iconName,
                size: 19,
                color: tokens.brandPrimary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.cardTitle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        item.timestampLabel,
                        style: text.captionTimestamp.tabularNums.copyWith(
                          color: tokens.textMuted,
                        ),
                      ),
                      if (!item.isRead) ...<Widget>[
                        const SizedBox(width: 6),
                        Semantics(
                          label: 'Thông báo chưa đọc',
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: tokens.brandPrimary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    style: text.bodyRegular.tabularNums.copyWith(
                      color: tokens.textSecondary,
                    ),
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
