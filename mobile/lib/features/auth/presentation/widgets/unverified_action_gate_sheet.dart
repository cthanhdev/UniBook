import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../../domain/auth_repository.dart';

/// Outcome returned when closing [UnverifiedActionGateSheet] (`02-13`).
enum UnverifiedGateAction {
  /// User chose instant `.edu.vn` email verification.
  verifyEduEmail,

  /// User saved a local listing/message draft first (`Draft Mode`).
  saveDraftFirst,

  /// User opened backup 24h ID card progress (`02-10`) or upload (`02-06`).
  openIdCardFlow,

  /// Sheet dismissed back to read-only browsing.
  dismissed,
}

/// Covers `02-13` (Unverified Student `403` Action Gate Bottom Sheet `ST-09`).
///
/// Never dead-ends: clearly explains why posting/chat requires verification,
/// highlights non-blocking capabilities (`browse`, `highlight 1.5x`, `save`),
/// lets the student save a listing draft before leaving, or switch directly
/// to `.edu.vn` / 24h ID Card status.
class UnverifiedActionGateSheet extends StatelessWidget {
  /// Creates an [UnverifiedActionGateSheet].
  const UnverifiedActionGateSheet({
    super.key,
    required this.capabilities,
    required this.actionLabel,
    required this.onVerifyEduEmail,
    required this.onSaveDraftFirst,
    required this.onOpenIdCardFlow,
  });

  /// Active capability snapshot (`M-AUTH-08`).
  final StudentCapabilities capabilities;

  /// Human-readable description of the gated action (e.g. `'Đăng bán'`).
  final String actionLabel;

  /// Primary CTA (`Xác minh tức thì bằng Email .edu.vn`).
  final VoidCallback onVerifyEduEmail;

  /// Secondary CTA (`Lưu bản nháp tin đăng trước (Draft Mode)`).
  final VoidCallback onSaveDraftFirst;

  /// Outline CTA (`Xem tiến trình duyệt thẻ SV (24h)` or `Xác minh bằng Thẻ SV`).
  final VoidCallback onOpenIdCardFlow;

  /// Opens [UnverifiedActionGateSheet] modally via [UniBookBottomSheet.show].
  static Future<UnverifiedGateAction?> show(
    BuildContext context, {
    required StudentCapabilities capabilities,
    String actionLabel = 'Đăng bán hoặc Nhắn tin chốt hẹn',
  }) {
    return UniBookBottomSheet.show<UnverifiedGateAction>(
      context: context,
      title: 'Cần xác minh Sinh viên',
      subtitle: 'Cổng quyền 403 • Guard ST-09',
      scrollable: true,
      builder: (sheetContext) => UnverifiedActionGateSheet(
        capabilities: capabilities,
        actionLabel: actionLabel,
        onVerifyEduEmail: () =>
            Navigator.of(sheetContext).pop(UnverifiedGateAction.verifyEduEmail),
        onSaveDraftFirst: () =>
            Navigator.of(sheetContext).pop(UnverifiedGateAction.saveDraftFirst),
        onOpenIdCardFlow: () =>
            Navigator.of(sheetContext).pop(UnverifiedGateAction.openIdCardFlow),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final pending = capabilities.pendingSubmission;
    final isPending24h = capabilities.idCardStatus == IdCardReviewStatus.pending24h &&
        pending != null;

    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.surfaceSubtle,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isPending24h ? tokens.sand.bg : tokens.peach.bg,
                    borderRadius: UniBookRadius.pillBorderRadius,
                    border: Border.all(
                      color: (isPending24h
                              ? tokens.sand.accent
                              : tokens.peach.accent)
                          .withValues(alpha: 0.8),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      UniBookIcon(
                        isPending24h ? 'hourglass_top' : 'verified_user',
                        size: 15,
                        color:
                            isPending24h ? tokens.sand.text : tokens.peach.text,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          isPending24h
                              ? 'Đang duyệt Thẻ SV • Còn ${pending.estimatedRemainingText}'
                              : 'Chưa xác minh tài khoản sinh viên',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.captionTimestamp.tabularNums.copyWith(
                            color: isPending24h
                                ? tokens.sand.text
                                : tokens.peach.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Để bảo vệ sinh viên khỏi tin ảo và lừa đảo cọc, chỉ thành viên đã xác minh mới được $actionLabel.',
                  style: text.bodyRegular.copyWith(
                    fontSize: 13,
                    color: tokens.textPrimary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: UniBookRadius.inputBorderRadius,
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Quyền bạn vẫn được dùng lúc này:',
                        style: text.captionTimestamp.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _AllowedCapabilityRow(
                        text:
                            'Xem toàn bộ giáo trình & soi từng trang highlight',
                        iconColor: tokens.mint.text,
                        textColor: tokens.textSecondary,
                      ),
                      const SizedBox(height: 4),
                      _AllowedCapabilityRow(
                        text:
                            'Lưu sách vào Danh sách thả tim & Soạn sẵn bản nháp',
                        iconColor: tokens.mint.text,
                        textColor: tokens.textSecondary,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          UniBookButton(
            key: const ValueKey<String>('gate_403_verify_edu_button'),
            label: 'Xác minh tức thì bằng Email .edu.vn',
            leadingIcon: 'bolt',
            onPressed: onVerifyEduEmail,
          ),
          const SizedBox(height: 8),
          UniBookButton(
            key: const ValueKey<String>('gate_403_save_draft_button'),
            label: 'Lưu bản nháp tin đăng trước (Draft Mode)',
            variant: UniBookButtonVariant.secondary,
            leadingIcon: 'edit_note',
            onPressed: onSaveDraftFirst,
          ),
          const SizedBox(height: 8),
          UniBookButton(
            key: const ValueKey<String>('gate_403_id_card_button'),
            label: isPending24h
                ? 'Xem tiến trình duyệt thẻ sinh viên (24h)'
                : 'Xác minh bằng ảnh Thẻ sinh viên (24h)',
            variant: UniBookButtonVariant.outline,
            leadingIcon: 'schedule',
            height: UniBookSpacing.minVisualTarget,
            onPressed: onOpenIdCardFlow,
          ),
        ],
      ),
    );
  }
}

class _AllowedCapabilityRow extends StatelessWidget {
  const _AllowedCapabilityRow({
    required this.text,
    required this.iconColor,
    required this.textColor,
  });

  final String text;
  final Color iconColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        UniBookIcon('check_circle', size: 16, color: iconColor),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: context.uniText.captionTimestamp.copyWith(
              color: textColor,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}
