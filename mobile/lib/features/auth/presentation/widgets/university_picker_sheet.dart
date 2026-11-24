import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../../domain/auth_repository.dart';

/// Bottom sheet allowing students to pick their supported university and
/// corresponding `.edu.vn` email domain (`02-02`, `02-08`, `M-AUTH-01`).
class UniversityPickerSheet extends StatelessWidget {
  /// Creates a [UniversityPickerSheet].
  const UniversityPickerSheet({
    super.key,
    required this.universities,
    required this.selectedId,
  });

  /// Supported university options.
  final List<UniversityOption> universities;

  /// Currently selected [UniversityOption.id].
  final String selectedId;

  /// Shows [UniversityPickerSheet] using [UniBookBottomSheet.show] with 1:1
  /// drag-to-dismiss and `springSheet`/`springRelease` physics.
  static Future<String?> show(
    BuildContext context, {
    required List<UniversityOption> universities,
    required String selectedId,
  }) {
    return UniBookBottomSheet.show<String>(
      context: context,
      title: 'Chọn trường đại học',
      subtitle: 'Ưu tiên cộng đồng sinh viên cùng trường (.edu.vn)',
      builder: (_) => UniversityPickerSheet(
        universities: universities,
        selectedId: selectedId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: universities.map((uni) {
        final isSelected = uni.id == selectedId;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Semantics(
            button: true,
            selected: isSelected,
            label: '${uni.name}, @${uni.allowedEmailDomain}',
            child: UniBookSpringPressable(
              onTap: () {
                UniBookHaptics.selectionClick();
                Navigator.of(context).pop(uni.id);
              },
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: UniBookSpacing.minTouchTarget,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? tokens.brandPrimarySoft
                      : Theme.of(context).colorScheme.surface,
                  borderRadius: UniBookRadius.inputBorderRadius,
                  border: Border.all(
                    color: isSelected
                        ? tokens.brandPrimary
                        : tokens.borderDefault,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: tokens.brandPrimary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: UniBookIcon(
                        'school',
                        size: 18,
                        color: tokens.brandPrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            uni.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.cardTitle,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '@${uni.allowedEmailDomain}',
                            style: text.captionTimestamp.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isSelected)
                      UniBookIcon(
                        'check_circle',
                        size: 20,
                        color: tokens.brandPrimary,
                      )
                    else
                      UniBookBadge.verifiedStudent('Đã hỗ trợ'),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
