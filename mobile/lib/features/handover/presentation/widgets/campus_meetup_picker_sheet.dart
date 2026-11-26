import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../../domain/handover_repository.dart';

/// Covers `06-04` Campus Meetup Safe Point & Time Slot Picker (`M-HAND-01`).
class CampusMeetupPickerSheet extends StatefulWidget {
  /// Creates a [CampusMeetupPickerSheet].
  const CampusMeetupPickerSheet({
    super.key,
    required this.safePoints,
    required this.onConfirmMeetup,
    this.isReschedule = false,
  });

  /// Shows `06-04` as an Apple-Spring `UniBookBottomSheet`.
  static Future<void> show(
    BuildContext context, {
    required List<CampusSafePoint> safePoints,
    required Future<void> Function(
      CampusSafePoint safePoint,
      String scheduledAtLabel,
    ) onConfirmMeetup,
    bool isReschedule = false,
  }) {
    return UniBookBottomSheet.show<void>(
      context: context,
      builder: (_) => CampusMeetupPickerSheet(
        safePoints: safePoints,
        onConfirmMeetup: onConfirmMeetup,
        isReschedule: isReschedule,
      ),
    );
  }

  final List<CampusSafePoint> safePoints;
  final Future<void> Function(
    CampusSafePoint safePoint,
    String scheduledAtLabel,
  ) onConfirmMeetup;
  final bool isReschedule;

  @override
  State<CampusMeetupPickerSheet> createState() =>
      _CampusMeetupPickerSheetState();
}

class _CampusMeetupPickerSheetState extends State<CampusMeetupPickerSheet> {
  static const List<String> _timeSlots = <String>[
    'Ngày mai, 14:00 (Thứ Tư)',
    'Ngày mai, 09:30 (Giờ ra chơi)',
    'Thứ Sáu, 16:15 (Sảnh tự học)',
  ];

  int _selectedPointIdx = 0;
  int _selectedSlotIdx = 0;
  bool _submitting = false;
  String? _submitError;

  Future<void> _submit() async {
    if (_submitting || widget.safePoints.isEmpty) return;
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      await widget.onConfirmMeetup(
        widget.safePoints[_selectedPointIdx],
        _timeSlots[_selectedSlotIdx],
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _submitError = e.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Material(
      type: MaterialType.transparency,
      child: SingleChildScrollView(
        key: const ValueKey<String>('meetup_picker_sheet_scroll'),
        padding: EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          4,
          UniBookSpacing.gutter,
          bottomInset + 16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              widget.isReschedule
                  ? 'Đổi giờ / điểm hẹn tại trường'
                  : 'Chọn hình thức nhận sách',
              style: text.screenTitle,
            ),
            if (_submitError != null) ...<Widget>[
              const SizedBox(height: 10),
              UniBookAlertBanner.offline(
                title: 'Chưa thể lưu lịch hẹn',
                message: _submitError!,
              ),
            ],
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: tokens.brandPrimarySoft,
                borderRadius: UniBookRadius.cardBorderRadius,
                border: Border.all(color: tokens.brandPrimary),
              ),
              child: Row(
                children: <Widget>[
                  UniBookIcon(
                    'location_city',
                    size: 20,
                    color: tokens.brandPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Gặp trực tiếp tại cơ sở trường',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.cardTitle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  UniBookBadge.verifiedStudent('Khuyên dùng • An toàn'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'ĐIỂM HẸN AN TOÀN (BÁN KÍNH 2KM)',
              style: text.captionTimestamp.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < widget.safePoints.length; i++) ...<Widget>[
              UniBookSpringPressable(
                key: ValueKey<String>(
                  'meetup_safe_point_${widget.safePoints[i].id}',
                ),
                onTap: () => setState(() => _selectedPointIdx = i),
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: _selectedPointIdx == i
                        ? tokens.surfaceSubtle
                        : Theme.of(context).colorScheme.surface,
                    borderRadius: UniBookRadius.inputBorderRadius,
                    border: Border.all(
                      color: _selectedPointIdx == i
                          ? tokens.brandPrimary
                          : tokens.borderSubtle,
                      width: _selectedPointIdx == i ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      UniBookIcon(
                        _selectedPointIdx == i
                            ? 'radio_button_checked'
                            : 'radio_button_unchecked',
                        size: 18,
                        color: _selectedPointIdx == i
                            ? tokens.brandPrimary
                            : tokens.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              widget.safePoints[i].name,
                              style: text.cardTitle,
                            ),
                            Text(
                              '${widget.safePoints[i].distanceLabel} • ${widget.safePoints[i].safetyNote}',
                              style: text.captionTimestamp.copyWith(
                                color: tokens.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.safePoints[i].hasCameraBadge) ...<Widget>[
                        const SizedBox(width: 8),
                        UniBookIcon(
                          'videocam',
                          size: 18,
                          color: tokens.mint.text,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 4),
            Text(
              'Thời gian hẹn',
              style: text.badgeMetadata.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                for (var i = 0; i < _timeSlots.length; i++)
                  UniBookFilterChip(
                    key: ValueKey<String>('meetup_time_slot_$i'),
                    label: _timeSlots[i],
                    leadingIconName: 'schedule',
                    selected: _selectedSlotIdx == i,
                    onTap: () => setState(() => _selectedSlotIdx = i),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            UniBookButton(
              key: const ValueKey<String>('meetup_picker_confirm_button'),
              label: _submitting
                  ? 'Đang gửi lịch hẹn...'
                  : (widget.isReschedule
                      ? 'Cập nhật lịch hẹn vào Chat'
                      : 'Gửi thẻ hẹn gặp vào Chat'),
              leadingIcon: 'send_and_archive',
              onPressed: _submitting ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
