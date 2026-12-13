import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../domain/listing_wizard_repository.dart';

/// Mock photo picker simulating camera/gallery capture for cover & highlight
/// pages (`ADR-0001`).
class MockListingPhotoPickerAdapter implements ListingPhotoPickerAdapter {
  int _counter = 1;

  @override
  Future<PickedListingPhoto?> pickListingPhoto({required bool isCover}) async {
    final idx = _counter++;
    return PickedListingPhoto(
      id: 'photo-${isCover ? 'cover' : 'hl'}-$idx',
      label: isCover ? 'Ảnh bìa trước' : 'Trang highlight #$idx',
      isCover: isCover,
      sizeKb: isCover ? 210 : 185,
    );
  }
}

/// In-memory implementation of [LocalListingDraftStore] seeding `2` drafts for
/// `05-10` while keeping a clean Drift swap seam.
class InMemoryListingDraftStore implements LocalListingDraftStore {
  InMemoryListingDraftStore({bool seedMockDrafts = true}) {
    if (!seedMockDrafts) return;
    _drafts.addAll(<ListingWizardDraft>[
      ListingWizardDraft(
        draftId: 'draft-mt1005-offline',
        mode: ListingExchangeMode.sell,
        courseCode: 'MT1005',
        title: 'Giáo trình Giải tích 2 — NXB ĐHQG',
        priceVnd: 45000,
        conditionPercent: 90,
        conditionNote: 'Bìa phẳng, chỉ sờn nhẹ gáy',
        highlightTags: const <String>[
          'Chương 2 (Tr. 45–60)',
          'Chương 4 (Tr. 112)',
        ],
        freebieDescription: 'Tặng 1 tập đề cương viết tay môn Giải tích 2',
        campusSpotIds: const <String>['cs1'],
        photos: const <PickedListingPhoto>[
          PickedListingPhoto(
            id: 'photo-seed-1',
            label: 'Ảnh bìa trước',
            isCover: true,
            sizeKb: 220,
          ),
        ],
        updatedAt: DateTime(2026, 11, 24, 14, 20),
        isOfflineFallback: true,
      ),
      ListingWizardDraft(
        draftId: 'draft-co2007-incomplete',
        mode: ListingExchangeMode.swap,
        courseCode: 'CO2007',
        title: 'Kiến trúc Máy tính MIPS & RISC-V',
        swapTargetCourse: 'Xác suất Thống kê MT2013',
        swapDeltaVnd: 5000,
        conditionPercent: 88,
        conditionNote: 'Gáy chắc, vài trang đầu có note bút chì',
        highlightTags: const <String>['Chương 3: Pipeline'],
        campusSpotIds: const <String>['cs2'],
        photos: const <PickedListingPhoto>[
          PickedListingPhoto(
            id: 'photo-seed-2',
            label: 'Ảnh bìa trước',
            isCover: true,
            sizeKb: 195,
          ),
        ],
        updatedAt: DateTime(2026, 11, 23, 21, 10),
        isOfflineFallback: false,
      ),
    ]);
  }

  final List<ListingWizardDraft> _drafts = <ListingWizardDraft>[];

  @override
  List<ListingWizardDraft> loadDrafts() =>
      List<ListingWizardDraft>.unmodifiable(_drafts);

  @override
  void saveDraft(ListingWizardDraft draft) {
    final idx = _drafts.indexWhere((e) => e.draftId == draft.draftId);
    if (idx >= 0) {
      _drafts[idx] = draft;
    } else {
      _drafts.insert(0, draft);
    }
  }

  @override
  void deleteDraft(String draftId) {
    _drafts.removeWhere((e) => e.draftId == draftId);
  }

  @override
  void clear() {
    _drafts.clear();
  }
}

/// Mock implementation of [ListingWizardRepository] covering `M-LIST-01`..`M-LIST-04`.
///
/// MOCK-API [M-LIST-01..04]: Giả lập khung giá gợi ý theo Course Code (`05-01`),
/// upload ảnh WebP `% tabular-nums` có hủy (`RB-08`) và timeout cứng `15s`
/// (`05-05` -> `05-06`), xuất bản tin khớp SV kỳ tới (`05-03`), và quản lý
/// Bản nháp / Mở bán lại 1 chạm (`05-10`).
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-01
class MockListingWizardRepository implements ListingWizardRepository {
  /// Creates a [MockListingWizardRepository].
  MockListingWizardRepository({
    required MockEnvironmentConfig Function() readEnv,
    LocalListingDraftStore? draftStore,
  }) : this._internal(readEnv, draftStore ?? InMemoryListingDraftStore());

  MockListingWizardRepository._internal(this._readEnv, this._draftStore);

  final MockEnvironmentConfig Function() _readEnv;
  final LocalListingDraftStore _draftStore;

  static const Map<String, CoursePriceGuide> _priceGuides =
      <String, CoursePriceGuide>{
    'CO2003': CoursePriceGuide(
      courseCode: 'CO2003',
      courseName: 'Cấu trúc dữ liệu & Giải thuật',
      minVnd: 35000,
      maxVnd: 55000,
      suggestedVnd: 45000,
      demandCount: 16,
    ),
    'MT1005': CoursePriceGuide(
      courseCode: 'MT1005',
      courseName: 'Giải tích 2',
      minVnd: 30000,
      maxVnd: 50000,
      suggestedVnd: 45000,
      demandCount: 14,
    ),
    'MT2013': CoursePriceGuide(
      courseCode: 'MT2013',
      courseName: 'Xác suất & Thống kê',
      minVnd: 25000,
      maxVnd: 45000,
      suggestedVnd: 35000,
      demandCount: 11,
    ),
    'CO2007': CoursePriceGuide(
      courseCode: 'CO2007',
      courseName: 'Kiến trúc Máy tính',
      minVnd: 40000,
      maxVnd: 65000,
      suggestedVnd: 50000,
      demandCount: 9,
    ),
    'PH1003': CoursePriceGuide(
      courseCode: 'PH1003',
      courseName: 'Vật lý Đại cương 1',
      minVnd: 20000,
      maxVnd: 40000,
      suggestedVnd: 30000,
      demandCount: 8,
    ),
  };

  final List<MyListingEntry> _soldListings = <MyListingEntry>[
    const MyListingEntry(
      id: 'bk-sold-01',
      courseCode: 'CO2003',
      title: 'Cấu trúc dữ liệu & Giải thuật',
      paletteName: 'blue',
      mode: ListingExchangeMode.sell,
      priceVnd: 45000,
      conditionPercent: 92,
      lifecycle: MyListingLifecycle.sold,
      statusCaption: 'Đã giao cho bạn cùng trường • 2 ngày trước',
      completedCountLabel: 'Xem đánh giá 5.0 ★',
    ),
    const MyListingEntry(
      id: 'bk-sold-mt2013',
      courseCode: 'MT2013',
      title: 'Bài tập Xác suất Thống kê (ĐHQG)',
      paletteName: 'mint',
      mode: ListingExchangeMode.swap,
      priceVnd: 0,
      conditionPercent: 89,
      lifecycle: MyListingLifecycle.sold,
      statusCaption: 'Đã đổi 1–1 tại Cơ sở 1 • Tuần trước',
      completedCountLabel: 'Xem đánh giá 5.0 ★',
    ),
  ];

  int _publishSeq = 1;

  /// MOCK-API [M-LIST-01]: Giả lập GET /api/v1/courses/{courseCode}/price-guide.
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-01
  @override
  Future<CoursePriceGuide> getSuggestedPriceRange(String courseCode) {
    final code = courseCode.trim().toUpperCase();
    return runMockCall(
      _readEnv(),
      () async =>
          _priceGuides[code] ??
          CoursePriceGuide(
            courseCode: code,
            courseName: 'Học phần $code',
            minVnd: 25000,
            maxVnd: 50000,
            suggestedVnd: 40000,
            demandCount: 7,
          ),
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-LIST-02]: Giả lập xin Presigned URL & tải ảnh WebP lên MinIO.
  ///
  /// Hỗ trợ hủy tức thì (`RB-08`), giả lập `Timeout15sException` (`05-06`),
  /// hoặc `OfflineException` giữ nguyên bản nháp cục bộ (`RB-07`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-02
  @override
  Stream<UploadProgressSnapshot> compressAndUploadPhotos(
    List<PickedListingPhoto> photos, {
    required bool Function() isCancelled,
    bool simulateTimeout15s = false,
  }) async* {
    final env = _readEnv();
    final stepDelay = env.simulatedLatency == Duration.zero
        ? Duration.zero
        : const Duration(milliseconds: 120);
    final total = photos.isEmpty ? 1 : photos.length;

    if (env.simulateOffline) {
      if (stepDelay > Duration.zero) {
        await Future<void>.delayed(stepDelay);
      }
      throw const OfflineException(
        'Mất kết nối mạng khi đang nén & tải ảnh WebP. Bản nháp đã được giữ lại an toàn.',
      );
    }

    if (isCancelled()) return;
    yield UploadProgressSnapshot(
      percent: 32,
      completedCount: 0,
      totalCount: total,
      statusLabel: 'Đang nén WebP ảnh bìa (0/$total) • 32%',
      uploadedMbLabel: 'Tập tin 0.6 MB / 1.9 MB',
    );

    if (stepDelay > Duration.zero) {
      await Future<void>.delayed(stepDelay);
    }
    if (isCancelled()) return;

    if (simulateTimeout15s) {
      throw const Timeout15sException(
        'Tải ảnh vượt quá ngưỡng an toàn 15s. Toàn bộ ảnh & thông tin được giữ trong Bản nháp.',
      );
    }

    yield UploadProgressSnapshot(
      percent: 72,
      completedCount: total > 1 ? 1 : 0,
      totalCount: total,
      statusLabel: 'Đang tối ưu & tải ảnh trang đánh dấu ($total/$total) • 72%',
      uploadedMbLabel: 'Tập tin 1.4 MB / 1.9 MB',
    );

    if (stepDelay > Duration.zero) {
      await Future<void>.delayed(stepDelay);
    }
    if (isCancelled()) return;

    yield UploadProgressSnapshot(
      percent: 100,
      completedCount: total,
      totalCount: total,
      statusLabel: 'Đã tối ưu WebP hoàn tất ($total/$total) • 100%',
      uploadedMbLabel: 'Tập tin 1.9 MB / 1.9 MB',
    );
  }

  /// MOCK-API [M-LIST-03]: Giả lập POST /api/v1/listings kèm `Idempotency-Key` (`05-03`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-03
  @override
  Future<PublishListingResult> publishListing(
    ListingWizardDraft draft, {
    String? idempotencyKey,
  }) {
    return runMockCall(
      _readEnv(),
      () async {
        final seq = _publishSeq++;
        final normalizedCode = draft.courseCode.trim().toUpperCase();
        final guide = _priceGuides[normalizedCode];
        final uploadedPhotos = draft.photos
            .map(
              (p) => p.copyWith(
                uploadedObjectKey: 'listings/mock/$normalizedCode/${p.id}.webp',
              ),
            )
            .toList(growable: false);
        final finalDraft = draft.copyWith(
          courseCode: normalizedCode,
          photos: uploadedPhotos,
          isOfflineFallback: false,
          updatedAt: DateTime.now(),
        );
        _draftStore.deleteDraft(draft.draftId);
        return PublishListingResult(
          listingId: 'bk-${normalizedCode.toLowerCase()}-new-$seq',
          draft: finalDraft,
          autoMatchedStudentsCount: guide?.demandCount ?? 14,
          campusLabel: draft.campusSpotIds.contains('cs2')
              ? 'ĐH Bách Khoa • Cơ sở 2'
              : 'ĐH Bách Khoa • Cơ sở 1',
        );
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-LIST-04]: Giả lập GET /api/v1/me/listings (`05-10`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-04
  @override
  Future<List<MyListingEntry>> fetchDraftsAndSoldListings() {
    return runMockCall(
      _readEnv(),
      () async {
        final drafts = _draftStore.loadDrafts().map((draft) {
          final isOffline = draft.isOfflineFallback;
          return MyListingEntry(
            id: draft.draftId,
            courseCode: draft.courseCode.isEmpty ? 'CHƯA CHỌN' : draft.courseCode,
            title: draft.title.isEmpty
                ? 'Bản nháp giáo trình (${draft.courseCode})'
                : draft.title,
            paletteName: draft.mode == ListingExchangeMode.swap ? 'peach' : 'sand',
            mode: draft.mode,
            priceVnd: draft.priceVnd ?? 0,
            conditionPercent: draft.conditionPercent,
            lifecycle: MyListingLifecycle.draft,
            statusCaption: isOffline
                ? 'Lưu ngoại tuyến khi quá hạn 15s • Giữ nguyên ảnh'
                : 'Bản nháp cục bộ • Chạm Tiếp tục để hoàn tất',
            draftPayload: draft,
          );
        });
        return <MyListingEntry>[...drafts, ..._soldListings];
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-LIST-04]: Giả lập POST /api/v1/listings/{id}/relist (`05-10`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-04
  @override
  Future<MyListingEntry> reopenListing(
    String listingId, {
    String? idempotencyKey,
  }) {
    return runMockCall(
      _readEnv(),
      () async {
        final idx = _soldListings.indexWhere((e) => e.id == listingId);
        if (idx < 0) {
          throw const NotFound404Exception('Không tìm thấy tin để mở bán lại.');
        }
        final item = _soldListings[idx];
        _soldListings.removeAt(idx);
        return MyListingEntry(
          id: item.id,
          courseCode: item.courseCode,
          title: item.title,
          paletteName: item.paletteName,
          mode: item.mode,
          priceVnd: item.priceVnd,
          conditionPercent: item.conditionPercent,
          lifecycle: MyListingLifecycle.active,
          statusCaption: 'Đã mở bán lại ngay trên Marketplace',
        );
      },
      requiresAuth: false,
    );
  }
}
