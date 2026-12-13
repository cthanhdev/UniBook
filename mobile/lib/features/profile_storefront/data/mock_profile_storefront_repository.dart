import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../../listing_wizard/domain/listing_wizard_repository.dart';
import '../domain/profile_storefront_repository.dart';

/// In-memory offline cache for `07-10` Student Profile Read-Only Cache.
class InMemoryLocalProfileCache implements LocalProfileCache {
  /// Creates an [InMemoryLocalProfileCache]. Only seeds mock profile data
  /// when [seedMockProfile] is `true` (`AUD-21`).
  InMemoryLocalProfileCache({bool seedMockProfile = true})
      : _cached = seedMockProfile ? _mockSeedProfile : null;

  static const StudentProfileSummary _mockSeedProfile = StudentProfileSummary(
    userId: 'usr-minhanh-01',
    displayName: 'Nguyễn Minh Anh',
    initials: 'MA',
    universityBadge: 'Đã xác minh SV • ĐH Bách Khoa (K22)',
    isVerified: true,
    ratingAvg: 4.9,
    reviewCount: 16,
    semesterLabel: 'Kỳ 2 Năm học 2024-2025',
    activeCount: 3,
    soldCount: 2,
    favoriteCount: 3,
    featuredListingTitle: 'Giáo trình Giải tích 2 • 45.000đ',
    featuredCourseCode: 'MT1005',
    featuredPriceLabel: '45.000đ',
    featuredConditionPercent: 90,
  );

  StudentProfileSummary? _cached;

  @override
  StudentProfileSummary? readProfile() => _cached;

  @override
  void saveProfile(StudentProfileSummary summary) {
    _cached = summary;
  }

  @override
  void clear() {
    _cached = null;
  }
}

/// Mock implementation of [ProfileStorefrontRepository] covering `M-PROF-01`,
/// `M-PROF-02`, `M-PROF-04`, `M-LIST-01` (update), and `M-LIST-04` (storefront
/// 4 tabs, hide, soft-delete 30d, restore, permanent delete).
class MockProfileStorefrontRepository implements ProfileStorefrontRepository {
  /// Creates a [MockProfileStorefrontRepository].
  MockProfileStorefrontRepository({
    required this.readEnv,
    required this.draftStore,
    LocalProfileCache? profileCache,
  }) : _profileCache = profileCache ?? InMemoryLocalProfileCache();

  final MockEnvironmentConfig Function() readEnv;
  final LocalListingDraftStore draftStore;
  final LocalProfileCache _profileCache;

  final List<StorefrontListingItem> _items = <StorefrontListingItem>[
    const StorefrontListingItem(
      id: 'bk-mt1005-active',
      courseCode: 'MT1005',
      title: 'Giáo trình Giải tích 2 — NXB ĐHQG',
      paletteName: 'blue',
      mode: ListingExchangeMode.sell,
      priceVnd: 45000,
      conditionPercent: 90,
      tab: StorefrontTab.active,
      freebieSummary: 'Tặng đề cương',
      viewsCount: 48,
      likesCount: 9,
      statusCaption: 'Đang mở bán • 48 lượt xem',
      photos: <PickedListingPhoto>[
        PickedListingPhoto(
          id: 'ph-mt-1',
          label: 'Bìa trước',
          isCover: true,
          sizeKb: 205,
        ),
        PickedListingPhoto(
          id: 'ph-mt-2',
          label: 'Tr. 45–60',
          isCover: false,
          sizeKb: 180,
        ),
        PickedListingPhoto(
          id: 'ph-mt-3',
          label: 'Tr. 112',
          isCover: false,
          sizeKb: 170,
        ),
      ],
      highlightTags: <String>[
        'Chương 2 (Tr. 45–60)',
        'Chương 4 (Tr. 112)',
      ],
    ),
    const StorefrontListingItem(
      id: 'bk-co2003-locked',
      courseCode: 'CO2003',
      title: 'Cấu trúc dữ liệu & Giải thuật (Đang có lịch hẹn)',
      paletteName: 'mint',
      mode: ListingExchangeMode.sell,
      priceVnd: 50000,
      conditionPercent: 92,
      tab: StorefrontTab.active,
      highlightSummary: 'Highlight Ch. 2–3',
      viewsCount: 64,
      likesCount: 14,
      hasActiveDeal: true,
      statusCaption: 'Đang có lịch hẹn Campus Meetup tại CS1',
      photos: <PickedListingPhoto>[
        PickedListingPhoto(
          id: 'ph-co-1',
          label: 'Bìa trước',
          isCover: true,
          sizeKb: 210,
        ),
      ],
      highlightTags: <String>['Chương 2 (Tr. 42–48)'],
    ),
    const StorefrontListingItem(
      id: 'bk-ph1003-swap',
      courseCode: 'PH1003',
      title: 'Vật lý Đại cương 1 — ĐH Bách Khoa',
      paletteName: 'peach',
      mode: ListingExchangeMode.swap,
      priceVnd: 0,
      conditionPercent: 88,
      tab: StorefrontTab.active,
      highlightSummary: 'Highlight Chương 1–3',
      viewsCount: 31,
      likesCount: 5,
      statusCaption: 'Trao đổi 1–1',
      photos: <PickedListingPhoto>[
        PickedListingPhoto(
          id: 'ph-ph-1',
          label: 'Bìa trước',
          isCover: true,
          sizeKb: 195,
        ),
      ],
      highlightTags: <String>['Chương 1–3 (Tr. 18–34)'],
    ),
    const StorefrontListingItem(
      id: 'bk-sold-mt2013',
      courseCode: 'MT2013',
      title: 'Bài tập Xác suất Thống kê (ĐHQG)',
      paletteName: 'mint',
      mode: ListingExchangeMode.swap,
      priceVnd: 0,
      conditionPercent: 89,
      tab: StorefrontTab.sold,
      statusCaption: 'Đã đổi 1–1 tại Cơ sở 1 • Tuần trước',
      completedRatingLabel: 'Xem đánh giá 5.0 ★',
    ),
    const StorefrontListingItem(
      id: 'bk-sold-co2007',
      courseCode: 'CO2007',
      title: 'Kiến trúc Máy tính — Tài liệu ôn tập',
      paletteName: 'sand',
      mode: ListingExchangeMode.sell,
      priceVnd: 40000,
      conditionPercent: 91,
      tab: StorefrontTab.sold,
      statusCaption: 'Đã giao COD đồng kiểm • 4 ngày trước',
      completedRatingLabel: 'Xem đánh giá 5.0 ★',
    ),
    const StorefrontListingItem(
      id: 'bk-trash-mt1005',
      courseCode: 'MT1005',
      title: 'Giáo trình Giải tích 2 — NXB ĐHQG',
      paletteName: 'blue',
      mode: ListingExchangeMode.sell,
      priceVnd: 45000,
      conditionPercent: 90,
      tab: StorefrontTab.trash,
      daysRemainingInTrash: 29,
      statusCaption: 'Còn 29 ngày để khôi phục',
    ),
    const StorefrontListingItem(
      id: 'bk-trash-ph1003',
      courseCode: 'PH1003',
      title: 'Vật lý Đại cương 1 — ĐH Bách Khoa',
      paletteName: 'peach',
      mode: ListingExchangeMode.swap,
      priceVnd: 0,
      conditionPercent: 85,
      tab: StorefrontTab.trash,
      highlightSummary: 'Highlight Ch. 1–4',
      daysRemainingInTrash: 12,
      statusCaption: 'Còn 12 ngày để khôi phục',
    ),
  ];

  static const List<StudentReviewItem> _seedReviews = <StudentReviewItem>[
    StudentReviewItem(
      id: 'rev-1',
      reviewerName: 'Nguyễn Minh Anh',
      reviewerInitials: 'MA',
      reviewerCohortBadge: 'Đã xác minh SV • K22',
      rating: 5.0,
      timeAgoLabel: '2 ngày trước',
      courseCode: 'CO2003',
      handoffBadgeLabel: 'Thư viện CS1',
      isSwap: false,
      isSellerRole: true,
      comment:
          'Giao sách đúng giờ tại Thư viện CS1, sách bọc kỹ và tặng kèm tập đề cương viết tay rất chi tiết!',
    ),
    StudentReviewItem(
      id: 'rev-2',
      reviewerName: 'Lê Thu Hà',
      reviewerInitials: 'LH',
      reviewerCohortBadge: 'Đã xác minh SV • K22',
      rating: 5.0,
      timeAgoLabel: '1 tuần trước',
      courseCode: 'MT2013',
      handoffBadgeLabel: 'Đổi sách • Sảnh A1',
      isSwap: true,
      isSellerRole: true,
      comment:
          'Đổi cuốn Xác suất Thống kê nhanh gọn, highlight rõ ràng dễ ôn thi giữa kỳ.',
    ),
    StudentReviewItem(
      id: 'rev-3',
      reviewerName: 'Phạm Quốc Bảo',
      reviewerInitials: 'QB',
      reviewerCohortBadge: 'Đã xác minh SV • K23',
      rating: 4.8,
      timeAgoLabel: '2 tuần trước',
      courseCode: 'PH1003',
      handoffBadgeLabel: 'COD đồng kiểm KTX',
      isSwap: false,
      isSellerRole: false,
      comment:
          'Nhận đồng kiểm KTX đúng mô tả mới 88%, nhắn tin phản hồi rất nhanh và lịch sự.',
    ),
  ];

  /// MOCK-API [M-PROF-01]: Giả lập GET /api/v1/me/profile (`07-01`, `07-08`..`10`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-prof-01
  @override
  Future<StudentProfileSummary> fetchMyProfile({
    bool simulateNewMemberEmpty = false,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        if (simulateNewMemberEmpty) {
          return const StudentProfileSummary(
            userId: 'usr-minhanh-01',
            displayName: 'Nguyễn Minh Anh',
            initials: 'MA',
            universityBadge: 'Đã xác minh SV • ĐH Bách Khoa (K22)',
            isVerified: true,
            ratingAvg: 0.0,
            reviewCount: 0,
            semesterLabel: 'Thành viên mới • Chưa có đánh giá',
            activeCount: 0,
            soldCount: 0,
            favoriteCount: 0,
          );
        }
        final active =
            _items.where((e) => e.tab == StorefrontTab.active).toList();
        final soldCount =
            _items.where((e) => e.tab == StorefrontTab.sold).length;
        final featured = active.isNotEmpty ? active.first : null;
        final summary = StudentProfileSummary(
          userId: 'usr-minhanh-01',
          displayName: 'Nguyễn Minh Anh',
          initials: 'MA',
          universityBadge: 'Đã xác minh SV • ĐH Bách Khoa (K22)',
          isVerified: true,
          ratingAvg: 4.9,
          reviewCount: 16,
          semesterLabel: 'Kỳ 2 Năm học 2024-2025',
          activeCount: active.length,
          soldCount: soldCount,
          favoriteCount: 3,
          featuredListingTitle: featured?.title,
          featuredCourseCode: featured?.courseCode,
          featuredPriceLabel: featured != null && featured.priceVnd > 0
              ? _formatVnd(featured.priceVnd)
              : 'Đổi 1–1',
          featuredConditionPercent: featured?.conditionPercent,
        );
        _profileCache.saveProfile(summary);
        return summary;
      },
      requiresAuth: false,
    );
  }

  @override
  StudentProfileSummary? loadCachedProfile() => _profileCache.readProfile();

  /// MOCK-API [M-LIST-04]: Giả lập GET /api/v1/me/listings (hợp nhất 4 tab `ACTIVE|DRAFT|SOLD|TRASH`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-04
  @override
  Future<List<StorefrontListingItem>> fetchStorefrontListings() {
    return runMockCall(
      readEnv(),
      () async {
        final draftEntries = draftStore.loadDrafts().map((draft) {
          return StorefrontListingItem(
            id: draft.draftId,
            courseCode: draft.courseCode.isEmpty ? 'CHƯA CHỌN' : draft.courseCode,
            title: draft.title.isEmpty
                ? 'Bản nháp giáo trình (${draft.courseCode})'
                : draft.title,
            paletteName:
                draft.mode == ListingExchangeMode.swap ? 'peach' : 'sand',
            mode: draft.mode,
            priceVnd: draft.priceVnd ?? 0,
            conditionPercent: draft.conditionPercent,
            tab: StorefrontTab.draft,
            statusCaption: draft.isOfflineFallback
                ? 'Lưu ngoại tuyến khi quá hạn 15s • Giữ nguyên ảnh'
                : 'Bản nháp cục bộ • Chạm Tiếp tục để hoàn tất',
            photos: draft.photos,
            highlightTags: draft.highlightTags,
            draftPayload: draft,
          );
        });
        return <StorefrontListingItem>[..._items, ...draftEntries];
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-LIST-01]: Giả lập PATCH /api/v1/listings/{id} (`05-09`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-01
  @override
  Future<StorefrontListingItem> updateStorefrontListing({
    required String listingId,
    required int priceVnd,
    required List<PickedListingPhoto> photos,
    required List<String> highlightTags,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        final idx = _items.indexWhere((e) => e.id == listingId);
        if (idx < 0) {
          throw const NotFound404Exception(
            'Không tìm thấy tin đăng để cập nhật.',
          );
        }
        final updated = _items[idx].copyWith(
          priceVnd: priceVnd,
          photos: photos,
          highlightTags: highlightTags,
          statusCaption: 'Đã cập nhật thông tin tin đăng',
        );
        _items[idx] = updated;
        return updated;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-LIST-04]: Giả lập PATCH /api/v1/listings/{id}/state (`isHidden`, `05-09`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-04
  @override
  Future<StorefrontListingItem> setListingHidden({
    required String listingId,
    required bool hidden,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        final idx = _items.indexWhere((e) => e.id == listingId);
        if (idx < 0) {
          throw const NotFound404Exception('Không tìm thấy tin đăng.');
        }
        final updated = _items[idx].copyWith(
          isHidden: hidden,
          statusCaption:
              hidden ? 'Đang tạm ẩn khỏi trang Khám phá' : 'Đang mở bán',
        );
        _items[idx] = updated;
        return updated;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-LIST-04]: Giả lập đánh dấu Đã bán/Đổi hoặc Mở bán lại 1 chạm (`07-02`, `05-10`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-04
  @override
  Future<StorefrontListingItem> markListingSold({
    required String listingId,
    required bool sold,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        final idx = _items.indexWhere((e) => e.id == listingId);
        if (idx < 0) {
          throw const NotFound404Exception('Không tìm thấy tin đăng.');
        }
        final updated = _items[idx].copyWith(
          tab: sold ? StorefrontTab.sold : StorefrontTab.active,
          isHidden: false,
          statusCaption: sold
              ? 'Đã đánh dấu bán/đổi thành công'
              : 'Đang mở bán lại ngay trên Marketplace',
        );
        _items[idx] = updated;
        return updated;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-LIST-04]: Giả lập DELETE /api/v1/listings/{id} (xóa mềm `30 ngày` `RB-03`, chặn `409` nếu đang có giao dịch active `RB-05`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-04
  @override
  Future<StorefrontListingItem> softDeleteListing(String listingId) {
    return runMockCall(
      readEnv(),
      () async {
        final idx = _items.indexWhere((e) => e.id == listingId);
        if (idx < 0) {
          throw const NotFound404Exception('Không tìm thấy tin đăng.');
        }
        final target = _items[idx];
        if (target.hasActiveDeal) {
          throw const Conflict409Exception(
            'Tin này đang có lịch hẹn Campus Meetup hoặc COD đang xử lý. Hãy hủy lịch hẹn trước khi xóa.',
          );
        }
        final trashed = target.copyWith(
          tab: StorefrontTab.trash,
          daysRemainingInTrash: 30,
          statusCaption: 'Còn 30 ngày để khôi phục',
        );
        _items[idx] = trashed;
        return trashed;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-LIST-04]: Giả lập POST /api/v1/listings/{id}/restore (`05-11` Tier 2).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-04
  @override
  Future<StorefrontListingItem> restoreFromTrash(String listingId) {
    return runMockCall(
      readEnv(),
      () async {
        final idx = _items.indexWhere((e) => e.id == listingId);
        if (idx < 0) {
          throw const NotFound404Exception('Không tìm thấy tin trong thùng rác.');
        }
        final restored = _items[idx].copyWith(
          tab: StorefrontTab.active,
          isHidden: false,
          statusCaption: 'Đã khôi phục về Đang mở bán',
        );
        _items[idx] = restored;
        return restored;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-LIST-04]: Giả lập DELETE /api/v1/listings/{id}/permanent (`05-11` Tier 3 Friction Confirm).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-04
  @override
  Future<void> permanentlyDeleteListing({
    required String listingId,
    required String confirmCourseCode,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        final idx = _items.indexWhere((e) => e.id == listingId);
        if (idx < 0) {
          throw const NotFound404Exception('Không tìm thấy tin trong thùng rác.');
        }
        final item = _items[idx];
        if (confirmCourseCode.trim().toUpperCase() !=
            item.courseCode.toUpperCase()) {
          throw ValidationApiException(
            fieldErrors: <String, String>{
              'confirmCourseCode':
                  'Mã môn chưa khớp. Nhập chính xác "${item.courseCode}" để xác nhận.',
            },
          );
        }
        _items.removeAt(idx);
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-PROF-02]: Giả lập GET /api/v1/users/{userId}/public-profile (`07-06`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-prof-02
  @override
  Future<PublicSellerProfileData> fetchPublicSellerProfile(
    String sellerId, {
    bool simulateNotFound404 = false,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        if (simulateNotFound404) {
          throw NotFound404Exception(
            'Hồ sơ người bán không còn khả dụng.',
            sellerId,
          );
        }
        return const PublicSellerProfileData(
          sellerId: 'usr-nam-01',
          displayName: 'Trần Hoàng Nam',
          initials: 'TN',
          campusCohortBadge: 'Đã xác minh SV • ĐH Bách Khoa (K21)',
          isVerified: true,
          ratingAvg: 4.9,
          reviewCount: 18,
          completedDealsCount: 22,
          updatedAgoLabel: 'Cập nhật 2 giờ trước',
          activeListings: <StorefrontListingItem>[
            StorefrontListingItem(
              id: 'bk-co2003-01',
              courseCode: 'CO2003',
              title: 'Giáo trình CTDL & Giải thuật (CO2003)',
              paletteName: 'blue',
              mode: ListingExchangeMode.sell,
              priceVnd: 45000,
              conditionPercent: 92,
              tab: StorefrontTab.active,
              freebieSummary: 'Tặng đề cương',
            ),
            StorefrontListingItem(
              id: 'bk-mt2013-02',
              courseCode: 'MT2013',
              title: 'Xác suất Thống kê Kỹ thuật',
              paletteName: 'sand',
              mode: ListingExchangeMode.sell,
              priceVnd: 35000,
              conditionPercent: 85,
              tab: StorefrontTab.active,
            ),
          ],
          recentReviews: _seedReviews,
        );
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-PROF-04]: Giả lập GET /api/v1/users/{userId}/reviews (`08-04`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-prof-04
  @override
  Future<StudentReviewsData> fetchStudentReviews(
    String sellerId, {
    bool simulatePartialError = false,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        return StudentReviewsData(
          sellerId: sellerId,
          ratingAvg: 4.9,
          totalCount: 18,
          fiveStarCount: 16,
          fourStarCount: 2,
          sellerRoleCount: 14,
          buyerRoleCount: 4,
          swapCount: 5,
          items: simulatePartialError ? const <StudentReviewItem>[] : _seedReviews,
          partialErrorMessage: simulatePartialError
              ? 'Không thể tải danh sách nhận xét chi tiết lúc này. Điểm sao tổng hợp vẫn chính xác.'
              : null,
        );
      },
      requiresAuth: false,
    );
  }

  String _formatVnd(int vnd) {
    final digits = vnd.toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final rem = digits.length - i;
      buf.write(digits[i]);
      if (rem > 1 && rem % 3 == 1) {
        buf.write('.');
      }
    }
    buf.write('đ');
    return buf.toString();
  }
}
