import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/safety_repository.dart';

/// Covers `06-12` Report Inaccurate Textbook Listing (`M-SAFE-01`, `M-SAFE-04`)
/// with 10s Undo (`UX.md` Luồng 3) & `Timeout15sException` draft retention (`RB-07`).
class ReportInaccurateListingPage extends StatefulWidget {
  /// Creates a [ReportInaccurateListingPage].
  const ReportInaccurateListingPage({
    super.key,
    required this.listingId,
    required this.courseCode,
    required this.bookTitle,
    required this.sellerSubtitle,
    required this.onPickEvidencePhoto,
    required this.onSubmitReport,
    required this.onUndoReport,
    required this.onBack,
  });

  final String listingId;
  final String courseCode;
  final String bookTitle;
  final String sellerSubtitle;
  final Future<SafetyEvidencePhoto?> Function() onPickEvidencePhoto;
  final Future<ReportSubmissionResult> Function({
    required ListingReportReason reason,
    required String description,
    required List<SafetyEvidencePhoto> evidencePhotos,
  }) onSubmitReport;
  final Future<void> Function(String reportId) onUndoReport;
  final VoidCallback onBack;

  @override
  State<ReportInaccurateListingPage> createState() =>
      _ReportInaccurateListingPageState();
}

class _ReportInaccurateListingPageState
    extends State<ReportInaccurateListingPage> {
  ListingReportReason _selectedReason = ListingReportReason.wrongCondition;
  final List<SafetyEvidencePhoto> _photos = <SafetyEvidencePhoto>[];
  final TextEditingController _descController = TextEditingController();
  bool _submitting = false;
  String? _uploadErrorMessage;
  ReportSubmissionResult? _submittedResult;
  bool _undone = false;

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_photos.length >= 3) return;
    final picked = await widget.onPickEvidencePhoto();
    if (picked == null || !mounted) return;
    setState(() {
      _photos.add(picked);
      _uploadErrorMessage = null;
    });
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _uploadErrorMessage = null;
      _undone = false;
    });
    try {
      final res = await widget.onSubmitReport(
        reason: _selectedReason,
        description: _descController.text.trim(),
        evidencePhotos: List<SafetyEvidencePhoto>.unmodifiable(_photos),
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submittedResult = res;
      });
      if (res.canUndo10s) {
        UniBookUndoSnackbar.show(
          context,
          duration: const Duration(seconds: 10),
          message:
              'Đã gửi phản ánh #${res.reportId} (SLA ${res.slaHours}h).',
          onUndo: () async {
            await widget.onUndoReport(res.reportId);
            if (mounted) {
              setState(() {
                _undone = true;
                _submittedResult = null;
              });
            }
          },
        );
      }
    } on AppApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _uploadErrorMessage = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return UniBookScaffold(
      ambientGlow: false,
      topBar: UniBookTopBar.subpage(
        title: 'Phản ánh sai lệch',
        onBack: widget.onBack,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: tokens.brandPrimarySoft,
            borderRadius: UniBookRadius.pillBorderRadius,
          ),
          child: Text(
            'Kiểm duyệt 2h',
            style: text.captionTimestamp.tabularNums.copyWith(
              color: tokens.brandPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      bottomBar: _submittedResult != null
          ? null
          : UniBookStickyBottomBar(
              child: UniBookButton(
                key: const ValueKey<String>('report_listing_submit_button'),
                label: _submitting
                    ? 'Đang gửi phản ánh...'
                    : 'Gửi phản ánh tới Ban kiểm duyệt',
                variant: UniBookButtonVariant.destructive,
                leadingIcon: 'flag',
                onPressed: _submitting ? null : _submit,
              ),
            ),
      body: ListView(
        key: const ValueKey<String>('report_listing_scroll'),
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        children: <Widget>[
          Text(
            'Báo cáo giúp UniBook giữ thông tin sách minh bạch 100% trước khi hẹn gặp.',
            style: text.bodyRegular.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: 12),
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
                  width: 46,
                  height: 56,
                  decoration: BoxDecoration(
                    color: tokens.brandPrimarySoft,
                    borderRadius: UniBookRadius.inputBorderRadius,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    widget.courseCode,
                    style: text.captionTimestamp.tabularNums.copyWith(
                      color: tokens.brandPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        widget.bookTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.cardTitle,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.sellerSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.captionTimestamp.tabularNums.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_undone) ...<Widget>[
            const SizedBox(height: 12),
            Container(
              key: const ValueKey<String>('report_listing_undone_banner'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tokens.sand.bg,
                borderRadius: UniBookRadius.cardBorderRadius,
                border: Border.all(color: tokens.sand.accent),
              ),
              child: Text(
                'Đã hoàn tác phản ánh. Bản nháp vẫn được giữ nguyên nếu bạn muốn chỉnh sửa thêm.',
                style: text.captionTimestamp.copyWith(
                  color: tokens.sand.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          if (_uploadErrorMessage != null) ...<Widget>[
            const SizedBox(height: 12),
            UniBookAlertBanner.offline(
              message: _uploadErrorMessage!,
              onRetry: _submit,
            ),
          ],
          const SizedBox(height: 12),
          if (_submittedResult != null) ...<Widget>[
            Container(
              key: const ValueKey<String>('report_listing_submitted_card'),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: tokens.mint.bg,
                borderRadius: UniBookRadius.cardBorderRadius,
                border: Border.all(color: tokens.mint.accent),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  UniBookIcon('task_alt', size: 36, color: tokens.mint.text),
                  const SizedBox(height: 10),
                  Text(
                    'Đã tiếp nhận phản ánh #${_submittedResult!.reportId}',
                    textAlign: TextAlign.center,
                    style: text.screenTitle.tabularNums.copyWith(
                      color: tokens.mint.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ban quản trị sẽ đối chiếu thông tin trong ${_submittedResult!.slaHours} giờ.',
                    textAlign: TextAlign.center,
                    style: text.bodyRegular,
                  ),
                  const SizedBox(height: 14),
                  UniBookButton(
                    key: const ValueKey<String>(
                      'report_listing_undo_inline_button',
                    ),
                    label: 'Hoàn tác / Hủy báo cáo (trong 10s)',
                    variant: UniBookButtonVariant.outline,
                    onPressed: () async {
                      final id = _submittedResult!.reportId;
                      await widget.onUndoReport(id);
                      if (mounted) {
                        setState(() {
                          _undone = true;
                          _submittedResult = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  UniBookButton(
                    key: const ValueKey<String>(
                      'report_listing_done_back_button',
                    ),
                    label: 'Quay lại trang sách',
                    onPressed: widget.onBack,
                  ),
                ],
              ),
            ),
          ] else ...<Widget>[
            Text('Chọn lý do phản ánh', style: text.cardTitle),
            const SizedBox(height: 8),
            for (final reason in ListingReportReason.values) ...<Widget>[
              InkWell(
                key: ValueKey<String>('report_listing_reason_${reason.name}'),
                borderRadius: UniBookRadius.inputBorderRadius,
                onTap: () => setState(() => _selectedReason = reason),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _selectedReason == reason
                        ? tokens.alert.bg
                        : Theme.of(context).colorScheme.surface,
                    borderRadius: UniBookRadius.inputBorderRadius,
                    border: Border.all(
                      color: _selectedReason == reason
                          ? tokens.alert.accent
                          : tokens.borderSubtle,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      UniBookIcon(
                        _selectedReason == reason
                            ? 'radio_button_checked'
                            : 'radio_button_unchecked',
                        size: 18,
                        color: _selectedReason == reason
                            ? tokens.alert.accent
                            : tokens.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          reason.label,
                          style: text.badgeMetadata.copyWith(
                            color: _selectedReason == reason
                                ? tokens.alert.text
                                : tokens.textPrimary,
                            fontWeight: _selectedReason == reason
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 4),
            Text(
              'Ảnh chụp đối chiếu thực tế (${_photos.length}/3 • Tối đa 3 ảnh)',
              style: text.cardTitle.tabularNums,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (var i = 0; i < _photos.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.sand.bg,
                      borderRadius: UniBookRadius.inputBorderRadius,
                      border: Border.all(color: tokens.sand.accent),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          _photos[i].label,
                          style: text.captionTimestamp.copyWith(
                            color: tokens.sand.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Semantics(
                          button: true,
                          label: 'Xóa ${_photos[i].label}',
                          child: Tooltip(
                            message: 'Xóa ảnh ${_photos[i].label}',
                            child: InkWell(
                              borderRadius: UniBookRadius.pillBorderRadius,
                              onTap: () => setState(() => _photos.removeAt(i)),
                              child: SizedBox(
                                width: UniBookSpacing.minTouchTarget,
                                height: UniBookSpacing.minTouchTarget,
                                child: Center(
                                  child: UniBookIcon(
                                    'close',
                                    size: 16,
                                    color: tokens.alert.text,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_photos.length < 3)
                  InkWell(
                    key: const ValueKey<String>('report_listing_add_photo'),
                    borderRadius: UniBookRadius.inputBorderRadius,
                    onTap: _pickPhoto,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: UniBookSpacing.minTouchTarget,
                        minHeight: UniBookSpacing.minTouchTarget,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surfaceSubtle,
                        borderRadius: UniBookRadius.inputBorderRadius,
                        border: Border.all(color: tokens.brandPrimary),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          UniBookIcon(
                            'add_a_photo',
                            size: 18,
                            color: tokens.brandPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Tải lên ảnh đối chiếu',
                            style: text.badgeMetadata.copyWith(
                              color: tokens.brandPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            UniBookTextField(
              key: const ValueKey<String>('report_listing_desc_input'),
              label: 'Mô tả thêm điểm sai lệch (tùy chọn)',
              controller: _descController,
              maxLines: 3,
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}
