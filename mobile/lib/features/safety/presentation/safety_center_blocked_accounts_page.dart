import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/safety_repository.dart';

/// Covers `08-03` Safety Center, 2h SLA Report Tracker, Blocked Accounts
/// (`M-SAFE-03` Tier 2 unblock), and 3 Golden Campus Rules.
class SafetyCenterBlockedAccountsPage extends StatelessWidget {
  /// Creates a [SafetyCenterBlockedAccountsPage].
  const SafetyCenterBlockedAccountsPage({
    super.key,
    required this.isLoading,
    required this.blockedAccounts,
    this.errorMessage,
    this.latestReportSummary,
    this.onRestoreBlocked,
    required this.onBack,
    required this.onRetry,
    required this.onUnblock,
  });

  final bool isLoading;
  final List<BlockedAccountEntry> blockedAccounts;
  final String? errorMessage;
  final String? latestReportSummary;
  final ValueChanged<BlockedAccountEntry>? onRestoreBlocked;
  final VoidCallback onBack;
  final VoidCallback onRetry;
  final ValueChanged<String> onUnblock;

  Future<void> _confirmUnblock(
    BuildContext context,
    BlockedAccountEntry entry,
  ) async {
    final confirmed = await UniBookBottomSheet.show<bool>(
      context: context,
      title: 'Bỏ chặn tài khoản?',
      subtitle:
          'Bạn có muốn bỏ chặn ${entry.displayName}? Hai bên có thể xem lại tin đăng và nhắn hỏi qua Safe Chat.',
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
                label: 'Giữ chặn',
                variant: UniBookButtonVariant.outline,
                onPressed: () => Navigator.of(sheetCtx).pop(false),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: UniBookButton(
                key: ValueKey<String>('confirm_unblock_${entry.userId}'),
                label: 'Bỏ chặn',
                variant: UniBookButtonVariant.destructive,
                onPressed: () => Navigator.of(sheetCtx).pop(true),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && context.mounted) {
      onUnblock(entry.userId);
      UniBookUndoSnackbar.show(
        context,
        message: 'Đã bỏ chặn ${entry.displayName}',
        onUndo: () => onRestoreBlocked?.call(entry),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: 'Trung tâm An toàn',
        onBack: onBack,
        trailing: UniBookBadge.verifiedStudent('Xử lý ≤ 2h'),
      ),
      body: ListView(
        key: const ValueKey<String>('safety_center_scroll'),
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        children: <Widget>[
          if (errorMessage != null) ...<Widget>[
            UniBookAlertBanner.offline(
              message: errorMessage!,
              onRetry: onRetry,
            ),
            const SizedBox(height: 12),
          ],
          // 2h Moderation Tracker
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        blockedAccounts.isNotEmpty
                            ? 'Theo dõi xử lý vi phạm (${blockedAccounts.length})'
                            : 'Báo cáo an toàn (SLA ≤ 2 giờ)',
                        style: text.cardTitle.tabularNums,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.mint.bg,
                        borderRadius: UniBookRadius.pillBorderRadius,
                      ),
                      child: Text(
                        blockedAccounts.isNotEmpty
                            ? 'Đang chặn bảo vệ'
                            : 'Chưa có báo cáo mở',
                        style: text.captionTimestamp.copyWith(
                          color: tokens.mint.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  latestReportSummary ??
                      (blockedAccounts.isNotEmpty
                          ? '${blockedAccounts.first.reasonSummary} • Đã chặn 2 chiều & tiếp nhận SLA 2 giờ'
                          : 'Mọi báo cáo chuyển khoản cọc hoặc sai lệch nội dung sẽ được BQT phản hồi trong 2 giờ.'),
                  style: text.badgeMetadata.tabularNums.copyWith(
                    color: tokens.mint.text,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Blocked Accounts Section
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
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Tài khoản đã chặn (${blockedAccounts.length})',
                        style: text.cardTitle.tabularNums,
                      ),
                    ),
                    Text(
                      'Tự động ẩn tin',
                      style: text.captionTimestamp.copyWith(
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (isLoading && blockedAccounts.isEmpty)
                  const UniBookSkeletonBox(height: 58, borderRadius: 12)
                else if (blockedAccounts.isEmpty)
                  Text(
                    'Chưa có tài khoản nào trong danh sách chặn.',
                    style: text.bodyRegular.copyWith(
                      color: tokens.textSecondary,
                    ),
                  )
                else
                  for (final entry in blockedAccounts) ...<Widget>[
                    Container(
                      key: ValueKey<String>('blocked_account_${entry.userId}'),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: tokens.surfaceSubtle,
                        borderRadius: UniBookRadius.inputBorderRadius,
                      ),
                      child: Row(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: tokens.alert.bg,
                            child: Text(
                              entry.initials,
                              style: text.captionTimestamp.copyWith(
                                color: tokens.alert.text,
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
                                  entry.displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.cardTitle,
                                ),
                                Text(
                                  '${entry.blockedAtLabel} • ${entry.reasonSummary}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.captionTimestamp.tabularNums
                                      .copyWith(color: tokens.alert.text),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 104,
                            child: UniBookButton(
                              key: ValueKey<String>(
                                'unblock_button_${entry.userId}',
                              ),
                              label: 'Bỏ chặn',
                              variant: UniBookButtonVariant.outline,
                              height: UniBookSpacing.minTouchTarget,
                              onPressed: () {
                                Future<void>.microtask(() {
                                  if (context.mounted) {
                                    _confirmUnblock(context, entry);
                                  }
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          // 3 Golden Campus Rules
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.sand.bg,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.sand.accent),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    UniBookIcon(
                      'shield',
                      size: 20,
                      color: tokens.sand.text,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '3 Nguyên tắc Vàng Giao dịch Campus',
                        style: text.cardTitle.copyWith(color: tokens.sand.text),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _ruleRow(
                  text,
                  tokens,
                  '1. Không chuyển khoản cọc trước',
                  'Tuyệt đối không gửi tiền giữ chỗ qua STK ngân hàng, MoMo hay mã QR.',
                ),
                const SizedBox(height: 8),
                _ruleRow(
                  text,
                  tokens,
                  '2. Kiểm tra sách thực tế / COD đồng kiểm 0đ',
                  'Soi trang highlight trực tiếp hoặc mở hộp đồng kiểm trước shipper.',
                ),
                const SizedBox(height: 8),
                _ruleRow(
                  text,
                  tokens,
                  '3. Gặp khung giờ sáng tại điểm công cộng',
                  'Ưu tiên Thư viện Trung tâm, Sảnh nhà A1 hoặc điểm trong bán kính 2km có camera.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ruleRow(
    UniBookTypography text,
    UniBookSemanticTokens tokens,
    String title,
    String subtitle,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: text.badgeMetadata.copyWith(
            color: tokens.sand.text,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          subtitle,
          style: text.captionTimestamp.copyWith(color: tokens.textPrimary),
        ),
      ],
    );
  }
}
