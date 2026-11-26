import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/widgets/unverified_action_gate_sheet.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../../discovery/presentation/discovery_providers.dart';
import '../../safe_chat/presentation/safe_chat_flow_routes.dart';
import '../../safe_chat/presentation/safe_chat_providers.dart';
import '../../splash/domain/session_bootstrap_repository.dart';
import '../../splash/presentation/splash_flow_routes.dart';
import '../../splash/presentation/splash_providers.dart';
import '../domain/book_detail_repository.dart';
import 'book_detail_page.dart';
import 'book_detail_providers.dart';
import 'highlight_page_inspector_page.dart';
import 'saved_favorites_page.dart';

Future<bool> _ensureVerifiedOrShowGate403({
  required BuildContext context,
  required WidgetRef ref,
  required String actionDescription,
}) async {
  final status = ref.read(sessionBootstrapControllerProvider).asData?.value;
  final authState = ref.read(authFlowControllerProvider);
  final mockEnv = ref.read(mockEnvProvider);

  final isVerified =
      (status?.startupState == SessionStartupState.authenticated ||
              (status?.isVerifiedStudent ?? false)) &&
          !mockEnv.simulate403Unverified;
  if (isVerified) return true;

  final isPendingIdCard = (status?.isIdCardPending24h ?? false) ||
      authState.idCardSubmission?.status == IdCardReviewStatus.pending24h;

  final target = await UnverifiedActionGateSheet.show(
    context,
    capabilities: StudentCapabilities(
      isVerified: false,
      idCardStatus: isPendingIdCard
          ? IdCardReviewStatus.pending24h
          : IdCardReviewStatus.none,
      pendingSubmission: authState.idCardSubmission,
    ),
    actionLabel: actionDescription,
  );
  if (!context.mounted || target == null) return false;
  switch (target) {
    case UnverifiedGateAction.verifyEduEmail:
      context.push(AppRoutes.authVerify);
    case UnverifiedGateAction.openIdCardFlow:
      context.push(
        isPendingIdCard
            ? AppRoutes.authIdCardPending
            : AppRoutes.authIdCard,
      );
    case UnverifiedGateAction.saveDraftFirst:
      ref.read(authFlowControllerProvider.notifier).saveDraftBeforeGate403();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã lưu quan tâm vào bản nháp (Draft Mode).'),
        ),
      );
    case UnverifiedGateAction.dismissed:
      break;
  }
  return false;
}

/// Host connecting `/books/:id` (`04-01`, `04-04`..`04-07`) to Riverpod, Gate `403`,
/// `NAV-05` back-navigation retention, and `04-02` Highlight Inspector.
class BookDetailHost extends ConsumerWidget {
  /// Creates a [BookDetailHost].
  const BookDetailHost({
    super.key,
    required this.listingId,
  });

  /// Selected textbook listing ID.
  final String listingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bookDetailControllerProvider(listingId));
    final controller =
        ref.read(bookDetailControllerProvider(listingId).notifier);
    // Keep status providers watched so UI stays reactive if auth toggles.
    ref.watch(sessionBootstrapControllerProvider);
    ref.watch(mockEnvProvider);

    void showMessage(String message) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }

    if (state.lastActionFeedback != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final feedback =
            ref.read(bookDetailControllerProvider(listingId)).lastActionFeedback;
        if (feedback != null) {
          showMessage(feedback);
          controller.clearFeedback();
        }
      });
    }

    Future<void> handleProtectedChat() async {
      final allowed = await _ensureVerifiedOrShowGate403(
        context: context,
        ref: ref,
        actionDescription: 'Nhắn hỏi người bán hoặc đề xuất đổi 1–1',
      );
      if (!allowed || !context.mounted) return;

      final detail = state.detail;
      final inboxThreads = ref.read(inboxControllerProvider).threads;
      final matchedThread = inboxThreads.where(
        (t) =>
            t.listingId == listingId ||
            (detail != null && t.courseCode == detail.courseCode),
      );
      final resolvedThreadId = matchedThread.isNotEmpty
          ? matchedThread.first.threadId
          : (detail?.mode == ListingExchangeMode.swap
              ? 'th-mt2013-02'
              : 'th-co2003-01');

      if (detail?.mode == ListingExchangeMode.swap) {
        await openProposeSwapSheetForThread(
          context,
          ref,
          threadId: resolvedThreadId,
          targetCourseCode: detail!.courseCode,
          targetTitle: detail.title,
          targetConditionPercent: detail.conditionPercent,
          peerDisplayName: detail.seller?.displayName ?? 'Nguyễn Thị Mai',
          peerRating: detail.seller?.rating ?? 4.9,
          navigateToThreadAfterSubmit: true,
        );
        return;
      }
      context.push(AppRoutes.chatThreadFor(resolvedThreadId));
    }

    void goBack() {
      if (context.canPop()) {
        context.pop();
        return;
      }
      context.go(AppRoutes.home);
    }

    return BookDetailPage(
      listingId: listingId,
      isLoading: state.isLoading,
      isOffline: state.isOffline,
      isNotFound404: state.isNotFound404,
      detail: state.detail,
      alternatives: state.alternatives,
      errorMessage: state.errorMessage,
      onBack: goBack,
      onGoHome: () => context.go(AppRoutes.home),
      onRetryLoad: () => controller.load(),
      onRetrySellerSection: controller.retrySellerSectionOnly,
      onToggleFavorite: controller.toggleFavorite,
      onOpenHighlightInspector: (pageIdx) {
        final detail = state.detail;
        if (detail == null) return;
        context.push(
          AppRoutes.bookHighlightFor(detail.id, pageIndex: pageIdx),
          extra: detail,
        );
      },
      onPrimaryChatTap: () {
        handleProtectedChat();
      },
      onAlternativeTap: (alt) {
        context.push(AppRoutes.bookDetailFor(alt.id));
      },
      onSearchSameCourse: (code) {
        ref.read(discoveryControllerProvider.notifier).searchByCourseCode(code);
        context.go(AppRoutes.home);
      },
      onReportIssue: () => context.push(AppRoutes.reportListingFor(listingId)),
      onShareTap: () => showMessage(
        'Đã sao chép liên kết giáo trình $listingId.',
      ),
      onSellerTap: state.detail?.seller == null
          ? null
          : () => context.push(
                AppRoutes.sellerProfileFor(state.detail!.seller!.sellerId),
              ),
    );
  }
}

/// Host connecting `/books/:id/highlight` (`04-02`) with Hero transition and
/// fallback fetch if deep-linked without route [extra].
class HighlightInspectorHost extends ConsumerWidget {
  /// Creates a [HighlightInspectorHost].
  const HighlightInspectorHost({
    super.key,
    required this.listingId,
    this.initialPageIndex = 0,
    this.preloadedDetail,
  });

  /// Active listing ID.
  final String listingId;

  /// Initial inspected page tab index.
  final int initialPageIndex;

  /// Optional preloaded [BookDetailData] passed via GoRouter `extra`.
  final BookDetailData? preloadedDetail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bookDetailControllerProvider(listingId));
    final detail = preloadedDetail ?? state.detail;

    if (detail == null) {
      return const Scaffold(
        backgroundColor: UniBookColors.highlightInspectorCanvas,
        body: Center(
          child: UniBookSkeletonBox(
            width: 280,
            height: 360,
            borderRadius: UniBookRadius.card,
          ),
        ),
      );
    }

    return HighlightPageInspectorPage(
      detail: detail,
      initialPageIndex: initialPageIndex,
      onClose: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.bookDetailFor(listingId));
        }
      },
      onReportMismatch: () => context.push(AppRoutes.reportListingFor(listingId)),
    );
  }
}

/// Host connecting `/favorites` (`04-03`) to [FavoritesListController] & Gate `403`.
class SavedFavoritesHost extends ConsumerWidget {
  /// Creates a [SavedFavoritesHost].
  const SavedFavoritesHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(favoritesListControllerProvider);
    final controller = ref.read(favoritesListControllerProvider.notifier);

    Future<void> handleChatTap(FavoriteListingItem item) async {
      final allowed = await _ensureVerifiedOrShowGate403(
        context: context,
        ref: ref,
        actionDescription: 'Nhắn hỏi người bán sách ${item.courseCode}',
      );
      if (!allowed || !context.mounted) return;
      final inboxThreads = ref.read(inboxControllerProvider).threads;
      final matched = inboxThreads.where(
        (t) => t.listingId == item.id || t.courseCode == item.courseCode,
      );
      final threadId =
          matched.isNotEmpty ? matched.first.threadId : 'th-co2003-01';
      context.push(AppRoutes.chatThreadFor(threadId));
    }

    return SavedFavoritesPage(
      items: state.filteredItems,
      allItems: state.items,
      isLoading: state.isLoading,
      isOffline: state.isOffline,
      selectedCourseFilter: state.selectedCourseFilter,
      errorMessage: state.errorMessage,
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.home);
        }
      },
      onSelectFilter: controller.setCourseFilter,
      onRetry: controller.load,
      onOpenBook: (item) => context.push(AppRoutes.bookDetailFor(item.id)),
      onRemoveFavorite: controller.removeFavorite,
      onRestoreFavorite: controller.restoreFavorite,
      onChatTap: handleChatTap,
      onExploreTap: () => context.go(AppRoutes.home),
    );
  }
}
