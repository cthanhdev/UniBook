import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../domain/book_detail_repository.dart';

/// Shared in-memory favorite IDs store synchronizing `03-01` Explore Feed,
/// `04-01` Book Detail, and `04-03` Saved Favorites List across screens.
class InMemoryFavoritesStore {
  /// Creates an [InMemoryFavoritesStore].
  ///
  /// Seeds `bk-co2003-01` by default (`03-01`), plus `bk-co2007-03` &
  /// `bk-ph1003-06` so `04-03` opens populated while leaving `bk-mt2013-02`
  /// un-favorited for `RB-06` toggle tests.
  InMemoryFavoritesStore([Iterable<String>? initialIds])
      : _ids = Set<String>.from(
          initialIds ??
              const <String>{'bk-co2003-01', 'bk-co2007-03', 'bk-ph1003-06'},
        );

  final Set<String> _ids;

  /// Current immutable snapshot of favorited listing IDs.
  Set<String> get ids => Set<String>.unmodifiable(_ids);

  /// Checks whether [listingId] is currently favorited.
  bool contains(String listingId) => _ids.contains(listingId);

  /// Updates [listingId] membership and returns the updated set.
  Set<String> setFavorite(String listingId, bool targetFavorite) {
    if (targetFavorite) {
      _ids.add(listingId);
    } else {
      _ids.remove(listingId);
    }
    return ids;
  }

  /// Clears all favorite IDs (e.g., on sign-out).
  void clear() {
    _ids.clear();
  }
}

/// Mock implementation of [BookDetailRepository] covering `M-BOOK-01`..`M-BOOK-04`
/// for Batch 6 (Cluster 5: `04-01`..`04-07`).
///
/// MOCK-API [M-BOOK-01..04]: Giả lập chi tiết giáo trình minh bạch, trình soi
/// highlight `1.5×` (`04-02`), thả tim lạc quan `<100ms` kèm rollback (`RB-06`),
/// danh sách đã thích (`04-03`), trạng thái Đã bán + sách thay thế (`04-05`),
/// cache ngoại tuyến read-only (`04-06`), `404` & Partial Error `ST-07` (`04-07`).
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-book-01
class MockBookDetailRepository implements BookDetailRepository {
  /// Creates a [MockBookDetailRepository].
  MockBookDetailRepository({
    required MockEnvironmentConfig Function() readEnv,
    InMemoryFavoritesStore? favoritesStore,
  }) : this._internal(readEnv, favoritesStore ?? InMemoryFavoritesStore());

  MockBookDetailRepository._internal(this._readEnv, this._favorites);

  final MockEnvironmentConfig Function() _readEnv;
  final InMemoryFavoritesStore _favorites;

  static const List<HighlightPageDetail> _co2003Highlights =
      <HighlightPageDetail>[
    HighlightPageDetail(
      id: 'pg-cover',
      pageNumberLabel: 'Tr. Bìa',
      chapterLabel: 'Trang bìa & Tổng quan',
      chipSummary: 'Bìa bọc plastic nguyên vẹn',
      sectionTitle: 'GIÁO TRÌNH CẤU TRÚC DỮ LIỆU & GIẢI THUẬT',
      excerptText:
          'Bìa cứng ép plastic, gáy dán keo chắc chắn, không ẩm mốc hay bong trang. Phù hợp học phần CO2003 kỳ 2.',
      highlightNotePeach: 'Tình trạng thực tế: Mới 92% • Đã kiểm tra gáy',
      highlightFormulaSand: 'NXB ĐHQG TP.HCM • Tái bản 2023',
      formulaAsideNote: '(Giá bìa gốc 110.000đ)',
      marginHandwrittenNote:
          '“Giữ sách rất kỹ, tặng kèm tập đề cương tóm tắt công thức.”',
      cameraCaptureSummary:
          'Ảnh chụp bìa thật bằng camera, không chỉnh màu vượt thực tế.',
      isCover: true,
    ),
    HighlightPageDetail(
      id: 'pg-48',
      pageNumberLabel: 'Tr. 48',
      chapterLabel: 'Chương 2 • Trang 45–60',
      chipSummary: 'Tr. 45–60: Highlight thuật toán',
      sectionTitle: '2.3. Thuật toán QuickSort (Phân hoạch)',
      excerptText:
          'Ý tưởng: Chọn phần tử chốt (pivot) p, phân hoạch mảng A thành 2 đoạn sao cho:',
      highlightNotePeach: '• ∀x ∈ A[đoạn trái]: x ≤ p\n• ∀x ∈ A[đoạn phải]: x ≥ p',
      highlightFormulaSand: 'Độ phức tạp trung bình: O(n log n)',
      formulaAsideNote: '(Trường hợp xấu nhất O(n²))',
      marginHandwrittenNote:
          '“Thầy thường cho phần này ở câu 2 đề thi Giữa Kỳ. Nhớ kỹ bước chọn chốt Median-of-three!”',
      cameraCaptureSummary:
          'Highlight công thức sắp xếp QuickSort và ghi chú ví dụ hay ra thi giữa kỳ. Mực bút dạ không lem trang sau.',
    ),
    HighlightPageDetail(
      id: 'pg-112',
      pageNumberLabel: 'Tr. 112',
      chapterLabel: 'Chương 4 • Trang 112–118',
      chipSummary: 'Tr. 112–118: Ghi chú cây nhị phân',
      sectionTitle: '4.2. Cân bằng cây AVL (Xoay đơn & Xoay kép)',
      excerptText:
          'Khi hiệu chiều cao cây con trái và phải vượt quá 1 (|hL - hR| > 1), thực hiện xoay nhánh:',
      highlightNotePeach:
          '• Mất cân bằng Left-Left -> Xoay phải (Right Rotation)\n• Mất cân bằng Left-Right -> Xoay trái rồi xoay phải',
      highlightFormulaSand: 'Chiều cao cây AVL luôn đảm bảo: O(log n)',
      formulaAsideNote: '(Áp dụng tìm kiếm nhanh)',
      marginHandwrittenNote:
          '“Mẹo nhớ nhanh: vẽ trục chữ V ngược cho trường hợp Left-Right để tránh xoay nhầm chiều!”',
      cameraCaptureSummary:
          'Ghi chú bằng bút mực tím mảnh lề trang 112, chữ sạch rõ nét, không che mất đề bài tập cuối chương.',
    ),
    HighlightPageDetail(
      id: 'pg-148',
      pageNumberLabel: 'Tr. 148',
      chapterLabel: 'Chương 5 • Trang 148',
      chipSummary: 'Tr. 148: Tóm tắt O(n)',
      sectionTitle: '5.4. Bảng băm & So sánh độ phức tạp',
      excerptText:
          'Tổng hợp bảng độ phức tạp tìm kiếm, chèn, xóa giữa Bảng băm, Cây Đỏ-Đen và Danh sách liên kết.',
      highlightNotePeach: '• Hash Table trung bình: O(1) tra cứu',
      highlightFormulaSand: 'Bảng tổng hợp 6 cấu trúc dữ liệu trọng tâm',
      formulaAsideNote: '(Tiện ôn trước giờ thi 15 phút)',
      marginHandwrittenNote:
          '“Đã đánh dấu sẵn các câu trắc nghiệm hay gài bẫy trường hợp xấu nhất O(n).”',
      cameraCaptureSummary:
          'Chỉ highlight nhạt 3 dòng bảng tóm tắt; các trang bài tập phía sau hoàn toàn trắng sạch.',
    ),
  ];

  static final Map<String, BookDetailData> _seedDetails =
      <String, BookDetailData>{
    'bk-co2003-01': const BookDetailData(
      id: 'bk-co2003-01',
      courseCode: 'CO2003',
      title: 'Giáo trình Cấu trúc dữ liệu & Giải thuật — NXB ĐHQG',
      coverShortTitle: 'CẤU TRÚC DỮ LIỆU & GIẢI THUẬT',
      coverSubtitle: 'NXB ĐHQG 2023',
      publisherTag: 'CSE • ĐHQG',
      paletteName: 'blue',
      postedAgoLabel: 'Đăng 2 giờ trước',
      mode: ListingExchangeMode.sell,
      priceVnd: 45000,
      originalPriceVnd: 110000,
      exchangeTargetLabel: 'Đổi lấy Xác suất TK',
      conditionPercent: 92,
      conditionDescription:
          'Bìa bọc plastic nguyên vẹn, gáy chắc chắn, không rách hay quăn góc. Giấy giữ màu tốt.',
      highlightPages: _co2003Highlights,
      freebieDescription:
          'Tặng kèm 1 tập đề cương viết tay (24 trang) + 3 đề thi cuối kỳ có đáp án giải chi tiết.',
      seller: BookSellerSummary(
        sellerId: 'usr-nam-01',
        displayName: 'Trần Hoàng Nam',
        initials: 'TN',
        campusCohortBadge: 'ĐH Bách Khoa K21',
        isVerified: true,
        rating: 4.9,
        ratingCount: 18,
        responseRateLabel: 'Phản hồi ~8 phút • 18 đánh giá uy tín',
        handoffSpots: <String>['Thư viện Cơ sở 1', 'Giao ship COD'],
      ),
      isFavorite: true,
      favoriteCount: 12,
      isCachedOffline: true,
    ),
    'bk-mt2013-02': const BookDetailData(
      id: 'bk-mt2013-02',
      courseCode: 'MT2013',
      title: 'Giáo trình Xác suất Thống kê — Khoa Khoa Học Ứng Dụng',
      coverShortTitle: 'XÁC SUẤT THỐNG KÊ',
      coverSubtitle: 'Khoa KHUD 2024',
      publisherTag: 'AS • ĐHQG',
      paletteName: 'mint',
      postedAgoLabel: 'Đăng 4 giờ trước',
      mode: ListingExchangeMode.swap,
      priceVnd: 35000,
      originalPriceVnd: 85000,
      exchangeTargetLabel: 'Nhận trao đổi sách CO2003',
      conditionPercent: 88,
      conditionDescription:
          'Bìa giữ sạch đẹp, chỉ highlight nhẹ Chương 3 (Phân phối chuẩn) bằng bút dạ vàng nhạt.',
      highlightPages: <HighlightPageDetail>[
        HighlightPageDetail(
          id: 'pg-mt-cover',
          pageNumberLabel: 'Tr. Bìa',
          chapterLabel: 'Trang bìa & Bảng tra',
          chipSummary: 'Bìa đẹp • Kèm bảng tra Z/t',
          sectionTitle: 'GIÁO TRÌNH XÁC SUẤT & THỐNG KÊ',
          excerptText:
              'Phù hợp cho sinh viên khối ngành Kỹ thuật. Đã kẹp sẵn tờ bảng tra phân phối Student t và Chi-bình phương.',
          highlightNotePeach: 'Tình trạng thực tế: Mới 88% • Không bung gáy',
          highlightFormulaSand: 'Khoa Khoa Học Ứng Dụng • ĐHQG',
          formulaAsideNote: '(Giá mới 85.000đ)',
          marginHandwrittenNote:
              '“Ưu tiên đổi 1–1 lấy sách Cấu trúc dữ liệu CO2003 hoặc Giải tích 2.”',
          cameraCaptureSummary: 'Bìa cứng nguyên vẹn, bảng tra rõ chữ.',
          isCover: true,
        ),
        HighlightPageDetail(
          id: 'pg-mt-74',
          pageNumberLabel: 'Tr. 74',
          chapterLabel: 'Chương 3 • Trang 72–78',
          chipSummary: 'Tr. 72–78: Highlight Phân phối chuẩn',
          sectionTitle: '3.4. Quy tắc chuẩn hóa Z-Score & Khoảng tin cậy',
          excerptText:
              'Chuyển đổi biến ngẫu nhiên X ~ N(μ, σ²) về phân phối chuẩn tắc Z ~ N(0, 1):',
          highlightNotePeach: '• Z = (X - μ) / σ\n• P(a ≤ X ≤ b) = Φ(z_b) - Φ(z_a)',
          highlightFormulaSand: 'Tra bảng Laplace ở Phụ lục trang 180',
          formulaAsideNote: '(Ra thi đều mỗi kỳ)',
          marginHandwrittenNote:
              '“Ghi chú công thức chọn cận sai số e khi chưa biết phương sai σ².”',
          cameraCaptureSummary:
              'Bút dạ xanh mint mảnh, không lem qua trang sau.',
        ),
      ],
      freebieDescription:
          'Tặng bộ 6 đề thi giữa kỳ & bảng tra phân phối chuẩn ép plastic.',
      seller: BookSellerSummary(
        sellerId: 'usr-ha-02',
        displayName: 'Lê Thu Hà',
        initials: 'TH',
        campusCohortBadge: 'ĐH Bách Khoa K22',
        isVerified: true,
        rating: 4.8,
        ratingCount: 14,
        responseRateLabel: 'Phản hồi ~12 phút • 14 đánh giá uy tín',
        handoffSpots: <String>['Sảnh H1 Cơ sở 1', 'Giao ship COD'],
        useWarmAvatar: true,
      ),
      isFavorite: false,
      favoriteCount: 7,
      isCachedOffline: true,
    ),
    'bk-co2007-03': const BookDetailData(
      id: 'bk-co2007-03',
      courseCode: 'CO2007',
      title: 'Kiến trúc Máy tính (MIPS & RISC-V • Kèm slide ôn thi)',
      coverShortTitle: 'COMPUTER ARCHITECTURE',
      coverSubtitle: 'Khoa KH&KTMT',
      publisherTag: 'CSE',
      paletteName: 'neutral',
      postedAgoLabel: 'Đăng 1 ngày trước',
      mode: ListingExchangeMode.sell,
      priceVnd: 50000,
      originalPriceVnd: 120000,
      conditionPercent: 90,
      conditionDescription:
          'Bìa gáy cứng chắc, gần như chưa viết bút lên sách, trang giấy phẳng.',
      highlightPages: <HighlightPageDetail>[
        HighlightPageDetail(
          id: 'pg-co2007-cover',
          pageNumberLabel: 'Tr. Bìa',
          chapterLabel: 'Trang bìa & Phụ lục MIPS',
          chipSummary: 'Chưa viết • Kèm bảng lệnh MIPS',
          sectionTitle: 'KIẾN TRÚC MÁY TÍNH (MIPS & RISC-V)',
          excerptText:
              'Sách đọc rõ từng sơ đồ Datapath & Pipeline 5 tầng.',
          highlightNotePeach: 'Sách sạch 90%, hầu như chỉ dùng đọc tham khảo.',
          highlightFormulaSand: 'Kèm phụ lục bảng mã lệnh RISC-V',
          formulaAsideNote: '(Phù hợp CO2007)',
          marginHandwrittenNote: '“Gáy sách không bị nứt, giữ phòng máy lạnh.”',
          cameraCaptureSummary: 'Chụp ánh sáng tự nhiên không chói lóa.',
          isCover: true,
        ),
      ],
      freebieDescription: 'Tặng kèm bộ slide ôn tập Pipeline 5 tầng (PDF/in).',
      seller: BookSellerSummary(
        sellerId: 'usr-kiet-03',
        displayName: 'Phạm Quốc Bảo',
        initials: 'PB',
        campusCohortBadge: 'ĐH Bách Khoa K21',
        isVerified: true,
        rating: 5.0,
        ratingCount: 22,
        responseRateLabel: 'Phản hồi ~5 phút • 22 đánh giá uy tín',
        handoffSpots: <String>['KTX Khu A ĐHQG', 'Thư viện Cơ sở 2'],
      ),
      isFavorite: true,
      favoriteCount: 9,
      isCachedOffline: false,
    ),
    'bk-ph1003-06': const BookDetailData(
      id: 'bk-ph1003-06',
      courseCode: 'PH1003',
      title: 'Vật lý Đại cương 1 & Tập đề thi giữa kỳ',
      coverShortTitle: 'VẬT LÝ ĐẠI CƯƠNG 1',
      coverSubtitle: 'Bộ môn Vật Lý KT',
      publisherTag: 'BK',
      paletteName: 'blue',
      postedAgoLabel: 'Đăng 3 ngày trước',
      mode: ListingExchangeMode.sell,
      priceVnd: 30000,
      originalPriceVnd: 75000,
      conditionPercent: 95,
      conditionDescription:
          'Mới 95%, trang trắng hoàn toàn chưa gạch chân, gáy còn nếp mới.',
      highlightPages: <HighlightPageDetail>[
        HighlightPageDetail(
          id: 'pg-ph-cover',
          pageNumberLabel: 'Tr. Bìa',
          chapterLabel: 'Trang bìa & Công thức',
          chipSummary: 'Chưa viết • Mới 95%',
          sectionTitle: 'VẬT LÝ ĐẠI CƯƠNG A1',
          excerptText: 'Cơ học - Nhiệt học kèm hướng dẫn giải bài tập lớn.',
          highlightNotePeach: 'Chưa viết bút bi hoặc highlight lên trang nào.',
          highlightFormulaSand: 'Tặng 5 đề thi có hướng dẫn giải',
          formulaAsideNote: '(Kèm đáp án)',
          marginHandwrittenNote: '“Sách mới mua đầu kỳ trước, dùng 2 tuần.”',
          cameraCaptureSummary: 'Kiểm tra kỹ toàn bộ 180 trang.',
          isCover: true,
        ),
      ],
      freebieDescription: 'Tặng 5 đề thi giữa kỳ có đáp án.',
      seller: BookSellerSummary(
        sellerId: 'usr-huy-06',
        displayName: 'Gia Huy',
        initials: 'GH',
        campusCohortBadge: 'ĐH Bách Khoa K23',
        isVerified: true,
        rating: 4.9,
        ratingCount: 9,
        responseRateLabel: 'Phản hồi ~10 phút • 9 đánh giá uy tín',
        handoffSpots: <String>['Cổng Lý Thường Kiệt'],
      ),
      isFavorite: true,
      favoriteCount: 4,
      isCachedOffline: false,
    ),
    'bk-sold-01': const BookDetailData(
      id: 'bk-sold-01',
      courseCode: 'CO2003',
      title: 'Cấu trúc dữ liệu & Giải thuật (Bản đã giao xong)',
      coverShortTitle: 'CTDL & Giải thuật',
      coverSubtitle: 'NXB ĐHQG 2023',
      publisherTag: 'CSE',
      paletteName: 'blue',
      postedAgoLabel: 'Đã kết thúc giao dịch',
      mode: ListingExchangeMode.sell,
      priceVnd: 45000,
      originalPriceVnd: 110000,
      conditionPercent: 92,
      conditionDescription: 'Đã bàn giao thành công cho sinh viên cùng trường.',
      highlightPages: _co2003Highlights,
      seller: BookSellerSummary(
        sellerId: 'usr-nam-01',
        displayName: 'Trần Hoàng Nam',
        initials: 'TN',
        campusCohortBadge: 'ĐH Bách Khoa K21',
        isVerified: true,
        rating: 4.9,
        ratingCount: 18,
        responseRateLabel: 'Đã hoàn tất giao dịch',
        handoffSpots: <String>['Thư viện Cơ sở 1'],
      ),
      status: BookListingStatus.sold,
      isFavorite: false,
      favoriteCount: 12,
      isCachedOffline: false,
    ),
  };

  static const List<BookAlternativeItem> _alternativeSeed =
      <BookAlternativeItem>[
    BookAlternativeItem(
      id: 'bk-co2003-alt-1',
      courseCode: 'CO2003',
      title: 'Giáo trình Cấu trúc dữ liệu & Giải thuật',
      coverShortTitle: 'CTDL & Giải thuật',
      coverSubtitle: 'ĐH Bách Khoa',
      publisherTag: 'CSE',
      paletteName: 'mint',
      conditionPercent: 95,
      highlightTag: 'Mới 95%',
      freebieTag: 'Tặng bộ đề thi',
      mode: ListingExchangeMode.sell,
      priceVnd: 50000,
      sellerName: 'Đặng Minh Khoa',
      sellerRating: 4.9,
      campusLocation: 'ĐH Bách Khoa',
    ),
    BookAlternativeItem(
      id: 'bk-co2003-alt-2',
      courseCode: 'CO2003',
      title: 'Bài tập Cấu trúc dữ liệu C++',
      coverShortTitle: 'Bài tập C++',
      coverSubtitle: 'KH&KTMT',
      publisherTag: 'BK',
      paletteName: 'peach',
      conditionPercent: 90,
      highlightTag: 'Highlight Ch.4',
      freebieTag: 'Kèm file code',
      mode: ListingExchangeMode.swap,
      priceVnd: 0,
      exchangeLabel: 'Đổi sách khác',
      sellerName: 'Vũ Thảo Vy',
      sellerRating: 4.8,
      campusLocation: 'KTX Khu A',
    ),
    BookAlternativeItem(
      id: 'bk-mt2013-alt-1',
      courseCode: 'MT2013',
      title: 'Bài tập Xác suất Thống kê (Giải chi tiết)',
      coverShortTitle: 'Bài tập XSTK',
      coverSubtitle: 'ĐHQG TP.HCM',
      publisherTag: 'AS',
      paletteName: 'sand',
      conditionPercent: 93,
      highlightTag: 'Chưa viết',
      freebieTag: 'Tặng bảng tra',
      mode: ListingExchangeMode.sell,
      priceVnd: 40000,
      sellerName: 'Nguyễn Minh Quân',
      sellerRating: 5.0,
      campusLocation: 'Cơ sở 1 — Q.10',
    ),
  ];

  BookDetailData _buildGenericDetail(String listingId) {
    final normalized = listingId.trim().toLowerCase();
    final isMt = normalized.contains('mt');
    final courseCode = isMt ? 'MT2013' : 'CO2003';
    final base = _seedDetails[isMt ? 'bk-mt2013-02' : 'bk-co2003-01']!;
    return BookDetailData(
      id: listingId,
      courseCode: courseCode,
      title: normalized == 'bk-co2003-alt-1'
          ? 'Giáo trình Cấu trúc dữ liệu & Giải thuật'
          : normalized == 'bk-co2003-alt-2'
              ? 'Bài tập Cấu trúc dữ liệu C++'
              : base.title,
      coverShortTitle: base.coverShortTitle,
      coverSubtitle: base.coverSubtitle,
      publisherTag: base.publisherTag,
      paletteName: normalized == 'bk-co2003-alt-2' ? 'peach' : base.paletteName,
      postedAgoLabel: 'Đăng 1 giờ trước',
      mode: normalized == 'bk-co2003-alt-2'
          ? ListingExchangeMode.swap
          : base.mode,
      priceVnd: normalized == 'bk-co2003-alt-1'
          ? 50000
          : normalized == 'bk-co2003-alt-2'
              ? 0
              : base.priceVnd,
      originalPriceVnd: base.originalPriceVnd,
      exchangeTargetLabel: normalized == 'bk-co2003-alt-2'
          ? 'Đổi sách kỳ 2'
          : base.exchangeTargetLabel,
      conditionPercent: normalized == 'bk-co2003-alt-1' ? 95 : 90,
      conditionDescription: base.conditionDescription,
      highlightPages: base.highlightPages,
      freebieDescription: base.freebieDescription,
      seller: base.seller,
      isFavorite: _favorites.contains(listingId),
      favoriteCount: base.favoriteCount,
      isCachedOffline: true,
    );
  }

  /// MOCK-API [M-BOOK-01]: Giả lập GET /api/v1/listings/{listingId}.
  ///
  /// Hỗ trợ rẽ nhánh `status == sold` (`04-05`), `NotFound404Exception` (`04-07`),
  /// `simulatePartialError` (`ST-07`), và cache read-only khi offline (`04-06`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-book-01
  @override
  Future<BookDetailData> fetchBookDetail(
    String listingId, {
    bool simulatePartialError = false,
    bool simulateSold = false,
    bool simulateRemoved404 = false,
  }) {
    return runMockCall(
      _readEnv(),
      () async {
        if (simulateRemoved404 || listingId == 'bk-removed-404') {
          throw const NotFound404Exception(
            'Tin giáo trình này đã được người bán gỡ hoặc không còn tồn tại.',
          );
        }

        final base = _seedDetails[listingId] ?? _buildGenericDetail(listingId);
        final resolvedStatus =
            simulateSold ? BookListingStatus.sold : base.status;
        final isFav = _favorites.contains(base.id);

        return base.copyWith(
          status: resolvedStatus,
          isFavorite: isFav,
          clearSeller: simulatePartialError,
          partialSellerErrorMessage: simulatePartialError
              ? 'Không thể tải khối "Đánh giá liên quan" lúc này (các phần khác vẫn hoạt động bình thường).'
              : null,
          clearPartialSellerError: !simulatePartialError,
        );
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-BOOK-02]: Giả lập GET /api/v1/listings/alternatives (`04-05`, `04-07`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-book-02
  @override
  Future<List<BookAlternativeItem>> fetchCourseAlternatives({
    required String courseCode,
    required String excludeListingId,
    int limit = 4,
  }) {
    return runMockCall(
      _readEnv(),
      () async {
        final code = courseCode.trim().toUpperCase();
        final matches = _alternativeSeed
            .where(
              (item) =>
                  item.id != excludeListingId &&
                  item.courseCode.toUpperCase() == code,
            )
            .toList();
        if (matches.isNotEmpty) {
          return matches.take(limit).toList(growable: false);
        }
        return _alternativeSeed
            .where((item) => item.id != excludeListingId)
            .take(limit)
            .toList(growable: false);
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-BOOK-03]: Giả lập PUT/DELETE /api/v1/favorites/{listingId}
  /// (`Optimistic UI <100ms` + rollback khi lỗi mạng `RB-06`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-book-03
  @override
  Future<int> toggleFavorite({
    required String listingId,
    required bool targetFavorite,
  }) {
    return runMockCall(
      _readEnv(),
      () async {
        final wasFavorite = _favorites.contains(listingId);
        _favorites.setFavorite(listingId, targetFavorite);
        final baseCount = _seedDetails[listingId]?.favoriteCount ?? 5;
        if (wasFavorite == targetFavorite) {
          return baseCount;
        }
        return targetFavorite
            ? baseCount + 1
            : (baseCount > 0 ? baseCount - 1 : 0);
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-BOOK-04]: Giả lập GET /api/v1/me/favorites (`04-03`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-book-04
  @override
  Future<List<FavoriteListingItem>> fetchFavorites() {
    return runMockCall(
      _readEnv(),
      () async {
        final ids = _favorites.ids;
        final results = <FavoriteListingItem>[];
        for (final id in ids) {
          final detail = _seedDetails[id] ?? _buildGenericDetail(id);
          final firstHighlight = detail.highlightPages
              .firstWhere(
                (p) => !p.isCover,
                orElse: () => detail.highlightPages.first,
              )
              .chipSummary;
          results.add(
            FavoriteListingItem(
              id: detail.id,
              courseCode: detail.courseCode,
              title: detail.title,
              coverShortTitle: detail.coverShortTitle,
              coverSubtitle: detail.coverSubtitle,
              paletteName: detail.paletteName,
              mode: detail.mode,
              priceVnd: detail.priceVnd,
              exchangeLabel: detail.exchangeTargetLabel,
              conditionPercent: detail.conditionPercent,
              highlightTag: firstHighlight,
              freebieTag: detail.freebieDescription != null
                  ? 'Tặng đề cương'
                  : null,
              sellerName: detail.seller?.displayName ?? 'Sinh viên ĐHQG',
              sellerInitials: detail.seller?.initials ?? 'SV',
              sellerRating: detail.seller?.rating ?? 4.9,
              status: detail.status,
              savedAtLabel: 'Đã lưu gần đây',
            ),
          );
        }
        return results;
      },
      requiresAuth: false,
    );
  }

  @override
  BookDetailData? loadCachedBookDetail(String listingId) {
    final seed = _seedDetails[listingId] ?? _buildGenericDetail(listingId);
    if (!seed.isCachedOffline && listingId != 'bk-co2003-01') {
      // Allow bk-co2003-01 and bk-mt2013-02 offline snapshots per 04-06.
      if (listingId != 'bk-mt2013-02') return null;
    }
    return seed.copyWith(isFavorite: _favorites.contains(seed.id));
  }
}
