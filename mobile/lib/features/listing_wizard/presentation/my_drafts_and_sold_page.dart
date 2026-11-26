import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../domain/listing_wizard_repository.dart';

/// Covers `05-10` My Listings: Tab `Bản nháp` & `Đã bán/Đổi` (`M-LIST-04` Relist
/// 1 chạm + delete draft with `8s` Undo `RB-02`).
class MyDraftsAndSoldPage extends StatelessWidget {
  /// Creates a [MyDraftsAndSoldPage].
  const MyDraftsAndSoldPage({
    super.key,
    required this.selectedTabIndex,
    required this.draftEntries,
    required this.soldEntries,
    required this.isLoading,
    this.errorMessage,
    this.onRetry,
    required this.onBack,
    required this.onCreateNew,
    required this.onSelectTab,
    required this.onResumeDraft,
    required this.onDeleteDraft,
    required this.onRestoreDraft,
    required this.onReopenListing,
  });

  final int selectedTabIndex;
  final List<MyListingEntry> draftEntries;
  final List<MyListingEntry> soldEntries;
  final bool isLoading;
  final String? errorMessage;

  final VoidCallback? onRetry;
  final VoidCallback onBack;
  final VoidCallback onCreateNew;
  final ValueChanged<int> onSelectTab;
  final ValueChanged<ListingWizardDraft> onResumeDraft;
  final ValueChanged<MyListingEntry> onDeleteDraft;
  final void Function(MyListingEntry entry, int index) onRestoreDraft;
  final Future<bool> Function(MyListingEntry entry) onReopenListing;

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

  void _handleDeleteDraft(
    BuildContext context,
    MyListingEntry entry,
    int index,
  ) {
    onDeleteDraft(entry);
    UniBookUndoSnackbar.show(
      context,
      message: 'Đã xóa bản nháp "${entry.title}"',
      onUndo: () => onRestoreDraft(entry, index),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final visible = selectedTabIndex == 0 ? draftEntries : soldEntries;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: 'Gian hàng của tôi',
        frosted: true,
        onBack: onBack,
        trailing: UniBookSpringPressable(
          key: const ValueKey<String>('my_listings_create_new_pill'),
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
                  color: tokens.brandPrimarySoft,
                  borderRadius: UniBookRadius.pillBorderRadius,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    UniBookIcon('add_circle', size: 15, color: tokens.brandPrimary),
                    const SizedBox(width: 4),
                    Text(
                      'Đăng mới',
                      style: text.captionTimestamp.copyWith(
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
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          12,
          UniBookSpacing.gutter,
          24,
        ),
        children: <Widget>[
          UniBookSegmentedTabs.segmented(
            roundedPill: false,
            selectedIndex: selectedTabIndex,
            items: <UniBookTabItem>[
              UniBookTabItem(label: 'Bản nháp', count: draftEntries.length),
              UniBookTabItem(label: 'Đã bán/Đổi', count: soldEntries.length),
            ],
            onChanged: onSelectTab,
          ),
          const SizedBox(height: 12),
          if (errorMessage != null) ...<Widget>[
            UniBookAlertBanner.offline(
              message: errorMessage!,
              retryLabel: onRetry != null ? 'Thử lại' : 'Đóng',
              onRetry: onRetry ?? () {},
            ),
            const SizedBox(height: 10),
          ],
          if (isLoading) ...<Widget>[
            const UniBookSkeletonBox(
              height: 124,
              borderRadius: UniBookRadius.card,
            ),
            const SizedBox(height: 12),
            const UniBookSkeletonBox(
              height: 124,
              borderRadius: UniBookRadius.card,
            ),
          ] else if (visible.isEmpty)
            UniBookEmptyState(
              key: const ValueKey<String>('my_drafts_sold_empty_state'),
              iconName: selectedTabIndex == 0 ? 'inventory_2' : 'storefront',
              headline: selectedTabIndex == 0
                  ? 'Chưa có bản nháp nào'
                  : 'Chưa có giáo trình đã bán/đổi',
              body: selectedTabIndex == 0
                  ? 'Khi đang đăng dở hoặc gặp mạng yếu, bản nháp sẽ được giữ an toàn tại đây.'
                  : 'Những giáo trình đã giao thành công có thể mở bán lại chỉ với 1 chạm.',
              primaryLabel: 'Đăng sách ngay',
              onPrimaryPressed: onCreateNew,
            )
          else
            for (var i = 0; i < visible.length; i++) ...<Widget>[
              _buildEntryCard(context, visible[i], i),
              if (i + 1 < visible.length) const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  Widget _buildEntryCard(
    BuildContext context,
    MyListingEntry entry,
    int index,
  ) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final isDraft = entry.lifecycle == MyListingLifecycle.draft;
    final isReopened = entry.lifecycle == MyListingLifecycle.active;
    final priceText = entry.mode == ListingExchangeMode.freebie
        ? 'Tặng 0đ'
        : entry.mode == ListingExchangeMode.swap
            ? 'Đổi 1–1'
            : _formatVnd(entry.priceVnd);

    return UniBookStaggerEntrance(
      index: index,
      child: UniBookTextbookListCard(
        key: ValueKey<String>('my_listing_card_${entry.id}'),
        courseCode: entry.courseCode,
        title: entry.title,
        coverShortTitle: entry.title,
        coverSubtitle: entry.statusCaption,
        paletteName: entry.paletteName,
        priceLabel: priceText,
        isExchange: entry.mode == ListingExchangeMode.swap,
        conditionPercent: entry.conditionPercent,
        badges: <Widget>[
          UniBookBadge.condition(entry.conditionPercent),
          if (isDraft)
            UniBookBadge.highlight('Bản nháp')
          else if (isReopened)
            UniBookBadge.verifiedStudent('Đang mở bán')
          else
            UniBookBadge.highlight('Đã bán/Đổi'),
        ],
        footerActions: isDraft
            ? Row(
                children: <Widget>[
                  Expanded(
                    child: UniBookButton(
                      key: ValueKey<String>('resume_draft_button_${entry.id}'),
                      label: 'Tiếp tục đăng',
                      height: UniBookSpacing.minTouchTarget,
                      onPressed: entry.draftPayload == null
                          ? null
                          : () => onResumeDraft(entry.draftPayload!),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: 'Xóa bản nháp ${entry.title}',
                    child: UniBookSpringPressable(
                      key: ValueKey<String>('delete_draft_button_${entry.id}'),
                      onTap: () => _handleDeleteDraft(context, entry, index),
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
                  ),
                ],
              )
            : Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      entry.completedCountLabel ?? entry.statusCaption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.captionTimestamp.tabularNums.copyWith(
                        color: isReopened
                            ? tokens.mint.text
                            : tokens.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!isReopened)
                    UniBookSpringPressable(
                      key: ValueKey<String>('relist_button_${entry.id}'),
                      onTap: () async {
                        final ok = await onReopenListing(entry);
                        if (ok && context.mounted) {
                          UniBookUndoSnackbar.showToast(
                            context,
                            message:
                                'Đã mở bán lại "${entry.title}" lên Marketplace!',
                          );
                        }
                      },
                      child: Container(
                        height: UniBookSpacing.minTouchTarget,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: tokens.brandPrimarySoft,
                          borderRadius: UniBookRadius.inputBorderRadius,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            UniBookIcon(
                              'restore_from_trash',
                              size: 16,
                              color: tokens.brandPrimary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Mở bán lại 1 chạm',
                              style: text.badgeMetadata.copyWith(
                                color: tokens.brandPrimary,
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
