import 'package:material_ui/material_ui.dart';

import '../../../../core/core.dart';
import '../../../discovery/domain/discovery_repository.dart';
import '../../../listing_wizard/domain/listing_wizard_repository.dart';
import '../../domain/profile_storefront_repository.dart';

/// Covers `05-09` Edit Listing (`M-LIST-01`) + Hide (`Tier 1`) & Soft-Delete
/// (`Tier 2`, blocked with `RB-05` if `hasActiveDeal == true`).
class EditListingHideDeleteSheet extends StatefulWidget {
  /// Creates an [EditListingHideDeleteSheet].
  const EditListingHideDeleteSheet({
    super.key,
    required this.item,
    required this.onSaveChanges,
    required this.onToggleHidden,
    required this.onMoveToTrash,
  });

  /// Opens `05-09` using `UniBookBottomSheet.show` (`springSheet` + `1:1` drag).
  static Future<void> show(
    BuildContext context, {
    required StorefrontListingItem item,
    required Future<bool> Function({
      required int priceVnd,
      required List<PickedListingPhoto> photos,
      required List<String> highlightTags,
    }) onSaveChanges,
    required VoidCallback onToggleHidden,
    required VoidCallback onMoveToTrash,
  }) {
    return UniBookBottomSheet.show<void>(
      context: context,
      builder: (_) => EditListingHideDeleteSheet(
        item: item,
        onSaveChanges: onSaveChanges,
        onToggleHidden: onToggleHidden,
        onMoveToTrash: onMoveToTrash,
      ),
    );
  }

  final StorefrontListingItem item;
  final Future<bool> Function({
    required int priceVnd,
    required List<PickedListingPhoto> photos,
    required List<String> highlightTags,
  }) onSaveChanges;
  final VoidCallback onToggleHidden;
  final VoidCallback onMoveToTrash;

  @override
  State<EditListingHideDeleteSheet> createState() =>
      _EditListingHideDeleteSheetState();
}

class _EditListingHideDeleteSheetState
    extends State<EditListingHideDeleteSheet> {
  late final TextEditingController _priceController;
  late final TextEditingController _newTagController;
  late List<PickedListingPhoto> _photos;
  late List<String> _tags;
  bool _saving = false;
  int _photoCounter = 10;
  String? _photoError;

  @override
  void initState() {
    super.initState();
    _priceController = TextEditingController(
      text: widget.item.priceVnd > 0 ? widget.item.priceVnd.toString() : '',
    );
    _newTagController = TextEditingController();
    _photos = List<PickedListingPhoto>.from(widget.item.photos);
    _tags = List<String>.from(widget.item.highlightTags);
  }

  @override
  void dispose() {
    _priceController.dispose();
    _newTagController.dispose();
    super.dispose();
  }

  void _handleSave() {
    if (_saving) return;
    final digits = _priceController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final parsed = int.tryParse(digits) ?? widget.item.priceVnd;
    setState(() => _saving = true);
    Future<void>.microtask(() async {
      final ok = await widget.onSaveChanges(
        priceVnd: parsed,
        photos: _photos,
        highlightTags: _tags,
      );
      if (!mounted) return;
      setState(() => _saving = false);
      if (ok) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return Material(
      type: MaterialType.transparency,
      child: SingleChildScrollView(
        key: const ValueKey<String>('edit_listing_sheet_scroll'),
        padding: const EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          4,
          UniBookSpacing.gutter,
          16,
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Chỉnh sửa tin đăng',
                  style: text.screenTitle,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.item.isHidden ? tokens.sand.bg : tokens.mint.bg,
                  borderRadius: UniBookRadius.pillBorderRadius,
                ),
                child: Text(
                  widget.item.isHidden ? 'Đang tạm ẩn' : 'Đang mở bán',
                  style: text.captionTimestamp.copyWith(
                    color: widget.item.isHidden
                        ? tokens.sand.text
                        : tokens.mint.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: tokens.surfaceSubtle,
              borderRadius: UniBookRadius.inputBorderRadius,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${widget.item.courseCode} • ${widget.item.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.cardTitle,
                  ),
                ),
                const SizedBox(width: 8),
                UniBookBadge.condition(widget.item.conditionPercent),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Flexible(
                child: Text(
                  'Hình ảnh sách (${_photos.length}/4)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.badgeMetadata.tabularNums,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Nhấn × để gỡ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.captionTimestamp.copyWith(color: tokens.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final p in _photos)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.brandPrimarySoft,
                    borderRadius: UniBookRadius.inputBorderRadius,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        p.label,
                        style: text.captionTimestamp.copyWith(
                          color: tokens.brandPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Semantics(
                        button: true,
                        label: 'Xóa ${p.label}',
                        child: Tooltip(
                          message: 'Xóa ảnh ${p.label}',
                          child: InkWell(
                            key: ValueKey<String>('edit_remove_photo_${p.id}'),
                            borderRadius: UniBookRadius.pillBorderRadius,
                            onTap: () {
                              if (_photos.length > 1) {
                                setState(() {
                                  _photos = _photos
                                      .where((item) => item.id != p.id)
                                      .toList(growable: false);
                                  _photoError = null;
                                });
                              } else {
                                setState(() {
                                  _photoError =
                                      'Tin đăng cần giữ tối thiểu 1 ảnh bìa hoặc ảnh highlight.';
                                });
                              }
                            },
                            child: SizedBox(
                              width: UniBookSpacing.minTouchTarget,
                              height: UniBookSpacing.minTouchTarget,
                              child: Center(
                                child: UniBookIcon(
                                  'close',
                                  size: 16,
                                  color: tokens.brandPrimary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_photos.length < 4)
                InkWell(
                  key: const ValueKey<String>('edit_add_photo_button'),
                  borderRadius: UniBookRadius.inputBorderRadius,
                  onTap: () {
                    final idx = _photoCounter++;
                    setState(() {
                      _photos = <PickedListingPhoto>[
                        ..._photos,
                        PickedListingPhoto(
                          id: 'ph-edit-$idx',
                          label: 'Highlight #$idx',
                          isCover: false,
                          sizeKb: 175,
                        ),
                      ];
                      _photoError = null;
                    });
                  },
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: UniBookSpacing.minTouchTarget,
                      minHeight: UniBookSpacing.minTouchTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surfaceSubtle,
                      borderRadius: UniBookRadius.inputBorderRadius,
                      border: Border.all(color: tokens.borderDefault),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        UniBookIcon(
                          'photo_camera',
                          size: 15,
                          color: tokens.brandPrimary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Thêm ảnh',
                          style: text.captionTimestamp.copyWith(
                            color: tokens.brandPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Trang đã đánh dấu', style: text.badgeMetadata),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _tags.map((tag) {
              return UniBookFilterChip(
                label: '$tag ×',
                selected: true,
                onTap: () {
                  setState(() {
                    _tags = _tags.where((e) => e != tag).toList(growable: false);
                  });
                },
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Expanded(
                child: UniBookTextField(
                  key: const ValueKey<String>('edit_add_highlight_input'),
                  label: 'Thêm trang ghi chú',
                  controller: _newTagController,
                  hintText: 'VD: Chương 5 (Tr. 142)',
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 22),
                child: UniBookButton(
                  key: const ValueKey<String>('edit_add_highlight_button'),
                  label: '+ Thêm',
                  expanded: false,
                  variant: UniBookButtonVariant.secondary,
                  onPressed: () {
                    final v = _newTagController.text.trim();
                    if (v.isNotEmpty && !_tags.contains(v)) {
                      setState(() {
                        _tags = <String>[..._tags, v];
                        _newTagController.clear();
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          if (_photoError != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _photoError!,
              style: text.captionTimestamp.copyWith(color: tokens.alert.text),
            ),
          ],
          const SizedBox(height: 12),
          if (widget.item.mode == ListingExchangeMode.freebie)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: tokens.mint.bg,
                borderRadius: UniBookRadius.inputBorderRadius,
              ),
              child: Text(
                'Chế độ Tặng 0đ — không nhập giá bán cho tin đăng này.',
                style: text.badgeMetadata.copyWith(color: tokens.mint.text),
              ),
            )
          else
            UniBookTextField(
              key: const ValueKey<String>('edit_price_input'),
              label: widget.item.mode == ListingExchangeMode.swap
                  ? 'Bù trừ dự kiến tối đa (VNĐ)'
                  : 'Giá bán mong muốn (VNĐ)',
              controller: _priceController,
              keyboardType: TextInputType.number,
              helperText: 'Gợi ý giá sinh viên trong trường: 35.000đ – 55.000đ',
            ),
          const SizedBox(height: 14),
          UniBookButton(
            key: const ValueKey<String>('edit_save_changes_button'),
            label: _saving ? 'Đang lưu...' : 'Lưu cập nhật tin đăng',
            onPressed: _saving ? null : _handleSave,
          ),
          const SizedBox(height: 16),
          Divider(height: 1, color: tokens.borderSubtle),
          const SizedBox(height: 12),
          Text(
            'Quản lý hiển thị tin đăng',
            style: text.cardTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          // Option 1: Hide / Unhide (`Tier 1` + Undo 8s).
          InkWell(
            key: const ValueKey<String>('edit_toggle_hide_button'),
            onTap: () {
              Navigator.of(context).pop();
              widget.onToggleHidden();
            },
            borderRadius: UniBookRadius.inputBorderRadius,
            child: Container(
              constraints: const BoxConstraints(minHeight: 50),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: tokens.surfaceSubtle,
                borderRadius: UniBookRadius.inputBorderRadius,
              ),
              child: Row(
                children: <Widget>[
                  UniBookIcon(
                    widget.item.isHidden ? 'visibility' : 'visibility_off',
                    size: 20,
                    color: tokens.brandPrimary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          widget.item.isHidden
                              ? 'Hiển thị lại tin đăng'
                              : 'Tạm ẩn tin đăng',
                          style: text.cardTitle,
                        ),
                        Text(
                          'Giữ nguyên ảnh & ghi chú, ẩn khỏi trang Khám phá',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.captionTimestamp.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Option 2: Move to 30d Trash (`Tier 2`, RB-05 blocks if active deal).
          InkWell(
            key: const ValueKey<String>('edit_move_to_trash_button'),
            onTap: () {
              Navigator.of(context).pop();
              widget.onMoveToTrash();
            },
            borderRadius: UniBookRadius.inputBorderRadius,
            child: Container(
              constraints: const BoxConstraints(minHeight: 50),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: tokens.alert.bg,
                borderRadius: UniBookRadius.inputBorderRadius,
                border: Border.all(color: tokens.alert.accent),
              ),
              child: Row(
                children: <Widget>[
                  UniBookIcon(
                    'delete_forever',
                    size: 20,
                    color: tokens.alert.accent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          widget.item.hasActiveDeal
                              ? 'Không thể xóa (Đang có lịch hẹn active)'
                              : 'Chuyển vào Thùng rác (30 ngày)',
                          style: text.cardTitle.copyWith(
                            color: tokens.alert.text,
                          ),
                        ),
                        Text(
                          widget.item.hasActiveDeal
                              ? 'Hủy lịch hẹn Campus Meetup/COD trước khi xóa (RB-05)'
                              : 'Có thể khôi phục trong 30 ngày hoặc Undo 8s (RB-03)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.captionTimestamp.copyWith(
                            color: tokens.alert.text,
                          ),
                        ),
                      ],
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
