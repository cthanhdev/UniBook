import '../../discovery/domain/discovery_repository.dart';

/// Lifecycle status of a textbook listing on detail screens (`04-01`, `04-05`, `04-07`).
enum BookListingStatus {
  /// Listing is active and open for chat/swap/purchase (`04-01`).
  available,

  /// Listing has already been sold (`04-05`).
  sold,

  /// Listing was removed or returned HTTP 404 (`04-07`).
  removed404,
}

/// Breakdown entry for highlighted/annotated pages inspected in `04-01` & `04-02`.
class HighlightPageDetail {
  /// Creates a [HighlightPageDetail].
  const HighlightPageDetail({
    required this.pageRangeLabel,
    required this.chapterTitle,
    required this.summaryNote,
    required this.strokeSampleTitle,
    required this.strokeFormulaLine,
    this.markerTone = 'peach',
    this.isCachedOffline = true,
  });

  /// Page range label (e.g. `'Tr. 45–60'`).
  final String pageRangeLabel;

  /// Chapter/topic summary (`'Highlight thuật toán'`).
  final String chapterTitle;

  /// Detailed transparency note shown inside the `1.5×` inspector (`04-02`).
  final String summaryNote;

  /// Preview heading drawn on the high-contrast page specimen (`04-02`).
  final String strokeSampleTitle;

  /// Example formula/theorem line highlighted on the page (`04-02`).
  final String strokeFormulaLine;

  /// Highlighter ink tone (`'peach'` or `'sand'`).
  final String markerTone;

  /// Whether this specimen is cached for `04-06` offline read-only viewing.
  final bool isCachedOffline;
}

/// Seller trust & campus summary displayed on `04-01` (`Verified Student`, `4.9★`).
class BookSellerSummary {
  /// Creates a [BookSellerSummary].
  const BookSellerSummary({
    required this.sellerId,
    required this.displayName,
    required this.initials,
    required this.universityName,
    required this.campusLabel,
    required this.ratingAvg,
    required this.reviewCount,
    required this.responseRateLabel,
    this.isVerifiedStudent = true,
    this.useWarmAvatar = false,
  });

  /// Seller user identifier.
  final String sellerId;

  /// Display name (`'Hoàng Nam'`).
  final String displayName;

  /// Two-letter avatar initials.
  final String initials;

  /// Verified university name.
  final String universityName;

  /// Meetup zone label (`'Cơ sở 1 — Lý Thường Kiệt'`).
  final String campusLabel;

  /// Average star rating (`4.9`).
  final double ratingAvg;

  /// Total completed reviews (`18`).
  final int reviewCount;

  /// Fast reply metric (`'Phản hồi ~8 phút'`).
  final String responseRateLabel;

  /// Whether seller completed `.edu.vn` / Student ID verification.
  final bool isVerifiedStudent;

  /// Whether avatar uses peach tint instead of slate tint.
  final bool useWarmAvatar;
}

/// Full transparent textbook payload powering `04-01`, `04-02`, `04-05`, `04-06`, `04-07`.
class BookDetailData {
  /// Creates a [BookDetailData].
  const BookDetailData({
    required this.id,
    required this.courseCode,
    required this.courseName,
    required this.title,
    required this.coverShortTitle,
    required this.coverSubtitle,
    required this.paletteName,
    required this.mode,
    required this.priceVnd,
    this.exchangeLabel,
    required this.conditionPercent,
    required this.conditionSummary,
    required this.highlightSummaryLabel,
    required this.highlightPages,
    this.freebies = const <String>[],
    required this.sellerNote,
    required this.sellerSummary,
    this.status = BookListingStatus.available,
    this.isFavorite = false,
    this.favoriteCount = 0,
    this.hasPartialSellerError = false,
    this.isFromOfflineCache = false,
  });

  /// Listing ID.
  final String id;

  /// Course code badge (`'CO2003'`).
  final String courseCode;

  /// Human-readable course name (`'Cấu trúc dữ liệu & Giải thuật'`).
  final String courseName;

  /// Full textbook title.
  final String title;

  /// Cover primary text for [UniBookBookCover].
  final String coverShortTitle;

  /// Cover secondary text for [UniBookBookCover].
  final String coverSubtitle;

  /// Cover palette (`'blue'`, `'mint'`, `'peach'`, `'sand'`, `'neutral'`).
  final String paletteName;

  /// Sale / swap / freebie exchange mode.
  final ListingExchangeMode mode;

  /// Price in VND (`0` if freebie or swap-only).
  final int priceVnd;

  /// Swap proposal prompt when `mode == ListingExchangeMode.swap`.
  final String? exchangeLabel;

  /// Condition score (`80..99`).
  final int conditionPercent;

  /// Short transparent condition assessment (pages/spine/corners).
  final String conditionSummary;

  /// Badge text describing highlight state (`'Highlight 14 tr'`, `'Chưa viết'`).
  final String highlightSummaryLabel;

  /// Detailed inspectable highlight specimens (`04-02`).
  final List<HighlightPageDetail> highlightPages;

  /// Freebie items bundled with the textbook.
  final List<String> freebies;

  /// Seller note regarding meetup or highlight neatness.
  final String sellerNote;

  /// Trust summary of the seller.
  final BookSellerSummary sellerSummary;

  /// Current listing lifecycle state (`available` or `sold`).
  final BookListingStatus status;

  /// Whether the current student has favorited this textbook.
  final bool isFavorite;

  /// Total favorites count displayed beside the heart button.
  final int favoriteCount;

  /// Whether the seller trust card experienced a non-fatal partial fetch error (`ST-07`).
  final bool hasPartialSellerError;

  /// Whether this detail was served from offline cache (`04-06`).
  final bool isFromOfflineCache;

  /// Formats [priceVnd] in Vietnamese dong with dot thousands separator.
  String get formattedPrice {
    if (mode == ListingExchangeMode.freebie || priceVnd <= 0) {
      return '0đ • Tặng bạn';
    }
    final digits = priceVnd.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buffer.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }
    return '$buffer\u0111';
  }

  /// Creates an updated copy of [BookDetailData].
  BookDetailData copyWith({
    BookListingStatus? status,
    bool? isFavorite,
    int? favoriteCount,
    bool? hasPartialSellerError,
    bool? isFromOfflineCache,
  }) {
    return BookDetailData(
      id: id,
      courseCode: courseCode,
      courseName: courseName,
      title: title,
      coverShortTitle: coverShortTitle,
      coverSubtitle: coverSubtitle,
      paletteName: paletteName,
      mode: mode,
      priceVnd: priceVnd,
      exchangeLabel: exchangeLabel,
      conditionPercent: conditionPercent,
      conditionSummary: conditionSummary,
      highlightSummaryLabel: highlightSummaryLabel,
      highlightPages: highlightPages,
      freebies: freebies,
      sellerNote: sellerNote,
      sellerSummary: sellerSummary,
      status: status ?? this.status,
      isFavorite: isFavorite ?? this.isFavorite,
      favoriteCount: favoriteCount ?? this.favoriteCount,
      hasPartialSellerError:
          hasPartialSellerError ?? this.hasPartialSellerError,
      isFromOfflineCache: isFromOfflineCache ?? this.isFromOfflineCache,
    );
  }
}

/// Same-course alternative suggestion shown on Sold (`04-05`) & `404` (`04-07`) views (`M-BOOK-02`).
class BookAlternativeItem {
  /// Creates a [BookAlternativeItem].
  const BookAlternativeItem({
    required this.id,
    required this.courseCode,
    required this.title,
    required this.sellerName,
    required this.priceLabel,
    required this.conditionPercent,
    required this.highlightLabel,
    required this.campusLabel,
    required this.paletteName,
  });

  /// Alternative listing ID.
  final String id;

  /// Matching course code.
  final String courseCode;

  /// Textbook title.
  final String title;

  /// Seller display name.
  final String sellerName;

  /// Formatted price or exchange label.
  final String priceLabel;

  /// Condition percentage (`85..98`).
  final int conditionPercent;

  /// Highlight badge label.
  final String highlightLabel;

  /// Handover campus label.
  final String campusLabel;

  /// Cover swatch palette name.
  final String paletteName;
}

/// Saved favorite textbook entry for `04-03` (`M-BOOK-04`).
class FavoriteListingItem {
  /// Creates a [FavoriteListingItem].
  const FavoriteListingItem({
    required this.listing,
    this.status = BookListingStatus.available,
    this.campusLabel = 'Cơ sở 1 — Lý Thường Kiệt',
  });

  /// Underlying textbook summary card data.
  final ListingSummary listing;

  /// Current availability status (`available`, `sold`, or `removed404`).
  final BookListingStatus status;

  /// Handover campus short label.
  final String campusLabel;

  /// Returns a copy with updated [listing] or [status].
  FavoriteListingItem copyWith({
    ListingSummary? listing,
    BookListingStatus? status,
  }) {
    return FavoriteListingItem(
      listing: listing ?? this.listing,
      status: status ?? this.status,
      campusLabel: campusLabel,
    );
  }
}

/// Result returned by `M-BOOK-03` favorite mutation.
class FavoriteToggleResult {
  /// Creates a [FavoriteToggleResult].
  const FavoriteToggleResult({
    required this.listingId,
    required this.isFavorite,
    required this.favoriteCount,
  });

  /// Target listing ID.
  final String listingId;

  /// Confirmed server favorite boolean.
  final bool isFavorite;

  /// Updated favorite counter.
  final int favoriteCount;
}

/// Contract abstracting Cluster 5 book detail & favorites operations (`M-BOOK-01..04`).
abstract interface class BookDetailRepository {
  /// Fetches full transparent textbook details (`M-BOOK-01`, `04-01`, `04-04..07`).
  Future<BookDetailData> fetchBookDetail(
    String listingId, {
    bool simulatePartialError = false,
  });

  /// Fetches alternative textbooks matching [courseCode] (`M-BOOK-02`, `04-05`, `04-07`).
  Future<List<BookAlternativeItem>> fetchCourseAlternatives({
    required String courseCode,
    required String excludeListingId,
    int limit = 4,
  });

  /// Toggles favorite status idempotently (`M-BOOK-03`, `04-01`, `04-03`).
  Future<FavoriteToggleResult> toggleFavorite({
    required String listingId,
    required bool targetFavorite,
  });

  /// Fetches student's saved favorites list (`M-BOOK-04`, `04-03`).
  Future<List<FavoriteListingItem>> fetchFavorites();

  /// Returns locally cached book detail snapshot for offline read-only (`04-06`).
  BookDetailData? loadCachedBookDetail(String listingId);
}
