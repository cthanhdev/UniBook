import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';

/// Covers `06-09` Zero-Deposit Co-Inspection COD Shipping Setup (`RB-09`, `M-HAND-04`).
class CodShippingSetupSheet extends StatefulWidget {
  /// Creates a [CodShippingSetupSheet].
  const CodShippingSetupSheet({
    super.key,
    required this.courseCode,
    required this.priceVnd,
    required this.onCreateCod,
    this.existingActiveCodOrderId,
    this.onCancelExistingCodFree,
  });

  /// Shows `06-09` as an Apple-Spring `UniBookBottomSheet`.
  static Future<void> show(
    BuildContext context, {
    required String courseCode,
    required int priceVnd,
    required Future<bool> Function({
      required String dormAddress,
      required String carrierName,
    }) onCreateCod,
    String? existingActiveCodOrderId,
    VoidCallback? onCancelExistingCodFree,
  }) {
    return UniBookBottomSheet.show<void>(
      context: context,
      builder: (_) => CodShippingSetupSheet(
        courseCode: courseCode,
        priceVnd: priceVnd,
        onCreateCod: onCreateCod,
        existingActiveCodOrderId: existingActiveCodOrderId,
        onCancelExistingCodFree: onCancelExistingCodFree,
      ),
    );
  }

  final String courseCode;
  final int priceVnd;
  final Future<bool> Function({
    required String dormAddress,
    required String carrierName,
  }) onCreateCod;
  final String? existingActiveCodOrderId;
  final VoidCallback? onCancelExistingCodFree;

  @override
  State<CodShippingSetupSheet> createState() => _CodShippingSetupSheetState();
}

class _CodShippingSetupSheetState extends State<CodShippingSetupSheet> {
  static const List<String> _carriers = <String>[
    'Viettel Post / GHTK',
    'Giao Hàng Nhanh (KTX Khu B)',
  ];

  late final TextEditingController _dormController;
  int _carrierIdx = 0;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _dormController = TextEditingController(
      text: 'Ký túc xá Khu B ĐHQG, P. Linh Trung, TP. Thủ Đức',
    );
  }

  @override
  void dispose() {
    _dormController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final addr = _dormController.text.trim();
    if (addr.isEmpty || _submitting) return;
    setState(() => _submitting = true);
    final ok = await widget.onCreateCod(
      dormAddress: addr,
      carrierName: _carriers[_carrierIdx],
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final totalCod = widget.priceVnd + 15000;

    return Material(
      type: MaterialType.transparency,
      child: SingleChildScrollView(
        key: const ValueKey<String>('cod_setup_sheet_scroll'),
        padding: EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          4,
          UniBookSpacing.gutter,
          MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'Giao nhận COD • Đồng kiểm (${widget.courseCode})',
              style: text.screenTitle,
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: tokens.brandPrimarySoft,
                borderRadius: UniBookRadius.cardBorderRadius,
              ),
              child: Row(
                children: <Widget>[
                  UniBookIcon(
                    'local_shipping',
                    size: 19,
                    color: tokens.brandPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Giao qua vận chuyển (COD) — 0đ cọc trước',
                      style: text.cardTitle.tabularNums,
                    ),
                  ),
                  const SizedBox(width: 6),
                  UniBookBadge.verifiedStudent('Đồng kiểm'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            UniBookTextField(
              key: const ValueKey<String>('cod_dorm_address_input'),
              label: 'Địa chỉ KTX / Phòng trọ nhận sách',
              controller: _dormController,
              maxLines: 2,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                for (var i = 0; i < _carriers.length; i++)
                  UniBookFilterChip(
                    key: ValueKey<String>('cod_carrier_chip_$i'),
                    label: '${_carriers[i]} • 15.000đ',
                    leadingIconName: 'local_shipping',
                    selected: _carrierIdx == i,
                    onTap: () => setState(() => _carrierIdx = i),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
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
                      Expanded(
                        child: Text(
                          'Bắt buộc đồng kiểm mở hộp (0đ cọc trước)',
                          style: text.badgeMetadata.tabularNums.copyWith(
                            color: tokens.alert.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        key: const ValueKey<String>('cod_mandatory_inspect_switch'),
                        value: true,
                        onChanged: null, // Locked ON per RB-09
                      ),
                    ],
                  ),
                  Text(
                    'Thu hộ khi nhận: ${totalCod ~/ 1000}.000đ • Tiền cọc trước: 0đ • Phí hoàn hàng nếu sai mô tả: 0đ.',
                    style: text.captionTimestamp.tabularNums.copyWith(
                      color: tokens.alert.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            UniBookButton(
              key: const ValueKey<String>('cod_setup_submit_button'),
              label: _submitting
                  ? 'Đang tạo vận đơn COD...'
                  : 'Gửi yêu cầu COD Đồng kiểm 0đ',
              leadingIcon: 'send',
              onPressed: _submitting ? null : _submit,
            ),
            if (widget.existingActiveCodOrderId != null &&
                widget.onCancelExistingCodFree != null) ...<Widget>[
              const SizedBox(height: 8),
              UniBookButton(
                key: const ValueKey<String>('cod_cancel_free_before_pickup_button'),
                label: 'Hủy yêu cầu COD miễn phí 100% (trước lấy hàng)',
                variant: UniBookButtonVariant.destructive,
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onCancelExistingCodFree!();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
