import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/safety_repository.dart';

/// Covers `07-04` Tier 3 Report & Block Scammer Account (`M-SAFE-02`).
///
/// Tier 3 risk flow: **zero playful bounce (`PHY-03`)**, auto-attaches flagged
/// chat log (`STK/QR`) and explains 2-way blocking consequences clearly.
class ReportAndBlockScammerPage extends StatefulWidget {
  /// Creates a [ReportAndBlockScammerPage].
  const ReportAndBlockScammerPage({
    super.key,
    required this.targetUserId,
    required this.targetUserName,
    required this.threadId,
    required this.autoAttachedSnippet,
    required this.onPickEvidencePhoto,
    required this.onSubmitBlock,
    required this.onBack,
  });

  final String targetUserId;
  final String targetUserName;
  final String threadId;
  final String autoAttachedSnippet;
  final Future<SafetyEvidencePhoto?> Function() onPickEvidencePhoto;
  final Future<ReportSubmissionResult> Function({
    required UserScamReportReason reason,
    required String note,
    required bool blockImmediately,
    required List<SafetyEvidencePhoto> evidencePhotos,
  }) onSubmitBlock;
  final VoidCallback onBack;

  @override
  State<ReportAndBlockScammerPage> createState() =>
      _ReportAndBlockScammerPageState();
}

class _ReportAndBlockScammerPageState extends State<ReportAndBlockScammerPage> {
  UserScamReportReason _reason = UserScamReportReason.depositOrQrTransfer;
  bool _blockImmediately = true;
  bool _confirmedTier3 = false;
  final List<SafetyEvidencePhoto> _photos = <SafetyEvidencePhoto>[];
  late final TextEditingController _noteController;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.autoAttachedSnippet);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    if (_photos.length >= 3) return;
    final picked = await widget.onPickEvidencePhoto();
    if (picked == null || !mounted) return;
    setState(() => _photos.add(picked));
  }

  Future<void> _submit() async {
    if (_submitting || !_confirmedTier3) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await widget.onSubmitBlock(
        reason: _reason,
        note: _noteController.text.trim(),
        blockImmediately: _blockImmediately,
        evidencePhotos: List<SafetyEvidencePhoto>.unmodifiable(_photos),
      );
    } on AppApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = e.message;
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
        title: 'Báo cáo & Chặn tài khoản',
        backVariant: UniBookBackButtonVariant.close,
        onBack: widget.onBack,
      ),
      bottomBar: Container(
        padding: EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          10,
          UniBookSpacing.gutter,
          MediaQuery.paddingOf(context).bottom + 12,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(top: BorderSide(color: tokens.borderSubtle)),
        ),
        child: UniBookButton(
          key: const ValueKey<String>('report_scammer_submit_button'),
          label: _submitting
              ? 'Đang chặn & gửi báo cáo...'
              : 'Gửi báo cáo & Chặn tài khoản',
          variant: UniBookButtonVariant.destructive,
          leadingIcon: 'block',
          onPressed:
              _submitting || (_blockImmediately && !_confirmedTier3)
                  ? null
                  : _submit,
        ),
      ),
      body: ListView(
        key: const ValueKey<String>('report_scammer_scroll'),
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.alert.bg,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.alert.accent),
            ),
            child: Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  child: UniBookIcon(
                    'person_cancel',
                    size: 20,
                    color: tokens.alert.text,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Tài khoản bị báo cáo: ${widget.targetUserName}',
                        style: text.cardTitle.copyWith(color: tokens.alert.text),
                      ),
                      Text(
                        'BQT sẽ kiểm duyệt ưu tiên trong 2 giờ.',
                        style: text.captionTimestamp.tabularNums.copyWith(
                          color: tokens.alert.text,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_errorMessage != null) ...<Widget>[
            const SizedBox(height: 10),
            UniBookAlertBanner.offline(
              message: _errorMessage!,
              onRetry: _submit,
            ),
          ],
          const SizedBox(height: 12),
          Text('Chọn lý do vi phạm', style: text.cardTitle),
          const SizedBox(height: 8),
          for (final r in UserScamReportReason.values) ...<Widget>[
            InkWell(
              key: ValueKey<String>('report_scam_reason_${r.name}'),
              borderRadius: UniBookRadius.inputBorderRadius,
              onTap: () => setState(() => _reason = r),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _reason == r
                      ? tokens.alert.bg
                      : Theme.of(context).colorScheme.surface,
                  borderRadius: UniBookRadius.inputBorderRadius,
                  border: Border.all(
                    color: _reason == r
                        ? tokens.alert.accent
                        : tokens.borderSubtle,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    UniBookIcon(
                      _reason == r
                          ? 'radio_button_checked'
                          : 'radio_button_unchecked',
                      size: 18,
                      color:
                          _reason == r ? tokens.alert.accent : tokens.textMuted,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        r.label,
                        style: text.badgeMetadata.copyWith(
                          color: _reason == r
                              ? tokens.alert.text
                              : tokens.textPrimary,
                          fontWeight:
                              _reason == r ? FontWeight.w700 : FontWeight.w500,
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
          Material(
            color: Theme.of(context).colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: UniBookRadius.cardBorderRadius,
              side: BorderSide(color: tokens.borderSubtle),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.brandPrimarySoft,
                      borderRadius: UniBookRadius.pillBorderRadius,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        UniBookIcon(
                          'attach_file',
                          size: 14,
                          color: tokens.brandPrimary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Đã tự động đính kèm bằng chứng đoạn chat (STK/QR)',
                            style: text.captionTimestamp.copyWith(
                              color: tokens.brandPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  UniBookTextField(
                    key: const ValueKey<String>('report_scammer_note_input'),
                    label: 'Nội dung bằng chứng / mô tả',
                    controller: _noteController,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: <Widget>[
                      for (final p in _photos)
                        Container(
                          padding: const EdgeInsets.only(left: 10),
                          decoration: BoxDecoration(
                            color: tokens.sand.bg,
                            borderRadius: UniBookRadius.inputBorderRadius,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(p.label, style: text.captionTimestamp),
                              Semantics(
                                button: true,
                                label: 'Xóa ${p.label}',
                                child: InkWell(
                                  key: ValueKey<String>('remove_scam_photo_${p.id}'),
                                  borderRadius: UniBookRadius.pillBorderRadius,
                                  onTap: () => setState(() => _photos.remove(p)),
                                  child: const SizedBox(
                                    width: UniBookSpacing.minTouchTarget,
                                    height: UniBookSpacing.minTouchTarget,
                                    child: Center(
                                      child: UniBookIcon(
                                        'close',
                                        size: 16,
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
                          key: const ValueKey<String>('report_scam_add_photo'),
                          onTap: _addPhoto,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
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
                                  size: 15,
                                  color: tokens.brandPrimary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Thêm ảnh (${_photos.length}/3)',
                                  style: text.captionTimestamp.tabularNums
                                      .copyWith(color: tokens.brandPrimary),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    key: const ValueKey<String>('report_scam_block_switch'),
                    contentPadding: EdgeInsets.zero,
                    value: _blockImmediately,
                    onChanged: (v) => setState(() => _blockImmediately = v),
                    title: Text(
                      'Chặn 2 chiều người dùng này ngay lập tức',
                      style: text.badgeMetadata.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  CheckboxListTile(
                    key: const ValueKey<String>('report_scam_tier3_confirm'),
                    contentPadding: EdgeInsets.zero,
                    value: _confirmedTier3,
                    onChanged: (v) =>
                        setState(() => _confirmedTier3 = v ?? false),
                    title: Text(
                      'Tôi hiểu khi chặn 2 chiều, hai bên sẽ ẩn tin đăng và ngừng mọi liên lạc qua Chat.',
                      style: text.captionTimestamp,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
