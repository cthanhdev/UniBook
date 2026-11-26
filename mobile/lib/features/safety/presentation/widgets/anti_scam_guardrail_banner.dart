import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';

/// Covers `06-03` Level 3 Anti-Scam Guardrail Alert Banner (`M-CHAT-04`).
///
/// Serious Crimson Level 3 warning (`#B42318` / `#FDE8E8`): **no >3Hz flashing**
/// and **zero playful bounce (`PHY-03`)**.
class AntiScamGuardrailBanner extends StatelessWidget {
  /// Creates an [AntiScamGuardrailBanner].
  const AntiScamGuardrailBanner({
    super.key,
    required this.maskedPreview,
    required this.onReportAndBlock,
    required this.onOpenSafetyCenter,
  });

  final String maskedPreview;
  final VoidCallback onReportAndBlock;
  final VoidCallback onOpenSafetyCenter;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);

    return AnimatedSize(
      duration: reduceMotion ? Duration.zero : UniBookMotionTokens.fadeStandard,
      curve: UniBookMotionTokens.fadeStandardCurve,
      child: Container(
        key: const ValueKey<String>('anti_scam_level3_banner'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tokens.alert.bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tokens.alert.accent, width: 1.5),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: context.isDarkMode
                  ? UniBookColors.shadowInkDark
                  : UniBookColors.textPrimary.withValues(alpha: 0.14),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 14,
                  backgroundColor: tokens.alert.accent,
                  child: const UniBookIcon(
                    'warning',
                    size: 16,
                    color: UniBookColors.surfaceCard,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'CẢNH BÁO AN TOÀN • CẤM CHUYỂN KHOẢN',
                    style: text.badgeMetadata.copyWith(
                      color: tokens.alert.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: UniBookRadius.inputBorderRadius,
                border: Border.all(color: tokens.alert.accent),
              ),
              child: Text(
                maskedPreview,
                style: text.captionTimestamp.copyWith(
                  color: tokens.alert.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'UniBook NGHIÊM CẤM chuyển khoản cọc trước qua STK/QR. Chỉ trả tiền mặt khi gặp trực tiếp tại trường hoặc COD đồng kiểm 0đ cọc.',
              style: text.captionTimestamp.copyWith(
                color: tokens.alert.text,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: UniBookButton(
                    key: const ValueKey<String>(
                      'anti_scam_report_block_button',
                    ),
                    label: 'Báo cáo & Chặn ngay',
                    variant: UniBookButtonVariant.destructive,
                    leadingIcon: 'flag',
                    height: UniBookSpacing.minTouchTarget,
                    onPressed: onReportAndBlock,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: UniBookButton(
                    key: const ValueKey<String>(
                      'anti_scam_rules_0d_button',
                    ),
                    label: 'Nguyên tắc 0đ cọc',
                    variant: UniBookButtonVariant.outline,
                    leadingIcon: 'shield',
                    height: UniBookSpacing.minTouchTarget,
                    onPressed: onOpenSafetyCenter,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
