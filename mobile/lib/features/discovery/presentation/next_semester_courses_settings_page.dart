import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/discovery_repository.dart';

/// Covers `07-07` (Manage Next-Semester Courses Settings with quick course code
/// add/remove, Tier-1 `8s` Undo Snackbar on removal `RB-02`, notification
/// switches, and save persistence `M-PROF-05`).
class NextSemesterCoursesSettingsPage extends StatefulWidget {
  /// Creates a [NextSemesterCoursesSettingsPage].
  const NextSemesterCoursesSettingsPage({
    super.key,
    required this.settings,
    required this.catalog,
    this.isSaving = false,
    required this.onBack,
    required this.onAddCourseCode,
    required this.onRemoveCourseCode,
    required this.onRestoreCourseCode,
    required this.onToggleAutoNotify,
    required this.onToggleFreebieNotify,
    required this.onSave,
  });

  /// Current editable settings snapshot.
  final NextSemesterSettings settings;

  /// Suggested popular course catalog.
  final List<CourseOption> catalog;

  /// Single-flight save guard (`FLOW-12`).
  final bool isSaving;

  /// Back callback.
  final VoidCallback onBack;

  /// Adds a course code to the tracked list.
  final ValueChanged<String> onAddCourseCode;

  /// Removes a course code (triggers Tier-1 Undo `8s`).
  final ValueChanged<String> onRemoveCourseCode;

  /// Restores a course code at optional index when Undo is tapped.
  final void Function(String code, int index) onRestoreCourseCode;

  /// Toggles auto-notify matches switch.
  final ValueChanged<bool> onToggleAutoNotify;

  /// Toggles freebie-match alert switch.
  final ValueChanged<bool> onToggleFreebieNotify;

  /// Saves preferences (`M-PROF-05`).
  final VoidCallback onSave;

  @override
  State<NextSemesterCoursesSettingsPage> createState() =>
      _NextSemesterCoursesSettingsPageState();
}

class _NextSemesterCoursesSettingsPageState
    extends State<NextSemesterCoursesSettingsPage> {
  late final TextEditingController _courseInputController;
  String? _inputError;

  @override
  void initState() {
    super.initState();
    _courseInputController = TextEditingController();
  }

  @override
  void dispose() {
    _courseInputController.dispose();
    super.dispose();
  }

  void _submitNewCourse() {
    final code = _courseInputController.text.trim().toUpperCase();
    if (!isValidCourseCode(code)) {
      setState(() {
        _inputError =
            'Mã môn phải gồm 4–16 ký tự chữ hoặc số (VD: CO3001).';
      });
      return;
    }
    setState(() {
      _inputError = null;
    });
    widget.onAddCourseCode(code);
    _courseInputController.clear();
  }

  void _handleRemoveWithUndo(String code, int index) {
    widget.onRemoveCourseCode(code);
    UniBookUndoSnackbar.show(
      context,
      message: 'Đã xóa môn $code khỏi danh sách Kỳ 2',
      subtitle: 'Gợi ý tự động đã cập nhật',
      onUndo: () {
        if (mounted) {
          widget.onRestoreCourseCode(code, index);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final selected = widget.settings.courseCodes;

    return UniBookScaffold(
      ambientGlow: true,
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !widget.isSaving) {
          widget.onBack();
        }
      },
      topBar: UniBookTopBar.subpage(
        title: 'Môn học Kỳ 2',
        frosted: true,
        onBack: widget.onBack,
      ),
      bottomBar: UniBookStickyBottomBar(
        enableBlur: false,
        child: UniBookButton(
          key: const ValueKey<String>('settings_save_courses_button'),
          label: 'Lưu danh sách môn học',
          leadingIcon: 'save',
          isLoading: widget.isSaving,
          onPressed: widget.onSave,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          8,
          UniBookSpacing.gutter,
          16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Cài đặt môn học Kỳ 2 (Zero Cold Start)',
              style: text.screenTitle,
            ),
            const SizedBox(height: 4),
            Text(
              'Thêm mã môn bạn dự kiến học để UniBook tự động ghép giáo trình từ khóa trên.',
              style: text.bodyRegular.copyWith(
                fontSize: 13.5,
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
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
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Expanded(
                        child: UniBookTextField(
                          key: const ValueKey<String>(
                            'settings_add_course_field',
                          ),
                          label: 'Thêm mã môn học',
                          controller: _courseInputController,
                          hintText: 'Ví dụ: CO3001',
                          errorText: _inputError,
                          prefixIconName: 'bookmark_add',
                          tabularNums: true,
                          textInputAction: TextInputAction.done,
                          onChanged: (_) {
                            if (_inputError != null) {
                              setState(() => _inputError = null);
                            }
                          },
                          onSubmitted: (_) => _submitNewCourse(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      UniBookButton(
                        key: const ValueKey<String>(
                          'settings_add_course_button',
                        ),
                        label: 'Thêm',
                        expanded: false,
                        onPressed: _submitNewCourse,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Môn đang theo dõi',
                          style: text.cardTitle.copyWith(fontSize: 13.5),
                        ),
                      ),
                      UniBookBadge.courseCode('${selected.length} môn'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (selected.isEmpty)
                    Text(
                      'Chưa có môn nào. Chọn nhanh từ gợi ý bên dưới hoặc nhập mã môn mới.',
                      style: text.captionTimestamp.copyWith(
                        color: tokens.textSecondary,
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: selected.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final code = entry.value;
                        return UniBookFilterChip(
                          key: ValueKey<String>('selected_course_chip_$code'),
                          label: '$code ×',
                          selected: true,
                          onTap: () => _handleRemoveWithUndo(code, idx),
                        );
                      }).toList(growable: false),
                    ),
                  const SizedBox(height: 14),
                  Divider(height: 1, color: tokens.borderSubtle),
                  const SizedBox(height: 10),
                  Text(
                    'GỢI Ý MÔN PHỔ BIẾN',
                    style: text.captionTimestamp.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.catalog
                        .where((c) => !selected.contains(c.code))
                        .map(
                          (c) => UniBookFilterChip(
                            key: ValueKey<String>(
                              'catalog_course_chip_${c.code}',
                            ),
                            label: '+ ${c.code}',
                            selected: false,
                            onTap: () => widget.onAddCourseCode(c.code),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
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
                  children: <Widget>[
                    SwitchListTile.adaptive(
                      key: const ValueKey<String>('settings_auto_notify_switch'),
                      contentPadding: EdgeInsets.zero,
                      value: widget.settings.autoNotifyNewMatches,
                      onChanged: widget.onToggleAutoNotify,
                      title: Text(
                        'Tự động gửi tin nhắn gợi ý sách kỳ tới',
                        style: text.cardTitle.copyWith(fontSize: 13.5),
                      ),
                      subtitle: Text(
                        'Nhận báo ngay khi sinh viên khóa trên đăng đúng mã môn.',
                        style: text.captionTimestamp.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    Divider(height: 1, color: tokens.borderSubtle),
                    SwitchListTile.adaptive(
                      key: const ValueKey<String>(
                        'settings_freebie_notify_switch',
                      ),
                      contentPadding: EdgeInsets.zero,
                      value: widget.settings.notifyFreebieMatches,
                      onChanged: widget.onToggleFreebieNotify,
                      title: Text(
                        'Thông báo khi có sách tặng kèm đề cương',
                        style: text.cardTitle.copyWith(fontSize: 13.5),
                      ),
                      subtitle: Text(
                        'Ưu tiên sách có highlight chọn lọc hoặc tài liệu ôn thi.',
                        style: text.captionTimestamp.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
