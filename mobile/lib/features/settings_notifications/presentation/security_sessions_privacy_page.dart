import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/settings_notifications_repository.dart';

/// Covers `08-05` Security Sessions (`SEC-05`), Data Export & Tier 3 Account
/// Deletion (`SEC-04` 14-day grace window, **zero playful bounce `PHY-03`**).
class SecuritySessionsPrivacyPage extends StatefulWidget {
  /// Creates a [SecuritySessionsPrivacyPage].
  const SecuritySessionsPrivacyPage({
    super.key,
    required this.isLoading,
    this.errorMessage,
    this.studentId = '2210482',
    required this.sessions,
    required this.deletion,
    this.exportBannerMessage,
    this.deletionError,
    required this.errorShakeEpoch,
    required this.onBack,
    this.onRetry,
    required this.onRevokeSession,
    required this.onRevokeAllOthers,
    required this.onRequestExport,
    required this.onRequestDeletion,
    required this.onCancelDeletion,
  });

  final bool isLoading;
  final String? errorMessage;
  final String studentId;
  final List<ActiveDeviceSession> sessions;
  final AccountDeletionRequestState deletion;
  final String? exportBannerMessage;
  final String? deletionError;
  final int errorShakeEpoch;
  final VoidCallback onBack;
  final VoidCallback? onRetry;
  final ValueChanged<String> onRevokeSession;
  final VoidCallback onRevokeAllOthers;
  final VoidCallback onRequestExport;
  final Future<bool> Function(String confirmStudentId) onRequestDeletion;
  final VoidCallback onCancelDeletion;

  @override
  State<SecuritySessionsPrivacyPage> createState() =>
      _SecuritySessionsPrivacyPageState();
}

class _SecuritySessionsPrivacyPageState
    extends State<SecuritySessionsPrivacyPage> {
  final TextEditingController _mssvController = TextEditingController();
  bool _showDeleteConfirmForm = false;
  bool _deleting = false;

  @override
  void dispose() {
    _mssvController.dispose();
    super.dispose();
  }

  Future<void> _confirmRevokeAll() async {
    final ok = await UniBookBottomSheet.show<bool>(
      context: context,
      title: 'Đăng xuất khỏi mọi thiết bị khác?',
      subtitle:
          'Phiên đăng nhập trên máy tính và các thiết bị khác sẽ bị thu hồi ngay lập tức.',
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          8,
          UniBookSpacing.gutter,
          16,
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: UniBookButton(
                label: 'Hủy',
                variant: UniBookButtonVariant.outline,
                onPressed: () => Navigator.of(sheetCtx).pop(false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: UniBookButton(
                key: const ValueKey<String>('confirm_revoke_all_dialog_button'),
                label: 'Đăng xuất tất cả',
                variant: UniBookButtonVariant.destructive,
                onPressed: () => Navigator.of(sheetCtx).pop(true),
              ),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      widget.onRevokeAllOthers();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final hasOtherSessions = widget.sessions.any((s) => !s.isCurrentDevice);

    return UniBookScaffold(
      ambientGlow: false,
      topBar: UniBookTopBar.subpage(
        title: 'Bảo mật phiên & Dữ liệu',
        onBack: widget.onBack,
      ),
      body: ListView(
        key: const ValueKey<String>('security_privacy_scroll'),
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        children: <Widget>[
          if (widget.errorMessage != null) ...<Widget>[
            UniBookAlertBanner.offline(
              message: widget.errorMessage!,
              onRetry: widget.onRetry,
            ),
            const SizedBox(height: 12),
          ],
          if (widget.isLoading) ...<Widget>[
            const UniBookSkeletonBox(height: 120),
            const SizedBox(height: 14),
            const UniBookSkeletonBox(height: 96),
          ] else ...<Widget>[
          Text(
            'Thiết bị đang đăng nhập (${widget.sessions.length})',
            style: text.cardTitle.tabularNums,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (final s in widget.sessions) ...<Widget>[
                  Row(
                    key: ValueKey<String>('device_session_${s.sessionId}'),
                    children: <Widget>[
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: s.isCurrentDevice
                            ? tokens.brandPrimarySoft
                            : tokens.surfaceSubtle,
                        child: UniBookIcon(
                          s.isCurrentDevice ? 'smartphone' : 'laptop_mac',
                          size: 18,
                          color: s.isCurrentDevice
                              ? tokens.brandPrimary
                              : tokens.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              s.deviceName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.cardTitle.tabularNums,
                            ),
                            Text(
                              '${s.locationLabel} • ${s.lastActiveLabel}',
                              style: text.captionTimestamp.tabularNums.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (s.isCurrentDevice)
                        Flexible(
                          child: UniBookBadge.verifiedStudent('Đang hoạt động'),
                        )
                      else
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 96,
                            maxWidth: 150,
                          ),
                          child: UniBookButton(
                            key: ValueKey<String>(
                              'revoke_session_${s.sessionId}',
                            ),
                            label: 'Đăng xuất',
                            variant: UniBookButtonVariant.outline,
                            expanded: false,
                            height: UniBookSpacing.minTouchTarget,
                            onPressed: () => widget.onRevokeSession(s.sessionId),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
                if (hasOtherSessions)
                  UniBookButton(
                    key: const ValueKey<String>('revoke_all_others_button'),
                    label: 'Đăng xuất khỏi tất cả thiết bị khác',
                    variant: UniBookButtonVariant.destructive,
                    onPressed: () {
                      Future<void>.microtask(_confirmRevokeAll);
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Quyền riêng tư & Dữ liệu cá nhân', style: text.cardTitle),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                UniBookButton(
                  key: const ValueKey<String>('export_personal_data_button'),
                  label: 'Xuất dữ liệu cá nhân (JSON / PDF)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'download',
                  onPressed: widget.onRequestExport,
                ),
                if (widget.exportBannerMessage != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Container(
                    key: const ValueKey<String>('export_data_ready_banner'),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: tokens.mint.bg,
                      borderRadius: UniBookRadius.inputBorderRadius,
                      border: Border.all(color: tokens.mint.accent),
                    ),
                    child: Text(
                      widget.exportBannerMessage!,
                      style: text.captionTimestamp.copyWith(
                        color: tokens.mint.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Tier 3 Account Deletion (SEC-04 14-day grace window, zero bounce)
          UniBookErrorShake(
            triggerCount: widget.errorShakeEpoch,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: widget.deletion.isPendingDeletion
                    ? tokens.sand.bg
                    : tokens.alert.bg,
                borderRadius: UniBookRadius.cardBorderRadius,
                border: Border.all(
                  color: widget.deletion.isPendingDeletion
                      ? tokens.sand.accent
                      : tokens.alert.accent,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (widget.deletion.isPendingDeletion) ...<Widget>[
                    Text(
                      'Tài khoản đang trong cửa sổ chờ xóa ${widget.deletion.graceDays} ngày',
                      style: text.cardTitle.tabularNums.copyWith(
                        color: tokens.sand.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dự kiến xóa vĩnh viễn: ${widget.deletion.scheduledDeleteDateLabel}. Mọi tin đăng đã tạm ẩn.',
                      style: text.captionTimestamp.tabularNums.copyWith(
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    UniBookButton(
                      key: const ValueKey<String>('cancel_account_deletion_button'),
                      label: 'Hủy yêu cầu xóa tài khoản',
                      onPressed: widget.onCancelDeletion,
                    ),
                  ] else if (_showDeleteConfirmForm) ...<Widget>[
                    Text(
                      'Xác nhận xóa tài khoản (Cửa sổ chờ 14 ngày • SEC-04)',
                      style: text.cardTitle.tabularNums.copyWith(
                        color: tokens.alert.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Nhập chính xác MSSV (${widget.studentId}) để xác nhận. Bạn có 14 ngày để hoàn tác trước khi xóa vĩnh viễn.',
                      style: text.captionTimestamp.tabularNums.copyWith(
                        color: tokens.alert.text,
                      ),
                    ),
                    const SizedBox(height: 10),
                    UniBookTextField(
                      key: const ValueKey<String>('delete_account_mssv_input'),
                      label: 'Nhập MSSV (VD: ${widget.studentId})',
                      controller: _mssvController,
                      errorText: widget.deletionError,
                    ),
                    const SizedBox(height: 10),
                    UniBookButton(
                      key: const ValueKey<String>('confirm_delete_account_button'),
                      label: _deleting
                          ? 'Đang gửi yêu cầu...'
                          : 'Xác nhận yêu cầu xóa tài khoản',
                      variant: UniBookButtonVariant.destructive,
                      isLoading: _deleting,
                      onPressed: _deleting
                          ? null
                          : () {
                              setState(() => _deleting = true);
                              Future<void>.microtask(() async {
                                try {
                                  final ok = await widget.onRequestDeletion(
                                    _mssvController.text,
                                  );
                                  if (ok && mounted) {
                                    setState(
                                      () => _showDeleteConfirmForm = false,
                                    );
                                  }
                                } finally {
                                  if (mounted) {
                                    setState(() => _deleting = false);
                                  }
                                }
                              });
                            },
                    ),
                  ] else ...<Widget>[
                    Text(
                      'Vùng nguy hiểm — Xóa tài khoản',
                      style: text.cardTitle.copyWith(color: tokens.alert.text),
                    ),
                    const SizedBox(height: 6),
                    UniBookButton(
                      key: const ValueKey<String>('open_delete_account_form_button'),
                      label: 'Yêu cầu xóa tài khoản',
                      variant: UniBookButtonVariant.destructive,
                      leadingIcon: 'delete_forever',
                      onPressed: () =>
                          setState(() => _showDeleteConfirmForm = true),
                    ),
                  ],
                ],
              ),
            ),
          ),
          ],
        ],
      ),
    );
  }
}
