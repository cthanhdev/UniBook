import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../../listing_wizard/domain/listing_wizard_repository.dart';
import '../domain/profile_storefront_repository.dart';
import 'widgets/edit_listing_hide_delete_sheet.dart';

/// Covers `07-02` Active Storefront, `05-10` Drafts & Sold, `05-09` Edit/Hide/Delete
/// Sheet, and `05-11` Trash (`30 ngày` + Tier 2 Restore + Tier 3 Purge confirm).
class MyStorefrontPage extends StatelessWidget {
  /// Creates a [MyStorefrontPage].
  const MyStorefrontPage({
    super.key,
    required this.selectedTab,
    required this.allItems,
    required this.isLoading,
    this.errorMessage,
    this.conflictBannerMessage,
    this.onRetry,
    required this.onBack,
    required this.onCreateNew,
    required this.onSelectTab,
    required this.onDismissConflictBanner,
    required this.onSaveEdit,
    required this.onToggleHidden,
    required this.onMarkSold,
    required this.onSoftDelete,
    required this.onRestoreFromTrash,
    required this.onPermanentDelete,
    required this.onResumeDraft,
    required this.onDeleteDraft,
    required this.onRestoreDraft,
  });

  final StorefrontTab selectedTab;
  final List<StorefrontListingItem> allItems;
  final bool isLoading;
  final String? errorMessage;
  final String? conflictBannerMessage;

  final VoidCallback? onRetry;
  final VoidCallback onBack;
  final VoidCallback onCreateNew;
  final ValueChanged<StorefrontTab> onSelectTab;
  final VoidCallback onDismissConflictBanner;

  final Future<bool> Function({
    required String listingId,
    required int priceVnd,
    required List<PickedListingPhoto> photos,
    required List<String> highlightTags,
  }) onSaveEdit;
  final Future<bool> Function({required String listingId, required bool hidden})
      onToggleHidden;
  final Future<bool> Function({required String listingId, required bool sold})
      onMarkSold;
  final Future<StorefrontListingItem?> Function(String listingId) onSoftDelete;
  final Future<bool> Function(String listingId) onRestoreFromTrash;
  final Future<String?> Function({
    required String listingId,
    required String confirmCourseCode,
  }) onPermanentDelete;

  final ValueChanged<ListingWizardDraft> onResumeDraft;
  final ValueChanged<StorefrontListingItem> onDeleteDraft;
  final ValueChanged<StorefrontListingItem> onRestoreDraft;

  String _formatVnd(int vnd) {
    final digits = vnd.toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final rem = digits.length - i;
      buf.write(digits[i]);
      if (rem > 1 && rem % 3 == 1) {
        buf.write('.');
      }
    }
    buf.write('đ');
    return buf.toString();
  }

  Future<void> _performToggleHidden(
    BuildContext context,
    StorefrontListingItem item,
  ) async {
    final nextHidden = !item.isHidden;
    final ok = await onToggleHidden(listingId: item.id, hidden: nextHidden);
    if (!ok || !context.mounted) return;
    UniBookUndoSnackbar.show(
      context,
      message: nextHidden
          ? 'Đã tạm ẩn "${item.title}".'
          : 'Đã hiển thị lại "${item.title}".',
      onUndo: () => onToggleHidden(listingId: item.id, hidden: !nextHidden),
    );
  }

  Future<void> _performMarkSold(
    BuildContext context,
    StorefrontListingItem item,
  ) async {
    final ok = await onMarkSold(listingId: item.id, sold: true);
    if (!ok || !context.mounted) return;
    UniBookUndoSnackbar.show(
      context,
      message: 'Đã chuyển "${item.title}" sang Đã bán/Đổi.',
      onUndo: () => onMarkSold(listingId: item.id, sold: false),
    );
  }

  Future<void> _performSoftDelete(
    BuildContext context,
    StorefrontListingItem item,
  ) async {
    final trashed = await onSoftDelete(item.id);
    if (trashed == null || !context.mounted) return;
    UniBookUndoSnackbar.show(
      context,
      message:
          'Đã chuyển "${item.courseCode}" vào Thùng rác (khôi phục trong 30 ngày).',
      onUndo: () => onRestoreFromTrash(item.id),
    );
  }

  void _openEditSheet(BuildContext context, StorefrontListingItem item) {
    EditListingHideDeleteSheet.show(
      context,
      item: item,
      onSaveChanges: ({
        required priceVnd,
        required photos,
        required highlightTags,
      }) =>
          onSaveEdit(
        listingId: item.id,
        priceVnd: priceVnd,
        photos: photos,
        highlightTags: highlightTags,
      ),
      onToggleHidden: () {
        _performToggleHidden(context, item);
      },
      onMoveToTrash: () {
        _performSoftDelete(context, item);
      },
    );
  }

  void _openPermanentDeleteDialog(
    BuildContext context,
    StorefrontListingItem item,
  ) {
    UniBookBottomSheet.show<void>(
      context: context,
      title: 'Xóa vĩnh viễn tin ${item.courseCode}?',
      builder: (_) => _Tier3PermanentDeleteDialog(
        item: item,
        onConfirm: (code) => onPermanentDelete(
          listingId: item.id,
          confirmCourseCode: code,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    final activeList = allItems
        .where((e) => e.tab == StorefrontTab.active)
        .toList(growable: false);
    final draftList = allItems
        .where((e) => e.tab == StorefrontTab.draft)
        .toList(growable: false);
    final soldList = allItems
        .where((e) => e.tab == StorefrontTab.sold)
        .toList(growable: false);
    final trashList = allItems
        .where((e) => e.tab == StorefrontTab.trash)
        .toList(growable: false);

    final visible = switch (selectedTab) {
      StorefrontTab.active => activeList,
      StorefrontTab.draft => draftList,
      StorefrontTab.sold => soldList,
      StorefrontTab.trash => trashList,
    };

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: 'Gian hàng của tôi',
        frosted: true,
        onBack: onBack,
        trailing: UniBookSpringPressable(
          key: const ValueKey<String>('storefront_create_new_pill'),
          onTap: onCreateNew,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: UniBookSpacing.minTouchTarget,
              minHeight: UniBookSpacing.minTouchTarget,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: tokens.brandCta,
                  borderRadius: UniBookRadius.pillBorderRadius,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const UniBookIcon(
                      'add',
                      size: 15,
                      color: UniBookColors.surfaceCard,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Đăng mới',
                      style: text.captionTimestamp.copyWith(
                        color: UniBookColors.surfaceCard,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          10,
          UniBookSpacing.gutter,
          28,
        ),
        children: <Widget>[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                UniBookFilterChip(
                  key: const ValueKey<String>('storefront_tab_active'),
                  label: 'Đang mở bán',
                  count: activeList.length,
                  selected: selectedTab == StorefrontTab.active,
                  onTap: () => onSelectTab(StorefrontTab.active),
                ),
                const SizedBox(width: 8),
                UniBookFilterChip(
                  key: const ValueKey<String>('storefront_tab_draft'),
                  label: 'Bản nháp',
                  count: draftList.length,
                  selected: selectedTab == StorefrontTab.draft,
                  onTap: () => onSelectTab(StorefrontTab.draft),
                ),
                const SizedBox(width: 8),
                UniBookFilterChip(
                  key: const ValueKey<String>('storefront_tab_sold'),
                  label: 'Đã bán / Đổi',
                  count: soldList.length,
                  selected: selectedTab == StorefrontTab.sold,
                  onTap: () => onSelectTab(StorefrontTab.sold),
                ),
                const SizedBox(width: 8),
                UniBookFilterChip(
                  key: const ValueKey<String>('storefront_tab_trash'),
                  label: 'Thùng rác',
                  count: trashList.length,
                  selected: selectedTab == StorefrontTab.trash,
                  onTap: () => onSelectTab(StorefrontTab.trash),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (conflictBannerMessage != null) ...<Widget>[
            UniBookAlertBanner.antiScamLevel3(
              key: const ValueKey<String>('storefront_conflict_409_banner'),
              title: 'Không thể xóa tin đang có giao dịch active',
              message: conflictBannerMessage!,
              iconName: 'warning',
              primaryAction: UniBookBannerAction(
                label: 'Đã hiểu',
                onPressed: onDismissConflictBanner,
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (selectedTab == StorefrontTab.trash) ...<Widget>[
            Container(
              key: const ValueKey<String>('trash_30d_retention_banner'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tokens.sand.bg,
                borderRadius: UniBookRadius.inputBorderRadius,
                border: Border.all(color: tokens.sand.accent),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  UniBookIcon('delete_sweep', size: 20, color: tokens.sand.text),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Tin trong thùng rác được lưu giữ 30 ngày để bạn khôi phục bất cứ lúc nào trước khi tự động xóa vĩnh viễn.',
                      style: text.captionTimestamp.tabularNums.copyWith(
                        color: tokens.sand.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (errorMessage != null) ...<Widget>[
            UniBookAlertBanner.offline(
              message: errorMessage!,
              retryLabel: onRetry != null ? 'Thử lại' : 'Đóng',
              onRetry: onRetry ?? () {},
            ),
            const SizedBox(height: 12),
          ],
          if (isLoading) ...<Widget>[
            const UniBookSkeletonBox(
              height: 128,
              borderRadius: UniBookRadius.card,
            ),
            const SizedBox(height: 12),
            const UniBookSkeletonBox(
              height: 128,
              borderRadius: UniBookRadius.card,
            ),
          ] else if (visible.isEmpty)
            UniBookEmptyState(
              key: const ValueKey<String>('storefront_empty_state'),
              iconName: selectedTab == StorefrontTab.trash
                  ? 'delete_sweep'
                  : 'inventory_2',
              headline: selectedTab == StorefrontTab.trash
                  ? 'Thùng rác đang trống'
                  : 'Chưa có giáo trình nào ở mục này',
              body: selectedTab == StorefrontTab.trash
                  ? 'Các tin đã chuyển vào thùng rác sẽ xuất hiện tại đây trong 30 ngày.'
                  : 'Đăng giáo trình cũ chỉ trong 2 bước để kết nối nhanh với sinh viên cùng trường.',
              primaryLabel: 'Đăng sách ngay',
              onPrimaryPressed: onCreateNew,
            )
          else
            for (var i = 0; i < visible.length; i++) ...<Widget>[
              _buildCard(context, tokens, text, visible[i], i),
              if (i + 1 < visible.length) const SizedBox(height: 12),
            ],
          if (selectedTab == StorefrontTab.trash &&
              visible.isNotEmpty) ...<Widget>[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: UniBookRadius.inputBorderRadius,
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  UniBookIcon(
                    'lock_reset',
                    size: 18,
                    color: tokens.alert.accent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Bảo vệ chống xóa nhầm (Tier 3): Khi bấm "Xóa vĩnh viễn", hệ thống yêu cầu nhập chính xác mã môn học để xác nhận.',
                      style: text.captionTimestamp.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    StorefrontListingItem item,
    int index,
  ) {
    final priceText = item.mode == ListingExchangeMode.freebie
        ? 'Tặng 0đ'
        : item.mode == ListingExchangeMode.swap
            ? 'Trao đổi 1–1'
            : _formatVnd(item.priceVnd);

    return UniBookStaggerEntrance(
      index: index,
      child: Opacity(
        opacity: item.isHidden ? 0.65 : 1.0,
        child: UniBookTextbookListCard(
          key: ValueKey<String>('storefront_card_${item.id}'),
          courseCode: item.courseCode,
          title: item.title,
          coverShortTitle: item.title,
          coverSubtitle: item.statusCaption,
          paletteName: item.paletteName,
          priceLabel: priceText,
          isExchange: item.mode == ListingExchangeMode.swap,
          conditionPercent: item.conditionPercent,
          badges: <Widget>[
            UniBookBadge.condition(item.conditionPercent),
            if (item.freebieSummary != null)
              UniBookBadge.freebie(item.freebieSummary!),
            if (item.isHidden) UniBookBadge.highlight('Đang tạm ẩn'),
            if (item.hasActiveDeal) UniBookBadge.verifiedStudent('Đang hẹn giao'),
            if (item.tab == StorefrontTab.trash)
              UniBookBadge.highlight(
                'Còn ${item.daysRemainingInTrash} ngày',
              ),
          ],
          footerActions: _buildFooterActions(context, tokens, text, item),
        ),
      ),
    );
  }

  Widget _buildFooterActions(
    BuildContext context,
    UniBookSemanticTokens tokens,
    UniBookTypography text,
    StorefrontListingItem item,
  ) {
    switch (item.tab) {
      case StorefrontTab.active:
        return Row(
          children: <Widget>[
            Expanded(
              child: UniBookButton(
                key: ValueKey<String>('storefront_mark_sold_${item.id}'),
                label: item.mode == ListingExchangeMode.swap
                    ? 'Đánh dấu đã đổi'
                    : 'Đánh dấu đã bán',
                leadingIcon: item.mode == ListingExchangeMode.swap
                    ? 'sync_alt'
                    : 'check_circle',
                variant: UniBookButtonVariant.secondary,
                height: UniBookSpacing.minTouchTarget,
                onPressed: () {
                  _performMarkSold(context, item);
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: UniBookButton(
                key: ValueKey<String>('storefront_edit_${item.id}'),
                label: 'Chỉnh sửa',
                leadingIcon: 'edit',
                variant: UniBookButtonVariant.outline,
                height: UniBookSpacing.minTouchTarget,
                onPressed: () {
                  _openEditSheet(context, item);
                },
              ),
            ),
          ],
        );
      case StorefrontTab.draft:
        return Row(
          children: <Widget>[
            Expanded(
              child: UniBookButton(
                key: ValueKey<String>('resume_draft_button_${item.id}'),
                label: 'Tiếp tục đăng',
                height: UniBookSpacing.minTouchTarget,
                onPressed: item.draftPayload == null
                    ? null
                    : () => onResumeDraft(item.draftPayload!),
              ),
            ),
            const SizedBox(width: 8),
            UniBookSpringPressable(
              key: ValueKey<String>('delete_draft_button_${item.id}'),
              onTap: () {
                onDeleteDraft(item);
                UniBookUndoSnackbar.show(
                  context,
                  message: 'Đã xóa bản nháp "${item.title}"',
                  onUndo: () => onRestoreDraft(item),
                );
              },
              child: Container(
                width: UniBookSpacing.minTouchTarget,
                height: UniBookSpacing.minTouchTarget,
                decoration: BoxDecoration(
                  color: tokens.alert.bg,
                  borderRadius: UniBookRadius.inputBorderRadius,
                ),
                alignment: Alignment.center,
                child: UniBookIcon(
                  'delete_outline',
                  size: 20,
                  color: tokens.alert.accent,
                ),
              ),
            ),
          ],
        );
      case StorefrontTab.sold:
        return Row(
          children: <Widget>[
            Expanded(
              child: Text(
                item.completedRatingLabel ?? item.statusCaption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.captionTimestamp.tabularNums.copyWith(
                  color: tokens.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            UniBookSpringPressable(
              key: ValueKey<String>('relist_button_${item.id}'),
              onTap: () async {
                final ok = await onMarkSold(listingId: item.id, sold: false);
                if (!ok || !context.mounted) return;
                UniBookUndoSnackbar.show(
                  context,
                  message: 'Đã mở bán lại "${item.title}"',
                  onUndo: () => onMarkSold(listingId: item.id, sold: true),
                );
              },
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: UniBookSpacing.minTouchTarget,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: tokens.brandPrimarySoft,
                  borderRadius: UniBookRadius.inputBorderRadius,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    UniBookIcon(
                      'storefront',
                      size: 16,
                      color: tokens.brandPrimary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Mở bán lại 1 chạm',
                      style: text.captionTimestamp.copyWith(
                        color: tokens.brandPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      case StorefrontTab.trash:
        return Row(
          children: <Widget>[
            Expanded(
              child: UniBookButton(
                key: ValueKey<String>('trash_restore_button_${item.id}'),
                label: 'Khôi phục tin',
                leadingIcon: 'restore_from_trash',
                variant: UniBookButtonVariant.secondary,
                height: UniBookSpacing.minTouchTarget,
                onPressed: () async {
                  final ok = await onRestoreFromTrash(item.id);
                  if (!ok || !context.mounted) return;
                  UniBookUndoSnackbar.show(
                    context,
                    message: 'Đã khôi phục "${item.courseCode}" về Gian hàng',
                    onUndo: () => onSoftDelete(item.id),
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: UniBookButton(
                key: ValueKey<String>('trash_permanent_delete_${item.id}'),
                label: 'Xóa vĩnh viễn',
                leadingIcon: 'delete_forever',
                variant: UniBookButtonVariant.destructive,
                height: UniBookSpacing.minTouchTarget,
                onPressed: () {
                  _openPermanentDeleteDialog(context, item);
                },
              ),
            ),
          ],
        );
    }
  }
}

class _Tier3PermanentDeleteDialog extends StatefulWidget {
  const _Tier3PermanentDeleteDialog({
    required this.item,
    required this.onConfirm,
  });

  final StorefrontListingItem item;
  final Future<String?> Function(String confirmCode) onConfirm;

  @override
  State<_Tier3PermanentDeleteDialog> createState() =>
      _Tier3PermanentDeleteDialogState();
}

class _Tier3PermanentDeleteDialogState
    extends State<_Tier3PermanentDeleteDialog> {
  final TextEditingController _codeController = TextEditingController();
  String? _errorText;
  int _shakeEpoch = 0;
  bool _submitting = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _handleConfirm() {
    if (_submitting) return;
    setState(() => _submitting = true);
    Future<void>.microtask(() async {
      final err = await widget.onConfirm(_codeController.text);
      if (!mounted) return;
      if (err == null) {
        Navigator.of(context).pop();
      } else {
        setState(() {
          _submitting = false;
          _errorText = err;
          _shakeEpoch++;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          4,
          UniBookSpacing.gutter,
          16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Hành động này không thể hoàn tác. Toàn bộ ảnh và thông tin "${widget.item.title}" sẽ bị xóa vĩnh viễn. Nhập mã môn "${widget.item.courseCode}" để xác nhận.',
              style: text.bodyRegular.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: 12),
            UniBookErrorShake(
              triggerCount: _shakeEpoch,
              child: UniBookTextField(
                key: const ValueKey<String>('permanent_delete_code_input'),
                label: 'Mã môn xác nhận',
                isRequired: true,
                controller: _codeController,
                hintText: widget.item.courseCode,
                errorText: _errorText,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                Expanded(
                  child: UniBookButton(
                    key: const ValueKey<String>(
                      'permanent_delete_cancel_button',
                    ),
                    label: 'Hủy',
                    variant: UniBookButtonVariant.outline,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: UniBookButton(
                    key: const ValueKey<String>(
                      'permanent_delete_confirm_button',
                    ),
                    label: 'Xóa vĩnh viễn',
                    variant: UniBookButtonVariant.destructive,
                    onPressed: _submitting ? null : _handleConfirm,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
