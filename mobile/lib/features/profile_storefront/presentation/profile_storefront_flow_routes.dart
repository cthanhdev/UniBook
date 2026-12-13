import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';

import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../listing_wizard/presentation/listing_wizard_providers.dart';
import '../../safe_chat/presentation/safe_chat_providers.dart';
import '../../splash/domain/session_bootstrap_repository.dart';
import '../../splash/presentation/splash_flow_routes.dart';
import '../../splash/presentation/splash_providers.dart';
import '../domain/profile_storefront_repository.dart';
import 'all_student_reviews_page.dart';
import 'my_storefront_page.dart';
import 'profile_storefront_providers.dart';
import 'public_seller_profile_page.dart';
import 'student_profile_hub_page.dart';

/// Host connecting `/home` Tab 4 (`07-01`, `07-08`..`10`) to Riverpod & routes.
class StudentProfileHubHost extends ConsumerWidget {
  /// Creates a [StudentProfileHubHost].
  const StudentProfileHubHost({
    super.key,
    this.embeddedInHomeShell = true,
    this.bottomReserve = 24,
    this.onProtectedAction,
  });

  final bool embeddedInHomeShell;
  final double bottomReserve;
  final ValueChanged<String>? onProtectedAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hubState = ref.watch(profileHubControllerProvider);
    final status = ref.watch(sessionBootstrapControllerProvider).asData?.value;
    final authState = ref.watch(authFlowControllerProvider);
    final mockEnv = ref.watch(mockEnvProvider);

    final isVerified = (status?.startupState ==
                SessionStartupState.authenticated ||
            (status?.isVerifiedStudent ?? false)) &&
        !mockEnv.simulate403Unverified;
    final isPending24h = (status?.isIdCardPending24h ?? false) ||
        authState.idCardSubmission?.status == IdCardReviewStatus.pending24h;

    return StudentProfileHubPage(
      isLoading: hubState.isLoading,
      isOffline: hubState.isOffline || mockEnv.simulateOffline,
      isGuest: hubState.isGuest,
      errorMessage: hubState.errorMessage,
      isVerifiedStudent: isVerified,
      isIdCardPending24h: isPending24h,
      summary: hubState.summary,
      embeddedInHomeShell: embeddedInHomeShell,
      bottomReserve: bottomReserve,
      onVerifyTap: () => context.push(
        isPending24h ? AppRoutes.authIdCardPending : AppRoutes.authVerify,
      ),
      onCreateFirstListing: () {
        if (onProtectedAction != null) {
          onProtectedAction!('Đăng bán giáo trình');
        } else {
          context.push(AppRoutes.listingCreate);
        }
      },
      onRetryConnect: () =>
          ref.read(profileHubControllerProvider.notifier).load(),
      onOpenStorefront: () => context.push(AppRoutes.myStorefront),
      onOpenFavorites: () => context.push(AppRoutes.favorites),
      onOpenCourseSettings: () => context.push(AppRoutes.nextSemesterCourses),
      onOpenReviews: () => context.push(
        AppRoutes.sellerReviewsFor(hubState.summary?.userId ?? 'usr-minhanh-01'),
      ),
      onOpenSafetyCenter: () => context.push(AppRoutes.safetyCenter),
      onOpenSettings: () => context.push(AppRoutes.appSettings),
      onOpenDevComponents: () => context.push(AppRoutes.devComponents),
    );
  }
}

/// Host connecting `/listings/storefront` (`07-02`, `05-09..11`) to Riverpod.
class MyStorefrontHost extends ConsumerStatefulWidget {
  /// Creates a [MyStorefrontHost].
  const MyStorefrontHost({
    super.key,
    this.initialTab = StorefrontTab.active,
  });

  final StorefrontTab initialTab;

  @override
  ConsumerState<MyStorefrontHost> createState() => _MyStorefrontHostState();
}

class _MyStorefrontHostState extends ConsumerState<MyStorefrontHost> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.initialTab != StorefrontTab.active) {
        ref
            .read(myStorefrontControllerProvider.notifier)
            .selectTab(widget.initialTab);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myStorefrontControllerProvider);
    final controller = ref.read(myStorefrontControllerProvider.notifier);

    return MyStorefrontPage(
      selectedTab: state.selectedTab,
      allItems: state.items,
      isLoading: state.isLoading,
      errorMessage: state.errorMessage,
      conflictBannerMessage: state.conflictBannerMessage,
      onRetry: controller.load,
      onBack: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.home);
        }
      },
      onCreateNew: () => context.push(AppRoutes.listingCreate),
      onSelectTab: controller.selectTab,
      onDismissConflictBanner: controller.clearConflictBanner,
      onSaveEdit: controller.updateListing,
      onToggleHidden: controller.setHidden,
      onMarkSold: controller.setSold,
      onSoftDelete: controller.softDelete,
      onRestoreFromTrash: controller.restoreFromTrash,
      onPermanentDelete: controller.permanentlyDelete,
      onResumeDraft: (draft) {
        ref
            .read(listingWizardControllerProvider.notifier)
            .loadExistingDraft(draft);
        context.push(AppRoutes.listingCreate);
      },
      onDeleteDraft: controller.deleteDraft,
      onRestoreDraft: controller.restoreDraft,
    );
  }
}

/// Host connecting `/sellers/:id` (`07-06`) to [publicSellerControllerProvider].
class PublicSellerProfileHost extends ConsumerWidget {
  /// Creates a [PublicSellerProfileHost].
  const PublicSellerProfileHost({
    super.key,
    required this.sellerId,
  });

  final String sellerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncProfile = ref.watch(publicSellerControllerProvider(sellerId));

    return asyncProfile.when(
      loading: () => PublicSellerProfilePage(
        isLoading: true,
        onBack: () =>
            context.canPop() ? context.pop() : context.go(AppRoutes.home),
        onGoHome: () => context.go(AppRoutes.home),
        onRetry: () => ref.invalidate(publicSellerControllerProvider(sellerId)),
        onReportSeller: () {},
        onOpenListing: (_) {},
        onChatListing: (_) {},
        onOpenAllReviews: () {},
      ),
      error: (err, _) => PublicSellerProfilePage(
        isLoading: false,
        isNotFound404: err.toString().contains('RESOURCE_404'),
        errorMessage: err.toString(),
        onBack: () =>
            context.canPop() ? context.pop() : context.go(AppRoutes.home),
        onGoHome: () => context.go(AppRoutes.home),
        onRetry: () => ref.invalidate(publicSellerControllerProvider(sellerId)),
        onReportSeller: () {},
        onOpenListing: (_) {},
        onChatListing: (_) {},
        onOpenAllReviews: () {},
      ),
      data: (profile) => PublicSellerProfilePage(
        isLoading: false,
        profile: profile,
        onBack: () =>
            context.canPop() ? context.pop() : context.go(AppRoutes.home),
        onGoHome: () => context.go(AppRoutes.home),
        onRetry: () => ref.invalidate(publicSellerControllerProvider(sellerId)),
        onReportSeller: () => context.push(
          AppRoutes.reportScammerFor(
            profile.sellerId,
            name: profile.displayName,
          ),
        ),
        onOpenListing: (id) => context.push(AppRoutes.bookDetailFor(id)),
        onChatListing: (id) {
          final inboxThreads = ref.read(inboxControllerProvider).threads;
          final matched = inboxThreads.where((t) => t.listingId == id);
          final threadId =
              matched.isNotEmpty ? matched.first.threadId : 'th-co2003-01';
          context.push(AppRoutes.chatThreadFor(threadId));
        },
        onOpenAllReviews: () => context.push(
          AppRoutes.sellerReviewsFor(profile.sellerId),
        ),
      ),
    );
  }
}

/// Host connecting `/sellers/:id/reviews` (`08-04`) to [studentReviewsControllerProvider].
class AllStudentReviewsHost extends ConsumerWidget {
  /// Creates an [AllStudentReviewsHost].
  const AllStudentReviewsHost({
    super.key,
    required this.sellerId,
  });

  final String sellerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studentReviewsControllerProvider(sellerId));
    final controller =
        ref.read(studentReviewsControllerProvider(sellerId).notifier);

    return AllStudentReviewsPage(
      isLoading: state.isLoading,
      selectedFilter: state.filter,
      data: state.data,
      filteredItems: state.filteredItems,
      errorMessage: state.errorMessage,
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.home),
      onSelectFilter: controller.setFilter,
      onRetryReviewsList: () =>
          controller.load(forceClearPartialError: true),
    );
  }
}
