import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';

/// Covers `07-05` Report Confirmed & Account Protected (`M-SAFE-02`, SLA `2h`).
class ReportConfirmedProtectedPage extends StatelessWidget {
  /// Creates a [ReportConfirmedProtectedPage].
  const ReportConfirmedProtectedPage({
    super.key,
    required this.reportId,
    required this.targetUserName,
    required this.slaHours,
    required this.onOpenBlockedList,
    required this.onGoExplore,
  });

  final String reportId;
  final String targetUserName;
  final int slaHours;
  final VoidCallback onOpenBlockedList;
  final VoidCallback onGoExplore;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.tabTitle(
        title: 'Đã bảo vệ an toàn',
        trailing: UniBookBadge.verifiedStudent('SLA $slaHours giờ'),
      ),
      bottomBar: Container(
        padding: EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          10,
          UniBookSpacing.gutter,
          MediaQuery.paddingOf(context).bottom + 12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            UniBookButton(
              key: const ValueKey<String>('report_confirmed_blocked_button'),
              label: 'Xem danh sách đã chặn (08-03)',
              variant: UniBookButtonVariant.outline,
              leadingIcon: 'shield',
              onPressed: onOpenBlockedList,
            ),
            const SizedBox(height: 8),
            UniBookButton(
              key: const ValueKey<String>('report_confirmed_explore_button'),
              label: 'Quay về Trang chủ Khám phá',
              onPressed: onGoExplore,
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        children: <Widget>[
          const SizedBox(height: 24),
          Center(
            child: Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: tokens.mint.bg,
                shape: BoxShape.circle,
                border: Border.all(color: tokens.mint.accent, width: 1.5),
              ),
              alignment: Alignment.center,
              child: UniBookIcon(
                'shield',
                size: 40,
                color: tokens.mint.text,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Đã gửi báo cáo & Chặn tài khoản',
            textAlign: TextAlign.center,
            style: text.screenTitle,
          ),
          const SizedBox(height: 8),
          Text(
            'UniBook đã chặn $targetUserName nhắn tin cho bạn và chuyển bằng chứng chat (#$reportId) cho Ban quản trị xử lý trong $slaHours giờ.',
            textAlign: TextAlign.center,
            style: text.bodyRegular.tabularNums.copyWith(
              color: tokens.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.brandPrimarySoft,
              borderRadius: UniBookRadius.cardBorderRadius,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                UniBookIcon(
                  'info',
                  size: 20,
                  color: tokens.brandPrimary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Nguyên tắc an toàn UniBook: Tuyệt đối không chuyển khoản cọc trước. Chỉ giao dịch trực tiếp tại cơ sở trường hoặc nhận sách COD đồng kiểm 0đ cọc.',
                    style: text.captionTimestamp.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
