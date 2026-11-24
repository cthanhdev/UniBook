import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/auth_repository.dart';

/// Covers `02-11` (Rejected Student ID Card Photo due to flash glare/blur
/// with calm `UniBookErrorShake < 300ms`, zero happy bounce `PHY-03`,
/// preserved student draft reassurance, 3 capture tips, and zero dead-end CTAs).
class IdCardRejectedPage extends StatefulWidget {
  /// Creates an [IdCardRejectedPage].
  const IdCardRejectedPage({
    super.key,
    required this.submission,
    required this.onBack,
    required this.onRetakePhoto,
    required this.onSwitchToEduEmail,
    required this.onContactSupport,
  });

  /// Rejected ID card submission with reason & tips.
  final IdCardSubmission submission;

  /// Back navigation callback.
  final VoidCallback onBack;

  /// Primary CTA returning to `02-06` keeping full name & MSSV intact.
  final VoidCallback onRetakePhoto;

  /// Secondary CTA switching to instant `.edu.vn` verification.
  final VoidCallback onSwitchToEduEmail;

  /// Support SLA 2h escalation callback.
  final VoidCallback onContactSupport;

  @override
  State<IdCardRejectedPage> createState() => _IdCardRejectedPageState();
}

class _IdCardRejectedPageState extends State<IdCardRejectedPage> {
  int _shakeTrigger = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _shakeTrigger = 1;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final reason = widget.submission.rejectionReason ??
        'Ảnh thẻ bị lóa sáng che mất dãy số MSSV ${widget.submission.mssv}';
    final tips = widget.submission.rejectionTips.isNotEmpty
        ? widget.submission.rejectionTips
        : <String>[
            'Tắt đèn flash và chụp dưới ánh sáng tự nhiên tránh bóng lóa.',
            'Đặt thẻ phẳng trong khung hình, rõ họ tên & MSSV ${widget.submission.mssv}.',
            'Có thể che nhẹ số CCCD (nếu có) để bảo vệ riêng tư.',
          ];

    return UniBookScaffold(
      ambientGlow: true,
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          widget.onBack();
        }
      },
      topBar: UniBookTopBar.subpage(
        title: '',
        frosted: true,
        onBack: widget.onBack,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: tokens.alert.bg,
            borderRadius: UniBookRadius.pillBorderRadius,
            border: Border.all(
              color: tokens.alert.accent.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              UniBookIcon('warning', size: 14, color: tokens.alert.text),
              const SizedBox(width: 5),
              Text(
                'Cần chụp lại',
                style: text.badgeMetadata.copyWith(color: tokens.alert.text),
              ),
            ],
          ),
        ),
      ),
      bottomBar: UniBookStickyBottomBar(
        enableBlur: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            UniBookButton(
              key: const ValueKey<String>('id_card_rejected_retake_button'),
              label: 'Chụp lại mặt trước Thẻ SV',
              leadingIcon: 'photo_camera',
              onPressed: widget.onRetakePhoto,
            ),
            const SizedBox(height: 8),
            UniBookButton(
              key: const ValueKey<String>('id_card_rejected_use_edu_button'),
              label: 'Dùng email .edu.vn để xác minh tức thì',
              variant: UniBookButtonVariant.outline,
              leadingIcon: 'mail',
              onPressed: widget.onSwitchToEduEmail,
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          6,
          UniBookSpacing.gutter,
          16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Cần chụp lại ảnh Thẻ sinh viên',
              style: text.screenTitle,
            ),
            const SizedBox(height: 4),
            Text(
              'Ảnh mặt trước chưa đủ độ nét để Ban quản trị xác thực MSSV của bạn.',
              style: text.bodyRegular.copyWith(
                fontSize: 13.5,
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            UniBookErrorShake(
              triggerCount: _shakeTrigger,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.alert.bg,
                  borderRadius: UniBookRadius.cardBorderRadius,
                  border: Border.all(color: tokens.alert.accent),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: UniBookIcon(
                            'warning',
                            size: 17,
                            color: tokens.alert.accent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Ảnh thẻ không đạt yêu cầu đối chiếu',
                            style: text.cardTitle.copyWith(
                              fontSize: 14,
                              color: tokens.alert.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      reason,
                      style: text.badgeMetadata.tabularNums.copyWith(
                        color: tokens.alert.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Hồ sơ ${widget.submission.universityName} của ${widget.submission.fullName} vẫn được giữ nguyên. Chỉ cần tải lại 1 ảnh rõ nét để duyệt ưu tiên.',
                      style: text.captionTimestamp.copyWith(
                        color: tokens.alert.text,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: UniBookRadius.inputBorderRadius,
                        border: Border.all(
                          color: tokens.alert.accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Container(
                            width: 84,
                            height: 52,
                            decoration: BoxDecoration(
                              color: tokens.surfaceSubtle,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: tokens.borderDefault),
                            ),
                            alignment: Alignment.center,
                            child: UniBookIcon(
                              'flare',
                              size: 22,
                              color: tokens.alert.accent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Vùng bị lóa đèn flash',
                                  style: text.captionTimestamp.copyWith(
                                    color: tokens.alert.text,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Che mờ số MSSV ${widget.submission.mssv} và con dấu đỏ trường.',
                                  style: text.captionTimestamp.tabularNums
                                      .copyWith(
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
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
                      UniBookIcon(
                        'lightbulb',
                        size: 18,
                        color: tokens.brandPrimary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Mẹo chụp rõ nét',
                          style: text.cardTitle.copyWith(fontSize: 14),
                        ),
                      ),
                      UniBookBadge.verifiedStudent('3 lưu ý nhỏ'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...tips.map(
                    (tip) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          UniBookIcon(
                            'check_circle',
                            size: 17,
                            color: tokens.mint.text,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tip,
                              style: text.captionTimestamp.tabularNums.copyWith(
                                color: tokens.textPrimary,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Center(
                    child: UniBookSpringPressable(
                      key: const ValueKey<String>(
                        'id_card_rejected_support_button',
                      ),
                      onTap: widget.onContactSupport,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: UniBookSpacing.minVisualTarget,
                        ),
                        child: Center(
                          widthFactor: 1,
                          child: Text(
                            'Cần hỗ trợ? Liên hệ BQT (SLA 2 giờ)',
                            style: text.badgeMetadata.copyWith(
                              color: tokens.brandPrimary,
                            ),
                          ),
                        ),
                      ),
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
