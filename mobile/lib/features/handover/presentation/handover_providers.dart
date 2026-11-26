import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../data/mock_handover_repository.dart';
import '../domain/handover_repository.dart';

/// Synchronous QA flags for Cluster 9 (`06-11`, `06-14`, `06-10` -> `06-15/16`).
class HandoverQaFlags {
  /// Creates [HandoverQaFlags].
  const HandoverQaFlags({
    this.simulateSellerView = false,
    this.simulateNoShow20mReady = false,
    this.simulateCodArrivedAtDorm = false,
  });

  final bool simulateSellerView;
  final bool simulateNoShow20mReady;
  final bool simulateCodArrivedAtDorm;

  HandoverQaFlags copyWith({
    bool? simulateSellerView,
    bool? simulateNoShow20mReady,
    bool? simulateCodArrivedAtDorm,
  }) {
    return HandoverQaFlags(
      simulateSellerView: simulateSellerView ?? this.simulateSellerView,
      simulateNoShow20mReady:
          simulateNoShow20mReady ?? this.simulateNoShow20mReady,
      simulateCodArrivedAtDorm:
          simulateCodArrivedAtDorm ?? this.simulateCodArrivedAtDorm,
    );
  }
}

/// Controller for [handoverQaFlagsProvider].
class HandoverQaFlagsNotifier extends Notifier<HandoverQaFlags> {
  @override
  HandoverQaFlags build() => const HandoverQaFlags();

  void setSimulateSellerView(bool v) =>
      state = state.copyWith(simulateSellerView: v);

  void setSimulateNoShow20mReady(bool v) =>
      state = state.copyWith(simulateNoShow20mReady: v);

  void setSimulateCodArrivedAtDorm(bool v) =>
      state = state.copyWith(simulateCodArrivedAtDorm: v);
}

/// Global QA flags provider for Cluster 9.
final handoverQaFlagsProvider =
    NotifierProvider<HandoverQaFlagsNotifier, HandoverQaFlags>(
  HandoverQaFlagsNotifier.new,
);

/// OS Adapter swap seam for picking COD rejection evidence (`ADR-0001`).
final handoverEvidencePickerProvider =
    Provider<HandoverEvidencePickerAdapter>((ref) {
  return MockHandoverEvidencePickerAdapter();
});

/// Single DI swap point for [HandoverRepository].
///
/// MOCK-API [M-HAND-01..06], [M-PROF-03]:
/// Trả về [MockHandoverRepository] khi `useMockApi == true`.
final handoverRepositoryProvider = Provider<HandoverRepository>((ref) {
  var isDisposed = false;
  ref.onDispose(() => isDisposed = true);
  return MockHandoverRepository(
    readEnv: () =>
        isDisposed ? const MockEnvironmentConfig() : ref.read(mockEnvProvider),
  );
});

/// State for handover cards & sheets inside a chat thread (`06-04..05`, `06-09..11`, `06-14..16`).
class HandoverThreadState {
  /// Creates a [HandoverThreadState].
  const HandoverThreadState({
    this.isLoading = false,
    this.safePoints = const <CampusSafePoint>[],
    this.activeMeetup,
    this.activeCodOrder,
    this.feedbackMessage,
  });

  final bool isLoading;
  final List<CampusSafePoint> safePoints;
  final MeetupCardData? activeMeetup;
  final CodOrderCardData? activeCodOrder;
  final String? feedbackMessage;

  HandoverThreadState copyWith({
    bool? isLoading,
    List<CampusSafePoint>? safePoints,
    Object? activeMeetup = _unset,
    Object? activeCodOrder = _unset,
    Object? feedbackMessage = _unset,
  }) {
    return HandoverThreadState(
      isLoading: isLoading ?? this.isLoading,
      safePoints: safePoints ?? this.safePoints,
      activeMeetup: activeMeetup == _unset
          ? this.activeMeetup
          : activeMeetup as MeetupCardData?,
      activeCodOrder: activeCodOrder == _unset
          ? this.activeCodOrder
          : activeCodOrder as CodOrderCardData?,
      feedbackMessage: feedbackMessage == _unset
          ? this.feedbackMessage
          : feedbackMessage as String?,
    );
  }
}

/// Controller driving Meetup & Co-Inspection COD for [threadId].
class HandoverController extends Notifier<HandoverThreadState> {
  /// Creates a [HandoverController] scoped to [threadId].
  HandoverController(this.threadId);

  final String threadId;

  @override
  HandoverThreadState build() {
    ref.watch(handoverQaFlagsProvider);
    Future<void>.microtask(loadInitial);
    return const HandoverThreadState();
  }

  Future<void> loadInitial() async {
    if (!ref.mounted) return;
    final repo = ref.read(handoverRepositoryProvider);
    final flags = ref.read(handoverQaFlagsProvider);
    final points = await repo.fetchSafeCampusPoints();
    final meetup = await repo.fetchActiveMeetup(threadId);
    var cod = await repo.fetchActiveCodOrder(threadId);
    if (cod != null && flags.simulateCodArrivedAtDorm) {
      cod = await repo.refreshCodTracking(
        orderId: cod.orderId,
        simulateArrivedAtDorm: true,
      );
    }
    if (!ref.mounted) return;
    state = state.copyWith(
      safePoints: points,
      activeMeetup: meetup?.copyWith(
        isSellerView: flags.simulateSellerView,
        waitedMinutes: flags.simulateNoShow20mReady ? 22 : meetup.waitedMinutes,
      ),
      activeCodOrder: cod,
    );
  }

  Future<bool> proposeMeetup({
    required String listingId,
    required String courseCode,
    required String title,
    required String priceLabel,
    required CampusSafePoint safePoint,
    required String scheduledAtLabel,
  }) async {
    final repo = ref.read(handoverRepositoryProvider);
    final flags = ref.read(handoverQaFlagsProvider);
    try {
      final created = await repo.proposeCampusMeetup(
        threadId: threadId,
        listingId: listingId,
        courseCode: courseCode,
        title: title,
        priceLabel: priceLabel,
        safePoint: safePoint,
        scheduledAtLabel: scheduledAtLabel,
        asSellerView: flags.simulateSellerView,
      );
      if (!ref.mounted) return false;
      state = state.copyWith(
        activeMeetup: created.copyWith(
          waitedMinutes: flags.simulateNoShow20mReady ? 22 : 8,
        ),
        feedbackMessage: 'Đã gửi thẻ lịch hẹn tại ${safePoint.name}.',
      );
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(feedbackMessage: e.message);
      return false;
    }
  }

  Future<void> acceptMeetup() async {
    final meetup = state.activeMeetup;
    if (meetup == null) return;
    final repo = ref.read(handoverRepositoryProvider);
    try {
      final updated = await repo.respondMeetupProposal(
        meetupId: meetup.meetupId,
        nextStatus: MeetupStatus.confirmed,
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        activeMeetup: updated.copyWith(isSellerView: meetup.isSellerView),
        feedbackMessage: 'Đã xác nhận lịch hẹn tại ${updated.safePointName}.',
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(feedbackMessage: e.message);
    }
  }

  Future<bool> rescheduleMeetup({
    required CampusSafePoint safePoint,
    required String scheduledAtLabel,
  }) async {
    final meetup = state.activeMeetup;
    if (meetup == null) return false;
    final repo = ref.read(handoverRepositoryProvider);
    try {
      final updated = await repo.respondMeetupProposal(
        meetupId: meetup.meetupId,
        nextStatus: MeetupStatus.confirmed,
        rescheduledPoint: safePoint,
        rescheduledTimeLabel: scheduledAtLabel,
      );
      if (!ref.mounted) return false;
      state = state.copyWith(
        activeMeetup: updated.copyWith(isSellerView: meetup.isSellerView),
        feedbackMessage: 'Đã đổi lịch hẹn sang ${safePoint.name} ($scheduledAtLabel).',
      );
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(feedbackMessage: e.message);
      return false;
    }
  }

  Future<void> pingDelay10m() async {
    final meetup = state.activeMeetup;
    if (meetup == null) return;
    final repo = ref.read(handoverRepositoryProvider);
    try {
      final updated = await repo.pingMeetupDelay(meetupId: meetup.meetupId);
      if (!ref.mounted) return;
      state = state.copyWith(
        activeMeetup: updated,
        feedbackMessage: updated.delayPingNote,
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(feedbackMessage: e.message);
    }
  }

  Future<void> cancelMeetupRollbackActive() async {
    final meetup = state.activeMeetup;
    if (meetup == null) return;
    final repo = ref.read(handoverRepositoryProvider);
    try {
      final updated = await repo.cancelConfirmedMeetup(
        meetupId: meetup.meetupId,
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        activeMeetup: updated,
        feedbackMessage:
            'Đã hủy lịch hẹn. Sách ${meetup.courseCode} đã tự động mở bán lại (ACTIVE - RB-05).',
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(feedbackMessage: e.message);
    }
  }

  Future<bool> reportNoShow() async {
    final meetup = state.activeMeetup;
    if (meetup == null) return false;
    final repo = ref.read(handoverRepositoryProvider);
    final flags = ref.read(handoverQaFlagsProvider);
    final waited = flags.simulateNoShow20mReady ? 22 : meetup.waitedMinutes;
    try {
      final updated = await repo.reportNoShow(
        meetupId: meetup.meetupId,
        waitedMinutes: waited,
      );
      if (!ref.mounted) return false;
      state = state.copyWith(
        activeMeetup: updated,
        feedbackMessage:
            'Đã ghi nhận vắng mặt (sau $waited phút) & mở bán lại sách ${meetup.courseCode} (RB-05).',
      );
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(feedbackMessage: e.message);
      return false;
    }
  }

  Future<bool> createCodOrder({
    required String listingId,
    required String courseCode,
    required String title,
    required int priceVnd,
    required String dormAddress,
    required String carrierName,
  }) async {
    final repo = ref.read(handoverRepositoryProvider);
    final flags = ref.read(handoverQaFlagsProvider);
    try {
      var order = await repo.createCodRequest(
        threadId: threadId,
        listingId: listingId,
        courseCode: courseCode,
        title: title,
        priceVnd: priceVnd,
        dormAddress: dormAddress,
        carrierName: carrierName,
      );
      if (flags.simulateCodArrivedAtDorm) {
        order = await repo.refreshCodTracking(
              orderId: order.orderId,
              simulateArrivedAtDorm: true,
            ) ??
            order;
      }
      if (!ref.mounted) return false;
      state = state.copyWith(
        activeCodOrder: order,
        feedbackMessage:
            'Đã tạo vận đơn ${order.trackingCode} (0đ cọc trước, bắt buộc đồng kiểm).',
      );
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(feedbackMessage: e.message);
      return false;
    }
  }

  Future<void> cancelCodFreeBeforePickup() async {
    final cod = state.activeCodOrder;
    if (cod == null) return;
    final repo = ref.read(handoverRepositoryProvider);
    try {
      final cancelled = await repo.cancelCodRequest(orderId: cod.orderId);
      if (!ref.mounted) return;
      state = state.copyWith(
        activeCodOrder: cancelled,
        feedbackMessage:
            'Đã hủy yêu cầu COD miễn phí 100% trước khi shipper lấy hàng (RB-08).',
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(feedbackMessage: e.message);
    }
  }

  Future<bool> confirmHandoverComplete({required bool isCod}) async {
    final repo = ref.read(handoverRepositoryProvider);
    final handoverId = isCod
        ? (state.activeCodOrder?.orderId ?? 'cod-84920')
        : (state.activeMeetup?.meetupId ?? 'mu-seed-1');
    try {
      await repo.confirmHandoverComplete(
        handoverId: handoverId,
        threadId: threadId,
        isCod: isCod,
        checklistAccepted: true,
      );
      if (!ref.mounted) return false;
      if (isCod && state.activeCodOrder != null) {
        state = state.copyWith(
          activeCodOrder: state.activeCodOrder!.copyWith(
            status: CodStatus.completed,
          ),
        );
      } else if (!isCod && state.activeMeetup != null) {
        state = state.copyWith(
          activeMeetup: state.activeMeetup!.copyWith(
            status: MeetupStatus.completed,
          ),
        );
      }
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(feedbackMessage: e.message);
      return false;
    }
  }

  void clearFeedback() {
    state = state.copyWith(feedbackMessage: null);
  }
}

/// Family provider driving Cluster 9 Meetup & COD flows inside a chat thread.
final handoverControllerProvider =
    NotifierProvider.family<HandoverController, HandoverThreadState, String>(
  HandoverController.new,
);

const Object _unset = Object();
