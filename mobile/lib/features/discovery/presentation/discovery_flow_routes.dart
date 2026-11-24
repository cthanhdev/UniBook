import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../splash/domain/session_bootstrap_repository.dart';
import '../../splash/presentation/splash_flow_routes.dart';
import '../../splash/presentation/splash_providers.dart';
import '../domain/discovery_repository.dart';
import 'discovery_providers.dart';
import 'home_explore_page.dart';
import 'next_semester_courses_settings_page.dart';
import 'next_semester_recommendations_page.dart';
import 'widgets/search_filter_sheet.dart';

/// Bottom sheet allowing campus switching (`CS1` / `CS2` / `UEH New Launch 03-06`)
/// from `UniBookTopBar.home`.
class CampusSelectorSheet extends StatelessWidget {
  /// Creates a [CampusSelectorSheet].
  const CampusSelectorSheet({
    super.key,
    required this.campuses,
    required this.selectedCampusId,
  });

  /// Available campus options.
  final List<CampusOption> campuses;

  /// Currently selected campus ID.
  final String selectedCampusId;

  /// Opens [CampusSelectorSheet] modally and returns selected campus ID.
  static Future<String?> show(
    BuildContext context, {
    required List<CampusOption> campuses,
    required String selectedCampusId,
  }) {
    return UniBookBottomSheet.show<String>(
      context: context,
      title: 'Chọn cơ sở gần bạn (2km)',
      subtitle: 'Hiển thị giáo trình đang có tại khuôn viên bạn chọn',
      builder: (_) => CampusSelectorSheet(
        campuses: campuses,
        selectedCampusId: selectedCampusId,
      ),
    );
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
        children: campuses.map((campus) {
          final selected = campus.id == selectedCampusId;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              key: ValueKey<String>('campus_sheet_option_${campus.id}'),
              borderRadius: UniBookRadius.inputBorderRadius,
              onTap: () => Navigator.of(context).pop(campus.id),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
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
                      color:
                          selected ? tokens.brandPrimary : tokens.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            campus.fullName,
                            style: text.cardTitle.copyWith(fontSize: 13.5),
                          ),
                          if (campus.isNewLaunchEmpty)
                            Text(
                              'Mô phỏng trường vừa mở cổng (03-06)',
                              style: text.captionTimestamp.copyWith(
                                color: tokens.peach.text,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    UniBookIcon(
                      selected
                          ? 'radio_button_checked'
                          : 'radio_button_unchecked',
                      size: 18,
                      color:
                          selected ? tokens.brandPrimary : tokens.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}

/// Riverpod-connected host for Tab 1 (`03-01`, `03-04`, `03-05`, `03-06`, `03-08`).
class HomeExploreHost extends ConsumerWidget {
  /// Creates a [HomeExploreHost].
  const HomeExploreHost({
    super.key,
    required this.bottomReserve,
    required this.onOpenNextSemesterTab,
    required this.onOpenProtectedAction,
  });

  /// Bottom safe-area + bottom-nav clearance.
  final double bottomReserve;

  /// Callback switching `/home` to Tab 2 (`Gợi ý kỳ tới`).
  final VoidCallback onOpenNextSemesterTab;

  /// Gate `403` handler (`02-13`) for protected actions (`Đăng sách`, `Nhắn hỏi`).
  final ValueChanged<String> onOpenProtectedAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(discoveryControllerProvider);
    final controller = ref.read(discoveryControllerProvider.notifier);
    final status = ref.watch(sessionBootstrapControllerProvider).asData?.value;
    final authState = ref.watch(authFlowControllerProvider);
    final mockEnv = ref.watch(mockEnvProvider);

    final isPendingIdCard = (status?.isIdCardPending24h ?? false) ||
        authState.idCardSubmission?.status == IdCardReviewStatus.pending24h;
    final isVerified = (status?.startupState == SessionStartupState.authenticated ||
            (status?.isVerifiedStudent ?? false)) &&
        !mockEnv.simulate403Unverified;

    Future<void> openSearchSheet() async {
      final applied = await SearchFilterSheet.show(
        context,
        initialFilter: state.filter,
        campuses: controller.campuses,
        onPreviewCount: controller.refreshPreviewCountNow,
        autofocusSearch: false,
      );
      if (applied != null) {
        await controller.applyFilter(applied);
      }
    }

    Future<void> handleFavoriteTap(ListingSummary item) async {
      final ok = await controller.toggleFavorite(item.id);
      if (!ok && context.mounted) {
        final msg = ref.read(discoveryControllerProvider).lastActionError;
        if (msg != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg)),
          );
          controller.clearLastActionError();
        }
      }
    }

    Future<void> handleSubscribeAlert() async {
      final term = state.filter.query.trim().isNotEmpty
          ? state.filter.query.trim().toUpperCase()
          : (state.filter.courseCodeFilter ?? 'MT3011');
      final ok = await controller.subscribeCourseAlert(term);
      if (!context.mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể bật thông báo khi đang ngoại tuyến.'),
          ),
        );
        return;
      }
      UniBookUndoSnackbar.show(
        context,
        message: 'Đã bật thông báo khi có sách $term',
        subtitle: 'Nhắn ngay khi khóa trên đăng',
        onUndo: () => controller.unsubscribeCourseAlert(term),
      );
    }

    void handleRemoveSingleChip(String key) {
      final f = state.filter;
      switch (key) {
        case 'query':
          controller.applyFilter(f.copyWith(query: ''));
        case 'mode':
          controller.applyFilter(f.copyWith(mode: ListingExchangeMode.all));
        case 'cond85':
          controller.applyFilter(f.copyWith(minCondition85: false));
        case 'freebie':
          controller.applyFilter(f.copyWith(hasFreebie: false));
        case 'highlight':
          controller.applyFilter(f.copyWith(lowHighlight: false));
        case 'campus':
          controller.applyFilter(f.copyWith(campusId: 'all'));
      }
    }

    return HomeExplorePage(
      filter: state.filter,
      feedResult: state.feedResult,
      favoriteIds: state.favoriteIds,
      subscribedAlerts: state.subscribedAlerts,
      isLoading: state.isLoading,
      isOffline: state.isOffline,
      isVerifiedStudent: isVerified,
      isIdCardPending24h: isPendingIdCard,
      initialScrollOffset: state.scrollOffset,
      bottomReserve: bottomReserve,
      onScrollOffsetChanged: controller.saveScrollOffset,
      onOpenSearchFilter: openSearchSheet,
      onQuickModeSelected: (mode) => controller.applyFilter(
        state.filter.copyWith(
          mode: mode,
          minCondition85:
              mode == ListingExchangeMode.all ? false : state.filter.minCondition85,
          hasFreebie:
              mode == ListingExchangeMode.all ? false : state.filter.hasFreebie,
        ),
      ),
      onToggleCondition85: () => controller.applyFilter(
        state.filter.copyWith(minCondition85: !state.filter.minCondition85),
      ),
      onToggleFreebie: () => controller.applyFilter(
        state.filter.copyWith(hasFreebie: !state.filter.hasFreebie),
      ),
      onRetryFeed: () => controller.loadExploreFeed(showSkeleton: true),
      onOpenNextSemesterTab: onOpenNextSemesterTab,
      onListingTap: (item) => context.push(AppRoutes.bookDetailFor(item.id)),
      onFavoriteTap: handleFavoriteTap,
      onSubscribeCourseAlert: handleSubscribeAlert,
      onClearAllFilters: controller.clearAllFilters,
      onRemoveSingleChip: handleRemoveSingleChip,
      onSelectSuggestedCourse: controller.searchByCourseCode,
      onPostFirstBook: () => onOpenProtectedAction('Đăng cuốn sách đầu tiên'),
      onInviteClassmates: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã sao chép liên kết mời bạn cùng trường UniBook.'),
          ),
        );
      },
      onVerifyStudentTap: () => context.push(
        isPendingIdCard ? AppRoutes.authIdCardPending : AppRoutes.authVerify,
      ),
      onOpenGate403Demo: () => onOpenProtectedAction(
        'Đăng bán hoặc Nhắn tin chốt hẹn',
      ),
    );
  }
}

/// Riverpod-connected host for Tab 2 (`03-03` & `03-07`).
class NextSemesterHost extends ConsumerWidget {
  /// Creates a [NextSemesterHost].
  const NextSemesterHost({
    super.key,
    required this.bottomReserve,
    required this.onBrowseAllBooks,
    required this.onOpenProtectedAction,
  });

  /// Bottom safe-area + bottom-nav clearance.
  final double bottomReserve;

  /// Switches back to Tab 1 (`Khám phá`).
  final VoidCallback onBrowseAllBooks;

  /// Gate `403` handler when unverified student taps `"Nhắn hỏi"`.
  final ValueChanged<String> onOpenProtectedAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(discoveryControllerProvider);

    return NextSemesterRecommendationsPage(
      selectedCourseCodes: state.settings.courseCodes,
      courseGroups: state.courseGroups,
      bottomReserve: bottomReserve,
      onOpenCourseSettings: () => context.push(AppRoutes.nextSemesterCourses),
      onBrowseAllBooks: onBrowseAllBooks,
      onListingTap: (item) => context.push(AppRoutes.bookDetailFor(item.id)),
      onAskListing: (item) => onOpenProtectedAction(
        'Nhắn hỏi sách ${item.courseCode}',
      ),
    );
  }
}

/// Riverpod-connected host for `07-07` (`/courses/next-semester`).
class NextSemesterCoursesSettingsHost extends ConsumerWidget {
  /// Creates a [NextSemesterCoursesSettingsHost].
  const NextSemesterCoursesSettingsHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(discoveryControllerProvider);
    final controller = ref.read(discoveryControllerProvider.notifier);

    Future<void> handleSave() async {
      final saved = await controller.saveNextSemesterSettings();
      if (!context.mounted) return;
      if (!saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Chưa thể đồng bộ máy chủ khi ngoại tuyến. Danh sách tạm vẫn được giữ lại.',
            ),
          ),
        );
        return;
      }
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
    }

    return NextSemesterCoursesSettingsPage(
      settings: state.settings,
      catalog: controller.courseCatalog,
      isSaving: state.isSavingSettings,
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.home);
        }
      },
      onAddCourseCode: controller.addCourseCodeLocal,
      onRemoveCourseCode: controller.removeCourseCodeLocal,
      onRestoreCourseCode: controller.restoreCourseCodeLocal,
      onToggleAutoNotify: (v) =>
          controller.setSettingsToggles(autoNotifyNewMatches: v),
      onToggleFreebieNotify: (v) =>
          controller.setSettingsToggles(notifyFreebieMatches: v),
      onSave: handleSave,
    );
  }
}

/// Cluster 4 -> Cluster 5 boundary page (`/books/:id`) allowing end-to-end
/// verification of `NAV-05` scroll & filter preservation on Back navigation.
class BookDetailPlaceholderPage extends ConsumerWidget {
  /// Creates a [BookDetailPlaceholderPage].
  const BookDetailPlaceholderPage({
    super.key,
    required this.listingId,
  });

  /// Selected textbook listing ID.
  final String listingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.uniTokens;
    final text = context.uniText;
    final items = ref.watch(discoveryControllerProvider).feedResult.items;
    final matched = items.cast<ListingSummary?>().firstWhere(
          (item) => item?.id == listingId,
          orElse: () => null,
        );

    void goBack() {
      if (context.canPop()) {
        context.pop();
        return;
      }
      context.go(AppRoutes.home);
    }

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: matched?.courseCode ?? 'Chi tiết sách',
        frosted: true,
        onBack: goBack,
      ),
      body: ListView(
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                UniBookBadge.courseCode(
                  'Lần 6 (Cụm 5) • ${matched?.courseCode ?? listingId}',
                ),
                const SizedBox(height: 12),
                Text(
                  matched?.title ?? 'Chi tiết giáo trình minh bạch ($listingId)',
                  style: text.screenTitle,
                ),
                const SizedBox(height: 8),
                Text(
                  'Chi tiết độ mới, soi trang highlight 1.5× và đồ tặng kèm thuộc Cụm 5. Nhấn Quay lại để kiểm chứng NAV-05 giữ nguyên vị trí cuộn và bộ lọc.',
                  style: text.bodyRegular.copyWith(
                    fontSize: 13.5,
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                UniBookButton(
                  key: const ValueKey<String>('book_detail_back_explore_button'),
                  label: 'Quay lại Khám phá (NAV-05)',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'arrow_back',
                  onPressed: goBack,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
