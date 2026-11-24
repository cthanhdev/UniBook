import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../domain/auth_repository.dart';

/// `02-04`: Verified Student Success + Next-Semester Course Code selection
/// (`Zero Cold Start`, `FLOW-08` defer option).
///
/// Uses `UniBookMotionTokens.springBouncySoft` + `UniBookHaptics.lightImpact()`
/// once for the Mint Verified shield celebration (`M6`).
class VerifiedSelectCoursesPage extends StatefulWidget {
  /// Creates a [VerifiedSelectCoursesPage].
  const VerifiedSelectCoursesPage({
    super.key,
    required this.student,
    required this.courses,
    required this.selectedCourseCodes,
    this.isSubmitting = false,
    required this.onToggleCourse,
    required this.onComplete,
    required this.onDefer,
  });

  /// Verified student profile.
  final AuthVerifiedStudent student;

  /// Suggested next-semester courses.
  final List<CourseOption> courses;

  /// Currently selected course codes.
  final List<String> selectedCourseCodes;

  /// Loading lock when saving courses (`FLOW-12`).
  final bool isSubmitting;

  /// Toggles selection of a [CourseOption.code].
  final ValueChanged<String> onToggleCourse;

  /// Saves selected courses & enters Home / Next-Sem recommendations.
  final VoidCallback onComplete;

  /// Defers course selection (`FLOW-08`, Zero Dead-End).
  final VoidCallback onDefer;

  @override
  State<VerifiedSelectCoursesPage> createState() =>
      _VerifiedSelectCoursesPageState();
}

class _VerifiedSelectCoursesPageState extends State<VerifiedSelectCoursesPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _badgeController;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _badgeController = AnimationController.unbounded(vsync: this, value: 0.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (UniBookMotionPolicy.shouldReduceMotion(context)) {
      _badgeController.value = 1.0;
      return;
    }
    UniBookHaptics.lightImpact();
    _badgeController.animateWith(
      SpringSimulation(UniBookMotionTokens.springBouncySoft, 0.0, 1.0, 0.0),
    );
  }

  @override
  void dispose() {
    _badgeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final total = widget.courses.length;
    final selectedCount = widget.selectedCourseCodes.length;

    return UniBookScaffold(
      ambientGlow: true,
      bottomBar: UniBookStickyBottomBar(
        enableBlur: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            UniBookButton(
              key: const ValueKey<String>('verified_complete_courses_button'),
              label: 'Hoàn tất & Xem gợi ý sách',
              trailingIcon: 'arrow_forward',
              isLoading: widget.isSubmitting,
              onPressed: widget.onComplete,
            ),
            const SizedBox(height: 4),
            Center(
              child: UniBookSpringPressable(
                key: const ValueKey<String>('verified_defer_courses_button'),
                enabled: !widget.isSubmitting,
                onTap: widget.onDefer,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: UniBookSpacing.minVisualTarget,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        'Để sau, vào Khám phá ngay',
                        style: text.badgeMetadata.copyWith(
                          color: tokens.textSecondary,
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
          8,
          UniBookSpacing.gutter,
          16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Align(
              alignment: Alignment.centerRight,
              child: UniBookBadge.verifiedStudent('Đã xác minh SV'),
            ),
            const SizedBox(height: 8),
            Center(
              child: AnimatedBuilder(
                animation: _badgeController,
                builder: (context, child) {
                  final scale = _badgeController.value.clamp(0.7, 1.08);
                  return Transform.scale(
                    scale: scale,
                    child: child,
                  );
                },
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: tokens.mint.bg,
                    shape: BoxShape.circle,
                    border: Border.all(color: tokens.mint.accent, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: UniBookIcon(
                    'verified-student',
                    size: 36,
                    semantic: true,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Chào mừng ${widget.student.fullName.split(' ').last}!',
              textAlign: TextAlign.center,
              style: text.screenTitle,
            ),
            const SizedBox(height: 6),
            Center(
              child: UniBookBadge.courseCode(
                '${widget.student.universityName} • Khóa ${widget.student.cohort}',
              ),
            ),
            const SizedBox(height: 16),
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Chọn môn học Kỳ 2 (2026–2027)',
                          style: text.sectionHeader.copyWith(fontSize: 15),
                        ),
                      ),
                      const SizedBox(width: 8),
                      UniBookBadge.courseCode('$selectedCount/$total đã chọn'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'UniBook sẽ tự động gửi gợi ý giáo trình từ khóa trên cho các môn bạn chọn.',
                    style: text.captionTimestamp.copyWith(
                      color: tokens.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...widget.courses.map((course) {
                    final selected =
                        widget.selectedCourseCodes.contains(course.code);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: UniBookCheckboxTile(
                        value: selected,
                        label: '${course.code} • ${course.name}',
                        subtitle:
                            '${course.credits} tín chỉ • ${course.matchedListingsCount} giáo trình sẵn có',
                        onChanged: (_) => widget.onToggleCourse(course.code),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
