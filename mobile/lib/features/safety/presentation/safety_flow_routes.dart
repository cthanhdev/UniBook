import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../safe_chat/domain/safe_chat_repository.dart';
import '../../splash/presentation/splash_flow_routes.dart';
import 'report_and_block_scammer_page.dart';
import 'report_confirmed_protected_page.dart';
import 'report_inaccurate_listing_page.dart';
import 'safety_center_blocked_accounts_page.dart';
import 'safety_providers.dart';
import 'widgets/anti_scam_guardrail_banner.dart';

/// Builds `06-03` Anti-Scam Guardrail Level 3 slot inside `SafeChatThreadHost`.
Widget? buildThreadAntiScamSlot(
  BuildContext context,
  WidgetRef ref, {
  required ChatThreadDetailData? detail,
}) {
  if (detail == null) return null;
  final flaggedMsg = detail.messages
      .where((m) => m.antiScamAlert != null)
      .toList(growable: false);
  if (flaggedMsg.isEmpty) return null;

  final latestAlert = flaggedMsg.last.antiScamAlert!;
  return AntiScamGuardrailBanner(
    maskedPreview: latestAlert.maskedPreview,
    onReportAndBlock: () => context.push(
      AppRoutes.reportScammerFor(
        detail.thread.peerUserId,
        name: detail.thread.peerName,
        threadId: detail.thread.threadId,
      ),
    ),
    onOpenSafetyCenter: () => context.push(AppRoutes.safetyCenter),
  );
}

/// Host connecting `/safety/report-listing/:listingId` (`06-12`).
class ReportInaccurateListingHost extends ConsumerWidget {
  /// Creates a [ReportInaccurateListingHost].
  const ReportInaccurateListingHost({
    super.key,
    required this.listingId,
  });

  final String listingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(safetyRepositoryProvider);
    final picker = ref.read(safetyEvidencePickerProvider);

    return ReportInaccurateListingPage(
      listingId: listingId,
      courseCode: 'CO2003',
      bookTitle: 'Giáo trình CTDL & Giải thuật ($listingId)',
      sellerSubtitle: '45.000đ • Người bán: Trần Hoàng Nam (K21)',
      onPickEvidencePhoto: picker.pickEvidencePhoto,
      onSubmitReport: ({
        required reason,
        required description,
        required evidencePhotos,
      }) =>
          repo.reportInaccurateListing(
        listingId: listingId,
        reason: reason,
        description: description,
        evidencePhotos: evidencePhotos,
      ),
      onUndoReport: repo.undoListingReport,
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.home),
    );
  }
}

/// Host connecting `/safety/report-scammer/:userId` (`07-04` -> `07-05`).
class ReportAndBlockScammerHost extends ConsumerWidget {
  /// Creates a [ReportAndBlockScammerHost].
  const ReportAndBlockScammerHost({
    super.key,
    required this.targetUserId,
    this.targetUserName = 'Nguyễn Văn X',
    this.threadId = 'th-co2003-01',
  });

  final String targetUserId;
  final String targetUserName;
  final String threadId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(safetyRepositoryProvider);
    final picker = ref.read(safetyEvidencePickerProvider);

    return ReportAndBlockScammerPage(
      targetUserId: targetUserId,
      targetUserName: targetUserName,
      threadId: threadId,
      autoAttachedSnippet:
          'Người này nhắn số tài khoản yêu cầu chuyển khoản cọc trước khi chưa gặp tại trường.',
      onPickEvidencePhoto: picker.pickEvidencePhoto,
      onSubmitBlock: ({
        required reason,
        required note,
        required blockImmediately,
        required evidencePhotos,
      }) async {
        final res = await repo.reportAndBlockScammer(
          targetUserId: targetUserId,
          targetUserName: targetUserName,
          threadId: threadId,
          flaggedMessageIds: const <String>['flagged-stk-1'],
          reason: reason,
          note: note,
          blockImmediately: blockImmediately,
          evidencePhotos: evidencePhotos,
        );
        ref.invalidate(blockedAccountsControllerProvider);
        if (context.mounted) {
          context.pushReplacement(
            AppRoutes.reportConfirmedFor(
              reportId: res.reportId,
              targetUserName: targetUserName,
              slaHours: res.slaHours,
            ),
          );
        }
        return res;
      },
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.home),
    );
  }
}

/// Host connecting `/safety/report-confirmed` (`07-05`).
class ReportConfirmedHost extends StatelessWidget {
  /// Creates a [ReportConfirmedHost].
  const ReportConfirmedHost({
    super.key,
    required this.reportId,
    required this.targetUserName,
    required this.slaHours,
  });

  final String reportId;
  final String targetUserName;
  final int slaHours;

  @override
  Widget build(BuildContext context) {
    return ReportConfirmedProtectedPage(
      reportId: reportId,
      targetUserName: targetUserName,
      slaHours: slaHours,
      onOpenBlockedList: () => context.push(AppRoutes.safetyCenter),
      onGoExplore: () => context.go(AppRoutes.home),
    );
  }
}

/// Host connecting `/safety/center` (`08-03`).
class SafetyCenterHost extends ConsumerWidget {
  /// Creates a [SafetyCenterHost].
  const SafetyCenterHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(blockedAccountsControllerProvider);
    final ctrl = ref.read(blockedAccountsControllerProvider.notifier);

    return SafetyCenterBlockedAccountsPage(
      isLoading: state.isLoading,
      blockedAccounts: state.items,
      errorMessage: state.errorMessage,
      onRestoreBlocked: ctrl.restoreBlocked,
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.home),
      onRetry: ctrl.load,
      onUnblock: ctrl.unblock,
    );
  }
}
