import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/book_detail_repository.dart';

/// Covers `04-02` (Highlight Page Inspector `1.5×`):
/// - Shared [Hero] transition matching `04-01` (`book-highlight-${id}-0`).
/// - Pinch/double-tap & `1.0× ↔ 1.5×` toggle via [InteractiveViewer].
/// - Vertical drag-to-dismiss with `UniBookMotionTokens.springRelease`.
class HighlightPageInspectorPage extends StatefulWidget {
  /// Creates a [HighlightPageInspectorPage].
  const HighlightPageInspectorPage({
    super.key,
    required this.detail,
    required this.initialIndex,
    required this.onClose,
    required this.onReportMismatch,
  });

  /// Book detail containing highlight specimens.
  final BookDetailData detail;

  /// Initially selected highlight page index.
  final int initialIndex;

  /// Close/Back callback returning to `04-01`.
  final VoidCallback onClose;

  /// Callback when student taps *"Phản ánh sai lệch"*.
  final VoidCallback onReportMismatch;

  @override
  State<HighlightPageInspectorPage> createState() =>
      _HighlightPageInspectorPageState();
}

class _HighlightPageInspectorPageState extends State<HighlightPageInspectorPage>
    with SingleTickerProviderStateMixin {
  late int _selectedIndex;
  late final TransformationController _transformController;
  late final AnimationController _dragReleaseController;
  double _dragOffsetY = 0.0;
  double _currentScale = 1.5;

  @override
  void initState() {
    super.initState();
    final maxIdx = math.max(0, widget.detail.highlightPages.length - 1);
    _selectedIndex = widget.initialIndex.clamp(0, maxIdx);
    _transformController = TransformationController(
      Matrix4.diagonal3Values(1.5, 1.5, 1.0),
    );
    _dragReleaseController = AnimationController.unbounded(
      vsync: this,
      value: 0.0,
    )..addListener(() {
        if (!mounted) return;
        setState(() {
          _dragOffsetY = _dragReleaseController.value;
        });
      });
  }

  @override
  void dispose() {
    _transformController.dispose();
    _dragReleaseController.dispose();
    super.dispose();
  }

  void _setZoomScale(double target) {
    setState(() {
      _currentScale = target;
      _transformController.value = Matrix4.diagonal3Values(target, target, 1.0);
    });
  }

  void _handleVerticalDragUpdate(DragUpdateDetails details) {
    _dragReleaseController.stop();
    setState(() {
      _dragOffsetY += details.primaryDelta ?? 0.0;
    });
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0.0;
    if (_dragOffsetY.abs() > 110 || velocity.abs() > 650) {
      widget.onClose();
      return;
    }
    if (UniBookMotionPolicy.shouldReduceMotion(context)) {
      setState(() => _dragOffsetY = 0.0);
      return;
    }
    _dragReleaseController.value = _dragOffsetY;
    _dragReleaseController.animateWith(
      SpringSimulation(
        UniBookMotionTokens.springRelease,
        _dragOffsetY,
        0.0,
        velocity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final pages = widget.detail.highlightPages;
    final currentPage = pages.isNotEmpty
        ? pages[_selectedIndex.clamp(0, pages.length - 1)]
        : HighlightPageDetail(
            pageRangeLabel: 'Tr. 1–10',
            chapterTitle: widget.detail.highlightSummaryLabel,
            summaryNote: widget.detail.conditionSummary,
            strokeSampleTitle: widget.detail.title,
            strokeFormulaLine: 'Chưa có ghi chú bút dạ trên trang mẫu.',
          );
    final dismissProgress = (1.0 - (_dragOffsetY.abs() / 360)).clamp(0.4, 1.0);

    return Scaffold(
      backgroundColor: UniBookColors.darkBgCanvas.withValues(
        alpha: dismissProgress,
      ),
      body: SafeArea(
        child: GestureDetector(
          onVerticalDragUpdate: _handleVerticalDragUpdate,
          onVerticalDragEnd: _handleVerticalDragEnd,
          child: Transform.translate(
            offset: Offset(0, _dragOffsetY),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: <Widget>[
                      _DarkInspectorIconButton(
                        key: const ValueKey<String>(
                          'highlight_inspector_close_button',
                        ),
                        iconName: 'close',
                        semanticsLabel: 'Đóng trình soi trang highlight',
                        onTap: widget.onClose,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Soi trang Highlight • ${currentPage.pageRangeLabel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.cardTitle.copyWith(
                                color: UniBookColors.darkTextPrimary,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              '${widget.detail.courseCode} • Kéo dọc để thu về',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.captionTimestamp.copyWith(
                                color: UniBookColors.darkTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      UniBookSpringPressable(
                        key: const ValueKey<String>(
                          'highlight_zoom_toggle_button',
                        ),
                        onTap: () =>
                            _setZoomScale(_currentScale >= 1.45 ? 1.0 : 1.5),
                        child: Container(
                          height: UniBookSpacing.minVisualTarget,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: UniBookColors.darkSurfaceSubtle,
                            borderRadius: UniBookRadius.pillBorderRadius,
                            border: Border.all(
                              color: UniBookColors.darkBorderDefault,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const UniBookIcon(
                                'zoom_in',
                                size: 16,
                                color: UniBookColors.darkTextPrimary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${_currentScale.toStringAsFixed(1)}×',
                                style: text.badgeMetadata.tabularNums.copyWith(
                                  color: UniBookColors.darkTextPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (pages.length > 1)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: UniBookSpacing.gutter,
                      vertical: 4,
                    ),
                    child: Row(
                      children: <Widget>[
                        for (var i = 0; i < pages.length; i++) ...<Widget>[
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: UniBookFilterChip(
                              key: ValueKey<String>('inspector_page_chip_$i'),
                              label: pages[i].pageRangeLabel,
                              selected: i == _selectedIndex,
                              onTap: () => setState(() => _selectedIndex = i),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(UniBookSpacing.gutter),
                    child: Hero(
                      tag: 'book-highlight-${widget.detail.id}-0',
                      child: Material(
                        type: MaterialType.transparency,
                        child: ClipRRect(
                          borderRadius: UniBookRadius.cardBorderRadius,
                          child: Container(
                            decoration: BoxDecoration(
                              color: UniBookColors.surfaceCard,
                              borderRadius: UniBookRadius.cardBorderRadius,
                              border: Border.all(
                                color: UniBookColors.darkBorderSubtle,
                              ),
                            ),
                            child: InteractiveViewer(
                              key: const ValueKey<String>(
                                'highlight_interactive_viewer',
                              ),
                              transformationController: _transformController,
                              minScale: 1.0,
                              maxScale: 2.5,
                              onInteractionEnd: (_) {
                                final scale =
                                    _transformController.value.getMaxScaleOnAxis();
                                if (mounted) {
                                  setState(() => _currentScale = scale);
                                }
                              },
                              child: Center(
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.all(20),
                                  child: _SpecimenPageCanvas(page: currentPage),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    UniBookSpacing.gutter,
                    0,
                    UniBookSpacing.gutter,
                    16,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: UniBookColors.darkSurfaceCard,
                      borderRadius: UniBookRadius.cardBorderRadius,
                      border: Border.all(
                        color: UniBookColors.darkBorderSubtle,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          currentPage.chapterTitle,
                          style: text.cardTitle.copyWith(
                            color: UniBookColors.darkTextPrimary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          currentPage.summaryNote,
                          style: text.bodyRegular.copyWith(
                            fontSize: 12.5,
                            color: UniBookColors.darkTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            key: const ValueKey<String>(
                              'inspector_report_mismatch_button',
                            ),
                            onPressed: widget.onReportMismatch,
                            icon: UniBookIcon(
                              'flag',
                              size: 16,
                              color: tokens.brandPrimary,
                            ),
                            label: Text(
                              'Phản ánh sai lệch',
                              style: text.badgeMetadata.copyWith(
                                color: UniBookColors.darkBrandPrimary,
                                fontWeight: FontWeight.w700,
                              ),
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
        ),
      ),
    );
  }
}

class _SpecimenPageCanvas extends StatelessWidget {
  const _SpecimenPageCanvas({required this.page});

  final HighlightPageDetail page;

  @override
  Widget build(BuildContext context) {
    final text = context.uniText;
    final isPeach = page.markerTone == 'peach';
    final markerBg =
        isPeach ? UniBookColors.peachLight.bg : UniBookColors.sandLight.bg;
    final markerBorder = isPeach
        ? UniBookColors.peachLight.accent
        : UniBookColors.sandLight.accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          page.pageRangeLabel,
          style: text.captionTimestamp.tabularNums.copyWith(
            color: UniBookColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          page.strokeSampleTitle,
          style: text.cardTitle.copyWith(
            color: UniBookColors.textPrimary,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: markerBg,
            borderRadius: UniBookRadius.inputBorderRadius,
            border: Border.all(color: markerBorder),
          ),
          child: Text(
            page.strokeFormulaLine,
            style: text.bodyRegular.copyWith(
              color: UniBookColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Ghi chú lề: ${page.summaryNote}',
          style: text.bodyRegular.copyWith(
            color: UniBookColors.textSecondary,
            fontSize: 12.5,
          ),
        ),
      ],
    );
  }
}

class _DarkInspectorIconButton extends StatelessWidget {
  const _DarkInspectorIconButton({
    super.key,
    required this.iconName,
    required this.semanticsLabel,
    required this.onTap,
  });

  final String iconName;
  final String semanticsLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: SizedBox(
        width: UniBookSpacing.minVisualTarget,
        height: UniBookSpacing.minVisualTarget,
        child: Material(
          color: UniBookColors.darkSurfaceSubtle,
          shape: const CircleBorder(
            side: BorderSide(color: UniBookColors.darkBorderDefault),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Center(
              child: UniBookIcon(
                iconName,
                size: 20,
                color: UniBookColors.darkTextPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
