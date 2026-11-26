import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';

/// Covers `06-16` Tier 3 Handover Friction Confirm Modal (`M-HAND-06`).
///
/// Tier 3 irreversible action: **zero playful bounce (`PHY-03`)**. Requires all
/// 3 verification checkboxes to be checked before enabling confirmation.
class HandoverFrictionConfirmModal extends StatefulWidget {
  /// Creates a [HandoverFrictionConfirmModal].
  const HandoverFrictionConfirmModal({
    super.key,
    required this.courseCode,
    required this.title,
    required this.conditionLabel,
    required this.paymentLabel,
    required this.onConfirmComplete,
  });

  /// Shows `06-16` inside `UniBookBottomSheet`.
  static Future<bool?> show(
    BuildContext context, {
    required String courseCode,
    required String title,
    required String conditionLabel,
    required String paymentLabel,
    required Future<bool> Function() onConfirmComplete,
  }) {
    return UniBookBottomSheet.show<bool>(
      context: context,
      builder: (_) => HandoverFrictionConfirmModal(
        courseCode: courseCode,
        title: title,
        conditionLabel: conditionLabel,
        paymentLabel: paymentLabel,
        onConfirmComplete: onConfirmComplete,
      ),
    );
  }

  final String courseCode;
  final String title;
  final String conditionLabel;
  final String paymentLabel;
  final Future<bool> Function() onConfirmComplete;

  @override
  State<HandoverFrictionConfirmModal> createState() =>
      _HandoverFrictionConfirmModalState();
}

class _HandoverFrictionConfirmModalState
    extends State<HandoverFrictionConfirmModal> {
  final List<bool> _checks = <bool>[false, false, false];
  bool _submitting = false;

  bool get _allChecked => _checks.every((v) => v);

  Future<void> _confirm() async {
    if (!_allChecked || _submitting) return;
    setState(() => _submitting = true);
    final ok = await widget.onConfirmComplete();
    if (!mounted) return;
    Navigator.of(context).pop(ok);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    const checklistLabels = <String>[
      'Đúng mã môn học & tình trạng trang sách như mô tả.',
      'Đã nhận đủ quà tặng kèm (đề cương/note) nếu có.',
      'Đã kiểm tra trực tiếp tại trường hoặc đồng kiểm mở hộp với shipper.',
    ];

    return Material(
      type: MaterialType.transparency,
      child: SingleChildScrollView(
        key: const ValueKey<String>('friction_confirm_sheet_scroll'),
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
            Center(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: tokens.mint.bg,
                  borderRadius: UniBookRadius.cardBorderRadius,
                ),
                alignment: Alignment.center,
                child: UniBookIcon(
                  'verified_user',
                  size: 26,
                  color: tokens.mint.text,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Xác nhận hoàn tất nhận sách?',
              textAlign: TextAlign.center,
              style: text.screenTitle,
            ),
            const SizedBox(height: 4),
            Text(
              'Kiểm tra kỹ trước khi chốt giao dịch P2P',
              textAlign: TextAlign.center,
              style: text.bodyRegular.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tokens.surfaceSubtle,
                borderRadius: UniBookRadius.cardBorderRadius,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _infoRow(
                    text,
                    tokens,
                    'Giáo trình:',
                    '${widget.courseCode} • ${widget.title}',
                  ),
                  const SizedBox(height: 4),
                  _infoRow(text, tokens, 'Độ mới:', widget.conditionLabel),
                  const SizedBox(height: 4),
                  _infoRow(
                    text,
                    tokens,
                    'Thanh toán:',
                    widget.paymentLabel,
                    highlight: true,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: tokens.sand.bg,
                      borderRadius: UniBookRadius.inputBorderRadius,
                      border: Border.all(color: tokens.sand.accent),
                    ),
                    child: Row(
                      children: <Widget>[
                        UniBookIcon(
                          'warning',
                          size: 16,
                          color: tokens.sand.text,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Sau khi bấm, đơn sẽ đóng vĩnh viễn và mở chấm điểm uy tín 5 ★.',
                            style: text.captionTimestamp.tabularNums.copyWith(
                              color: tokens.sand.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < checklistLabels.length; i++) ...<Widget>[
              InkWell(
                key: ValueKey<String>('friction_checkbox_$i'),
                borderRadius: UniBookRadius.inputBorderRadius,
                onTap: () => setState(() => _checks[i] = !_checks[i]),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _checks[i]
                        ? tokens.brandPrimarySoft
                        : Theme.of(context).colorScheme.surface,
                    borderRadius: UniBookRadius.inputBorderRadius,
                    border: Border.all(
                      color: _checks[i]
                          ? tokens.brandPrimary
                          : tokens.borderSubtle,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        _checks[i]
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        color: _checks[i]
                            ? tokens.brandPrimary
                            : tokens.textMuted,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          checklistLabels[i],
                          style: text.badgeMetadata.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
            const SizedBox(height: 8),
            if (!_allChecked) ...<Widget>[
              Text(
                'Vui lòng tích đủ 3 mục kiểm tra ở trên để mở khóa nút xác nhận.',
                textAlign: TextAlign.center,
                style: text.captionTimestamp.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
            ],
            UniBookButton(
              key: const ValueKey<String>('friction_confirm_submit_button'),
              label: _submitting
                  ? 'Đang hoàn tất...'
                  : 'Xác nhận đã nhận sách & Đánh giá',
              onPressed: _allChecked && !_submitting ? _confirm : null,
            ),
            const SizedBox(height: 8),
            UniBookButton(
              key: const ValueKey<String>('friction_confirm_cancel_button'),
              label: 'Quay lại kiểm tra tiếp',
              variant: UniBookButtonVariant.outline,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(
    UniBookTypography text,
    UniBookSemanticTokens tokens,
    String label,
    String value, {
    bool highlight = false,
  }) {
    return Row(
      children: <Widget>[
        Text(
          label,
          style: text.captionTimestamp.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.captionTimestamp.tabularNums.copyWith(
              color: highlight ? tokens.brandPrimary : tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
