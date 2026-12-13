import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/book_detail_repository.dart';

/// Covers `04-02` Highlight Page Inspector (`Zoom 1.5×` + Hero `04-01 ↔ 04-02` +
/// vertical drag-to-dismiss with `UniBookMotionTokens.springRelease`).
class HighlightPageInspectorPage extends StatefulWidget {
  /// Creates a [HighlightPageInspectorPage].
  const HighlightPageInspectorPage({
    super.key,
    required this.detail,
    this.initialPageIndex = 0,
    required this.onClose,
    required this.onReportMismatch,
  });

  /// Parent textbook detail.
  final BookDetailData detail;

  /// Initially focused page index inside [BookDetailData.highlightPages].
  final int initialPageIndex;

  /// Pops back to `04-01`.
  final VoidCallback onClose;

  /// Triggered when tapping `"Phản ánh sai lệch"`.
  final VoidCallback onReportMismatch;

  @override
  State<HighlightPageInspectorPage> createState() =>
      _HighlightPageInspectorPageState();
}

class _HighlightPageInspectorPageState
    extends State<HighlightPageInspectorPage> with SingleTickerProviderStateMixin {
  late int _pageIndex;
  late final TransformationController _transformController;
  late final AnimationController _dragReturnController;
  double _currentZoom = 1.0;
  double _dragOffsetY = 0.0;

  @override
  void initState() {
    super.initState();
    final maxIdx = math.max(0, widget.detail.highlightPages.length - 1);
    _pageIndex = widget.initialPageIndex.clamp(0, maxIdx);
    _transformController = TransformationController();
    _transformController.addListener(_handleMatrixChanged);
    _dragReturnController = AnimationController.unbounded(vsync: this)
      ..addListener(() {
        setState(() {
          _dragOffsetY = _dragReturnController.value;
        });
      });
  }

  @override
  void dispose() {
    _transformController.removeListener(_handleMatrixChanged);
    _transformController.dispose();
    _dragReturnController.dispose();
    super.dispose();
  }

  void _handleMatrixChanged() {
    final scale = _transformController.value.getMaxScaleOnAxis();
    if ((scale - _currentZoom).abs() > 0.02 && mounted) {
      setState(() {
        _currentZoom = scale;
      });
    }
  }

  void _setZoomPreset(double targetScale) {
    final matrix = Matrix4.identity()
      ..scaleByDouble(targetScale, targetScale, 1.0, 1.0);
    _transformController.value = matrix;
    setState(() {
      _currentZoom = targetScale;
    });
  }

  void _toggleQuickZoom() {
    if (_currentZoom < 1.3) {
      _setZoomPreset(1.5);
    } else if (_currentZoom < 2.1) {
      _setZoomPreset(2.2);
    } else {
      _setZoomPreset(1.0);
    }
  }

  void _handleVerticalDragUpdate(DragUpdateDetails details) {
    if (_currentZoom > 1.08) return;
    _dragReturnController.stop();
    setState(() {
      _dragOffsetY = math.max(-60.0, _dragOffsetY + (details.primaryDelta ?? 0));
    });
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    if (_currentZoom > 1.08) return;
    final velocity = details.primaryVelocity ?? 0.0;
    if (_dragOffsetY > 110 || velocity > 650) {
      widget.onClose();
      return;
    }
    if (UniBookMotionPolicy.shouldReduceMotion(context)) {
      setState(() => _dragOffsetY = 0.0);
      return;
    }
    _dragReturnController.animateWith(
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
    final page = pages[_pageIndex];
    final canvasInkBg = UniBookColors.highlightInspectorCanvas;
    final controlPillBg = UniBookColors.darkSurfaceSubtle;
    final heroTextColor = UniBookColors.darkTextPrimary;
    final borderOnDark = heroTextColor.withValues(alpha: 0.14);

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: canvasInkBg,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Top bar (`X` close + slide count pill + `1.5×` zoom button).
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: UniBookSpacing.gutter,
                vertical: 10,
              ),
              child: Row(
                children: <Widget>[
                  Semantics(
                    button: true,
                    label: 'Đóng trình soi trang',
                    child: UniBookSpringPressable(
                      key: const ValueKey<String>(
                        'highlight_inspector_close_button',
                      ),
                      onTap: widget.onClose,
                      child: Container(
                        width: UniBookSpacing.minTouchTarget,
                        height: UniBookSpacing.minTouchTarget,
                        decoration: BoxDecoration(
                          color: controlPillBg,
                          shape: BoxShape.circle,
                          border: Border.all(color: borderOnDark),
                        ),
                        alignment: Alignment.center,
                        child: UniBookIcon(
                          'close',
                          size: 20,
                          color: heroTextColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: controlPillBg,
                          borderRadius: UniBookRadius.pillBorderRadius,
                          border: Border.all(color: borderOnDark),
                        ),
                        child: Text(
                          'Ảnh ${_pageIndex + 1}/${pages.length} • ${page.pageNumberLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.badgeMetadata.tabularNums.copyWith(
                            color: heroTextColor,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: 'Phóng to 1.5 lần',
                    child: UniBookSpringPressable(
                      key: const ValueKey<String>(
                        'highlight_inspector_zoom_button',
                      ),
                      onTap: _toggleQuickZoom,
                      child: Container(
                        height: UniBookSpacing.minTouchTarget,
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        decoration: BoxDecoration(
                          color: controlPillBg,
                          borderRadius: UniBookRadius.pillBorderRadius,
                          border: Border.all(color: borderOnDark),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            UniBookIcon(
                              'fullscreen',
                              size: 18,
                              color: heroTextColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${_currentZoom.toStringAsFixed(1)}×',
                              style: text.captionTimestamp.tabularNums
                                  .copyWith(
                                color: heroTextColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Zoomable Hero Page Canvas + vertical drag-to-dismiss.
            Expanded(
              child: GestureDetector(
                onVerticalDragUpdate:
                    _currentZoom > 1.08 ? null : _handleVerticalDragUpdate,
                onVerticalDragEnd:
                    _currentZoom > 1.08 ? null : _handleVerticalDragEnd,
                child: Transform.translate(
                  offset: Offset(0, _dragOffsetY),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: UniBookSpacing.gutter,
                          ),
                          child: InteractiveViewer(
                            key: const ValueKey<String>(
                              'highlight_interactive_viewer',
                            ),
                            transformationController: _transformController,
                            minScale: 1.0,
                            maxScale: 2.5,
                            child: Center(
                              child: Hero(
                                tag: _pageIndex ==
                                        widget.initialPageIndex.clamp(
                                          0,
                                          pages.length - 1,
                                        )
                                    ? 'book-highlight-${widget.detail.id}-${page.id}'
                                    : 'book-highlight-${widget.detail.id}-${page.id}-slide',
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: _InspectorPageSpread(
                                    page: page,
                                    zoomLevel: _currentZoom,
                                    onZoomTap: _toggleQuickZoom,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            UniBookIcon(
                              'pinch',
                              size: 15,
                              color: heroTextColor.withValues(alpha: 0.7),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Chụm hoặc nhấn ${_currentZoom < 1.3 ? '1.5×' : '1.0×'} • Vuốt xuống để thu về',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.captionTimestamp.copyWith(
                                  color: heroTextColor.withValues(alpha: 0.72),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Bottom Context & Page Switcher Card.
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: UniBookRadius.sheetTopBorderRadius,
                border: Border(top: BorderSide(color: tokens.borderSubtle)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                UniBookBadge.highlight(page.chapterLabel),
                                Text(
                                  'Chụp camera thực tế',
                                  style: text.captionTimestamp.copyWith(
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              page.cameraCaptureSummary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyRegular.copyWith(
                                fontSize: 12,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: pages.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final item = entry.value;
                          final active = idx == _pageIndex;
                          return Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: InkWell(
                              key: ValueKey<String>(
                                'inspector_thumb_${item.id}',
                              ),
                              borderRadius: BorderRadius.circular(8),
                              onTap: () {
                                _setZoomPreset(1.0);
                                setState(() => _pageIndex = idx);
                              },
                              child: Container(
                                width: 44,
                                height: 46,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: active
                                      ? tokens.brandPrimarySoft
                                      : tokens.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: active
                                        ? tokens.brandPrimary
                                        : tokens.borderDefault,
                                    width: active ? 2 : 1,
                                  ),
                                ),
                                child: Text(
                                  item.pageNumberLabel,
                                  textAlign: TextAlign.center,
                                  style: text.captionTimestamp.tabularNums
                                      .copyWith(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: active
                                        ? tokens.brandPrimary
                                        : tokens.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(growable: false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: <Widget>[
                        UniBookIcon(
                          'verified',
                          size: 15,
                          color: tokens.mint.text,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Cam kết ảnh chụp chuẩn trang thực tế',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.captionTimestamp.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          key: const ValueKey<String>(
                            'inspector_report_mismatch_button',
                          ),
                          onTap: widget.onReportMismatch,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: UniBookSpacing.minTouchTarget,
                              minHeight: UniBookSpacing.minTouchTarget,
                            ),
                            child: Center(
                              widthFactor: 1,
                              heightFactor: 1,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 6,
                                ),
                                child: Text(
                                  'Phản ánh sai lệch',
                                  style: text.captionTimestamp.copyWith(
                                    color: tokens.brandPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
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
        ),
      ),
    );
  }
}

class _InspectorPageSpread extends StatelessWidget {
  const _InspectorPageSpread({
    required this.page,
    required this.zoomLevel,
    required this.onZoomTap,
  });

  final HighlightPageDetail page;
  final double zoomLevel;
  final VoidCallback onZoomTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    // Semantic paper spread adapting cleanly across Light & Dark modes.
    final paperBg = tokens.sand.bg;
    final paperBorder = tokens.sand.accent;
    final paperInk = tokens.textPrimary;
    final paperSecondary = tokens.textSecondary;

    return Container(
      constraints: const BoxConstraints(maxWidth: 358),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: paperBg,
        borderRadius: UniBookRadius.cardBorderRadius,
        border: Border.all(color: paperBorder, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  page.chapterLabel.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.captionTimestamp.copyWith(
                    color: paperSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                page.pageNumberLabel.toUpperCase(),
                style: text.captionTimestamp.tabularNums.copyWith(
                  color: paperSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Divider(color: paperBorder, height: 14),
          if (page.imageUrl != null && page.imageUrl!.isNotEmpty) ...<Widget>[
            ClipRRect(
              borderRadius: UniBookRadius.inputBorderRadius,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: Image.network(
                  page.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            page.sectionTitle,
            style: text.cardTitle.copyWith(
              color: paperInk,
              fontSize: 13.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            page.excerptText,
            style: text.bodyRegular.tabularNums.copyWith(
              fontSize: 11.5,
              height: 17 / 11.5,
              color: paperSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: UniBookColors.peachLight.bg,
              borderRadius: BorderRadius.circular(8),
              border: Border(
                left: BorderSide(
                  color: tokens.peach.accent,
                  width: 4,
                ),
              ),
            ),
            child: Text(
              page.highlightNotePeach,
              style: text.badgeMetadata.copyWith(
                fontSize: 11,
                color: tokens.peach.text,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: paperBorder),
                ),
                child: Text(
                  page.highlightFormulaSand,
                  style: text.badgeMetadata.copyWith(
                    fontSize: 11,
                    color: tokens.sand.text,
                  ),
                ),
              ),
              Text(
                page.formulaAsideNote,
                style: text.captionTimestamp.copyWith(color: paperSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: UniBookColors.surfaceCard.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: paperBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                UniBookIcon(
                  'edit',
                  size: 15,
                  color: UniBookColors.alertLight.text,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Ghi chú viết tay của chủ sách:',
                        style: text.captionTimestamp.copyWith(
                          color: UniBookColors.alertLight.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        page.marginHandwrittenNote,
                        style: text.captionTimestamp.tabularNums.copyWith(
                          fontStyle: FontStyle.italic,
                          color: paperSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(color: paperBorder, height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  page.footerCredit,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.captionTimestamp.copyWith(
                    fontSize: 11,
                    color: paperSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onZoomTap,
                borderRadius: UniBookRadius.pillBorderRadius,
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
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: UniBookRadius.pillBorderRadius,
                        border: Border.all(color: tokens.borderDefault),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          UniBookIcon(
                            'zoom_in',
                            size: 12,
                            color: tokens.brandPrimary,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${(zoomLevel < 1.05 ? 1.5 : zoomLevel).toStringAsFixed(1)}×',
                            style: text.captionTimestamp.tabularNums.copyWith(
                              color: tokens.brandPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
