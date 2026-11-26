import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../splash/presentation/splash_flow_routes.dart';
import '../domain/handover_repository.dart';
import 'cod_reject_return_page.dart';
import 'handover_providers.dart';
import 'rate_transaction_page.dart';
import 'widgets/campus_meetup_picker_sheet.dart';
import 'widgets/cod_shipping_setup_sheet.dart';
import 'widgets/cod_tracking_chat_card.dart';
import 'widgets/handover_friction_confirm_modal.dart';
import 'widgets/meetup_exception_sheet.dart';
import 'widgets/meetup_handover_chat_card.dart';

/// Opens `06-04` Campus Meetup Safe Point Picker for [threadId].
Future<void> openCampusMeetupPickerForThread(
  BuildContext context,
  WidgetRef ref, {
  required String threadId,
  String listingId = 'bk-co2003-01',
  String courseCode = 'CO2003',
  String title = 'Giáo trình CTDL & Giải thuật',
  String priceLabel = '45.000đ tiền mặt khi kiểm tra sách',
  bool isReschedule = false,
}) async {
  var state = ref.read(handoverControllerProvider(threadId));
  var points = state.safePoints;
  if (points.isEmpty) {
    points = await ref.read(handoverRepositoryProvider).fetchSafeCampusPoints();
  }
  if (!context.mounted) return;
  await CampusMeetupPickerSheet.show(
    context,
    safePoints: points,
    isReschedule: isReschedule,
    onConfirmMeetup: (safePoint, slot) async {
      final ctrl = ref.read(handoverControllerProvider(threadId).notifier);
      final ok = isReschedule
          ? await ctrl.rescheduleMeetup(
              safePoint: safePoint,
              scheduledAtLabel: slot,
            )
          : await ctrl.proposeMeetup(
              listingId: listingId,
              courseCode: courseCode,
              title: title,
              priceLabel: priceLabel,
              safePoint: safePoint,
              scheduledAtLabel: slot,
            );
      if (!ok) {
        final msg =
            ref.read(handoverControllerProvider(threadId)).feedbackMessage;
        throw StateError(msg ?? 'Không thể xác nhận lịch hẹn. Vui lòng thử lại.');
      }
    },
  );
}

/// Opens `06-14` Meetup Exception & Anti-Stuck Escape Sheet for [threadId].
Future<void> openMeetupExceptionSheetForThread(
  BuildContext context,
  WidgetRef ref, {
  required String threadId,
  required MeetupCardData meetup,
}) {
  final ctrl = ref.read(handoverControllerProvider(threadId).notifier);
  return MeetupExceptionSheet.show(
    context,
    meetup: meetup,
    onPingDelay10m: ctrl.pingDelay10m,
    onReschedule: () {
      Future<void>.microtask(() {
        if (context.mounted) {
          openCampusMeetupPickerForThread(
            context,
            ref,
            threadId: threadId,
            listingId: meetup.listingId,
            courseCode: meetup.courseCode,
            title: meetup.title,
            priceLabel: meetup.priceLabel,
            isReschedule: true,
          );
        }
      });
    },
    onCancelRollbackActive: ctrl.cancelMeetupRollbackActive,
    onReportNoShow: ctrl.reportNoShow,
  );
}

/// Opens `06-09` Zero-Deposit Co-Inspection COD Setup Sheet for [threadId].
Future<void> openCodSetupSheetForThread(
  BuildContext context,
  WidgetRef ref, {
  required String threadId,
  String listingId = 'bk-co2003-01',
  String courseCode = 'CO2003',
  String title = 'Giáo trình CTDL & Giải thuật',
  int priceVnd = 45000,
}) {
  final state = ref.read(handoverControllerProvider(threadId));
  final ctrl = ref.read(handoverControllerProvider(threadId).notifier);
  return CodShippingSetupSheet.show(
    context,
    courseCode: courseCode,
    priceVnd: priceVnd,
    existingActiveCodOrderId: state.activeCodOrder?.orderId,
    onCancelExistingCodFree: ctrl.cancelCodFreeBeforePickup,
    onCreateCod: ({required dormAddress, required carrierName}) =>
        ctrl.createCodOrder(
      listingId: listingId,
      courseCode: courseCode,
      title: title,
      priceVnd: priceVnd,
      dormAddress: dormAddress,
      carrierName: carrierName,
    ),
  );
}

/// Opens `06-16` Tier 3 Handover Friction Confirm Modal for [threadId].
Future<void> openHandoverFrictionConfirmForThread(
  BuildContext context,
  WidgetRef ref, {
  required String threadId,
  required bool isCod,
  String courseCode = 'CO2003',
  String title = 'CTDL & Giải thuật',
  String conditionLabel = '92% • Highlight: Tr. 42–48',
  String paymentLabel = '45.000đ tiền mặt',
}) async {
  final ok = await HandoverFrictionConfirmModal.show(
    context,
    courseCode: courseCode,
    title: title,
    conditionLabel: conditionLabel,
    paymentLabel: paymentLabel,
    onConfirmComplete: () => ref
        .read(handoverControllerProvider(threadId).notifier)
        .confirmHandoverComplete(isCod: isCod),
  );
  if (ok == true && context.mounted) {
    context.push(AppRoutes.rateTransactionFor('tx-$threadId'));
  }
}

/// Builds the active Cluster 9 Meetup / COD cards slot embedded in `SafeChatThreadHost`.
Widget? buildThreadActiveHandoverSlot(
  BuildContext context,
  WidgetRef ref, {
  required String threadId,
}) {
  final state = ref.watch(handoverControllerProvider(threadId));
  final ctrl = ref.read(handoverControllerProvider(threadId).notifier);
  final meetup = state.activeMeetup;
  final cod = state.activeCodOrder;

  if (state.feedbackMessage != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      final msg = ref.read(handoverControllerProvider(threadId)).feedbackMessage;
      if (msg != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
        ctrl.clearFeedback();
      }
    });
  }

  if (meetup == null && cod == null) return null;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      if (meetup != null)
        MeetupHandoverChatCard(
          meetup: meetup,
          onSellerAccept: ctrl.acceptMeetup,
          onReschedule: () {
            Future<void>.microtask(() {
              if (context.mounted) {
                openCampusMeetupPickerForThread(
                  context,
                  ref,
                  threadId: threadId,
                  listingId: meetup.listingId,
                  courseCode: meetup.courseCode,
                  title: meetup.title,
                  priceLabel: meetup.priceLabel,
                  isReschedule: true,
                );
              }
            });
          },
          onCancelRollbackActive: ctrl.cancelMeetupRollbackActive,
          onManageException: () {
            Future<void>.microtask(() {
              if (context.mounted) {
                openMeetupExceptionSheetForThread(
                  context,
                  ref,
                  threadId: threadId,
                  meetup: meetup,
                );
              }
            });
          },
          onConfirmHandover: () {
            Future<void>.microtask(() {
              if (context.mounted) {
                openHandoverFrictionConfirmForThread(
                  context,
                  ref,
                  threadId: threadId,
                  isCod: false,
                  courseCode: meetup.courseCode,
                  title: meetup.title,
                  paymentLabel: meetup.priceLabel,
                );
              }
            });
          },
          onRateCounterparty: () => context.push(
            AppRoutes.rateTransactionFor(
              'tx-$threadId${meetup.isSellerView ? '-buyer' : ''}',
            ),
          ),
        ),
      if (meetup != null && cod != null) const SizedBox(height: 10),
      if (cod != null)
        CodTrackingChatCard(
          order: cod,
          onConfirmInspectionPass: () {
            Future<void>.microtask(() {
              if (context.mounted) {
                openHandoverFrictionConfirmForThread(
                  context,
                  ref,
                  threadId: threadId,
                  isCod: true,
                  courseCode: cod.courseCode,
                  title: cod.title,
                  paymentLabel: '${cod.totalCodVnd ~/ 1000}.000đ COD (Cọc 0đ)',
                );
              }
            });
          },
          onRejectInspectionReturn0d: () =>
              context.push(AppRoutes.codRejectReturnFor(cod.orderId)),
          onCancelBeforePickupFree: ctrl.cancelCodFreeBeforePickup,
        ),
    ],
  );
}

/// Host connecting `/handover/cod/:orderId/reject` (`06-15`) to Riverpod & routes.
class CodRejectReturnHost extends ConsumerWidget {
  /// Creates a [CodRejectReturnHost].
  const CodRejectReturnHost({
    super.key,
    required this.orderId,
    this.trackingCode,
    this.totalCodVnd,
  });

  final String orderId;
  final String? trackingCode;
  final int? totalCodVnd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(handoverRepositoryProvider);
    final picker = ref.read(handoverEvidencePickerProvider);
    final resolvedTracking = trackingCode ??
        (orderId.startsWith('UB-')
            ? orderId.toUpperCase()
            : 'UB-${orderId.toUpperCase()}');
    final resolvedAmount = totalCodVnd ?? 60000;

    return CodRejectReturnPage(
      orderId: orderId,
      trackingCode: resolvedTracking,
      totalCodVnd: resolvedAmount,
      onPickEvidencePhoto: picker.pickEvidencePhoto,
      onSubmitReject: ({
        required reason,
        required evidencePhotos,
        note,
      }) async {
        final res = await repo.rejectCodCoInspection(
          orderId: orderId,
          reason: reason,
          evidencePhotos: evidencePhotos,
          note: note,
        );
        return (feeChargedVnd: res.feeChargedVnd, ticketId: res.ticketId);
      },
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.home),
    );
  }
}

/// Host connecting `/handover/:txId/rate` (`07-03`, `06-11`) to Riverpod & routes.
class RateTransactionHost extends ConsumerWidget {
  /// Creates a [RateTransactionHost].
  const RateTransactionHost({
    super.key,
    required this.transactionId,
  });

  final String transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(handoverRepositoryProvider);
    final isBuyerRating = transactionId.endsWith('-buyer');

    return RateTransactionPage(
      transactionId: transactionId,
      targetUserId: isBuyerRating ? 'usr-minhanh-01' : 'usr-nam-01',
      targetUserName: isBuyerRating
          ? 'Nguyễn Minh Anh • ĐH Bách Khoa (K22)'
          : 'Trần Hoàng Nam • ĐH Bách Khoa (K21)',
      courseCode: 'CO2003',
      bookTitle: 'Giáo trình CTDL & Giải thuật',
      priceLabel: '45.000đ',
      isRatingBuyer: isBuyerRating,
      onSubmitReview: repo.submitTransactionReview,
      onDoneBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.home),
    );
  }
}
