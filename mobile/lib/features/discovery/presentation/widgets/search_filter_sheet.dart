import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../../domain/discovery_repository.dart';

/// Covers `03-02` (Search & Filter Bottom Sheet with `Confirm-by-preview` live
/// count `"Áp dụng (X kết quả)"`, Reset, `springSheet` & `1:1` drag-to-dismiss).
class SearchFilterSheet extends StatefulWidget {
  /// Creates a [SearchFilterSheet].
  const SearchFilterSheet({
    super.key,
    required this.initialFilter,
    required this.campuses,
    required this.onPreviewCount,
    this.autofocusSearch = false,
  });

  /// Current active filter before opening the sheet.
  final DiscoveryFilter initialFilter;

  /// Available campus handover options.
  final List<CampusOption> campuses;

  /// Callback returning live match count (`M-DISC-02` `Confirm-by-preview`).
  final Future<int> Function(DiscoveryFilter candidate) onPreviewCount;

  /// Whether to autofocus the search input upon opening.
  final bool autofocusSearch;

  /// Opens [SearchFilterSheet] modally via [UniBookBottomSheet.show].
  static Future<DiscoveryFilter?> show(
    BuildContext context, {
    required DiscoveryFilter initialFilter,
    required List<CampusOption> campuses,
    required Future<int> Function(DiscoveryFilter candidate) onPreviewCount,
    bool autofocusSearch = false,
  }) {
    return UniBookBottomSheet.show<DiscoveryFilter>(
      context: context,
      title: 'Tìm kiếm & Bộ lọc',
      subtitle: 'Xem trước số kết quả theo bộ lọc trước khi áp dụng',
      scrollable: false,
      builder: (_) => SearchFilterSheet(
        initialFilter: initialFilter,
        campuses: campuses,
        onPreviewCount: onPreviewCount,
        autofocusSearch: autofocusSearch,
      ),
    );
  }

  @override
  State<SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends State<SearchFilterSheet> {
  late DiscoveryFilter _draft;
  late final TextEditingController _queryController;
  Timer? _previewDebounce;
  int _previewCount = 0;
  bool _isCounting = false;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialFilter;
    _queryController = TextEditingController(text: widget.initialFilter.query);
    _isCounting = true;
    Future<void>.microtask(_fetchPreviewCount);
  }

  @override
  void dispose() {
    _previewDebounce?.cancel();
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _fetchPreviewCount() async {
    final snapshot = _draft;
    final count = await widget.onPreviewCount(snapshot);
    if (!mounted) return;
    setState(() {
      _previewCount = count;
      _isCounting = false;
    });
  }

  Future<void> _refreshPreview() async {
    if (mounted) {
      setState(() {
        _isCounting = true;
      });
    }
    await _fetchPreviewCount();
  }

  void _updateDraft(DiscoveryFilter next, {bool debounce = false}) {
    setState(() {
      _draft = next;
      _isCounting = true;
    });
    _previewDebounce?.cancel();
    if (debounce) {
      _previewDebounce = Timer(
        const Duration(milliseconds: 120),
        _refreshPreview,
      );
    } else {
      _refreshPreview();
    }
  }

  void _handleReset() {
    _queryController.clear();
    _updateDraft(_draft.clearAll());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Flexible(
            fit: FlexFit.loose,
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  UniBookSearchBar(
                    key: const ValueKey<String>('filter_sheet_search_field'),
                    controller: _queryController,
                    autofocus: widget.autofocusSearch,
                    hintText: 'Tìm tên giáo trình, mã môn (VD: CO2003, MT3011)...',
                    onChanged: (q) => _updateDraft(
                      _draft.copyWith(query: q, courseCodeFilter: null),
                      debounce: true,
                    ),
                    onClear: () {
                      _queryController.clear();
                      _updateDraft(
                        _draft.copyWith(query: '', courseCodeFilter: null),
                      );
                    },
                    onSubmitted: (_) => Navigator.of(context).pop(_draft),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'HÌNH THỨC GIAO DỊCH',
                    style: text.captionTimestamp.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      UniBookFilterChip(
                        key: const ValueKey<String>('filter_mode_all'),
                        label: 'Tất cả',
                        selected: _draft.mode == ListingExchangeMode.all,
                        onTap: () => _updateDraft(
                          _draft.copyWith(mode: ListingExchangeMode.all),
                        ),
                      ),
                      UniBookFilterChip(
                        key: const ValueKey<String>('filter_mode_sell'),
                        label: 'Bán lại',
                        selected: _draft.mode == ListingExchangeMode.sell,
                        onTap: () => _updateDraft(
                          _draft.copyWith(mode: ListingExchangeMode.sell),
                        ),
                      ),
                      UniBookFilterChip(
                        key: const ValueKey<String>('filter_mode_swap'),
                        label: 'Trao đổi sách',
                        selected: _draft.mode == ListingExchangeMode.swap,
                        onTap: () => _updateDraft(
                          _draft.copyWith(mode: ListingExchangeMode.swap),
                        ),
                      ),
                      UniBookFilterChip(
                        key: const ValueKey<String>('filter_mode_freebie'),
                        label: 'Tặng 0đ',
                        selected: _draft.mode == ListingExchangeMode.freebie,
                        onTap: () => _updateDraft(
                          _draft.copyWith(mode: ListingExchangeMode.freebie),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'TÌNH TRẠNG & QUÀ TẶNG KÈM',
                    style: text.captionTimestamp.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      UniBookFilterChip(
                        key: const ValueKey<String>('filter_cond_85'),
                        label: 'Mới trên 85%',
                        leadingIconName: _draft.minCondition85 ? 'check' : null,
                        selected: _draft.minCondition85,
                        onTap: () => _updateDraft(
                          _draft.copyWith(
                            minCondition85: !_draft.minCondition85,
                          ),
                        ),
                      ),
                      UniBookFilterChip(
                        key: const ValueKey<String>('filter_has_freebie'),
                        label: 'Có đồ tặng kèm',
                        leadingIconName: _draft.hasFreebie ? 'check' : null,
                        selected: _draft.hasFreebie,
                        onTap: () => _updateDraft(
                          _draft.copyWith(hasFreebie: !_draft.hasFreebie),
                        ),
                      ),
                      UniBookFilterChip(
                        key: const ValueKey<String>('filter_low_highlight'),
                        label: 'Ít đánh dấu',
                        leadingIconName: _draft.lowHighlight ? 'check' : null,
                        selected: _draft.lowHighlight,
                        onTap: () => _updateDraft(
                          _draft.copyWith(lowHighlight: !_draft.lowHighlight),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'ĐIỂM GIAO NHẬN TẠI TRƯỜNG',
                    style: text.captionTimestamp.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...widget.campuses
                      .where((c) => !c.isNewLaunchEmpty)
                      .map((campus) {
                    final selected = _draft.campusId == campus.id;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        key: ValueKey<String>('filter_campus_${campus.id}'),
                        borderRadius: UniBookRadius.inputBorderRadius,
                        onTap: () => _updateDraft(
                          _draft.copyWith(campusId: campus.id),
                        ),
                        child: AnimatedContainer(
                          duration: UniBookMotionPolicy.shouldReduceMotion(context)
                              ? Duration.zero
                              : UniBookMotionTokens.fadeQuick,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? tokens.brandPrimarySoft
                                : Theme.of(context).colorScheme.surface,
                            borderRadius: UniBookRadius.inputBorderRadius,
                            border: Border.all(
                              color: selected
                                  ? tokens.brandPrimary
                                  : tokens.borderDefault,
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              UniBookIcon(
                                'location_on',
                                size: 18,
                                color: selected
                                    ? tokens.brandPrimary
                                    : tokens.textMuted,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  campus.fullName,
                                  style: text.bodyRegular.copyWith(
                                    fontSize: 13,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: selected
                                        ? tokens.textPrimary
                                        : tokens.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              UniBookIcon(
                                selected
                                    ? 'radio_button_checked'
                                    : 'radio_button_unchecked',
                                size: 18,
                                color: selected
                                    ? tokens.brandPrimary
                                    : tokens.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                flex: 35,
                child: UniBookButton(
                  key: const ValueKey<String>('filter_reset_button'),
                  label: 'Đặt lại',
                  variant: UniBookButtonVariant.outline,
                  onPressed: _handleReset,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 65,
                child: UniBookButton(
                  key: const ValueKey<String>('filter_apply_button'),
                  label: _isCounting
                      ? 'Đang đếm...'
                      : 'Áp dụng ($_previewCount kết quả)',
                  leadingIcon: 'filter_alt',
                  onPressed: () => Navigator.of(context).pop(_draft),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
