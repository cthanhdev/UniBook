import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/widgets/unverified_action_gate_sheet.dart';
import '../../discovery/presentation/discovery_providers.dart';
import '../../splash/domain/session_bootstrap_repository.dart';
import '../../splash/presentation/splash_flow_routes.dart';
import '../../splash/presentation/splash_providers.dart';
import 'book_detail_page.dart';
import 'book_detail_providers.dart';
import 'highlight_page_inspector_page.dart';
import 'saved_favorites_page.dart';

/// Route host connecting `/books/:id` (`04-01`, `04-04`, `04-05`, `04-06`, `04-07`)
/// to Riverpod state, Gate `403`, and `NAV-05` Back navigation.
class BookDetailHost extends ConsumerWidget {
  /// Creates a [BookDetailHost].
  const BookDetailHost({
    super.key,
    required this.listingId,
  });

  /// Textbook listing ID from path parameter.
  final String listingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = bookDetailControllerProvider(listingId);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);

    ref.listen<BookDetailState>(provider, (prev, next) {
      final err = next.lastActionError;
      if (err != null && err != prev?.lastActionError && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err)),
        );
        controller.clearLastActionError();
      }
    });

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
      }
    }

    Future<void> handleProtectedChatOrReport(String actionTitle) async {
      final status = ref.read(sessionBootstrapControllerProvider).asData?.value;
      final authState = ref.read(authFlowControllerProvider);
      final mockEnv = ref.read(mockEnvProvider);
      final isVerified =
          (status?.startupState == SessionStartupState.authenticated ||
                  (status?.isVerifiedStudent ?? false)) &&
              !mockEnv.simulate403Unverified;
      if (isVerified) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Đã xác minh sinh viên — "$actionTitle" sẽ mở chat giao nhận ở Cụm 8.',
            ),
          ),
        );
        return;
      }

      final isPending = (status?.isIdCardPending24h ?? false) ||
          authState.idCardSubmission?.status == IdCardReviewStatus.pending24h;
      final capabilities = StudentCapabilities(
        isVerified: false,
        idCardStatus: isPending
            ? IdCardReviewStatus.pending24h
            : authState.capabilities.idCardStatus,
        pendingSubmission:
            authState.idCardSubmission ?? authState.capabilities.pendingSubmission,
      );
      final outcome = await UnverifiedActionGateSheet.show(
        context,
        capabilities: capabilities,
        actionLabel: actionTitle,
      );
      if (!context.mounted || outcome == null) return;
      switch (outcome) {
        case UnverifiedGateAction.verifyEduEmail:
          context.push(AppRoutes.authVerify);
        case UnverifiedGateAction.saveDraftFirst:
          ref.read(authFlowControllerProvider.notifier).saveDraftBeforeGate403();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Đã lưu bản nháp tin đăng cục bộ (Draft Mode). Bạn có thể hoàn tất xác minh sau.',
              ),
            ),
          );
        case UnverifiedGateAction.openIdCardFlow:
          if (capabilities.idCardStatus == IdCardReviewStatus.pending24h) {
            context.push(AppRoutes.authIdCardPending);
          } else {
            context.push(AppRoutes.authIdCard);
          }
        case UnverifiedGateAction.dismissed:
          break;
      }
    }

    Future<void> handleToggleFavorite() async {
      final current = state.detail;
      if (current == null) return;
      final target = !current.isFavorite;
      final ok = await controller.toggleFavorite();
      if (ok && context.mounted) {
        // Keep 03-01 feed heart state in sync with 04-01.
        final discoveryState = ref.read(discoveryControllerProvider);
        final alreadyMatches =
            discoveryState.favoriteIds.contains(current.id) == target;
        if (!alreadyMatches) {
          ref.read(discoveryControllerProvider.notifier).toggleFavorite(current.id);
        }
      }
    }

    return BookDetailPage(
      isLoading: state.isLoading,
      isOffline: state.isOffline,
      isNotFound404: state.isNotFound404,
      detail: state.detail,
      alternatives: state.alternatives,
      isLoadingAlternatives: state.isLoadingAlternatives,
      alternativesError: state.alternativesError,
      isPartialSellerError: state.isPartialSellerError,
      isRetryingSeller: state.isRetryingSeller,
      errorMessage: state.errorMessage,
      onBack: goBack,
      onBackToExplore: () => context.go(AppRoutes.home),
      onOpenHighlightInspector: (pageIdx) {
        controller.selectHighlightIndex(pageIdx);
        context.push(AppRoutes.bookHighlightFor(listingId, pageIndex: pageIdx));
      },
      onToggleFavorite: handleToggleFavorite,
      onPrimaryChatOrSwap: () {
        handleProtectedChatOrReport('Nhắn hỏi người bán');
      },
      onReportMismatch: () {
        handleProtectedChatOrReport('Phản ánh sai lệch thông tin sách');
      },
      onSelectAlternative: (alt) => context.push(AppRoutes.bookDetailFor(alt.id)),
      onRetryFullLoad: () => controller.load(showSkeleton: true),
      onRetryPartialSeller: controller.retrySellerSection,
    );
  }
}

/// Route host connecting `/books/:id/highlight` (`04-02`).
class HighlightInspectorHost extends ConsumerWidget {
  /// Creates a [HighlightInspectorHost].
  const HighlightInspectorHost({
    super.key,
    required this.listingId,
    this.initialPageIndex = 0,
  });

  /// Listing ID from route.
  final String listingId;

  /// Initial highlight page index query parameter.
  final int initialPageIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bookDetailControllerProvider(listingId));
    final detail = state.detail;

    if (detail == null) {
      return Scaffold(
        body: Center(
          child: UniBookButton(
            label: 'Quay lại chi tiết sách',
            expanded: false,
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.bookDetailFor(listingId));
              }
            },
          ),
        ),
      );
    }

    return HighlightPageInspectorPage(
      detail: detail,
      initialIndex: initialPageIndex,
      onClose: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.bookDetailFor(listingId));
        }
      },
      onReportMismatch: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã ghi nhận phản ánh sai lệch nét highlight (Mock).'),
          ),
        );
      },
    );
  }
}

/// Route host connecting `/favorites` (`04-03`).
class SavedFavoritesHost extends ConsumerWidget {
  /// Creates a [SavedFavoritesHost].
  const SavedFavoritesHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(favoritesListControllerProvider);
    final controller = ref.read(favoritesListControllerProvider.notifier);

    ref.listen<FavoritesListState>(favoritesListControllerProvider, (prev, next) {
      final err = next.lastActionError;
      if (err != null && err != prev?.lastActionError && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err)),
        );
        controller.clearLastActionError();
      }
    });

    return SavedFavoritesPage(
      isLoading: state.isLoading,
      isOffline: state.isOffline,
      items: state.filteredItems,
      availableCourseCodes: state.availableCourseCodes,
      selectedCourseFilter: state.selectedCourseFilter,
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.home);
        }
      },
      onSelectCourseFilter: controller.selectCourseFilter,
      onRemoveFavorite: controller.removeFavorite,
      onRestoreLastRemoved: controller.restoreLastRemoved,
      onOpenBookDetail: (fav) =>
          context.push(AppRoutes.bookDetailFor(fav.listing.id)),
      onBrowseExplore: () => context.go(AppRoutes.home),
      onRetry: () => controller.loadFavorites(showSkeleton: true),
    );
  }
}
