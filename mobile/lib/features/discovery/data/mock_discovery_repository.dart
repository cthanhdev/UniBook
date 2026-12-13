import '../../../core/network/mock_environment.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/discovery_repository.dart';

/// In-memory implementation of [LocalDiscoveryCache] seeding `2` cached items
/// so `03-08` Offline Cache renders immediately while keeping a clean Drift seam.
class InMemoryLocalDiscoveryCache implements LocalDiscoveryCache {
  List<ListingSummary> _cached = <ListingSummary>[];

  @override
  List<ListingSummary> loadCachedListings() =>
      List<ListingSummary>.unmodifiable(_cached);

  @override
  void saveCachedListings(List<ListingSummary> listings) {
    _cached = List<ListingSummary>.unmodifiable(listings);
  }

  @override
  void clear() {
    _cached = <ListingSummary>[];
  }
}

/// Mock implementation of [DiscoveryRepository] covering `M-DISC-01`..`M-DISC-04`
/// and `M-PROF-05` for Batch 5 (Cluster 4).
///
/// MOCK-API [M-DISC-01..04]: Giả lập Explore Feed, Confirm-by-preview count,
/// gợi ý tự động theo Course Code Kỳ 2 (`03-03`), đăng ký thông báo mã môn
/// (`03-04` + Undo `8s`), chế độ Trường mới mở (`03-06`), và đọc cache offline
/// (`03-08`).
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-disc-01
class MockDiscoveryRepository implements DiscoveryRepository {
  /// Creates a [MockDiscoveryRepository].
  MockDiscoveryRepository({
    required MockEnvironmentConfig Function() readEnv,
    LocalDiscoveryCache? cache,
  }) : this._internal(
          readEnv,
          cache ?? InMemoryLocalDiscoveryCache(),
        );

  MockDiscoveryRepository._internal(this._readEnv, this._cache) {
    if (_cache.loadCachedListings().isEmpty) {
      _cache.saveCachedListings(_seedListings);
    }
  }

  final MockEnvironmentConfig Function() _readEnv;
  final LocalDiscoveryCache _cache;

  static const List<CampusOption> _campuses = <CampusOption>[
    CampusOption(
      id: 'all',
      shortLabel: 'Cơ sở 1 — Lý Thường Kiệt',
      fullName: 'Tất cả cơ sở gần bạn (2km)',
    ),
    CampusOption(
      id: 'cs1',
      shortLabel: 'Cơ sở 1 — Lý Thường Kiệt',
      fullName: 'Cơ sở 1 (Lý Thường Kiệt, Q.10)',
    ),
    CampusOption(
      id: 'cs2',
      shortLabel: 'Cơ sở 2 — Khu ĐHQG',
      fullName: 'Cơ sở 2 (Khu ĐHQG, Dĩ An)',
    ),
    CampusOption(
      id: 'new_campus',
      shortLabel: 'UEH — Cơ sở mới mở',
      fullName: 'Cơ sở mới mở cổng (Test 03-06 Empty)',
      isNewLaunchEmpty: true,
    ),
  ];

  static const List<CourseOption> _courseCatalog = <CourseOption>[
    CourseOption(
      code: 'CO2003',
      name: 'Cấu trúc dữ liệu & Giải thuật',
      credits: 4,
      semesterLabel: 'Kỳ 2 (2026–2027)',
      matchedListingsCount: 12,
    ),
    CourseOption(
      code: 'MT2013',
      name: 'Xác suất & Thống kê',
      credits: 3,
      semesterLabel: 'Kỳ 2 (2026–2027)',
      matchedListingsCount: 8,
    ),
    CourseOption(
      code: 'MT1005',
      name: 'Giải tích 2',
      credits: 4,
      semesterLabel: 'Kỳ 2 (2026–2027)',
      matchedListingsCount: 9,
    ),
    CourseOption(
      code: 'CO2007',
      name: 'Kiến trúc Máy tính',
      credits: 4,
      semesterLabel: 'Kỳ 2 (2026–2027)',
      matchedListingsCount: 6,
    ),
    CourseOption(
      code: 'MI1111',
      name: 'Xác suất Thống kê (Đại cương)',
      credits: 3,
      semesterLabel: 'Kỳ 2 (2026–2027)',
      matchedListingsCount: 7,
    ),
    CourseOption(
      code: 'PH1003',
      name: 'Vật lý Đại cương 1',
      credits: 4,
      semesterLabel: 'Kỳ 2 (2026–2027)',
      matchedListingsCount: 5,
    ),
  ];

  static final List<ListingSummary> _seedListings = <ListingSummary>[
    const ListingSummary(
      id: 'bk-co2003-01',
      courseCode: 'CO2003',
      title: 'Giáo trình Cấu trúc dữ liệu & Giải thuật',
      coverShortTitle: 'Data Structures & Algo',
      coverSubtitle: 'ĐH Bách Khoa HCM',
      paletteName: 'blue',
      mode: ListingExchangeMode.sell,
      priceVnd: 45000,
      conditionPercent: 92,
      highlightLabel: 'Highlight 14 tr',
      freebieLabel: 'Tặng đề cương',
      sellerName: 'Hoàng Nam',
      sellerInitials: 'HN',
      isSellerVerified: true,
      sellerRating: 4.9,
      campusId: 'cs1',
      isFavorite: true,
      isCachedOffline: true,
    ),
    const ListingSummary(
      id: 'bk-mt2013-02',
      courseCode: 'MT2013',
      title: 'Giáo trình Xác suất Thống kê',
      coverShortTitle: 'Xác suất Thống kê',
      coverSubtitle: 'Khoa Khoa Học Ứng Dụng',
      paletteName: 'mint',
      mode: ListingExchangeMode.swap,
      priceVnd: 0,
      exchangeLabel: 'Nhận trao đổi',
      conditionPercent: 88,
      highlightLabel: 'Ít đánh dấu',
      freebieLabel: 'Tặng bộ đề',
      sellerName: 'Thu Hà',
      sellerInitials: 'TH',
      isSellerVerified: true,
      sellerRating: 4.8,
      useWarmSellerAvatar: true,
      campusId: 'cs1',
      isFavorite: false,
      isCachedOffline: true,
    ),
    const ListingSummary(
      id: 'bk-co2007-03',
      courseCode: 'CO2007',
      title: 'Kiến trúc Máy tính (Kèm slide ôn thi)',
      coverShortTitle: 'Computer Architecture',
      coverSubtitle: 'Khoa KH&KT Máy Tính',
      paletteName: 'neutral',
      mode: ListingExchangeMode.sell,
      priceVnd: 50000,
      conditionPercent: 90,
      highlightLabel: 'Chưa viết',
      freebieLabel: null,
      sellerName: 'Tuấn Kiệt',
      sellerInitials: 'TK',
      isSellerVerified: true,
      sellerRating: 4.8,
      campusId: 'cs2',
      isFavorite: false,
      isCachedOffline: false,
    ),
    const ListingSummary(
      id: 'bk-mt1005-04',
      courseCode: 'MT1005',
      title: 'Giải tích 2 Bài Tập & Lời giải chi tiết',
      coverShortTitle: 'Giải tích 2',
      coverSubtitle: 'Bộ môn Toán Ứng Dụng',
      paletteName: 'sand',
      mode: ListingExchangeMode.sell,
      priceVnd: 35000,
      conditionPercent: 86,
      highlightLabel: 'Ít đánh dấu',
      freebieLabel: 'Tặng công thức',
      sellerName: 'Minh Thư',
      sellerInitials: 'MT',
      isSellerVerified: true,
      sellerRating: 5.0,
      campusId: 'cs1',
      isFavorite: false,
      isCachedOffline: false,
    ),
    const ListingSummary(
      id: 'bk-mi1111-05',
      courseCode: 'MI1111',
      title: 'Bài tập Xác suất Thống kê (Bản in đẹp)',
      coverShortTitle: 'Xác suất ĐC',
      coverSubtitle: 'Khoa Toán Tin',
      paletteName: 'peach',
      mode: ListingExchangeMode.freebie,
      priceVnd: 0,
      conditionPercent: 82,
      highlightLabel: 'Chưa viết',
      freebieLabel: 'Tặng 0đ sinh viên',
      sellerName: 'Quốc Bảo',
      sellerInitials: 'QB',
      isSellerVerified: true,
      sellerRating: 4.9,
      useWarmSellerAvatar: true,
      campusId: 'cs2',
      isFavorite: false,
      isCachedOffline: false,
    ),
    const ListingSummary(
      id: 'bk-ph1003-06',
      courseCode: 'PH1003',
      title: 'Vật lý Đại cương 1 & Tập đề thi giữa kỳ',
      coverShortTitle: 'Vật lý ĐC 1',
      coverSubtitle: 'Bộ môn Vật Lý Kỹ Thuật',
      paletteName: 'blue',
      mode: ListingExchangeMode.sell,
      priceVnd: 30000,
      conditionPercent: 95,
      highlightLabel: 'Chưa viết',
      freebieLabel: 'Tặng 5 đề thi',
      sellerName: 'Gia Huy',
      sellerInitials: 'GH',
      isSellerVerified: true,
      sellerRating: 4.9,
      campusId: 'cs1',
      isFavorite: false,
      isCachedOffline: false,
    ),
  ];

  final Set<String> _favoriteIds = <String>{
    'bk-co2003-01',
    'bk-co2007-03',
    'bk-ph1003-06',
  };
  final Set<String> _subscribedAlerts = <String>{};
  NextSemesterSettings _settings = const NextSemesterSettings();

  @override
  List<CampusOption> getCampuses() => _campuses;

  @override
  List<CourseOption> getAvailableCoursesCatalog() => _courseCatalog;

  List<ListingSummary> _applyFavorites(List<ListingSummary> source) {
    return source
        .map(
          (item) => item.copyWith(isFavorite: _favoriteIds.contains(item.id)),
        )
        .toList(growable: false);
  }

  List<ListingSummary> _filterItems(
    List<ListingSummary> source,
    DiscoveryFilter filter,
  ) {
    final normalizedQuery = filter.query.trim().toLowerCase();
    final normalizedCourseFilter = filter.courseCodeFilter?.trim().toLowerCase();

    return source.where((item) {
      if (filter.campusId == 'new_campus') {
        return false;
      }
      if (filter.campusId != 'all' && item.campusId != filter.campusId) {
        return false;
      }
      if (filter.mode != ListingExchangeMode.all && item.mode != filter.mode) {
        return false;
      }
      if (filter.minCondition85 && item.conditionPercent < 85) {
        return false;
      }
      if (filter.hasFreebie &&
          (item.freebieLabel == null || item.freebieLabel!.isEmpty)) {
        return false;
      }
      if (filter.lowHighlight &&
          !item.highlightLabel.toLowerCase().contains('chưa viết') &&
          !item.highlightLabel.toLowerCase().contains('ít đánh dấu')) {
        return false;
      }
      if (normalizedCourseFilter != null &&
          normalizedCourseFilter.isNotEmpty &&
          item.courseCode.toLowerCase() != normalizedCourseFilter) {
        return false;
      }
      if (normalizedQuery.isNotEmpty) {
        final matchTitle = item.title.toLowerCase().contains(normalizedQuery);
        final matchCode =
            item.courseCode.toLowerCase().contains(normalizedQuery);
        final matchSub =
            item.coverSubtitle.toLowerCase().contains(normalizedQuery);
        if (!matchTitle && !matchCode && !matchSub) {
          return false;
        }
      }
      return true;
    }).toList(growable: false);
  }

  /// MOCK-API [M-DISC-01]: Giả lập GET /api/v1/listings/feed (bọc filter `M-DISC-02`,
  /// Trường mới mở `03-06`, Partial Banner Error `ST-07` & cập nhật cache offline `03-08`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-disc-01
  @override
  Future<DiscoveryFeedResult> fetchExploreFeed({
    required DiscoveryFilter filter,
    required List<String> nextSemesterCourseCodes,
    int page = 0,
    int size = 20,
    bool simulateNewCampusEmpty = false,
    bool simulatePartialBannerError = false,
  }) {
    return runMockCall(
      _readEnv(),
      () async {
        final all = _applyFavorites(_seedListings);
        _cache.saveCachedListings(all);

        final isNewEmpty =
            simulateNewCampusEmpty || filter.campusId == 'new_campus';
        if (isNewEmpty) {
          return const DiscoveryFeedResult(
            items: <ListingSummary>[],
            totalCampusBooks: 0,
            nextSemesterMatchCount: 0,
            isNewCampusEmpty: true,
          );
        }

        final filtered = _filterItems(all, filter);
        final normalizedCodes =
            nextSemesterCourseCodes.map((e) => e.toUpperCase()).toSet();
        final nextSemCount = all
            .where((item) => normalizedCodes.contains(item.courseCode))
            .length;

        return DiscoveryFeedResult(
          items: filtered,
          totalCampusBooks: all.length,
          nextSemesterMatchCount: nextSemCount,
          page: page,
          size: size,
          totalElements: filtered.length,
          totalPages: 1,
          hasNext: false,
          hasPartialBannerError: simulatePartialBannerError,
        );
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-DISC-02]: Giả lập GET /api/v1/listings/search/count cho
  /// `Confirm-by-preview` trên Bottom Sheet `03-02`.
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-disc-02
  @override
  Future<int> previewFilterCount(DiscoveryFilter filter) {
    return runMockCall(
      _readEnv(),
      () async {
        final filtered = _filterItems(_seedListings, filter);
        return filtered.length;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-DISC-03]: Giả lập GET /api/v1/recommendations/next-semester
  /// gom sách theo Course Code Kỳ 2 (`03-03`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-disc-03
  @override
  Future<List<NextSemesterCourseGroup>> fetchNextSemesterRecommendations(
    List<String> courseCodes,
  ) {
    return runMockCall(
      _readEnv(),
      () async {
        final all = _applyFavorites(_seedListings);
        final groups = <NextSemesterCourseGroup>[];
        for (final rawCode in courseCodes) {
          final code = rawCode.trim().toUpperCase();
          if (code.isEmpty) continue;
          final matches = all
              .where((item) => item.courseCode.toUpperCase() == code)
              .toList(growable: false);
          final courseMeta = _courseCatalog.cast<CourseOption?>().firstWhere(
                (c) => c?.code.toUpperCase() == code,
                orElse: () => null,
              );
          groups.add(
            NextSemesterCourseGroup(
              courseCode: code,
              courseName: courseMeta?.name ?? 'Học phần $code',
              listings: matches,
            ),
          );
        }
        return groups;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-DISC-04]: Giả lập POST /api/v1/alerts/courses/{courseCode}.
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-disc-04
  @override
  Future<void> subscribeCourseAlert(String courseCode) {
    return runMockCall(
      _readEnv(),
      () async {
        _subscribedAlerts.add(courseCode.trim().toUpperCase());
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-DISC-04]: Giả lập DELETE /api/v1/alerts/courses/{courseCode} (`RB-02` Undo `8s`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-disc-04
  @override
  Future<void> unsubscribeCourseAlert(String courseCode) {
    return runMockCall(
      _readEnv(),
      () async {
        _subscribedAlerts.remove(courseCode.trim().toUpperCase());
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-PROF-05]: Giả lập GET /api/v1/me/next-semester-courses (`07-07`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-prof-05
  @override
  Future<NextSemesterSettings> fetchNextSemesterSettings() {
    return runMockCall(
      _readEnv(),
      () async => _settings,
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-PROF-05]: Giả lập PUT /api/v1/me/next-semester-courses (`07-07`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-prof-05
  @override
  Future<NextSemesterSettings> updateNextSemesterSettings(
    NextSemesterSettings settings,
  ) {
    return runMockCall(
      _readEnv(),
      () async {
        _settings = settings;
        return _settings;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-BOOK-03]: Giả lập PUT/DELETE /api/v1/favorites/{listingId} cho
  /// Optimistic UI `<100ms` + rollback tự động (`RB-06`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-book-03
  @override
  Future<void> toggleFavorite({
    required String listingId,
    required bool targetFavorite,
  }) {
    return runMockCall(
      _readEnv(),
      () async {
        if (targetFavorite) {
          _favoriteIds.add(listingId);
        } else {
          _favoriteIds.remove(listingId);
        }
      },
      requiresAuth: false,
    );
  }

  @override
  List<ListingSummary> loadOfflineSnapshot() => _cache.loadCachedListings();
}
