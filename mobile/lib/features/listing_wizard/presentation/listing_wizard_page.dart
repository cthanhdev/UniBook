import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../domain/listing_wizard_repository.dart';

/// Covers Cluster 6 Listing Wizard screens:
/// - `05-01` Step 1 Basic Info & Student Price Guide (`M-LIST-01`)
/// - `05-02` Step 2 Condition, Highlights & Freebies
/// - `05-04` Validation Error (`UniBookErrorShake < 300ms` & auto-scroll)
/// - `05-05` WebP Compression & Upload Progress (`M-LIST-02` + Cancel `RB-08` + Background)
/// - `05-06` `15s` Timeout / Offline Fallback Draft (`ST-08`, `RB-07`)
/// - `05-07` `1-1` Swap (`±15.000đ`) & `0đ` Freebie modes
class ListingWizardPage extends StatefulWidget {
  /// Creates a [ListingWizardPage].
  const ListingWizardPage({
    super.key,
    required this.step,
    required this.draft,
    this.priceGuide,
    this.validationErrors = const <String, String>{},
    this.firstErrorField,
    this.errorShakeEpoch = 0,
    required this.isUploading,
    this.uploadProgress,
    required this.isOfflineOrTimeoutFallback,
    this.fallbackBannerMessage,
    required this.isRunningInBackground,
    required this.onClose,
    required this.onBackToStep1,
    required this.onPickPhoto,
    required this.onRemovePhoto,
    required this.onModeChanged,
    required this.onCourseSelected,
    required this.onTitleChanged,
    required this.onPriceChanged,
    required this.onApplySuggestedPrice,
    required this.onSwapTargetChanged,
    required this.onSwapDeltaChanged,
    required this.onConditionPercentChanged,
    required this.onConditionNoteChanged,
    required this.onAddHighlightTag,
    required this.onRemoveHighlightTag,
    required this.onFreebieChanged,
    required this.onToggleCampusSpot,
    required this.onNextStep,
    required this.onSubmit,
    required this.onCancelUpload,
    required this.onContinueInBackground,
    required this.onRetryUpload,
    required this.onSaveOfflineDraft,
    this.pendingResumeDraft,
    this.onAcceptResumeDraft,
    this.onDismissResumeDraft,
    this.onSaveDraftOnExit,
  });

  final int step;
  final ListingWizardDraft draft;
  final CoursePriceGuide? priceGuide;
  final Map<String, String> validationErrors;
  final String? firstErrorField;
  final int errorShakeEpoch;
  final bool isUploading;
  final UploadProgressSnapshot? uploadProgress;
  final bool isOfflineOrTimeoutFallback;
  final String? fallbackBannerMessage;
  final bool isRunningInBackground;
  final ListingWizardDraft? pendingResumeDraft;
  final VoidCallback? onAcceptResumeDraft;
  final VoidCallback? onDismissResumeDraft;
  final VoidCallback? onSaveDraftOnExit;

  final VoidCallback onClose;
  final VoidCallback onBackToStep1;
  final ValueChanged<bool> onPickPhoto;
  final ValueChanged<String> onRemovePhoto;
  final ValueChanged<ListingExchangeMode> onModeChanged;
  final ValueChanged<String> onCourseSelected;
  final ValueChanged<String> onTitleChanged;
  final ValueChanged<String> onPriceChanged;
  final VoidCallback onApplySuggestedPrice;
  final ValueChanged<String> onSwapTargetChanged;
  final ValueChanged<int> onSwapDeltaChanged;
  final ValueChanged<int> onConditionPercentChanged;
  final ValueChanged<String> onConditionNoteChanged;
  final ValueChanged<String> onAddHighlightTag;
  final ValueChanged<String> onRemoveHighlightTag;
  final ValueChanged<String> onFreebieChanged;
  final ValueChanged<String> onToggleCampusSpot;
  final VoidCallback onNextStep;
  final VoidCallback onSubmit;
  final VoidCallback onCancelUpload;
  final VoidCallback onContinueInBackground;
  final VoidCallback onRetryUpload;
  final VoidCallback onSaveOfflineDraft;

  @override
  State<ListingWizardPage> createState() => _ListingWizardPageState();
}

class _ListingWizardPageState extends State<ListingWizardPage> {
  late final TextEditingController _titleController;
  late final TextEditingController _priceController;
  late final TextEditingController _swapController;
  late final TextEditingController _conditionNoteController;
  late final TextEditingController _highlightInputController;
  late final TextEditingController _freebieController;

  final GlobalKey _photosFieldKey = GlobalKey();
  final GlobalKey _titleFieldKey = GlobalKey();
  final GlobalKey _priceFieldKey = GlobalKey();
  final GlobalKey _swapFieldKey = GlobalKey();

  static const List<String> _quickCourses = <String>[
    'MT1005',
    'CO2003',
    'MT2013',
    'CO2007',
    'PH1003',
  ];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.draft.title);
    _priceController = TextEditingController(
      text: widget.draft.priceVnd != null && widget.draft.priceVnd! > 0
          ? widget.draft.priceVnd.toString()
          : '',
    );
    _swapController = TextEditingController(text: widget.draft.swapTargetCourse);
    _conditionNoteController = TextEditingController(
      text: widget.draft.conditionNote,
    );
    _highlightInputController = TextEditingController();
    _freebieController = TextEditingController(
      text: widget.draft.freebieDescription,
    );
  }

  @override
  void didUpdateWidget(covariant ListingWizardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.draft.draftId != widget.draft.draftId) {
      _titleController.text = widget.draft.title;
      _swapController.text = widget.draft.swapTargetCourse;
      _conditionNoteController.text = widget.draft.conditionNote;
      _freebieController.text = widget.draft.freebieDescription;
    }
    if (oldWidget.draft.priceVnd != widget.draft.priceVnd) {
      final expected = widget.draft.priceVnd != null &&
              widget.draft.priceVnd! > 0
          ? widget.draft.priceVnd.toString()
          : '';
      if (_priceController.text != expected) {
        _priceController.text = expected;
      }
    }
    if (widget.errorShakeEpoch != oldWidget.errorShakeEpoch &&
        widget.firstErrorField != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToFirstError(widget.firstErrorField!);
      });
    }
  }

  void _scrollToFirstError(String fieldKey) {
    final targetKey = switch (fieldKey) {
      'photos' => _photosFieldKey,
      'title' => _titleFieldKey,
      'priceVnd' => _priceFieldKey,
      'swapTargetCourse' => _swapFieldKey,
      _ => _titleFieldKey,
    };
    final ctx = targetKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: UniBookMotionPolicy.shouldReduceMotion(context)
            ? Duration.zero
            : UniBookMotionTokens.fadeStandard,
        curve: UniBookMotionTokens.fadeStandardCurve,
        alignment: 0.15,
      );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _swapController.dispose();
    _conditionNoteController.dispose();
    _highlightInputController.dispose();
    _freebieController.dispose();
    super.dispose();
  }

  String _formatVnd(int vnd) {
    final digits = vnd.toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final rem = digits.length - i;
      buf.write(digits[i]);
      if (rem > 1 && rem % 3 == 1) {
        buf.write('.');
      }
    }
    buf.write('đ');
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    if (widget.isOfflineOrTimeoutFallback) {
      return _OfflineDraftFallbackView(
        key: const ValueKey<String>('listing_offline_draft_view'),
        draft: widget.draft,
        bannerMessage: widget.fallbackBannerMessage ??
            'Bạn đang ngoại tuyến • Không thể đăng tin lúc này',
        onBackToStep1: widget.onBackToStep1,
        onRetryUpload: widget.onRetryUpload,
        onSaveOfflineDraft: widget.onSaveOfflineDraft,
      );
    }

    final isStep2 = widget.step == 2;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (widget.isUploading && !widget.isRunningInBackground) {
          widget.onCancelUpload();
          return;
        }
        if (isStep2) {
          widget.onBackToStep1();
          return;
        }
        widget.onSaveDraftOnExit?.call();
        widget.onClose();
      },
      child: Stack(
        children: <Widget>[
          UniBookScaffold(
          ambientGlow: true,
          topBar: UniBookTopBar.subpage(
            title: isStep2 ? 'Chi tiết tình trạng' : 'Đăng sách mới',
            frosted: true,
            backVariant: isStep2
                ? UniBookBackButtonVariant.back
                : UniBookBackButtonVariant.close,
            onBack: isStep2 ? widget.onBackToStep1 : widget.onClose,
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: tokens.brandPrimarySoft,
                borderRadius: UniBookRadius.pillBorderRadius,
              ),
              child: Text(
                'Bước ${widget.step}/2',
                style: text.captionTimestamp.tabularNums.copyWith(
                  color: tokens.brandPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          bottomBar: _buildStickyBottomBar(context, isStep2: isStep2),
          body: AnimatedSwitcher(
            duration: UniBookMotionPolicy.shouldReduceMotion(context)
                ? Duration.zero
                : UniBookMotionTokens.fadeStandard,
            child: isStep2
                ? _buildStep2Body(context)
                : _buildStep1Body(context),
          ),
        ),
        if (widget.isUploading && !widget.isRunningInBackground)
          _UploadProgressOverlay(
            key: const ValueKey<String>('listing_upload_progress_overlay'),
            courseCode: widget.draft.courseCode,
            progress: widget.uploadProgress,
            onCancel: widget.onCancelUpload,
            onContinueInBackground: widget.onContinueInBackground,
          ),
      ],
    ),
    );
  }

  Widget _buildStickyBottomBar(
    BuildContext context, {
    required bool isStep2,
  }) {
    final tokens = context.uniTokens;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(
        UniBookSpacing.gutter,
        12,
        UniBookSpacing.gutter,
        12 + bottomSafe,
      ),
      decoration: BoxDecoration(
        color: tokens.stickyGlass,
        border: Border(top: BorderSide(color: tokens.borderSubtle)),
      ),
      child: isStep2
          ? Row(
              children: <Widget>[
                Expanded(
                  flex: 40,
                  child: UniBookButton(
                    key: const ValueKey<String>('wizard_step2_back_button'),
                    label: 'Quay lại',
                    variant: UniBookButtonVariant.outline,
                    onPressed: widget.onBackToStep1,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 60,
                  child: UniBookButton(
                    key: const ValueKey<String>('wizard_publish_button'),
                    label: widget.isRunningInBackground
                        ? 'Đang tải nền...'
                        : 'Đăng sách ngay',
                    leadingIcon: 'cloud_upload',
                    onPressed: widget.isRunningInBackground
                        ? null
                        : widget.onSubmit,
                  ),
                ),
              ],
            )
          : UniBookButton(
              key: const ValueKey<String>('wizard_step1_next_button'),
              label: 'Tiếp tục Bước 2/2',
              trailingIcon: 'arrow_forward',
              onPressed: widget.onNextStep,
            ),
    );
  }

  Widget _buildStep1Body(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final photoError = widget.validationErrors['photos'];
    final titleError = widget.validationErrors['title'];
    final priceError = widget.validationErrors['priceVnd'];
    final swapError = widget.validationErrors['swapTargetCourse'];

    final modeIndex = switch (widget.draft.mode) {
      ListingExchangeMode.swap => 1,
      ListingExchangeMode.freebie => 2,
      _ => 0,
    };

    return SingleChildScrollView(
      key: const ValueKey<String>('wizard_step1_scroll_view'),
      padding: const EdgeInsets.fromLTRB(
        UniBookSpacing.gutter,
        12,
        UniBookSpacing.gutter,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (widget.pendingResumeDraft != null) ...<Widget>[
            UniBookAlertBanner.infoRetention(
              key: const ValueKey<String>('wizard_resume_draft_banner'),
              title:
                  'Khôi phục bản nháp ${widget.pendingResumeDraft!.courseCode}?',
              message: widget.pendingResumeDraft!.updatedAt != null
                  ? 'Lưu gần nhất lúc ${widget.pendingResumeDraft!.updatedAt!.hour.toString().padLeft(2, '0')}:${widget.pendingResumeDraft!.updatedAt!.minute.toString().padLeft(2, '0')}.'
                  : 'Bạn có một bản nháp tin đăng chưa hoàn tất trên máy.',
              action: UniBookBannerAction(
                label: 'Tiếp tục bản nháp',
                onPressed: widget.onAcceptResumeDraft ?? () {},
              ),
              onDismiss: widget.onDismissResumeDraft,
            ),
            const SizedBox(height: 12),
          ],
          if (widget.isRunningInBackground && widget.isUploading) ...<Widget>[
            UniBookAlertBanner.infoRetention(
              key: const ValueKey<String>('wizard_background_upload_banner'),
              title: 'Đang tải ảnh ở chế độ nền',
              message: widget.uploadProgress?.statusLabel ??
                  'Đang tối ưu & tải ảnh WebP lên máy chủ...',
              iconName: 'cloud_upload',
            ),
            const SizedBox(height: 12),
          ],
          if (widget.validationErrors.isNotEmpty) ...<Widget>[
            UniBookAlertBanner.antiScamLevel3(
              key: const ValueKey<String>('listing_validation_summary_banner'),
              title: 'Vui lòng kiểm tra thông tin Bước 1',
              message: widget.validationErrors.values.first,
              iconName: 'warning',
            ),
            const SizedBox(height: 12),
          ],
          // Photos Picker Row (`05-01`, `05-04`).
          KeyedSubtree(
            key: _photosFieldKey,
            child: UniBookErrorShake(
              triggerCount: photoError != null ? widget.errorShakeEpoch : 0,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: UniBookRadius.cardBorderRadius,
                  border: Border.all(
                    color: photoError != null
                        ? tokens.alert.accent
                        : tokens.borderSubtle,
                    width: photoError != null ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Ảnh bìa & Trang highlight (${widget.draft.photos.length}/5)',
                            style: text.cardTitle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: UniBookBadge.verifiedStudent(
                            'Tối ưu WebP',
                            showIcon: false,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: <Widget>[
                          for (final photo in widget.draft.photos) ...<Widget>[
                            _PickedPhotoTile(
                              photo: photo,
                              courseCode: widget.draft.courseCode,
                              onRemove: () => widget.onRemovePhoto(photo.id),
                            ),
                            const SizedBox(width: 8),
                          ],
                          _AddPhotoSlotButton(
                            key: const ValueKey<String>(
                              'wizard_add_cover_photo_button',
                            ),
                            iconName: 'photo_camera',
                            label: 'Ảnh bìa',
                            onTap: () => widget.onPickPhoto(true),
                          ),
                          const SizedBox(width: 8),
                          _AddPhotoSlotButton(
                            key: const ValueKey<String>(
                              'wizard_add_highlight_photo_button',
                            ),
                            iconName: 'add_photo_alternate',
                            label: 'Highlight',
                            onTap: () => widget.onPickPhoto(false),
                          ),
                        ],
                      ),
                    ),
                    if (photoError != null) ...<Widget>[
                      const SizedBox(height: 8),
                      Semantics(
                        liveRegion: true,
                        child: Row(
                          children: <Widget>[
                            UniBookIcon(
                              'error_outline',
                              size: 14,
                              color: tokens.alert.text,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                photoError,
                                style: text.badgeMetadata.copyWith(
                                  color: tokens.alert.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Course Code Chips.
          Text(
            'MÃ MÔN HỌC (COURSE CODE)',
            style: text.captionTimestamp.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickCourses.map((code) {
              return UniBookFilterChip(
                key: ValueKey<String>('wizard_course_chip_$code'),
                label: code,
                selected: widget.draft.courseCode.toUpperCase() == code,
                onTap: () => widget.onCourseSelected(code),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 14),
          // Transaction Mode (`05-01` / `05-07`): Bán lại | Đổi 1-1 | Tặng 0đ.
          Text(
            'HÌNH THỨC ĐĂNG SÁCH',
            style: text.captionTimestamp.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          UniBookSegmentedTabs.segmented(
            selectedIndex: modeIndex,
            items: const <UniBookTabItem>[
              UniBookTabItem(label: 'Bán lại'),
              UniBookTabItem(label: 'Đổi 1–1'),
              UniBookTabItem(label: 'Tặng 0đ'),
            ],
            onChanged: (idx) {
              final targetMode = switch (idx) {
                1 => ListingExchangeMode.swap,
                2 => ListingExchangeMode.freebie,
                _ => ListingExchangeMode.sell,
              };
              widget.onModeChanged(targetMode);
            },
          ),
          const SizedBox(height: 14),
          // Title input (`05-04` shake target).
          KeyedSubtree(
            key: _titleFieldKey,
            child: Semantics(
              liveRegion: titleError != null,
              child: UniBookErrorShake(
                triggerCount: titleError != null ? widget.errorShakeEpoch : 0,
                child: UniBookTextField(
                  key: const ValueKey<String>('wizard_title_input'),
                  label: 'Tên giáo trình',
                  isRequired: true,
                  controller: _titleController,
                  hintText: 'VD: Giáo trình Giải tích 2 — NXB ĐHQG',
                  errorText: titleError,
                  onChanged: widget.onTitleChanged,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Mode-specific block (`05-01` price guide OR `05-07` swap/freebie).
          if (widget.draft.mode == ListingExchangeMode.sell) ...<Widget>[
            if (widget.priceGuide != null)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.brandPrimarySoft,
                  borderRadius: UniBookRadius.inputBorderRadius,
                ),
                child: Row(
                  children: <Widget>[
                    UniBookIcon(
                      'bolt',
                      size: 18,
                      color: tokens.brandPrimary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Khung giá ${widget.priceGuide!.courseCode}: ${_formatVnd(widget.priceGuide!.minVnd)} – ${_formatVnd(widget.priceGuide!.maxVnd)}',
                            style: text.badgeMetadata.tabularNums.copyWith(
                              color: tokens.textPrimary,
                            ),
                          ),
                          Text(
                            '${widget.priceGuide!.demandCount} sinh viên kỳ tới đang theo dõi',
                            style: text.captionTimestamp.tabularNums.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: UniBookSpringPressable(
                        key: const ValueKey<String>('wizard_apply_price_guide'),
                        onTap: widget.onApplySuggestedPrice,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: UniBookSpacing.minTouchTarget,
                            minHeight: UniBookSpacing.minTouchTarget,
                          ),
                          child: Center(
                            widthFactor: 1,
                            heightFactor: 1,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.surface,
                                borderRadius: UniBookRadius.pillBorderRadius,
                                border: Border.all(color: tokens.brandPrimary),
                              ),
                              child: Text(
                                'Dùng ${_formatVnd(widget.priceGuide!.suggestedVnd)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.captionTimestamp.tabularNums.copyWith(
                                  color: tokens.brandPrimary,
                                  fontWeight: FontWeight.w700,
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
            KeyedSubtree(
              key: _priceFieldKey,
              child: Semantics(
                liveRegion: priceError != null,
                child: UniBookErrorShake(
                  triggerCount: priceError != null ? widget.errorShakeEpoch : 0,
                  child: UniBookTextField(
                    key: const ValueKey<String>('wizard_price_input'),
                    label: 'Giá bán mong muốn',
                    isRequired: true,
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    tabularNums: true,
                    hintText: '45000',
                    suffix: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        'VNĐ',
                        style: text.badgeMetadata.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    errorText: priceError,
                    onChanged: widget.onPriceChanged,
                  ),
                ),
              ),
            ),
          ] else if (widget.draft.mode == ListingExchangeMode.swap) ...<Widget>[
            KeyedSubtree(
              key: _swapFieldKey,
              child: UniBookErrorShake(
                triggerCount: swapError != null ? widget.errorShakeEpoch : 0,
                child: UniBookTextField(
                  key: const ValueKey<String>('wizard_swap_target_input'),
                  label: 'Môn / Giáo trình muốn đổi lấy',
                  isRequired: true,
                  controller: _swapController,
                  prefixIconName: 'swap_horiz',
                  hintText: 'VD: Cấu trúc dữ liệu & Giải thuật CO2003',
                  errorText: swapError,
                  onChanged: widget.onSwapTargetChanged,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: UniBookRadius.cardBorderRadius,
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Bù tối đa ±15.000đ tiền mặt tại trường',
                    style: text.cardTitle.tabularNums.copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const <({int delta, String label})>[
                      (delta: 0, label: 'Đổi ngang 0đ'),
                      (delta: 10000, label: 'Bù +10.000đ'),
                      (delta: 15000, label: 'Bù +15.000đ'),
                      (delta: -10000, label: 'Nhận thêm 10.000đ'),
                    ].map((opt) {
                      return UniBookFilterChip(
                        key: ValueKey<String>('swap_delta_${opt.delta}'),
                        label: opt.label,
                        selected: widget.draft.swapDeltaVnd == opt.delta,
                        onTap: () => widget.onSwapDeltaChanged(opt.delta),
                      );
                    }).toList(growable: false),
                  ),
                ],
              ),
            ),
          ] else ...<Widget>[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tokens.mint.bg,
                borderRadius: UniBookRadius.cardBorderRadius,
                border: Border.all(color: tokens.mint.accent),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  UniBookIcon(
                    'card_giftcard',
                    size: 22,
                    color: tokens.mint.text,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Chế độ Tặng 0đ sinh viên khóa dưới',
                          style: text.cardTitle.copyWith(
                            color: tokens.mint.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Không cần nhập giá bán. Tin đăng giáo trình sẽ ưu tiên hiện huy hiệu Tặng 0đ để sinh viên cùng trường nhận trực tiếp.',
                          style: text.badgeMetadata.copyWith(
                            color: tokens.mint.text,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStep2Body(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return SingleChildScrollView(
      key: const ValueKey<String>('wizard_step2_scroll_view'),
      padding: const EdgeInsets.fromLTRB(
        UniBookSpacing.gutter,
        12,
        UniBookSpacing.gutter,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Condition % selector (`05-02`).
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
                Text('Mức độ sử dụng & Hao mòn', style: text.cardTitle),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const <int>[80, 85, 90, 95].map((pct) {
                    return UniBookFilterChip(
                      key: ValueKey<String>('condition_pct_$pct'),
                      label: 'Mới $pct%',
                      selected: widget.draft.conditionPercent == pct,
                      onTap: () => widget.onConditionPercentChanged(pct),
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 12),
                UniBookTextField(
                  key: const ValueKey<String>('wizard_condition_note_input'),
                  label: 'Mô tả ngắn bìa & gáy sách',
                  controller: _conditionNoteController,
                  hintText: 'VD: Bìa phẳng, chỉ sờn nhẹ gáy sách',
                  onChanged: widget.onConditionNoteChanged,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Highlight Pages breakdown (`05-02`).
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
                Text('Trang sách đã đánh dấu (Highlight)', style: text.cardTitle),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: widget.draft.highlightTags.map((tag) {
                    return UniBookFilterChip(
                      key: ValueKey<String>('wizard_highlight_chip_$tag'),
                      label: '$tag ×',
                      selected: true,
                      onTap: () => widget.onRemoveHighlightTag(tag),
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Expanded(
                      child: UniBookTextField(
                        key: const ValueKey<String>('wizard_add_highlight_input'),
                        label: 'Thêm ghi chú trang',
                        controller: _highlightInputController,
                        hintText: 'VD: Chương 5 (Tr. 140)',
                      ),
                    ),
                    const SizedBox(width: 8),
                    UniBookButton(
                      key: const ValueKey<String>(
                        'wizard_add_highlight_button',
                      ),
                      label: 'Thêm',
                      expanded: false,
                      variant: UniBookButtonVariant.secondary,
                      onPressed: () {
                        final v = _highlightInputController.text;
                        if (v.trim().isNotEmpty) {
                          widget.onAddHighlightTag(v);
                          _highlightInputController.clear();
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Freebie & Campus Handoff spots (`05-02`).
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
                UniBookTextField(
                  key: const ValueKey<String>('wizard_freebie_input'),
                  label: 'Đồ tặng kèm (Tùy chọn)',
                  controller: _freebieController,
                  hintText: 'VD: Tặng đề cương viết tay + 3 đề thi cuối kỳ',
                  onChanged: widget.onFreebieChanged,
                ),
                const SizedBox(height: 12),
                Text(
                  'ĐIỂM GIAO NHẬN CHẤP NHẬN',
                  style: text.captionTimestamp.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const <({String id, String label})>[
                    (id: 'cs1', label: 'Thư viện Cơ sở 1'),
                    (id: 'cs2', label: 'Khu ĐHQG Cơ sở 2'),
                    (id: 'cod', label: 'Giao ship COD đồng kiểm'),
                  ].map((spot) {
                    return UniBookFilterChip(
                      key: ValueKey<String>('wizard_campus_spot_${spot.id}'),
                      label: spot.label,
                      selected: widget.draft.campusSpotIds.contains(spot.id),
                      onTap: () => widget.onToggleCampusSpot(spot.id),
                    );
                  }).toList(growable: false),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PickedPhotoTile extends StatelessWidget {
  const _PickedPhotoTile({
    required this.photo,
    required this.courseCode,
    required this.onRemove,
  });

  final PickedListingPhoto photo;
  final String courseCode;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Stack(
      children: <Widget>[
        Container(
          constraints: const BoxConstraints(
            minWidth: 88,
            maxWidth: 120,
            minHeight: 104,
          ),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: photo.isCover ? tokens.brandPrimarySoft : tokens.sand.bg,
            borderRadius: UniBookRadius.inputBorderRadius,
            border: Border.all(
              color: photo.isCover ? tokens.brandPrimary : tokens.sand.accent,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              UniBookBadge.courseCode(
                photo.isCover ? courseCode : 'Highlight',
              ),
              Text(
                photo.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.captionTimestamp.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${photo.sizeKb} KB',
                style: text.captionTimestamp.tabularNums.copyWith(
                  fontSize: 11,
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: Semantics(
            button: true,
            label: 'Xóa ${photo.label}',
            child: Tooltip(
              message: 'Xóa ảnh ${photo.label}',
              child: InkWell(
                onTap: onRemove,
                borderRadius: UniBookRadius.pillBorderRadius,
                child: SizedBox(
                  width: UniBookSpacing.minTouchTarget,
                  height: UniBookSpacing.minTouchTarget,
                  child: Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: tokens.textPrimary.withValues(alpha: 0.85),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: UniBookIcon(
                          'close',
                          size: 13,
                          color: Theme.of(context).colorScheme.surface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AddPhotoSlotButton extends StatelessWidget {
  const _AddPhotoSlotButton({
    super.key,
    required this.iconName,
    required this.label,
    required this.onTap,
  });

  final String iconName;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return UniBookSpringPressable(
      onTap: onTap,
      child: Container(
        width: 88,
        height: 104,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: tokens.brandPrimarySoft.withValues(alpha: 0.65),
          borderRadius: UniBookRadius.inputBorderRadius,
          border: Border.all(
            color: tokens.brandPrimary.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            UniBookIcon(iconName, size: 24, color: tokens.brandPrimary),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: text.captionTimestamp.copyWith(
                color: tokens.brandPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UploadProgressOverlay extends StatelessWidget {
  const _UploadProgressOverlay({
    super.key,
    required this.courseCode,
    required this.progress,
    required this.onCancel,
    required this.onContinueInBackground,
  });

  final String courseCode;
  final UploadProgressSnapshot? progress;
  final VoidCallback onCancel;
  final VoidCallback onContinueInBackground;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final pct = (progress?.percent ?? 10).clamp(0, 100);

    return Material(
      color: tokens.scrim,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 332),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: tokens.brandPrimarySoft,
                    borderRadius: UniBookRadius.cardBorderRadius,
                  ),
                  alignment: Alignment.center,
                  child: UniBookIcon(
                    'cloud_upload',
                    size: 30,
                    color: tokens.brandPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Đang đăng sách lên UniBook...',
                  textAlign: TextAlign.center,
                  style: text.sectionHeader,
                ),
                const SizedBox(height: 4),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    progress?.statusLabel ??
                        'Đang tối ưu & tải ảnh trang đánh dấu • $pct%',
                    textAlign: TextAlign.center,
                    style: text.badgeMetadata.tabularNums.copyWith(
                      color: tokens.brandPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: UniBookRadius.pillBorderRadius,
                  child: LinearProgressIndicator(
                    value: pct / 100.0,
                    minHeight: 8,
                    backgroundColor: tokens.brandPrimarySoft,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      tokens.brandPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        progress?.uploadedMbLabel ?? 'Tập tin 1.4 MB / 1.9 MB',
                        style: text.captionTimestamp.tabularNums.copyWith(
                          color: tokens.textMuted,
                        ),
                      ),
                    ),
                    Text(
                      'WebP Nén 85%',
                      style: text.captionTimestamp.copyWith(
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Hệ thống đang khớp sách với sinh viên học môn $courseCode kỳ tới...',
                  textAlign: TextAlign.center,
                  style: text.captionTimestamp.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                UniBookButton(
                  key: const ValueKey<String>('upload_run_background_button'),
                  label: 'Chạy nền',
                  variant: UniBookButtonVariant.secondary,
                  onPressed: onContinueInBackground,
                ),
                const SizedBox(height: 8),
                UniBookButton(
                  key: const ValueKey<String>('upload_cancel_now_button'),
                  label: 'Hủy tải lên',
                  variant: UniBookButtonVariant.outline,
                  onPressed: onCancel,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineDraftFallbackView extends StatelessWidget {
  const _OfflineDraftFallbackView({
    super.key,
    required this.draft,
    required this.bannerMessage,
    required this.onBackToStep1,
    required this.onRetryUpload,
    required this.onSaveOfflineDraft,
  });

  final ListingWizardDraft draft;
  final String bannerMessage;
  final VoidCallback onBackToStep1;
  final VoidCallback onRetryUpload;
  final VoidCallback onSaveOfflineDraft;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: 'Bản nháp ngoại tuyến',
        frosted: true,
        onBack: onBackToStep1,
        trailing: UniBookBadge.highlight('Bản nháp'),
      ),
      bottomBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            UniBookSpacing.gutter,
            10,
            UniBookSpacing.gutter,
            12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              UniBookButton(
                key: const ValueKey<String>('offline_draft_retry_button'),
                label: 'Thử đăng lại ngay',
                leadingIcon: 'refresh',
                variant: UniBookButtonVariant.secondary,
                onPressed: onRetryUpload,
              ),
              const SizedBox(height: 8),
              UniBookButton(
                key: const ValueKey<String>('offline_draft_save_exit_button'),
                label: 'Lưu nháp & Mở Gian hàng',
                onPressed: onSaveOfflineDraft,
              ),
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            UniBookAlertBanner.offline(
              key: const ValueKey<String>('listing_offline_timeout_banner'),
              title: 'Gián đoạn tải lên • Dữ liệu vẫn an toàn',
              message: bannerMessage,
              retryLabel: 'Thử lại',
              onRetry: onRetryUpload,
            ),
            const SizedBox(height: 12),
            Opacity(
              opacity: 0.65,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: UniBookRadius.cardBorderRadius,
                  border: Border.all(color: tokens.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'MỨC ĐỘ SỬ DỤNG ĐÃ LƯU',
                      style: text.captionTimestamp.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        UniBookBadge.condition(draft.conditionPercent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            draft.conditionNote,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyRegular,
                          ),
                        ),
                      ],
                    ),
                    if (draft.highlightTags.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: draft.highlightTags
                            .map((t) => UniBookBadge.highlight(t))
                            .toList(growable: false),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tokens.mint.bg,
                borderRadius: UniBookRadius.cardBorderRadius,
                border: Border.all(color: tokens.mint.accent),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  UniBookIcon(
                    'check_circle',
                    size: 20,
                    color: tokens.mint.text,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Đã tự động lưu vào Bản nháp trên máy',
                          style: text.cardTitle.copyWith(
                            color: tokens.mint.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Toàn bộ ảnh và ghi chú trang đánh dấu đều được giữ nguyên vẹn trong bộ nhớ đệm điện thoại.',
                          style: text.captionTimestamp.copyWith(
                            color: tokens.mint.text,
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
    );
  }
}
