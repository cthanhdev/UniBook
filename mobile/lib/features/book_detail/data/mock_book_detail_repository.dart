import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../domain/book_detail_repository.dart';

/// Mock implementation of [BookDetailRepository] covering `M-BOOK-01..04`
/// for Batch 6 / Cluster 5 (`04-01` .. `04-07`).
///
/// MOCK-API [M-BOOK-01..04]: Cung cấp chi tiết minh bạch (`%` độ mới, danh sách
/// trang highlight `1.5×`, freebie, độ tin cậy người bán), gợi ý cùng mã môn khi
/// đã bán (`04-05`) / bị gỡ `404` (`04-07`), optimistic favorite `<100ms` kèm
/// rollback `RB-06`, danh sách yêu thích (`04-03` + Undo `8s`), và snapshot đọc
/// ngoại tuyến (`04-06`).
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-book-01
class MockBookDetailRepository implements BookDetailRepository {
  /// Creates a [MockBookDetailRepository].
  MockBookDetailRepository({
    required MockEnvironmentConfig Function() readEnv,
    LocalDiscoveryCache? discoveryCache,
  }) : this._internal(readEnv, discoveryCache);

  MockBookDetailRepository._internal(this._readEnv, this._discoveryCache);

  final MockEnvironmentConfig Function() _readEnv;
  final LocalDiscoveryCache? _discoveryCache;

  final Map<String, bool> _favoriteOverrides = <String, bool>{
    'bk-co2003-01': true,
    'bk-mt2013-02': true,
    'bk-sold-01': true,
  };

  final Map<String, int> _favoriteCounts = <String, int>{
    'bk-co2003-01': 19,
    'bk-mt2013-02': 11,
    'bk-co2007-03': 8,
    'bk-mt1005-04': 14,
    'bk-mi1111-05': 23,
    'bk-ph1003-06': 9,
    'bk-sold-01': 16,
  };

  static final List<BookDetailData> _seedDetails = <BookDetailData>[
    const BookDetailData(
      id: 'bk-co2003-01',
      courseCode: 'CO2003',
      courseName: 'Cấu trúc dữ liệu & Giải thuật',
      title: 'Giáo trình Cấu trúc dữ liệu & Giải thuật',
      coverShortTitle: 'Data Structures & Algo',
      coverSubtitle: 'ĐH Bách Khoa HCM',
      paletteName: 'blue',
      mode: ListingExchangeMode.sell,
      priceVnd: 45000,
      conditionPercent: 92,
      conditionSummary:
          'Gáy sách chắc chắn, không rách hay quăn góc; không thấm nước.',
      highlightSummaryLabel: 'Highlight 14 tr',
      highlightPages: <HighlightPageDetail>[
        HighlightPageDetail(
          pageRangeLabel: 'Tr. 45–60',
          chapterTitle: 'Highlight thuật toán sắp xếp & đồ thị',
          summaryNote:
              'Highlight công thức QuickSort, Dijkstra và ghi chú ví dụ hay ra thi giữa kỳ. Mực bút dạ không lem trang sau.',
          strokeSampleTitle: 'Chương 3 · QuickSort & Phân tích độ phức tạp',
          strokeFormulaLine:
              'T(n) = 2T(n/2) + Θ(n)  ⇒  O(n log n) trung bình',
          markerTone: 'peach',
          isCachedOffline: true,
        ),
        HighlightPageDetail(
          pageRangeLabel: 'Tr. 112–118',
          chapterTitle: 'Ghi chú Cây AVL & B-Tree',
          summaryNote:
              'Tóm tắt 4 phép xoay cân bằng cây AVL bằng bút mực xanh nét mảnh ở lề phải.',
          strokeSampleTitle: 'Chương 5 · Cây nhị phân tìm kiếm cân bằng',
          strokeFormulaLine:
              'BalanceFactor(u) = h(left) - h(right) ∈ {-1, 0, +1}',
          markerTone: 'sand',
          isCachedOffline: true,
        ),
      ],
      freebies: <String>[
        'Tặng đề cương ôn thi cuối kỳ viết tay (18 trang)',
        'Bộ flashcard Big-O & 6 mẫu đề thi K24',
      ],
      sellerNote:
          'Mình giữ sách rất kỹ, có thể mở xem từng trang highlight khi gặp giao nhận trực tiếp tại sảnh H1/H6.',
      sellerSummary: BookSellerSummary(
        sellerId: 'seller-hoang-nam',
        displayName: 'Hoàng Nam',
        initials: 'HN',
        universityName: 'ĐH Bách Khoa - ĐHQG TP.HCM',
        campusLabel: 'Cơ sở 1 — Lý Thường Kiệt',
        ratingAvg: 4.9,
        reviewCount: 18,
        responseRateLabel: 'Phản hồi ~8 phút',
        isVerifiedStudent: true,
      ),
      status: BookListingStatus.available,
      isFavorite: true,
      favoriteCount: 19,
    ),
    const BookDetailData(
      id: 'bk-mt2013-02',
      courseCode: 'MT2013',
      courseName: 'Xác suất & Thống kê',
      title: 'Giáo trình Xác suất Thống kê',
      coverShortTitle: 'Xác suất Thống kê',
      coverSubtitle: 'Khoa Khoa Học Ứng Dụng',
      paletteName: 'mint',
      mode: ListingExchangeMode.swap,
      priceVnd: 0,
      exchangeLabel: 'Nhận trao đổi 1–1',
      conditionPercent: 88,
      conditionSummary:
          'Bìa còn nguyên lớp cán mờ, các bảng tra phân phối chuẩn sạch đẹp.',
      highlightSummaryLabel: 'Ít đánh dấu',
      highlightPages: <HighlightPageDetail>[
        HighlightPageDetail(
          pageRangeLabel: 'Tr. 74–81',
          chapterTitle: 'Khoảng tin cậy & Kiểm định giả thuyết',
          summaryNote:
              'Gạch chân công thức phân phối Student & Chi-square ở Chương 4.',
          strokeSampleTitle: 'Chương 4 · Ước lượng khoảng tin cậy',
          strokeFormulaLine:
              'x̄ ± t(α/2, n-1) · (s / √n)  cho mẫu nhỏ σ chưa biết',
          markerTone: 'sand',
          isCachedOffline: true,
        ),
      ],
      freebies: <String>[
        'Tặng bộ đề thi giữa kỳ kèm đáp án trắc nghiệm (12 đề)',
      ],
      sellerNote:
          'Ưu tiên đổi ngang giáo trình Giải tích 2 (MT1005) hoặc Vật lý ĐC 1 khu vực Cơ sở 1.',
      sellerSummary: BookSellerSummary(
        sellerId: 'seller-thu-ha',
        displayName: 'Thu Hà',
        initials: 'TH',
        universityName: 'ĐH Bách Khoa - ĐHQG TP.HCM',
        campusLabel: 'Cơ sở 1 — Lý Thường Kiệt',
        ratingAvg: 4.8,
        reviewCount: 12,
        responseRateLabel: 'Phản hồi ~12 phút',
        isVerifiedStudent: true,
        useWarmAvatar: true,
      ),
      status: BookListingStatus.available,
      isFavorite: false,
      favoriteCount: 11,
    ),
    const BookDetailData(
      id: 'bk-co2007-03',
      courseCode: 'CO2007',
      courseName: 'Kiến trúc Máy tính',
      title: 'Kiến trúc Máy tính (Kèm slide ôn thi)',
      coverShortTitle: 'Computer Architecture',
      coverSubtitle: 'Khoa KH&KT Máy Tính',
      paletteName: 'neutral',
      mode: ListingExchangeMode.sell,
      priceVnd: 50000,
      conditionPercent: 90,
      conditionSummary: 'Trang giấy trắng đều, gần như chưa viết bút bi.',
      highlightSummaryLabel: 'Chưa viết',
      highlightPages: <HighlightPageDetail>[
        HighlightPageDetail(
          pageRangeLabel: 'Tr. 98–102',
          chapterTitle: 'Pipeline & Xử lý Hazard MIPS',
          summaryNote: 'Chỉ đánh dấu nhẹ bằng bút chì 2 trang ví dụ forwarding.',
          strokeSampleTitle: 'Chương 4 · Kiến trúc Pipeline 5 tầng',
          strokeFormulaLine: 'CPI_ideal = 1 + StallCyclesPerInstruction',
          markerTone: 'sand',
          isCachedOffline: true,
        ),
      ],
      freebies: <String>['Link/bản in slide ôn tập Datapath'],
      sellerNote: 'Giao trực tiếp tại sảnh H6 Cơ sở 2 Dĩ An các buổi chiều.',
      sellerSummary: BookSellerSummary(
        sellerId: 'seller-tuan-kiet',
        displayName: 'Tuấn Kiệt',
        initials: 'TK',
        universityName: 'ĐH Bách Khoa - ĐHQG TP.HCM',
        campusLabel: 'Cơ sở 2 — Khu ĐHQG',
        ratingAvg: 4.8,
        reviewCount: 9,
        responseRateLabel: 'Phản hồi ~15 phút',
        isVerifiedStudent: true,
      ),
      status: BookListingStatus.available,
      isFavorite: false,
      favoriteCount: 8,
    ),
    const BookDetailData(
      id: 'bk-mt1005-04',
      courseCode: 'MT1005',
      courseName: 'Giải tích 2',
      title: 'Giải tích 2 Bài Tập & Lời giải chi tiết',
      coverShortTitle: 'Giải tích 2',
      coverSubtitle: 'Bộ môn Toán Ứng Dụng',
      paletteName: 'sand',
      mode: ListingExchangeMode.sell,
      priceVnd: 35000,
      conditionPercent: 86,
      conditionSummary: 'Gáy chắc, có 6 trang bài tập giải mẫu bằng bút xanh.',
      highlightSummaryLabel: 'Ít đánh dấu',
      highlightPages: <HighlightPageDetail>[
        HighlightPageDetail(
          pageRangeLabel: 'Tr. 32–40',
          chapterTitle: 'Tích phân bội hai & Tọa độ cực',
          summaryNote:
              'Note hướng đổi biến tích phân kép và tính Jacobian nhanh.',
          strokeSampleTitle: 'Chương 2 · Đổi biến cực trong tích phân bội',
          strokeFormulaLine: '∬_D f(x, y) dx dy = ∬ f(r cos θ, r sin θ) r dr dθ',
          markerTone: 'peach',
          isCachedOffline: true,
        ),
      ],
      freebies: <String>['Tặng tờ tổng hợp công thức Giải tích 2 khổ A4'],
      sellerNote: 'Có thể kiểm tra kỹ sách trước khi nhận.',
      sellerSummary: BookSellerSummary(
        sellerId: 'seller-minh-thu',
        displayName: 'Minh Thư',
        initials: 'MT',
        universityName: 'ĐH Bách Khoa - ĐHQG TP.HCM',
        campusLabel: 'Cơ sở 1 — Lý Thường Kiệt',
        ratingAvg: 5.0,
        reviewCount: 22,
        responseRateLabel: 'Phản hồi ~5 phút',
        isVerifiedStudent: true,
      ),
      status: BookListingStatus.available,
      isFavorite: false,
      favoriteCount: 14,
    ),
    const BookDetailData(
      id: 'bk-mi1111-05',
      courseCode: 'MI1111',
      courseName: 'Xác suất Thống kê (Đại cương)',
      title: 'Bài tập Xác suất Thống kê (Bản in đẹp)',
      coverShortTitle: 'Xác suất ĐC',
      coverSubtitle: 'Khoa Toán Tin',
      paletteName: 'peach',
      mode: ListingExchangeMode.freebie,
      priceVnd: 0,
      conditionPercent: 82,
      conditionSummary:
          'Bản in rõ chữ, tặng 0đ cho sinh viên K25/K26 học lại hoặc học vượt.',
      highlightSummaryLabel: 'Chưa viết',
      highlightPages: <HighlightPageDetail>[
        HighlightPageDetail(
          pageRangeLabel: 'Tr. 12–16',
          chapterTitle: 'Công thức Bayes & Xác suất đầy đủ',
          summaryNote: 'Trang sách sạch hoàn toàn, không ghi chú.',
          strokeSampleTitle: 'Chương 1 · Định lý xác suất đầy đủ',
          strokeFormulaLine: 'P(A) = Σ P(B_i) · P(A | B_i)',
          markerTone: 'sand',
          isCachedOffline: true,
        ),
      ],
      freebies: <String>['Tặng 0đ sinh viên cùng trường'],
      sellerNote: 'Nhắn hẹn giờ lấy tại thư viện ĐHQG buổi sáng nhé.',
      sellerSummary: BookSellerSummary(
        sellerId: 'seller-quoc-bao',
        displayName: 'Quốc Bảo',
        initials: 'QB',
        universityName: 'ĐH Khoa Học Tự Nhiên - ĐHQG',
        campusLabel: 'Cơ sở 2 — Khu ĐHQG',
        ratingAvg: 4.9,
        reviewCount: 15,
        responseRateLabel: 'Phản hồi ~10 phút',
        isVerifiedStudent: true,
        useWarmAvatar: true,
      ),
      status: BookListingStatus.available,
      isFavorite: false,
      favoriteCount: 23,
    ),
    const BookDetailData(
      id: 'bk-ph1003-06',
      courseCode: 'PH1003',
      courseName: 'Vật lý Đại cương 1',
      title: 'Vật lý Đại cương 1 & Tập đề thi giữa kỳ',
      coverShortTitle: 'Vật lý ĐC 1',
      coverSubtitle: 'Bộ môn Vật Lý Kỹ Thuật',
      paletteName: 'blue',
      mode: ListingExchangeMode.sell,
      priceVnd: 30000,
      conditionPercent: 95,
      conditionSummary: 'Gần như mới tinh 95%, chỉ bọc bìa nilon.',
      highlightSummaryLabel: 'Chưa viết',
      highlightPages: <HighlightPageDetail>[
        HighlightPageDetail(
          pageRangeLabel: 'Tr. 18–24',
          chapterTitle: 'Động lực học vật rắn & Mômen quán tính',
          summaryNote: 'Sách trắng sạch, chưa tô bút dạ.',
          strokeSampleTitle: 'Chương 3 · Phương trình động lực học quay',
          strokeFormulaLine: 'τ = I · α  (I = Σ m_i r_i²)',
          markerTone: 'sand',
          isCachedOffline: true,
        ),
      ],
      freebies: <String>['Tặng 5 đề thi giữa kỳ có hướng dẫn giải'],
      sellerNote: 'Sẵn sàng gặp tại cổng Tô Hiến Thành lúc tan học.',
      sellerSummary: BookSellerSummary(
        sellerId: 'seller-gia-huy',
        displayName: 'Gia Huy',
        initials: 'GH',
        universityName: 'ĐH Bách Khoa - ĐHQG TP.HCM',
        campusLabel: 'Cơ sở 1 — Lý Thường Kiệt',
        ratingAvg: 4.9,
        reviewCount: 11,
        responseRateLabel: 'Phản hồi ~7 phút',
        isVerifiedStudent: true,
      ),
      status: BookListingStatus.available,
      isFavorite: false,
      favoriteCount: 9,
    ),
    const BookDetailData(
      id: 'bk-sold-01',
      courseCode: 'CO2003',
      courseName: 'Cấu trúc dữ liệu & Giải thuật',
      title: 'Cấu trúc dữ liệu & Giải thuật (Bản in K24 Đã bán)',
      coverShortTitle: 'CTDL & Giải thuật',
      coverSubtitle: 'Khoa KH&KT Máy Tính',
      paletteName: 'neutral',
      mode: ListingExchangeMode.sell,
      priceVnd: 42000,
      conditionPercent: 91,
      conditionSummary: 'Sách đã hoàn tất giao nhận tại Cơ sở 1.',
      highlightSummaryLabel: 'Highlight 10 tr',
      highlightPages: <HighlightPageDetail>[
        HighlightPageDetail(
          pageRangeLabel: 'Tr. 30–40',
          chapterTitle: 'Ngăn xếp & Hàng đợi ưu tiên',
          summaryNote: 'Ghi chú Heap Sort và Priority Queue.',
          strokeSampleTitle: 'Chương 4 · Binary Heap',
          strokeFormulaLine: 'ExtractMin(H) → O(log n)',
          markerTone: 'peach',
          isCachedOffline: true,
        ),
      ],
      freebies: <String>['Kèm bộ test lab K24'],
      sellerNote: 'Tin đăng đã chuyển sang trạng thái Đã bán.',
      sellerSummary: BookSellerSummary(
        sellerId: 'seller-bao-tram',
        displayName: 'Bảo Trâm',
        initials: 'BT',
        universityName: 'ĐH Bách Khoa - ĐHQG TP.HCM',
        campusLabel: 'Cơ sở 1 — Lý Thường Kiệt',
        ratingAvg: 4.9,
        reviewCount: 14,
        responseRateLabel: 'Phản hồi ~9 phút',
        isVerifiedStudent: true,
      ),
      status: BookListingStatus.sold,
      isFavorite: true,
      favoriteCount: 16,
    ),
  ];

  static final List<BookAlternativeItem> _alternativePool =
      <BookAlternativeItem>[
    const BookAlternativeItem(
      id: 'bk-co2003-01',
      courseCode: 'CO2003',
      title: 'Giáo trình Cấu trúc dữ liệu & Giải thuật (Kèm đề cương)',
      sellerName: 'Hoàng Nam',
      priceLabel: '45.000đ',
      conditionPercent: 92,
      highlightLabel: 'Highlight 14 tr',
      campusLabel: 'Cơ sở 1',
      paletteName: 'blue',
    ),
    const BookAlternativeItem(
      id: 'bk-co2003-alt-02',
      courseCode: 'CO2003',
      title: 'Slide & Bài tập Cấu trúc dữ liệu & Giải thuật (Đặng Minh Khoa)',
      sellerName: 'Đặng Minh Khoa',
      priceLabel: '38.000đ',
      conditionPercent: 89,
      highlightLabel: 'Ít đánh dấu',
      campusLabel: 'Cơ sở 1',
      paletteName: 'mint',
    ),
    const BookAlternativeItem(
      id: 'bk-co2003-alt-03',
      courseCode: 'CO2003',
      title: 'Giáo trình CTDL & Thuật toán tiếng Việt (Vũ Thảo Nhi)',
      sellerName: 'Vũ Thảo Nhi',
      priceLabel: '40.000đ',
      conditionPercent: 94,
      highlightLabel: 'Chưa viết',
      campusLabel: 'Cơ sở 2',
      paletteName: 'sand',
    ),
    const BookAlternativeItem(
      id: 'bk-mt2013-02',
      courseCode: 'MT2013',
      title: 'Giáo trình Xác suất Thống kê (Đổi 1–1)',
      sellerName: 'Thu Hà',
      priceLabel: 'Nhận trao đổi',
      conditionPercent: 88,
      highlightLabel: 'Ít đánh dấu',
      campusLabel: 'Cơ sở 1',
      paletteName: 'mint',
    ),
  ];

  /// MOCK-API [M-BOOK-01]: Lấy chi tiết giáo trình minh bạch (`04-01`, `04-05`,
  /// `04-06`, `04-07`), xử lý `SOLD`, `404` (`NotFound404Exception`), và Partial Error `ST-07`.
  @override
  Future<BookDetailData> fetchBookDetail(
    String listingId, {
    bool simulatePartialError = false,
  }) async {
    return runMockCall(_readEnv(), () async {
      if (listingId == 'bk-removed-404') {
        throw NotFound404Exception(
          'Giáo trình này đã được chủ sở hữu gỡ bỏ hoặc không còn tồn tại.',
          listingId,
        );
      }
      final detail = _findSeedById(listingId);
      if (detail == null) {
        throw NotFound404Exception(
          'Không tìm thấy giáo trình ($listingId).',
          listingId,
        );
      }
      final isFav = _favoriteOverrides[detail.id] ?? detail.isFavorite;
      final favCount = _favoriteCounts[detail.id] ?? detail.favoriteCount;
      return detail.copyWith(
        isFavorite: isFav,
        favoriteCount: favCount,
        hasPartialSellerError: simulatePartialError,
        isFromOfflineCache: false,
      );
    });
  }

  /// MOCK-API [M-BOOK-02]: Gợi ý các cuốn thay thế cùng Course Code (`04-05`, `04-07`).
  @override
  Future<List<BookAlternativeItem>> fetchCourseAlternatives({
    required String courseCode,
    required String excludeListingId,
    int limit = 4,
  }) async {
    return runMockCall(_readEnv(), () async {
      final normalized = courseCode.trim().toUpperCase();
      final exact = _alternativePool
          .where(
            (item) =>
                item.id != excludeListingId &&
                item.courseCode.toUpperCase() == normalized,
          )
          .toList(growable: false);
      final source = exact.isNotEmpty
          ? exact
          : _alternativePool
              .where((item) => item.id != excludeListingId)
              .toList(growable: false);
      return source.take(limit).toList(growable: false);
    });
  }

  /// MOCK-API [M-BOOK-03]: Thả tim / Bỏ tim Optimistic UI (`RB-06` rollback khi offline).
  @override
  Future<FavoriteToggleResult> toggleFavorite({
    required String listingId,
    required bool targetFavorite,
  }) async {
    return runMockCall(_readEnv(), () async {
      final current = _favoriteOverrides[listingId] ?? false;
      final baseCount = _favoriteCounts[listingId] ?? 10;
      final nextCount = targetFavorite == current
          ? baseCount
          : (targetFavorite ? baseCount + 1 : (baseCount > 0 ? baseCount - 1 : 0));
      _favoriteOverrides[listingId] = targetFavorite;
      _favoriteCounts[listingId] = nextCount;
      return FavoriteToggleResult(
        listingId: listingId,
        isFavorite: targetFavorite,
        favoriteCount: nextCount,
      );
    });
  }

  /// MOCK-API [M-BOOK-04]: Lấy danh sách giáo trình sinh viên đã thả tim (`04-03`).
  @override
  Future<List<FavoriteListingItem>> fetchFavorites() async {
    return runMockCall(_readEnv(), () async {
      final cachedSummaries = _discoveryCache?.loadCachedListings() ??
          const <ListingSummary>[];
      final summaryById = <String, ListingSummary>{
        for (final item in cachedSummaries) item.id: item,
      };

      final items = <FavoriteListingItem>[];
      for (final detail in _seedDetails) {
        final isFav = _favoriteOverrides[detail.id] ?? detail.isFavorite;
        if (!isFav) continue;
        final cached = summaryById[detail.id];
        final summary = cached ??
            ListingSummary(
              id: detail.id,
              courseCode: detail.courseCode,
              title: detail.title,
              coverShortTitle: detail.coverShortTitle,
              coverSubtitle: detail.coverSubtitle,
              paletteName: detail.paletteName,
              mode: detail.mode,
              priceVnd: detail.priceVnd,
              exchangeLabel: detail.exchangeLabel,
              conditionPercent: detail.conditionPercent,
              highlightLabel: detail.highlightSummaryLabel,
              freebieLabel:
                  detail.freebies.isNotEmpty ? detail.freebies.first : null,
              sellerName: detail.sellerSummary.displayName,
              sellerInitials: detail.sellerSummary.initials,
              isSellerVerified: detail.sellerSummary.isVerifiedStudent,
              sellerRating: detail.sellerSummary.ratingAvg,
              useWarmSellerAvatar: detail.sellerSummary.useWarmAvatar,
              campusId: detail.sellerSummary.campusLabel.contains('Cơ sở 2')
                  ? 'cs2'
                  : 'cs1',
              isFavorite: true,
              isCachedOffline: true,
            );
        items.add(
          FavoriteListingItem(
            listing: summary.copyWith(isFavorite: true),
            status: detail.status,
            campusLabel: detail.sellerSummary.campusLabel,
          ),
        );
      }
      return List<FavoriteListingItem>.unmodifiable(items);
    });
  }

  @override
  BookDetailData? loadCachedBookDetail(String listingId) {
    final detail = _findSeedById(listingId);
    if (detail == null) return null;
    final isFav = _favoriteOverrides[detail.id] ?? detail.isFavorite;
    final favCount = _favoriteCounts[detail.id] ?? detail.favoriteCount;
    return detail.copyWith(
      isFavorite: isFav,
      favoriteCount: favCount,
      isFromOfflineCache: true,
    );
  }

  BookDetailData? _findSeedById(String listingId) {
    for (final item in _seedDetails) {
      if (item.id == listingId) return item;
    }
    if (listingId.startsWith('bk-co2003-alt')) {
      for (final alt in _alternativePool) {
        if (alt.id == listingId) {
          return _seedDetails.first.copyWith();
        }
      }
    }
    return null;
  }
}
