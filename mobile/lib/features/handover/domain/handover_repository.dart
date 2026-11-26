/// Campus safe meeting point within 2km (`06-04`, `M-HAND-01`).
class CampusSafePoint {
  /// Creates a [CampusSafePoint].
  const CampusSafePoint({
    required this.id,
    required this.campusId,
    required this.name,
    required this.distanceLabel,
    required this.safetyNote,
    this.hasCameraBadge = false,
  });

  final String id;
  final String campusId;
  final String name;
  final String distanceLabel;
  final String safetyNote;
  final bool hasCameraBadge;
}

/// Lifecycle of a Campus Meetup appointment (`06-05`, `06-11`, `06-14`).
enum MeetupStatus {
  proposed,
  confirmed,
  rescheduled,
  cancelled,
  noShowReported,
  completed,
}

/// Interactive Campus Meetup card data inside Safe Chat (`06-05`, `06-11`, `06-14`).
class MeetupCardData {
  /// Creates a [MeetupCardData].
  const MeetupCardData({
    required this.meetupId,
    required this.threadId,
    required this.listingId,
    required this.courseCode,
    required this.title,
    required this.priceLabel,
    required this.safePointId,
    required this.safePointName,
    required this.scheduledAtLabel,
    required this.status,
    required this.isSellerView,
    this.waitedMinutes = 5,
    this.delayPingNote,
    this.peerBuyerName = 'Nguyễn Minh Anh',
    this.peerBuyerCohort = 'ĐH Bách Khoa (K22)',
  });

  final String meetupId;
  final String threadId;
  final String listingId;
  final String courseCode;
  final String title;
  final String priceLabel;
  final String safePointId;
  final String safePointName;
  final String scheduledAtLabel;
  final MeetupStatus status;
  final bool isSellerView;
  final int waitedMinutes;
  final String? delayPingNote;
  final String peerBuyerName;
  final String peerBuyerCohort;

  MeetupCardData copyWith({
    String? safePointId,
    String? safePointName,
    String? scheduledAtLabel,
    MeetupStatus? status,
    bool? isSellerView,
    int? waitedMinutes,
    Object? delayPingNote = _unset,
  }) {
    return MeetupCardData(
      meetupId: meetupId,
      threadId: threadId,
      listingId: listingId,
      courseCode: courseCode,
      title: title,
      priceLabel: priceLabel,
      safePointId: safePointId ?? this.safePointId,
      safePointName: safePointName ?? this.safePointName,
      scheduledAtLabel: scheduledAtLabel ?? this.scheduledAtLabel,
      status: status ?? this.status,
      isSellerView: isSellerView ?? this.isSellerView,
      waitedMinutes: waitedMinutes ?? this.waitedMinutes,
      delayPingNote: delayPingNote == _unset
          ? this.delayPingNote
          : delayPingNote as String?,
      peerBuyerName: peerBuyerName,
      peerBuyerCohort: peerBuyerCohort,
    );
  }
}

/// Lifecycle of a zero-deposit Co-Inspection COD shipment (`06-09`, `06-10`, `06-15`).
enum CodStatus {
  awaitingDropoff,
  inTransit,
  arrivedAtDorm,
  completed,
  rejectedReturned,
  cancelled,
}

/// Step node inside `06-10` horizontal COD tracking timeline.
class CodTimelineStep {
  /// Creates a [CodTimelineStep].
  const CodTimelineStep({
    required this.title,
    required this.isCompleted,
    required this.isActive,
  });

  final String title;
  final bool isCompleted;
  final bool isActive;
}

/// Co-Inspection COD order card (`06-09`, `06-10`, `M-HAND-04..05`).
class CodOrderCardData {
  /// Creates a [CodOrderCardData].
  const CodOrderCardData({
    required this.orderId,
    required this.threadId,
    required this.listingId,
    required this.trackingCode,
    required this.courseCode,
    required this.title,
    required this.priceVnd,
    required this.shippingFeeVnd,
    this.depositVnd = 0,
    this.coInspectionRequired = true,
    required this.dormAddress,
    required this.carrierName,
    required this.status,
    required this.timeline,
  }) : assert(depositVnd == 0, 'RB-09 forbids COD deposits'),
       assert(coInspectionRequired, 'RB-09 enforces mandatory co-inspection');

  final String orderId;
  final String threadId;
  final String listingId;
  final String trackingCode;
  final String courseCode;
  final String title;
  final int priceVnd;
  final int shippingFeeVnd;
  final int depositVnd;
  final bool coInspectionRequired;
  final String dormAddress;
  final String carrierName;
  final CodStatus status;
  final List<CodTimelineStep> timeline;

  int get totalCodVnd => priceVnd + shippingFeeVnd;

  CodOrderCardData copyWith({
    CodStatus? status,
    List<CodTimelineStep>? timeline,
  }) {
    return CodOrderCardData(
      orderId: orderId,
      threadId: threadId,
      listingId: listingId,
      trackingCode: trackingCode,
      courseCode: courseCode,
      title: title,
      priceVnd: priceVnd,
      shippingFeeVnd: shippingFeeVnd,
      depositVnd: 0,
      coInspectionRequired: true,
      dormAddress: dormAddress,
      carrierName: carrierName,
      status: status ?? this.status,
      timeline: timeline ?? this.timeline,
    );
  }
}

/// Reasons for 0đ COD co-inspection rejection & return (`06-15`, `M-HAND-06`).
enum CodRejectReason {
  wrongConditionPercent('Độ mới thực tế thấp hơn cam kết (92%)'),
  missingPagesOrPirated('Thiếu trang hoặc nghi ngờ sách photo lậu'),
  wrongCourseOrMissingFreebie('Sai mã môn học / thiếu tài liệu kèm');

  const CodRejectReason(this.label);

  final String label;
}

/// Picked evidence image metadata for COD co-inspection rejection (`06-15`).
class PickedHandoverEvidencePhoto {
  /// Creates a [PickedHandoverEvidencePhoto].
  const PickedHandoverEvidencePhoto({
    required this.id,
    required this.label,
    required this.sizeKb,
  });

  final String id;
  final String label;
  final int sizeKb;
}

/// OS Adapter seam for picking/capturing COD rejection evidence (`ADR-0001`).
abstract interface class HandoverEvidencePickerAdapter {
  /// Picks 1 evidence photo from camera/gallery.
  Future<PickedHandoverEvidencePhoto?> pickEvidencePhoto();
}

/// Payload for submitting a 1-5★ two-way transaction review (`07-03`, `06-11`, `M-PROF-03`).
class TransactionReviewPayload {
  /// Creates a [TransactionReviewPayload].
  const TransactionReviewPayload({
    required this.transactionId,
    required this.targetUserId,
    required this.targetUserName,
    required this.isRatingBuyer,
    required this.stars,
    required this.quickTags,
    required this.comment,
  });

  final String transactionId;
  final String targetUserId;
  final String targetUserName;
  final bool isRatingBuyer;
  final int stars;
  final List<String> quickTags;
  final String comment;
}

/// Server receipt returned by `M-PROF-03`.
class SubmittedReviewResult {
  /// Creates a [SubmittedReviewResult].
  const SubmittedReviewResult({
    required this.reviewId,
    required this.createdAtLabel,
  });

  final String reviewId;
  final String createdAtLabel;
}

/// Clean repository contract covering `M-HAND-01..06` and `M-PROF-03`.
abstract interface class HandoverRepository {
  /// Loads verified campus meetup locations within 2km (`06-04`, `M-HAND-01`).
  Future<List<CampusSafePoint>> fetchSafeCampusPoints({String campusId = 'cs1'});

  /// Loads any active meetup card associated with [threadId].
  Future<MeetupCardData?> fetchActiveMeetup(String threadId);

  /// Sends a new campus meetup proposal (`06-04`, `M-HAND-01`).
  Future<MeetupCardData> proposeCampusMeetup({
    required String threadId,
    required String listingId,
    required String courseCode,
    required String title,
    required String priceLabel,
    required CampusSafePoint safePoint,
    required String scheduledAtLabel,
    bool asSellerView = false,
    String? idempotencyKey,
  });

  /// Seller/Buyer responds to a proposed meetup (`06-05`, `06-11`, `M-HAND-02`).
  Future<MeetupCardData> respondMeetupProposal({
    required String meetupId,
    required MeetupStatus nextStatus,
    CampusSafePoint? rescheduledPoint,
    String? rescheduledTimeLabel,
    String? idempotencyKey,
  });

  /// Quick ~10 min delay ping (`06-14`, `M-HAND-03`).
  Future<MeetupCardData> pingMeetupDelay({
    required String meetupId,
    int delayMinutes = 10,
    String? idempotencyKey,
  });

  /// Cancels confirmed meetup and atomically restores listing to ACTIVE (`RB-05`, `M-HAND-03`).
  Future<MeetupCardData> cancelConfirmedMeetup({
    required String meetupId,
    String? reason,
    String? idempotencyKey,
  });

  /// Reports No-show (valid only when [waitedMinutes] >= 20) and unlocks listing (`06-14`, `M-HAND-03`).
  Future<MeetupCardData> reportNoShow({
    required String meetupId,
    required int waitedMinutes,
    String? idempotencyKey,
  });

  /// Loads any active Co-Inspection COD shipment associated with [threadId].
  Future<CodOrderCardData?> fetchActiveCodOrder(String threadId);

  /// Creates a 0đ deposit mandatory co-inspection COD order (`06-09`, `M-HAND-04`).
  Future<CodOrderCardData> createCodRequest({
    required String threadId,
    required String listingId,
    required String courseCode,
    required String title,
    required int priceVnd,
    required String dormAddress,
    required String carrierName,
    String? idempotencyKey,
  });

  /// Free 100% cancel before shipper pickup (`06-09`, `RB-08`, `M-HAND-04`).
  Future<CodOrderCardData> cancelCodRequest({
    required String orderId,
    String? idempotencyKey,
  });

  /// Fetches/simulates COD tracking progression (`06-10`, `M-HAND-05`).
  Future<CodOrderCardData?> refreshCodTracking({
    required String orderId,
    bool simulateArrivedAtDorm = false,
  });

  /// Rejects COD co-inspection with 0đ fee + 1-3 photos & opens 2h moderation ticket (`06-15`, `M-HAND-06`).
  Future<({CodOrderCardData order, int feeChargedVnd, String ticketId})>
      rejectCodCoInspection({
    required String orderId,
    required CodRejectReason reason,
    required List<PickedHandoverEvidencePhoto> evidencePhotos,
    String? note,
    String? idempotencyKey,
  });

  /// Completes Tier 3 friction handover confirmation (`06-16`, `M-HAND-06`).
  Future<void> confirmHandoverComplete({
    required String handoverId,
    required String threadId,
    required bool isCod,
    required bool checklistAccepted,
    String? idempotencyKey,
  });

  /// Submits 1-5★ two-way review (`07-03`, `06-11`, `M-PROF-03`) with anti-duplicate protection.
  Future<SubmittedReviewResult> submitTransactionReview(
    TransactionReviewPayload payload, {
    String? idempotencyKey,
  });
}

const Object _unset = Object();
