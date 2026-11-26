import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/handover_repository.dart';

/// Covers `06-15` Zero-Fee Co-Inspection COD Reject & Return (`M-HAND-06`, `RB-09`).
///
/// Tier 3 risk flow: **zero playful bounce (`PHY-03`)** — uses only `springSmooth`
/// and `UniBookErrorShake < 300ms` if mandatory evidence photo is missing.
class CodRejectReturnPage extends StatefulWidget {
  /// Creates a [CodRejectReturnPage].
  const CodRejectReturnPage({
    super.key,
    required this.orderId,
    required this.trackingCode,
    required this.totalCodVnd,
    required this.onPickEvidencePhoto,
    required this.onSubmitReject,
    required this.onBack,
  });

  final String orderId;
  final String trackingCode;
  final int totalCodVnd;
  final Future<PickedHandoverEvidencePhoto?> Function() onPickEvidencePhoto;
  final Future<({int feeChargedVnd, String ticketId})> Function({
    required CodRejectReason reason,
    required List<PickedHandoverEvidencePhoto> evidencePhotos,
    String? note,
  }) onSubmitReject;
  final VoidCallback onBack;

  @override
  State<CodRejectReturnPage> createState() => _CodRejectReturnPageState();
}

class _CodRejectReturnPageState extends State<CodRejectReturnPage> {
  CodRejectReason _selectedReason = CodRejectReason.wrongConditionPercent;
  final List<PickedHandoverEvidencePhoto> _photos =
      <PickedHandoverEvidencePhoto>[];
  final TextEditingController _noteController = TextEditingController();
  int _shakeEpoch = 0;
  String? _photoError;
  bool _submitting = false;
  ({int feeChargedVnd, String ticketId})? _submittedResult;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    if (_photos.length >= 3) return;
    final picked = await widget.onPickEvidencePhoto();
    if (picked == null || !mounted) return;
    setState(() {
      _photos.add(picked);
      _photoError = null;
    });
  }

  Future<void> _submit() async {
    if (_photos.isEmpty) {
      setState(() {
        _photoError =
            'Vui lòng chụp ít nhất 1 ảnh đối chiếu tại chỗ trước khi hoàn hàng 0đ.';
        _shakeEpoch++;
      });
      return;
    }
    setState(() {
      _submitting = true;
      _photoError = null;
    });
    try {
      final res = await widget.onSubmitReject(
        reason: _selectedReason,
        evidencePhotos: List<PickedHandoverEvidencePhoto>.unmodifiable(_photos),
        note: _noteController.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _submittedResult = res;
      });
    } on AppApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _photoError = e.message;
        _shakeEpoch++;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _photoError =
            'Không thể gửi yêu cầu hoàn hàng 0đ lúc này. Vui lòng thử lại.';
        _shakeEpoch++;
      });
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return UniBookScaffold(
      ambientGlow: false,
      topBar: UniBookTopBar.subpage(
        title: 'Từ chối nhận hàng COD',
        onBack: widget.onBack,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: tokens.surfaceSubtle,
            borderRadius: UniBookRadius.pillBorderRadius,
          ),
          child: Text(
            '#${widget.trackingCode}',
            style: text.captionTimestamp.tabularNums.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      bottomBar: _submittedResult != null
          ? null
          : Container(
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  UniBookButton(
                    key: const ValueKey<String>('cod_reject_submit_button'),
                    label: _submitting
                        ? 'Đang gửi phiếu hoàn hàng 0đ...'
                        : 'Xác nhận từ chối & Hoàn hàng 0đ',
                    variant: UniBookButtonVariant.destructive,
                    onPressed: _submitting ? null : _submit,
                  ),
                  const SizedBox(height: 6),
                  UniBookButton(
                    key: const ValueKey<String>('cod_reject_back_button'),
                    label: 'Quay lại đồng kiểm tiếp',
                    variant: UniBookButtonVariant.secondary,
                    onPressed: widget.onBack,
                  ),
                ],
              ),
            ),
      body: _submittedResult != null
          ? ListView(
              padding: const EdgeInsets.all(UniBookSpacing.gutter),
              children: <Widget>[
                Container(
                  key: const ValueKey<String>('cod_reject_success_card'),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: tokens.mint.bg,
                    borderRadius: UniBookRadius.cardBorderRadius,
                    border: Border.all(color: tokens.mint.accent),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      UniBookIcon(
                        'verified',
                        size: 36,
                        color: tokens.mint.text,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Đã hoàn hàng miễn phí ${_submittedResult!.feeChargedVnd}đ',
                        textAlign: TextAlign.center,
                        style: text.screenTitle.tabularNums.copyWith(
                          color: tokens.mint.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Mã ticket BQT: ${_submittedResult!.ticketId} • Phản hồi trong 2 giờ. Không trừ bất kỳ chi phí nào từ ví của bạn.',
                        textAlign: TextAlign.center,
                        style: text.bodyRegular.tabularNums.copyWith(
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      UniBookButton(
                        key: const ValueKey<String>('cod_reject_done_back_button'),
                        label: 'Quay lại phòng chat',
                        onPressed: widget.onBack,
                      ),
                    ],
                  ),
                ),
              ],
            )
          : ListView(
              key: const ValueKey<String>('cod_reject_form_scroll'),
              padding: const EdgeInsets.all(UniBookSpacing.gutter),
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: tokens.alert.bg,
                    borderRadius: UniBookRadius.cardBorderRadius,
                    border: Border.all(color: tokens.alert.accent, width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          UniBookIcon(
                            'verified',
                            size: 18,
                            color: tokens.alert.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Bạn trả 0đ — Không mất phí ship hoàn',
                              style: text.cardTitle.tabularNums.copyWith(
                                color: tokens.alert.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Nếu sách sai mô tả hoặc nghi ngờ sách photo lậu, hãy trả lại kiện hàng ngay trước shipper và chụp 1–3 ảnh đối chiếu.',
                        style: text.bodyRegular,
                      ),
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '1. Không thanh toán ${widget.totalCodVnd ~/ 1000}.000đ cho shipper.',
                        style: text.cardTitle.tabularNums,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '2. Chụp 1–3 ảnh chỗ sai lệch so với Highlight Page Inspector.',
                        style: text.bodyRegular,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '3. Giao lại gói hàng nguyên trạng để shipper hoàn về & BQT xử lý trong 2 giờ.',
                        style: text.bodyRegular,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Lý do từ chối đồng kiểm *',
                  style: text.cardTitle,
                ),
                const SizedBox(height: 8),
                for (final r in CodRejectReason.values) ...<Widget>[
                  InkWell(
                    key: ValueKey<String>('cod_reject_reason_${r.name}'),
                    borderRadius: UniBookRadius.inputBorderRadius,
                    onTap: () => setState(() => _selectedReason = r),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: _selectedReason == r
                            ? tokens.brandPrimarySoft
                            : Theme.of(context).colorScheme.surface,
                        borderRadius: UniBookRadius.inputBorderRadius,
                        border: Border.all(
                          color: _selectedReason == r
                              ? tokens.brandPrimary
                              : tokens.borderSubtle,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              r.label,
                              style: text.bodyRegular.tabularNums.copyWith(
                                color: _selectedReason == r
                                    ? tokens.brandPrimary
                                    : tokens.textPrimary,
                                fontWeight: _selectedReason == r
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          UniBookIcon(
                            _selectedReason == r
                                ? 'check_circle'
                                : 'radio_button_unchecked',
                            size: 18,
                            color: _selectedReason == r
                                ? tokens.brandPrimary
                                : tokens.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 4),
                UniBookErrorShake(
                  triggerCount: _shakeEpoch,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: UniBookRadius.cardBorderRadius,
                      border: Border.all(
                        color: _photoError != null
                            ? tokens.alert.accent
                            : tokens.borderSubtle,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                'Ảnh đối chiếu tại chỗ (${_photos.length}/3) *',
                                style: text.cardTitle.tabularNums,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Bắt buộc',
                              style: text.captionTimestamp.copyWith(
                                color: tokens.brandPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        if (_photoError != null) ...<Widget>[
                          const SizedBox(height: 6),
                          Text(
                            _photoError!,
                            style: text.captionTimestamp.copyWith(
                              color: tokens.alert.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            for (var i = 0; i < _photos.length; i++)
                              Container(
                                key: ValueKey<String>(
                                  'cod_reject_photo_${_photos[i].id}',
                                ),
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
                                    Flexible(
                                      child: Text(
                                        _photos[i].label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: text.captionTimestamp.copyWith(
                                          color: tokens.sand.text,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Semantics(
                                      button: true,
                                      label: 'Xóa ${_photos[i].label}',
                                      child: Tooltip(
                                        message: 'Xóa ảnh ${_photos[i].label}',
                                        child: InkWell(
                                          borderRadius:
                                              UniBookRadius.pillBorderRadius,
                                          onTap: () => setState(
                                            () => _photos.removeAt(i),
                                          ),
                                          child: SizedBox(
                                            width:
                                                UniBookSpacing.minTouchTarget,
                                            height:
                                                UniBookSpacing.minTouchTarget,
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
                                key: const ValueKey<String>(
                                  'cod_reject_add_photo_button',
                                ),
                                borderRadius: UniBookRadius.inputBorderRadius,
                                onTap: _addPhoto,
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
                                    borderRadius:
                                        UniBookRadius.inputBorderRadius,
                                    border: Border.all(
                                      color: tokens.brandPrimary,
                                    ),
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
                                        'Chụp ảnh đối chiếu',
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
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                UniBookTextField(
                  key: const ValueKey<String>('cod_reject_note_input'),
                  label: 'Ghi chú thêm cho BQT (tùy chọn)',
                  controller: _noteController,
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
              ],
            ),
    );
  }
}
