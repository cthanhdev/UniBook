import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/auth_repository.dart';

/// Covers `02-06` (Backup Student ID Card Upload with `SEC-01` client-side
/// CCCD/DOB masking, `Offline` / `Timeout15sException` draft preservation,
/// and Light/Dark parity).
class IdCardUploadPage extends StatefulWidget {
  /// Creates an [IdCardUploadPage].
  const IdCardUploadPage({
    super.key,
    required this.universityName,
    required this.fullName,
    required this.mssv,
    this.fullNameError,
    this.mssvError,
    this.idCardError,
    this.pickedPhoto,
    this.maskSensitiveRegion = true,
    this.isOffline = false,
    this.isUploadTimeout15s = false,
    this.offlineMessage,
    this.isSubmitting = false,
    required this.onBack,
    required this.onPickPhoto,
    required this.onClearPhoto,
    required this.onTogglePrivacyMask,
    required this.onFullNameChanged,
    required this.onMssvChanged,
    required this.onSubmit,
    required this.onSwitchToEduEmail,
  });

  /// Active selected university display name.
  final String universityName;

  /// Current full name on student ID card.
  final String fullName;

  /// Current MSSV input.
  final String mssv;

  /// Inline validation error for full name.
  final String? fullNameError;

  /// Inline validation error for MSSV.
  final String? mssvError;

  /// Missing/invalid ID card photo error (`UniBookErrorShake`).
  final String? idCardError;

  /// Currently selected front ID card photo, if any.
  final PickedIdCardPhoto? pickedPhoto;

  /// Whether CCCD/DOB masking overlay is active (`SEC-01`).
  final bool maskSensitiveRegion;

  /// Whether last request failed offline (`ST-08`).
  final bool isOffline;

  /// Whether last upload hit the hard 15s deadline (`Timeout15sException`).
  final bool isUploadTimeout15s;

  /// Optional reassurance message for offline/timeout banner.
  final String? offlineMessage;

  /// Single-flight upload lock (`FLOW-12`).
  final bool isSubmitting;

  /// Back callback preserving entered draft.
  final VoidCallback onBack;

  /// Picks or captures front Student ID card photo (`ADR-0001`).
  final VoidCallback onPickPhoto;

  /// Clears currently selected photo to pick another.
  final VoidCallback onClearPhoto;

  /// Toggles `SEC-01` CCCD/DOB privacy mask.
  final VoidCallback onTogglePrivacyMask;

  /// Full name text changed callback.
  final ValueChanged<String> onFullNameChanged;

  /// MSSV text changed callback.
  final ValueChanged<String> onMssvChanged;

  /// Primary CTA (`Gửi hồ sơ xét duyệt (24h)`).
  final VoidCallback onSubmit;

  /// Secondary escape route back to instant `.edu.vn` OTP verification.
  final VoidCallback onSwitchToEduEmail;

  @override
  State<IdCardUploadPage> createState() => _IdCardUploadPageState();
}

class _IdCardUploadPageState extends State<IdCardUploadPage> {
  late final TextEditingController _fullNameController;
  late final TextEditingController _mssvController;
  late final FocusNode _fullNameFocusNode;
  late final FocusNode _mssvFocusNode;
  final GlobalKey _photoKey = GlobalKey();
  final GlobalKey _fullNameFieldKey = GlobalKey();
  final GlobalKey _mssvFieldKey = GlobalKey();
  int _photoShakeCount = 0;

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController(text: widget.fullName);
    _mssvController = TextEditingController(text: widget.mssv);
    _fullNameFocusNode = FocusNode();
    _mssvFocusNode = FocusNode();
  }

  void _scrollToError(GlobalKey targetKey, FocusNode? focusNode) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = targetKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: UniBookMotionTokens.fadeQuick,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        );
      }
      focusNode?.requestFocus();
    });
  }

  @override
  void didUpdateWidget(covariant IdCardUploadPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.fullName != _fullNameController.text) {
      _fullNameController.value = TextEditingValue(
        text: widget.fullName,
        selection: TextSelection.collapsed(offset: widget.fullName.length),
      );
    }
    if (widget.mssv != _mssvController.text) {
      _mssvController.value = TextEditingValue(
        text: widget.mssv,
        selection: TextSelection.collapsed(offset: widget.mssv.length),
      );
    }
    final hadError =
        oldWidget.idCardError != null && oldWidget.idCardError!.isNotEmpty;
    final hasError =
        widget.idCardError != null && widget.idCardError!.isNotEmpty;
    if (hasError && (!hadError || oldWidget.idCardError != widget.idCardError)) {
      _photoShakeCount += 1;
      _scrollToError(_photoKey, null);
    } else if (widget.fullNameError != null &&
        widget.fullNameError!.isNotEmpty &&
        widget.fullNameError != oldWidget.fullNameError) {
      _scrollToError(_fullNameFieldKey, _fullNameFocusNode);
    } else if (widget.mssvError != null &&
        widget.mssvError!.isNotEmpty &&
        widget.mssvError != oldWidget.mssvError) {
      _scrollToError(_mssvFieldKey, _mssvFocusNode);
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _mssvController.dispose();
    _fullNameFocusNode.dispose();
    _mssvFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final hasPhoto = widget.pickedPhoto != null;
    final hasPhotoError =
        widget.idCardError != null && widget.idCardError!.isNotEmpty;
    final showAlertBanner = widget.isOffline || widget.isUploadTimeout15s;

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
              UniBookIcon('badge', size: 15, color: tokens.peach.text),
              const SizedBox(width: 5),
              Text(
                'Xác minh thẻ SV',
                style: text.badgeMetadata.copyWith(color: tokens.peach.text),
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
              key: const ValueKey<String>('id_card_submit_button'),
              label: 'Gửi hồ sơ xét duyệt (24h)',
              trailingIcon: 'arrow_forward',
              isLoading: widget.isSubmitting,
              onPressed: widget.onSubmit,
            ),
            const SizedBox(height: 4),
            Center(
              child: UniBookSpringPressable(
                key: const ValueKey<String>('id_card_switch_edu_link'),
                enabled: !widget.isSubmitting,
                onTap: widget.onSwitchToEduEmail,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: UniBookSpacing.minVisualTarget,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'Đã có email .edu.vn? Xác minh tức thì →',
                        textAlign: TextAlign.center,
                        style: text.badgeMetadata.copyWith(
                          color: tokens.brandPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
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
              'Tải lên ảnh Thẻ sinh viên',
              style: text.screenTitle,
            ),
            const SizedBox(height: 6),
            Text(
              'Ảnh thẻ chỉ dùng để đối chiếu MSSV tại ${widget.universityName} và được bảo mật tuyệt đối.',
              style: text.bodyRegular.copyWith(
                fontSize: 13.5,
                color: tokens.textSecondary,
              ),
            ),
            if (showAlertBanner) ...<Widget>[
              const SizedBox(height: 12),
              UniBookAlertBanner.offline(
                title: widget.isUploadTimeout15s
                    ? 'Quá thời gian tải ảnh (15 giây)'
                    : 'Không thể kết nối mạng',
                message: widget.offlineMessage ??
                    'Ảnh thẻ sinh viên và thông tin của bạn vẫn được giữ nguyên. Kiểm tra mạng rồi thử gửi lại.',
                retryLabel: 'Thử gửi lại',
                onRetry: widget.onSubmit,
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: UniBookRadius.cardBorderRadius,
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  KeyedSubtree(
                    key: _photoKey,
                    child: UniBookErrorShake(
                      triggerCount: _photoShakeCount,
                      child: _IdCardDropzone(
                        photo: widget.pickedPhoto,
                        fullName: widget.fullName,
                        mssv: widget.mssv,
                        maskSensitiveRegion: widget.maskSensitiveRegion,
                        hasError: hasPhotoError,
                        onPickPhoto: widget.onPickPhoto,
                        onClearPhoto: widget.onClearPhoto,
                        onTogglePrivacyMask: widget.onTogglePrivacyMask,
                      ),
                    ),
                  ),
                  if (hasPhotoError) ...<Widget>[
                    const SizedBox(height: 8),
                    Text(
                      widget.idCardError!,
                      style: text.badgeMetadata.copyWith(
                        color: tokens.alert.text,
                      ),
                    ),
                  ],
                  if (hasPhoto) ...<Widget>[
                    const SizedBox(height: 10),
                    _PrivacyMaskToggleRow(
                      enabled: widget.maskSensitiveRegion,
                      onToggle: widget.onTogglePrivacyMask,
                    ),
                  ],
                  const SizedBox(height: 14),
                  KeyedSubtree(
                    key: _fullNameFieldKey,
                    child: UniBookTextField(
                      key: const ValueKey<String>('id_card_fullname_field'),
                      label: 'Họ và tên trên thẻ',
                      isRequired: true,
                      controller: _fullNameController,
                      focusNode: _fullNameFocusNode,
                      prefixIconName: 'badge',
                      hintText: 'Nguyễn Minh Anh',
                      errorText: widget.fullNameError,
                      textInputAction: TextInputAction.next,
                      onChanged: widget.onFullNameChanged,
                    ),
                  ),
                  const SizedBox(height: 12),
                  KeyedSubtree(
                    key: _mssvFieldKey,
                    child: UniBookTextField(
                      key: const ValueKey<String>('id_card_mssv_field'),
                      label: 'Mã số sinh viên (MSSV)',
                      isRequired: true,
                      controller: _mssvController,
                      focusNode: _mssvFocusNode,
                      prefixIconName: 'verified_user',
                      hintText: 'Ví dụ: 2210482',
                      helperText: 'Đối chiếu khớp với dãy số in trên thẻ SV.',
                      errorText: widget.mssvError,
                      tabularNums: true,
                      keyboardType: TextInputType.text,
                      textInputAction: TextInputAction.done,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                      ],
                      onChanged: widget.onMssvChanged,
                      onSubmitted: (_) => widget.onSubmit(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tokens.mint.bg,
                borderRadius: UniBookRadius.inputBorderRadius,
                border: Border.all(
                  color: tokens.mint.accent.withValues(alpha: 0.7),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  UniBookIcon('shield', size: 18, color: tokens.mint.text),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Bảo mật danh tính: UniBook tự động che mờ số CMND/CCCD và ngày sinh (nếu có trên ảnh) trước khi lưu trữ an toàn.',
                      style: text.captionTimestamp.copyWith(
                        color: tokens.mint.text,
                        height: 1.4,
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

class _IdCardDropzone extends StatelessWidget {
  const _IdCardDropzone({
    required this.photo,
    required this.fullName,
    required this.mssv,
    required this.maskSensitiveRegion,
    required this.hasError,
    required this.onPickPhoto,
    required this.onClearPhoto,
    required this.onTogglePrivacyMask,
  });

  final PickedIdCardPhoto? photo;
  final String fullName;
  final String mssv;
  final bool maskSensitiveRegion;
  final bool hasError;
  final VoidCallback onPickPhoto;
  final VoidCallback onClearPhoto;
  final VoidCallback onTogglePrivacyMask;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final strokeColor = hasError ? tokens.alert.accent : tokens.brandPrimary;
    final fillColor = hasError ? tokens.alert.bg : tokens.brandPrimarySoft;

    return Semantics(
      button: photo == null,
      label: photo == null
          ? 'Chụp mặt trước Thẻ sinh viên. Bấm để chọn ảnh từ máy.'
          : 'Ảnh mặt trước Thẻ sinh viên đã chọn',
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: strokeColor,
          radius: 14,
          strokeWidth: 1.5,
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 176),
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: UniBookRadius.buttonBorderRadius,
          ),
          child: photo == null
              ? InkWell(
                  key: const ValueKey<String>('id_card_pick_photo_dropzone'),
                  borderRadius: UniBookRadius.buttonBorderRadius,
                  onTap: onPickPhoto,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Stack(
                          clipBehavior: Clip.none,
                          children: <Widget>[
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: UniBookRadius.cardBorderRadius,
                                border: Border.all(color: tokens.borderSubtle),
                              ),
                              alignment: Alignment.center,
                              child: UniBookIcon(
                                'badge',
                                size: 28,
                                color: tokens.brandPrimary,
                              ),
                            ),
                            Positioned(
                              right: -4,
                              bottom: -4,
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: tokens.peach.accent,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: UniBookIcon(
                                  'photo_camera',
                                  size: 13,
                                  color: tokens.peach.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Chụp mặt trước Thẻ sinh viên',
                          textAlign: TextAlign.center,
                          style: text.cardTitle.copyWith(fontSize: 14),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Rõ họ tên, MSSV và tên trường (JPG/PNG)',
                          textAlign: TextAlign.center,
                          style: text.captionTimestamp.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: UniBookRadius.pillBorderRadius,
                            border: Border.all(color: tokens.borderDefault),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              UniBookIcon(
                                'cloud_upload',
                                size: 14,
                                color: tokens.brandPrimary,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Bấm để chọn ảnh từ máy',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.captionTimestamp.copyWith(
                                    color: tokens.brandPrimary,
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
                )
              : Padding(
                  key: const ValueKey<String>('id_card_preview_card'),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: UniBookBadge.verifiedStudent(
                                'Ảnh thẻ SV đã chọn',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${photo!.sizeKb} KB',
                            style: text.captionTimestamp.tabularNums.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: UniBookRadius.inputBorderRadius,
                          border: Border.all(color: tokens.borderDefault),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Container(
                                  width: 42,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: tokens.brandPrimarySoft,
                                    borderRadius: BorderRadius.circular(8),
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        fullName.trim().isEmpty
                                            ? 'Sinh viên UniBook'
                                            : fullName.trim(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: text.cardTitle.copyWith(
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'MSSV: ${mssv.trim().isEmpty ? "Đang nhập" : mssv.trim()}',
                                        style: text.captionTimestamp.tabularNums
                                            .copyWith(
                                          color: tokens.brandPrimary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: maskSensitiveRegion
                                    ? tokens.mint.bg
                                    : tokens.sand.bg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: <Widget>[
                                  UniBookIcon(
                                    maskSensitiveRegion
                                        ? 'visibility_off'
                                        : 'visibility',
                                    size: 14,
                                    color: maskSensitiveRegion
                                        ? tokens.mint.text
                                        : tokens.sand.text,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      maskSensitiveRegion
                                          ? 'CCCD & Ngày sinh: •••• •••• (Đã che SEC-01)'
                                          : 'Đang hiển thị vùng ngày sinh / CCCD',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.captionTimestamp.copyWith(
                                        color: maskSensitiveRegion
                                            ? tokens.mint.text
                                            : tokens.sand.text,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          UniBookButton(
                            key: const ValueKey<String>(
                              'id_card_repick_photo_button',
                            ),
                            label: 'Chọn ảnh khác',
                            variant: UniBookButtonVariant.outline,
                            leadingIcon: 'photo_camera',
                            expanded: false,
                            height: UniBookSpacing.minVisualTarget,
                            onPressed: onPickPhoto,
                          ),
                          UniBookButton(
                            key: const ValueKey<String>(
                              'id_card_clear_photo_button',
                            ),
                            label: 'Gỡ ảnh',
                            variant: UniBookButtonVariant.secondary,
                            expanded: false,
                            height: UniBookSpacing.minVisualTarget,
                            onPressed: onClearPhoto,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _PrivacyMaskToggleRow extends StatelessWidget {
  const _PrivacyMaskToggleRow({
    required this.enabled,
    required this.onToggle,
  });

  final bool enabled;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return UniBookCheckboxTile(
      key: const ValueKey<String>('id_card_privacy_mask_checkbox'),
      value: enabled,
      label: 'Tự động che số CMND/CCCD & ngày sinh (SEC-01)',
      subtitle: 'Khuyến nghị bật — BQT chỉ cần thấy họ tên, trường và MSSV.',
      onChanged: (_) => onToggle(),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
  });

  final Color color;
  final double radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dashLength = 7.0;
    const gapLength = 5.0;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = distance + dashLength;
        canvas.drawPath(
          metric.extractPath(
            distance,
            next > metric.length ? metric.length : next,
          ),
          paint,
        );
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
