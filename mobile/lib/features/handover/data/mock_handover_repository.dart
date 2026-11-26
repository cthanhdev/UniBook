import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../domain/handover_repository.dart';

/// Mock evidence photo picker (`ADR-0001`) returning deterministic sample photos.
class MockHandoverEvidencePickerAdapter
    implements HandoverEvidencePickerAdapter {
  int _seq = 1;

  @override
  Future<PickedHandoverEvidencePhoto?> pickEvidencePhoto() async {
    final idx = _seq++;
    return PickedHandoverEvidencePhoto(
      id: 'ev-$idx',
      label: idx == 1 ? 'Ảnh trang highlight tr.42' : 'Ảnh đối chiếu #$idx',
      sizeKb: 240 + idx * 15,
    );
  }
}

/// Deterministic mock implementation of [HandoverRepository] for Cluster 9.
///
/// MOCK-API [M-HAND-01..06], [M-PROF-03]:
/// Thay bằng Spring Boot + STOMP implementation tại `handoverRepositoryProvider`.
class MockHandoverRepository implements HandoverRepository {
  /// Creates a [MockHandoverRepository].
  MockHandoverRepository({required this.readEnv});

  final MockEnvironmentConfig Function() readEnv;

  int _seq = 10;
  final Map<String, MeetupCardData> _meetupsById = <String, MeetupCardData>{
    'mu-seed-1': const MeetupCardData(
      meetupId: 'mu-seed-1',
      threadId: 'th-co2003-01',
      listingId: 'bk-co2003-01',
      courseCode: 'CO2003',
      title: 'Giáo trình CTDL & Giải thuật',
      priceLabel: '45.000đ tiền mặt khi kiểm tra sách',
      safePointId: 'sp-cs1-lib',
      safePointName: 'Thư viện Trung tâm • Cơ sở 1',
      scheduledAtLabel: 'Ngày mai, 14:00 (Thứ Tư)',
      status: MeetupStatus.proposed,
      isSellerView: false,
      waitedMinutes: 8,
    ),
  };

  final Map<String, CodOrderCardData> _codById = <String, CodOrderCardData>{};
  final Set<String> _reviewedTransactions = <String>{};

  static const List<CampusSafePoint> _safePoints = <CampusSafePoint>[
    CampusSafePoint(
      id: 'sp-cs1-lib',
      campusId: 'cs1',
      name: 'Thư viện Trung tâm • Cơ sở 1',
      distanceLabel: 'Cách 250m',
      safetyNote: 'Tầng 1 hoặc sảnh tự học có camera bảo vệ',
      hasCameraBadge: true,
    ),
    CampusSafePoint(
      id: 'sp-cs1-a1',
      campusId: 'cs1',
      name: 'Sảnh nhà A1 • Cơ sở 1',
      distanceLabel: 'Cách 420m',
      safetyNote: 'Khu vực văn phòng khoa & sảnh chính đông người',
      hasCameraBadge: true,
    ),
    CampusSafePoint(
      id: 'sp-cs2-ktxb',
      campusId: 'cs2',
      name: 'Căng-tin Khu B • Dĩ An',
      distanceLabel: 'Cách 680m',
      safetyNote: 'Khuôn viên KTX Khu B & Giảng đường H (bán kính 2km)',
      hasCameraBadge: false,
    ),
  ];

  /// MOCK-API [M-HAND-01]: GET /api/v1/campuses/{campusId}/safe-points (`06-04`).
  @override
  Future<List<CampusSafePoint>> fetchSafeCampusPoints({
    String campusId = 'cs1',
  }) {
    return runMockCall(
      readEnv().copyWith(simulateOffline: false),
      () async => _safePoints,
      requiresAuth: false,
    );
  }

  @override
  Future<MeetupCardData?> fetchActiveMeetup(String threadId) async {
    for (final m in _meetupsById.values.toList().reversed) {
      if (m.threadId == threadId &&
          m.status != MeetupStatus.cancelled &&
          m.status != MeetupStatus.noShowReported) {
        return m;
      }
    }
    return null;
  }

  /// MOCK-API [M-HAND-01]: POST /api/v1/meetups (`06-04`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-hand-01
  @override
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
  }) {
    return runMockCall(
      readEnv(),
      () async {
        final created = MeetupCardData(
          meetupId: 'mu-${_seq++}',
          threadId: threadId,
          listingId: listingId,
          courseCode: courseCode,
          title: title,
          priceLabel: priceLabel,
          safePointId: safePoint.id,
          safePointName: safePoint.name,
          scheduledAtLabel: scheduledAtLabel,
          status: MeetupStatus.proposed,
          isSellerView: asSellerView,
          waitedMinutes: 5,
        );
        _meetupsById[created.meetupId] = created;
        return created;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-HAND-02]: POST /api/v1/meetups/{id}/{accept|reschedule|cancel} (`06-05`, `06-11`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-hand-02
  @override
  Future<MeetupCardData> respondMeetupProposal({
    required String meetupId,
    required MeetupStatus nextStatus,
    CampusSafePoint? rescheduledPoint,
    String? rescheduledTimeLabel,
    String? idempotencyKey,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        final existing = _meetupsById[meetupId];
        if (existing == null) {
          throw const NotFound404Exception('Lịch hẹn không còn tồn tại.');
        }
        final updated = existing.copyWith(
          status: nextStatus,
          safePointId: rescheduledPoint?.id,
          safePointName: rescheduledPoint?.name,
          scheduledAtLabel: rescheduledTimeLabel,
        );
        _meetupsById[meetupId] = updated;
        return updated;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-HAND-03]: POST /api/v1/meetups/{id}/delay-ping (`06-14`).
  @override
  Future<MeetupCardData> pingMeetupDelay({
    required String meetupId,
    int delayMinutes = 10,
    String? idempotencyKey,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        final existing = _meetupsById[meetupId];
        if (existing == null) {
          throw const NotFound404Exception('Lịch hẹn không tồn tại.');
        }
        final updated = existing.copyWith(
          delayPingNote: 'Đã gửi báo tới trễ ~$delayMinutes phút cho đối phương.',
        );
        _meetupsById[meetupId] = updated;
        return updated;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-HAND-03]: POST /api/v1/meetups/{id}/cancel (atomic rollback ACTIVE `RB-05`).
  @override
  Future<MeetupCardData> cancelConfirmedMeetup({
    required String meetupId,
    String? reason,
    String? idempotencyKey,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        final existing = _meetupsById[meetupId];
        if (existing == null) {
          throw const NotFound404Exception('Lịch hẹn không tồn tại.');
        }
        final updated = existing.copyWith(status: MeetupStatus.cancelled);
        _meetupsById[meetupId] = updated;
        return updated;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-HAND-03]: POST /api/v1/meetups/{id}/no-show (`waitedMinutes >= 20`, `06-14`).
  @override
  Future<MeetupCardData> reportNoShow({
    required String meetupId,
    required int waitedMinutes,
    String? idempotencyKey,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        if (waitedMinutes < 20) {
          throw const Conflict409Exception(
            'Chỉ mở báo vắng mặt (No-show) sau ít nhất 20 phút chờ.',
          );
        }
        final existing = _meetupsById[meetupId];
        if (existing == null) {
          throw const NotFound404Exception('Lịch hẹn không tồn tại.');
        }
        final updated = existing.copyWith(
          status: MeetupStatus.noShowReported,
          waitedMinutes: waitedMinutes,
        );
        _meetupsById[meetupId] = updated;
        return updated;
      },
      requiresAuth: false,
    );
  }

  @override
  Future<CodOrderCardData?> fetchActiveCodOrder(String threadId) async {
    for (final c in _codById.values.toList().reversed) {
      if (c.threadId == threadId && c.status != CodStatus.cancelled) {
        return c;
      }
    }
    return null;
  }

  /// MOCK-API [M-HAND-04]: POST /api/v1/cod-orders (`06-09`, `0đ` deposit `RB-09`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-hand-04
  @override
  Future<CodOrderCardData> createCodRequest({
    required String threadId,
    required String listingId,
    required String courseCode,
    required String title,
    required int priceVnd,
    required String dormAddress,
    required String carrierName,
    String? idempotencyKey,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        final order = CodOrderCardData(
          orderId: 'cod-${_seq++}',
          threadId: threadId,
          listingId: listingId,
          trackingCode: 'UB-COD-84920',
          courseCode: courseCode,
          title: title,
          priceVnd: priceVnd,
          shippingFeeVnd: 15000,
          depositVnd: 0,
          coInspectionRequired: true,
          dormAddress: dormAddress,
          carrierName: carrierName,
          status: CodStatus.awaitingDropoff,
          timeline: const <CodTimelineStep>[
            CodTimelineStep(
              title: 'Đã gửi bưu cục',
              isCompleted: true,
              isActive: false,
            ),
            CodTimelineStep(
              title: 'Đang tới KTX',
              isCompleted: false,
              isActive: true,
            ),
            CodTimelineStep(
              title: 'Đồng kiểm 0đ',
              isCompleted: false,
              isActive: false,
            ),
          ],
        );
        _codById[order.orderId] = order;
        return order;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-HAND-04]: Free 100% cancel before shipper pickup (`06-09`, `RB-08`).
  @override
  Future<CodOrderCardData> cancelCodRequest({
    required String orderId,
    String? idempotencyKey,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        final existing = _codById[orderId];
        if (existing == null) {
          throw const NotFound404Exception('Không tìm thấy yêu cầu COD.');
        }
        final cancelled = existing.copyWith(status: CodStatus.cancelled);
        _codById[orderId] = cancelled;
        return cancelled;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-HAND-05]: GET /api/v1/cod-orders/{orderId} (`06-10`).
  @override
  Future<CodOrderCardData?> refreshCodTracking({
    required String orderId,
    bool simulateArrivedAtDorm = false,
  }) async {
    final existing = _codById[orderId];
    if (existing == null) return null;
    if (!simulateArrivedAtDorm) return existing;
    final updated = existing.copyWith(
      status: CodStatus.arrivedAtDorm,
      timeline: const <CodTimelineStep>[
        CodTimelineStep(
          title: 'Đã gửi bưu cục',
          isCompleted: true,
          isActive: false,
        ),
        CodTimelineStep(
          title: 'Đã tới KTX',
          isCompleted: true,
          isActive: false,
        ),
        CodTimelineStep(
          title: 'Đồng kiểm mở hộp',
          isCompleted: false,
          isActive: true,
        ),
      ],
    );
    _codById[orderId] = updated;
    return updated;
  }

  /// MOCK-API [M-HAND-06]: POST /api/v1/cod-orders/{id}/reject-return (`06-15`, `feeChargedVnd == 0`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-hand-06
  @override
  Future<({CodOrderCardData order, int feeChargedVnd, String ticketId})>
      rejectCodCoInspection({
    required String orderId,
    required CodRejectReason reason,
    required List<PickedHandoverEvidencePhoto> evidencePhotos,
    String? note,
    String? idempotencyKey,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        if (evidencePhotos.isEmpty) {
          throw const Conflict409Exception(
            'Vui lòng chụp ít nhất 1 ảnh đối chiếu trước khi trả hàng 0đ.',
          );
        }
        final existing = _codById[orderId] ??
            const CodOrderCardData(
              orderId: 'cod-84920',
              threadId: 'th-co2003-01',
              listingId: 'bk-co2003-01',
              trackingCode: 'UB-COD-84920',
              courseCode: 'CO2003',
              title: 'CTDL & Giải thuật (CO2003)',
              priceVnd: 45000,
              shippingFeeVnd: 15000,
              depositVnd: 0,
              coInspectionRequired: true,
              dormAddress: 'Ký túc xá Khu B ĐHQG',
              carrierName: 'Viettel Post / GHTK',
              status: CodStatus.arrivedAtDorm,
              timeline: <CodTimelineStep>[],
            );
        final returned = existing.copyWith(status: CodStatus.rejectedReturned);
        _codById[orderId] = returned;
        return (
          order: returned,
          feeChargedVnd: 0,
          ticketId: 'MOD-COD-2H-${_seq++}',
        );
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-HAND-06]: POST /api/v1/handovers/{id}/confirm (`06-16`).
  @override
  Future<void> confirmHandoverComplete({
    required String handoverId,
    required String threadId,
    required bool isCod,
    required bool checklistAccepted,
    String? idempotencyKey,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        if (!checklistAccepted) {
          throw const Conflict409Exception(
            'Cần tích đủ các mục kiểm tra trước khi xác nhận.',
          );
        }
        if (isCod && _codById.containsKey(handoverId)) {
          _codById[handoverId] =
              _codById[handoverId]!.copyWith(status: CodStatus.completed);
        } else if (!isCod && _meetupsById.containsKey(handoverId)) {
          _meetupsById[handoverId] = _meetupsById[handoverId]!
              .copyWith(status: MeetupStatus.completed);
        }
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-PROF-03]: POST /api/v1/reviews (`07-03`, `06-11`, chống trùng 409).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-prof-03
  @override
  Future<SubmittedReviewResult> submitTransactionReview(
    TransactionReviewPayload payload, {
    String? idempotencyKey,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        final dedupKey = '${payload.transactionId}:${payload.isRatingBuyer}';
        if (_reviewedTransactions.contains(dedupKey)) {
          throw const Conflict409Exception(
            'Bạn đã gửi đánh giá cho giao dịch này rồi.',
          );
        }
        _reviewedTransactions.add(dedupKey);
        return SubmittedReviewResult(
          reviewId: 'rev-${_seq++}',
          createdAtLabel: 'Vừa xong',
        );
      },
      requiresAuth: false,
    );
  }
}
