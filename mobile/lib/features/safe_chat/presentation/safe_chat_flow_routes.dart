import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../handover/presentation/handover_flow_routes.dart';
import '../../safety/presentation/safety_flow_routes.dart';
import '../../splash/domain/session_bootstrap_repository.dart';
import '../../splash/presentation/splash_flow_routes.dart';
import '../../splash/presentation/splash_providers.dart';
import '../domain/safe_chat_repository.dart';
import 'inbox_page.dart';
import 'safe_chat_providers.dart';
import 'safe_chat_thread_page.dart';
import 'widgets/propose_book_swap_sheet.dart';

/// Opens `05-08` Propose 1-1 Textbook Swap Bottom Sheet for [threadId].
Future<void> openProposeSwapSheetForThread(
  BuildContext context,
  WidgetRef ref, {
  required String threadId,
  String targetCourseCode = 'CO2003',
  String targetTitle = 'Cấu trúc dữ liệu & Giải thuật',
  int targetConditionPercent = 92,
  String peerDisplayName = 'Trần Hoàng Nam',
  double peerRating = 4.9,
  bool navigateToThreadAfterSubmit = false,
}) async {
  final flags = ref.read(safeChatQaFlagsProvider);
  final candidates = await ref
      .read(safeChatRepositoryProvider)
      .fetchMyActiveForSwap(
        simulateEmptyStorefront: flags.simulateSwapEmptyStorefront,
      );
  if (!context.mounted) return;
  await ProposeBookSwapSheet.show(
    context,
    targetCourseCode: targetCourseCode,
    targetTitle: targetTitle,
    targetConditionPercent: targetConditionPercent,
    peerDisplayName: peerDisplayName,
    peerRating: peerRating,
    candidates: candidates,
    onSubmitSwap: ({required offered, required deltaVnd, note}) async {
      final ok = await ref
          .read(chatThreadControllerProvider(threadId).notifier)
          .proposeSwap(offered: offered, deltaVnd: deltaVnd, note: note);
      if (ok && navigateToThreadAfterSubmit && context.mounted) {
        context.push(AppRoutes.chatThreadFor(threadId));
      }
      return ok;
    },
    onQuickCreateBook: () {
      if (context.mounted) {
        context.push(AppRoutes.listingCreate);
      }
    },
  );
}

/// Host connecting `/home` Tab 3 (`06-01`, `06-06`, `06-07`) to Riverpod & routes.
class InboxHost extends ConsumerWidget {
  /// Creates an [InboxHost].
  const InboxHost({
    super.key,
    this.embeddedInHomeShell = true,
    this.bottomReserve = 24,
    this.onBrowseExplore,
    this.onOpenNextSemester,
  });

  final bool embeddedInHomeShell;
  final double bottomReserve;
  final VoidCallback? onBrowseExplore;
  final VoidCallback? onOpenNextSemester;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(inboxControllerProvider);
    final controller = ref.read(inboxControllerProvider.notifier);
    final status = ref.watch(sessionBootstrapControllerProvider).asData?.value;
    final mockEnv = ref.watch(mockEnvProvider);

    final isVerified = (status?.startupState ==
                SessionStartupState.authenticated ||
            (status?.isVerifiedStudent ?? false)) &&
        !mockEnv.simulate403Unverified;

    return InboxPage(
      isLoading: state.isLoading,
      isVerifiedStudent: isVerified,
      threads: state.filteredThreads,
      assistant: state.assistant,
      searchQuery: state.searchQuery,
      errorMessage: state.errorMessage,
      embeddedInHomeShell: embeddedInHomeShell,
      bottomReserve: bottomReserve,
      onSearchChanged: controller.setSearchQuery,
      onRetry: controller.load,
      onVerifyTap: () => context.push(AppRoutes.authVerify),
      onOpenAssistantRecommendations: () {
        if (onOpenNextSemester != null) {
          onOpenNextSemester!();
        } else {
          context.go(AppRoutes.home);
        }
      },
      onOpenExplore: () {
        if (onBrowseExplore != null) {
          onBrowseExplore!();
        } else {
          context.go(AppRoutes.home);
        }
      },
      onThreadTap: (thread) =>
          context.push(AppRoutes.chatThreadFor(thread.threadId)),
    );
  }
}

/// Host connecting `/chats/:threadId` (`06-02`, `06-08`, `06-13`) to Riverpod.
class SafeChatThreadHost extends ConsumerWidget {
  /// Creates a [SafeChatThreadHost].
  const SafeChatThreadHost({
    super.key,
    required this.threadId,
  });

  final String threadId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(chatThreadControllerProvider(threadId));
    final controller = ref.read(chatThreadControllerProvider(threadId).notifier);
    final mockEnv = ref.watch(mockEnvProvider);

    if (state.lastActionFeedback != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final msg = ref.read(chatThreadControllerProvider(threadId)).lastActionFeedback;
        if (msg != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg)),
          );
          controller.clearFeedback();
        }
      });
    }

    final thread = state.detail?.thread;
    return SafeChatThreadPage(
      isLoading: state.isLoading,
      isOffline: state.isOffline || mockEnv.simulateOffline,
      detail: state.detail,
      errorMessage: state.errorMessage,
      antiScamBannerSlot: buildThreadAntiScamSlot(
        context,
        ref,
        detail: state.detail,
      ),
      activeHandoverCardSlot: buildThreadActiveHandoverSlot(
        context,
        ref,
        threadId: threadId,
      ),
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.home),
      onRetryLoad: controller.load,
      onReportPeer: () => context.push(
        AppRoutes.reportScammerFor(
          thread?.peerUserId ?? 'usr-nam-01',
          name: thread?.peerName ?? 'Trần Hoàng Nam',
          threadId: threadId,
        ),
      ),
      onSendText: controller.sendText,
      onRetryQueuedMessage: controller.retryQueued,
      onRecallQueuedMessage: controller.recallQueued,
      onUndoRecallQueued: controller.undoRecallQueued,
      onOpenMeetupPicker: () {
        Future<void>.microtask(() {
          if (context.mounted) {
            openCampusMeetupPickerForThread(
              context,
              ref,
              threadId: threadId,
              listingId: thread?.listingId ?? 'bk-co2003-01',
              courseCode: thread?.courseCode ?? 'CO2003',
              title: thread?.listingTitle ?? 'Giáo trình CTDL & Giải thuật',
            );
          }
        });
      },
      onOpenCodSetup: () {
        Future<void>.microtask(() {
          if (context.mounted) {
            openCodSetupSheetForThread(
              context,
              ref,
              threadId: threadId,
              listingId: thread?.listingId ?? 'bk-co2003-01',
              courseCode: thread?.courseCode ?? 'CO2003',
              title: thread?.listingTitle ?? 'Giáo trình CTDL & Giải thuật',
            );
          }
        });
      },
      onOpenHandoverConfirm: () {
        Future<void>.microtask(() {
          if (context.mounted) {
            openHandoverFrictionConfirmForThread(
              context,
              ref,
              threadId: threadId,
              isCod: false,
              courseCode: thread?.courseCode ?? 'CO2003',
              title: thread?.listingTitle ?? 'Giáo trình CTDL & Giải thuật',
            );
          }
        });
      },
      onOpenSwapSheet: () {
        openProposeSwapSheetForThread(
          context,
          ref,
          threadId: threadId,
          targetCourseCode: thread?.courseCode ?? 'CO2003',
          targetTitle:
              thread?.listingTitle ?? 'Giáo trình CTDL & Giải thuật',
          peerDisplayName: thread?.peerName ?? 'Trần Hoàng Nam',
          peerRating: thread?.peerRating ?? 4.9,
        );
      },
      onAcceptSwap: (proposalId) => controller.respondSwap(
        proposalId: proposalId,
        nextStatus: SwapProposalStatus.accepted,
      ),
      onCounterSwap: (proposalId, delta) => controller.respondSwap(
        proposalId: proposalId,
        nextStatus: SwapProposalStatus.counterOffered,
        counterDeltaVnd: delta,
      ),
      onRejectSwap: (proposalId) => controller.respondSwap(
        proposalId: proposalId,
        nextStatus: SwapProposalStatus.withdrawn,
      ),
      onWithdrawSwap: (proposalId) => controller.respondSwap(
        proposalId: proposalId,
        nextStatus: SwapProposalStatus.withdrawn,
      ),
      onOpenPinnedListing: (id) => context.push(AppRoutes.bookDetailFor(id)),
    );
  }
}
