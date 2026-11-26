import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/auth_repository.dart';

/// Covers `02-10` (Pending Student ID Card 24h Verification SLA with 3-step
/// vertical timeline, non-blocking Read-Only Home preview, and Cancel/Revert
/// to `.edu.vn` escape `FLOW-07`, `RB-08`).
class IdCardPendingPage extends StatefulWidget {
  /// Creates an [IdCardPendingPage].
  const IdCardPendingPage({
    super.key,
    required this.submission,
    this.isSubmitting = false,
    this.showMockReviewControls = false,
    required this.onBack,
    required this.onEnterReadOnlyPreview,
    required this.onCancelAndUseEduEmail,
    this.onMockApprove,
    this.onMockRejectGlare,
  });

  /// Active pending submission metadata.
  final IdCardSubmission submission;

  /// Single-flight guard for cancel/transition actions (`FLOW-12`).
  final bool isSubmitting;

  /// Enables quick mock outcome buttons when `useMockApi == true`.
  final bool showMockReviewControls;

  /// Back navigation callback (`FLOW-07`).
  final VoidCallback onBack;

  /// Enters Read-Only Marketplace Preview while waiting 24h (`03-01` / `/home`).
  final VoidCallback onEnterReadOnlyPreview;

  /// Cancels pending card review (`M-AUTH-07`) to switch to `.edu.vn` OTP (`RB-08`).
  final VoidCallback onCancelAndUseEduEmail;

  /// Optional QA mock trigger: moderator approves ID card -> `02-04`.
  final VoidCallback? onMockApprove;

  /// Optional QA mock trigger: moderator rejects glare photo -> `02-11`.
  final VoidCallback? onMockRejectGlare;

  @override
  State<IdCardPendingPage> createState() => _IdCardPendingPageState();
}

class _IdCardPendingPageState extends State<IdCardPendingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: UniBookMotionTokens.fadeStandard,
      lowerBound: 0.86,
      upperBound: 1.0,
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = UniBookMotionPolicy.shouldReduceMotion(context);
    if (reduceMotion) {
      _pulseController.value = 1.0;
    } else if (_pulseController.status == AnimationStatus.dismissed) {
      _pulseController.forward();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _formatClock(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final submittedClock = _formatClock(widget.submission.submittedAt);

    return UniBookScaffold(
      ambientGlow: true,
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !widget.isSubmitting) {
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
            color: tokens.peach.bg,
            borderRadius: UniBookRadius.pillBorderRadius,
            border: Border.all(
              color: tokens.peach.accent.withValues(alpha: 0.7),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              UniBookIcon('hourglass_top', size: 14, color: tokens.peach.text),
              const SizedBox(width: 5),
              Text(
                'Chờ duyệt 24h',
                style: text.badgeMetadata.tabularNums.copyWith(
                  color: tokens.peach.text,
                ),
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
              key: const ValueKey<String>('id_card_pending_explore_button'),
              label: 'Vào xem trước giáo trình (Chỉ đọc)',
              leadingIcon: 'visibility',
              isLoading: widget.isSubmitting,
              onPressed: widget.onEnterReadOnlyPreview,
            ),
            const SizedBox(height: 8),
            UniBookButton(
              key: const ValueKey<String>('id_card_pending_cancel_edu_button'),
              label: 'Hủy duyệt thẻ & dùng Email .edu.vn',
              variant: UniBookButtonVariant.outline,
              leadingIcon: 'mail',
              isLoading: widget.isSubmitting,
              onPressed: widget.onCancelAndUseEduEmail,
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
            Center(
              child: Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: tokens.peach.bg,
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.peach.accent, width: 2),
                ),
                alignment: Alignment.center,
                child: UniBookIcon(
                  'hourglass_top',
                  size: 32,
                  color: tokens.peach.text,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Đang xét duyệt Thẻ sinh viên (24h)',
              textAlign: TextAlign.center,
              style: text.screenTitle,
            ),
            const SizedBox(height: 4),
            Text(
              'Hồ sơ được đối chiếu thủ công để đảm bảo 100% thành viên là sinh viên cùng trường.',
              textAlign: TextAlign.center,
              style: text.bodyRegular.tabularNums.copyWith(
                fontSize: 13,
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: UniBookRadius.cardBorderRadius,
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: tokens.brandPrimarySoft,
                      shape: BoxShape.circle,
                      border: Border.all(color: tokens.borderDefault),
                    ),
                    alignment: Alignment.center,
                    child: UniBookIcon(
                      'badge',
                      size: 22,
                      color: tokens.brandPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '${widget.submission.fullName} • ${widget.submission.mssv}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.cardTitle.tabularNums.copyWith(
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.submission.universityName} • Đã gửi $submittedClock',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.captionTimestamp.tabularNums.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  UniBookBadge.verifiedStudent('Mặt trước SV'),
                ],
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
                  _TimelineStepRow(
                    title: '1. Đã nhận ảnh mặt trước thẻ SV',
                    badgeText: 'Hoàn tất',
                    description:
                        'Thời gian nhận: $submittedClock hôm nay (${widget.submission.maskedPreviewLabel}).',
                    iconName: 'check',
                    iconBg: tokens.mint.bg,
                    iconBorder: tokens.mint.accent,
                    iconColor: tokens.mint.text,
                    badgeBg: tokens.mint.bg,
                    badgeColor: tokens.mint.text,
                    titleColor: tokens.textPrimary,
                    connectorColor: tokens.mint.accent,
                    showConnector: true,
                  ),
                  const SizedBox(height: 14),
                  FadeTransition(
                    opacity: _pulseController,
                    child: _TimelineStepRow(
                      title: '2. Ban quản trị đối chiếu MSSV',
                      badgeText: 'Đang xử lý',
                      description:
                          'Đối chiếu họ tên, MSSV ${widget.submission.mssv} và dấu mộc trường (tối đa 24h • Còn ${widget.submission.estimatedRemainingText}).',
                      iconName: 'hourglass_top',
                      iconBg: tokens.brandPrimarySoft,
                      iconBorder: tokens.brandPrimary,
                      iconColor: tokens.brandPrimary,
                      badgeBg: tokens.peach.bg,
                      badgeColor: tokens.peach.text,
                      titleColor: tokens.brandPrimary,
                      connectorColor: tokens.borderDefault,
                      showConnector: true,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _TimelineStepRow(
                    title: '3. Kích hoạt quyền đăng & chat',
                    badgeText: null,
                    description:
                        'Mở khóa đăng bán, trao đổi sách và nhắn tin an toàn.',
                    iconName: 'lock_open',
                    iconBg: tokens.surfaceSubtle,
                    iconBorder: tokens.borderDefault,
                    iconColor: tokens.textMuted,
                    badgeBg: tokens.surfaceSubtle,
                    badgeColor: tokens.textMuted,
                    titleColor: tokens.textMuted,
                    connectorColor: tokens.borderDefault,
                    showConnector: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tokens.surfaceSubtle,
                borderRadius: UniBookRadius.inputBorderRadius,
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  UniBookIcon(
                    'notifications_active',
                    size: 18,
                    color: tokens.brandPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Hệ thống sẽ báo ngay khi duyệt xong. Trong lúc chờ, bạn vẫn có thể xem trước danh mục giáo trình.',
                      style: text.captionTimestamp.copyWith(
                        color: tokens.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (kDebugMode &&
                widget.showMockReviewControls &&
                (widget.onMockApprove != null ||
                    widget.onMockRejectGlare != null)) ...<Widget>[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.sand.bg,
                  borderRadius: UniBookRadius.inputBorderRadius,
                  border: Border.all(
                    color: tokens.sand.accent.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      'Mô phỏng kết quả duyệt BQT',
                      style: text.badgeMetadata.copyWith(
                        color: tokens.sand.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        if (widget.onMockApprove != null)
                          UniBookButton(
                            key: const ValueKey<String>(
                              'id_card_mock_approve_button',
                            ),
                            label: 'Mô phỏng: BQT Duyệt',
                            variant: UniBookButtonVariant.secondary,
                            expanded: false,
                            height: UniBookSpacing.minTouchTarget,
                            onPressed: widget.onMockApprove,
                          ),
                        if (widget.onMockRejectGlare != null)
                          UniBookButton(
                            key: const ValueKey<String>(
                              'id_card_mock_reject_button',
                            ),
                            label: 'Mô phỏng: Ảnh lóa',
                            variant: UniBookButtonVariant.destructive,
                            expanded: false,
                            height: UniBookSpacing.minTouchTarget,
                            onPressed: widget.onMockRejectGlare,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimelineStepRow extends StatelessWidget {
  const _TimelineStepRow({
    required this.title,
    required this.badgeText,
    required this.description,
    required this.iconName,
    required this.iconBg,
    required this.iconBorder,
    required this.iconColor,
    required this.badgeBg,
    required this.badgeColor,
    required this.titleColor,
    required this.connectorColor,
    required this.showConnector,
  });

  final String title;
  final String? badgeText;
  final String description;
  final String iconName;
  final Color iconBg;
  final Color iconBorder;
  final Color iconColor;
  final Color badgeBg;
  final Color badgeColor;
  final Color titleColor;
  final Color connectorColor;
  final bool showConnector;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Column(
            children: <Widget>[
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: iconBorder, width: 1.5),
                ),
                alignment: Alignment.center,
                child: UniBookIcon(iconName, size: 14, color: iconColor),
              ),
              if (showConnector)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.only(top: 4),
                    color: connectorColor,
                  ),
                ),
            ],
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
                        title,
                        style: text.cardTitle.copyWith(
                          fontSize: 13,
                          color: titleColor,
                        ),
                      ),
                    ),
                    if (badgeText != null) ...<Widget>[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badgeText!,
                          style: text.captionTimestamp.copyWith(
                            color: badgeColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: text.captionTimestamp.tabularNums.copyWith(
                    color: tokens.textSecondary,
                    height: 1.38,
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
