import '../../discovery/domain/discovery_repository.dart';

/// Availability status of a textbook listing on `04-01`..`04-07`.
enum BookListingStatus {
  /// Active textbook open for chat / purchase / swap / freebie claim.
  available,

  /// Listing has already been claimed/sold (`04-05`).
  sold,

  /// Listing removed or unavailable (`404 NotFound404Exception` -> `04-07`).
  removed404,
}

/// Detailed transparency metadata for a single textbook page (cover or
/// highlighted study page) inspected on `04-01` and zoomed `1.5×` on `04-02`.
class HighlightPageDetail {
  /// Creates a [HighlightPageDetail].
  const HighlightPageDetail({
    required this.id,
    required this.pageNumberLabel,
    required this.chapterLabel,
    required this.chipSummary,
    required this.sectionTitle,
    required this.excerptText,
    required this.highlightNotePeach,
    required this.highlightFormulaSand,
    required this.formulaAsideNote,
    required this.marginHandwrittenNote,
    required this.cameraCaptureSummary,
    this.imageUrl,
    this.footerCredit = '© Khoa KH&KT Máy Tính • ĐHQG TP.HCM',
    this.isCover = false,
  });

  /// Unique page identifier within the listing.
  final String id;

  /// Optional remote public image URL (`publicUrl` from backend MinIO).
  final String? imageUrl;

  /// Compact tab label (`Tr. Bìa`, `Tr. 48`, `Tr. 112`).
  final String pageNumberLabel;

  /// Contextual header badge (`Chương 2 • Trang 45–60`).
  final String chapterLabel;

  /// Breakdown chip shown on `04-01` (`Tr. 45–60: Highlight thuật toán`).
  final String chipSummary;

  /// Reading heading inside the double-page mock spread (`04-02`).
  final String sectionTitle;

  /// Main academic text excerpt on the inspected page.
  final String excerptText;

  /// Peach highlighter callout stroke.
  final String highlightNotePeach;

  /// Sand yellow formula highlight badge.
  final String highlightFormulaSand;

  /// Parenthetical complexity/exam side note.
  final String formulaAsideNote;

  /// Handwritten seller note callout on the page margin.
  final String marginHandwrittenNote;

  /// Bottom caption describing pen/ink bleed-through and exam usefulness.
  final String cameraCaptureSummary;

  /// Footer attribution displayed under the page canvas.
  final String footerCredit;

  /// Whether this entry represents the front cover preview rather than notes.
  final bool isCover;
}

/// Seller trust & campus handoff summary displayed on `04-01` (`M-BOOK-01`).
class BookSellerSummary {
  /// Creates a [BookSellerSummary].
  const BookSellerSummary({
    required this.sellerId,
    required this.displayName,
    required this.initials,
    required this.campusCohortBadge,
    required this.isVerified,
    required this.rating,
    required this.ratingCount,
    required this.responseRateLabel,
    required this.handoffSpots,
    this.useWarmAvatar = false,
  });

  /// Stable seller user ID.
  final String sellerId;

  /// Full student seller name.
  final String displayName;

  /// Two-letter avatar initials.
  final String initials;

  /// Verified school/cohort badge (`ĐH Bách Khoa K21`).
  final String campusCohortBadge;

  /// Whether the seller passed `.edu.vn` or Student ID verification.
  final bool isVerified;

  /// Average 5-star reputation score (`4.9`).
  final double rating;

  /// Total completed review count (`18`).
  final int ratingCount;

  /// Response speed / trust caption (`Phản hồi ~8 phút`).
  final String responseRateLabel;

  /// Campus meetup or COD handoff spots.
  final List<String> handoffSpots;

  /// Whether avatar uses peach tint instead of soft indigo.
  final bool useWarmAvatar;
}

/// Full transparent textbook detail model backing `04-01`, `04-04`..`04-07`.
class BookDetailData {
  /// Creates a [BookDetailData].
  const BookDetailData({
    required this.id,
    required this.courseCode,
    required this.title,
    required this.coverShortTitle,
    required this.coverSubtitle,
    required this.publisherTag,
    required this.paletteName,
    required this.postedAgoLabel,
    required this.mode,
    required this.priceVnd,
    this.originalPriceVnd,
    this.exchangeTargetLabel,
    required this.conditionPercent,
    required this.conditionDescription,
    required this.highlightPages,
    this.freebieDescription,
    this.seller,
    this.status = BookListingStatus.available,
    this.isFavorite = false,
    this.favoriteCount = 0,
    this.isCachedOffline = false,
    this.partialSellerErrorMessage,
  });

  /// Unique listing identifier.
  final String id;

  /// Course code (`CO2003`, `MT2013`).
  final String courseCode;

  /// Full textbook title.
  final String title;

  /// Compact cover illustration title.
  final String coverShortTitle;

  /// Compact cover subtitle (`NXB ĐHQG 2023`).
  final String coverSubtitle;

  /// Short publisher/school tag for cover thumbnails.
  final String publisherTag;

  /// Token palette key (`blue`, `mint`, `peach`, `sand`, `neutral`).
  final String paletteName;

  /// Relative listing publish timestamp (`Đăng 2 giờ trước`).
  final String postedAgoLabel;

  /// Transaction mode (`sell`, `swap`, `freebie`).
  final ListingExchangeMode mode;

  /// Asking price in VND (`0` for freebie/pure swap).
  final int priceVnd;

  /// Optional cover/new bookstore price for student savings comparison.
  final int? originalPriceVnd;

  /// Optional 1-1 textbook swap preference (`Đổi lấy Xác suất TK`).
  final String? exchangeTargetLabel;

  /// Physical condition score in percentage (`82..98`).
  final int conditionPercent;

  /// Honest prose summary of cover, spine, and page wear.
  final String conditionDescription;

  /// Inspectable pages including cover + highlighted note spreads (`04-02`).
  final List<HighlightPageDetail> highlightPages;

  /// Optional bundled notes / past exam pack (`Tặng đề cương...`).
  final String? freebieDescription;

  /// Seller summary; `null` when partial error `ST-07` hits this block.
  final BookSellerSummary? seller;

  /// Current listing availability (`available`, `sold`, `removed404`).
  final BookListingStatus status;

  /// Whether currently favorited by the logged-in/guest student.
  final bool isFavorite;

  /// Total favoriting students count (`tabular-nums`).
  final int favoriteCount;

  /// Whether a local snapshot exists for `04-06` offline read-only view.
  final bool isCachedOffline;

  /// Non-null when seller/ratings section hit a localized `ST-07` error.
  final String? partialSellerErrorMessage;

  /// Formats [priceVnd] in Vietnamese currency or exchange mode label.
  String get formattedPrice {
    if (mode == ListingExchangeMode.freebie ||
        (mode == ListingExchangeMode.sell && priceVnd <= 0)) {
      return 'Tặng 0đ';
    }
    if (mode == ListingExchangeMode.swap && priceVnd <= 0) {
      return 'Trao đổi';
    }
    return _formatVnd(priceVnd);
  }

  /// Formats [originalPriceVnd] if present.
  String? get formattedOriginalPrice {
    final orig = originalPriceVnd;
    if (orig == null || orig <= 0) return null;
    return _formatVnd(orig);
  }

  static String _formatVnd(int amount) {
    final digits = amount.toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      buf.write(digits[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buf.write('.');
      }
    }
    buf.write('đ');
    return buf.toString();
  }

  /// Creates an updated copy preserving omitted fields.
  BookDetailData copyWith({
    BookSellerSummary? seller,
    bool clearSeller = false,
    BookListingStatus? status,
    bool? isFavorite,
    int? favoriteCount,
    bool? isCachedOffline,
    String? partialSellerErrorMessage,
    bool clearPartialSellerError = false,
  }) {
    return BookDetailData(
      id: id,
      courseCode: courseCode,
      title: title,
      coverShortTitle: coverShortTitle,
      coverSubtitle: coverSubtitle,
      publisherTag: publisherTag,
      paletteName: paletteName,
      postedAgoLabel: postedAgoLabel,
      mode: mode,
      priceVnd: priceVnd,
      originalPriceVnd: originalPriceVnd,
      exchangeTargetLabel: exchangeTargetLabel,
      conditionPercent: conditionPercent,
      conditionDescription: conditionDescription,
      highlightPages: highlightPages,
      freebieDescription: freebieDescription,
      seller: clearSeller ? null : (seller ?? this.seller),
      status: status ?? this.status,
      isFavorite: isFavorite ?? this.isFavorite,
      favoriteCount: favoriteCount ?? this.favoriteCount,
      isCachedOffline: isCachedOffline ?? this.isCachedOffline,
      partialSellerErrorMessage: clearPartialSellerError
          ? null
          : (partialSellerErrorMessage ?? this.partialSellerErrorMessage),
    );
  }
}

/// Same-course alternative suggestion rendered on `04-05` & `04-07` (`M-BOOK-02`).
class BookAlternativeItem {
  /// Creates a [BookAlternativeItem].
  const BookAlternativeItem({
    required this.id,
    required this.courseCode,
    required this.title,
    required this.coverShortTitle,
    required this.coverSubtitle,
    required this.publisherTag,
    required this.paletteName,
    required this.conditionPercent,
    required this.highlightTag,
    this.freebieTag,
    required this.mode,
    required this.priceVnd,
    this.exchangeLabel,
    required this.sellerName,
    required this.sellerRating,
    required this.campusLocation,
  });

  /// Target listing ID to navigate to on tap.
  final String id;

  /// Course code (`CO2003`).
  final String courseCode;

  /// Listing title.
  final String title;

  /// Short cover title.
  final String coverShortTitle;

  /// Short cover subtitle.
  final String coverSubtitle;

  /// Upper cover tag (`CSE`, `BK`).
  final String publisherTag;

  /// Token palette key.
  final String paletteName;

  /// Condition percentage (`95`).
  final int conditionPercent;

  /// Highlight badge summary (`Highlight Ch.4`).
  final String highlightTag;

  /// Optional bundled gift badge (`Tặng bộ đề thi`).
  final String? freebieTag;

  /// Listing exchange mode.
  final ListingExchangeMode mode;

  /// Price in VND (`0` for swap/freebie).
  final int priceVnd;

  /// Swap hint when [mode] == [ListingExchangeMode.swap].
  final String? exchangeLabel;

  /// Seller display name.
  final String sellerName;

  /// Seller average rating.
  final double sellerRating;

  /// Campus location caption.
  final String campusLocation;

  /// Formatted display price/mode label.
  String get formattedPrice {
    if (mode == ListingExchangeMode.freebie ||
        (mode == ListingExchangeMode.sell && priceVnd <= 0)) {
      return 'Tặng 0đ';
    }
    if (mode == ListingExchangeMode.swap && priceVnd <= 0) {
      return 'Trao đổi';
    }
    return BookDetailData._formatVnd(priceVnd);
  }
}

/// Saved favorite textbook entry displayed on `04-03` (`M-BOOK-04`).
class FavoriteListingItem {
  /// Creates a [FavoriteListingItem].
  const FavoriteListingItem({
    required this.id,
    required this.courseCode,
    required this.title,
    required this.coverShortTitle,
    required this.coverSubtitle,
    required this.paletteName,
    required this.mode,
    required this.priceVnd,
    this.exchangeLabel,
    required this.conditionPercent,
    required this.highlightTag,
    this.freebieTag,
    required this.sellerName,
    required this.sellerInitials,
    required this.sellerRating,
    this.status = BookListingStatus.available,
    this.savedAtLabel = 'Đã lưu gần đây',
  });

  /// Listing identifier.
  final String id;

  /// Course code.
  final String courseCode;

  /// Textbook title.
  final String title;

  /// Short cover title.
  final String coverShortTitle;

  /// Edition / school tag.
  final String coverSubtitle;

  /// Cover palette name.
  final String paletteName;

  /// Exchange mode.
  final ListingExchangeMode mode;

  /// Price in VND.
  final int priceVnd;

  /// Optional exchange label.
  final String? exchangeLabel;

  /// Physical condition percentage.
  final int conditionPercent;

  /// Highlight badge label.
  final String highlightTag;

  /// Freebie badge label.
  final String? freebieTag;

  /// Seller name.
  final String sellerName;

  /// Seller avatar initials.
  final String sellerInitials;

  /// Seller 5-star score.
  final double sellerRating;

  /// Real-time status (`available`, `sold`, `removed404`).
  final BookListingStatus status;

  /// Relative save timestamp.
  final String savedAtLabel;

  /// Formatted display price/mode string.
  String get formattedPrice {
    if (mode == ListingExchangeMode.freebie ||
        (mode == ListingExchangeMode.sell && priceVnd <= 0)) {
      return 'Tặng 0đ';
    }
    if (mode == ListingExchangeMode.swap && priceVnd <= 0) {
      return 'Nhận trao đổi';
    }
    return BookDetailData._formatVnd(priceVnd);
  }

  /// Returns a copy with updated [status].
  FavoriteListingItem copyWith({BookListingStatus? status}) {
    return FavoriteListingItem(
      id: id,
      courseCode: courseCode,
      title: title,
      coverShortTitle: coverShortTitle,
      coverSubtitle: coverSubtitle,
      paletteName: paletteName,
      mode: mode,
      priceVnd: priceVnd,
      exchangeLabel: exchangeLabel,
      conditionPercent: conditionPercent,
      highlightTag: highlightTag,
      freebieTag: freebieTag,
      sellerName: sellerName,
      sellerInitials: sellerInitials,
      sellerRating: sellerRating,
      status: status ?? this.status,
      savedAtLabel: savedAtLabel,
    );
  }
}

/// Abstract repository contract for Cluster 5 (`M-BOOK-01`..`M-BOOK-04`).
abstract class BookDetailRepository {
  /// Fetches full transparent textbook details (`M-BOOK-01`).
  ///
  /// Throws [NotFound404Exception] when the listing has been removed (`04-07`),
  /// or [OfflineException] when disconnected (caller falls back to
  /// [loadCachedBookDetail] for `04-06` offline read-only rendering).
  Future<BookDetailData> fetchBookDetail(
    String listingId, {
    bool simulatePartialError = false,
    bool simulateSold = false,
    bool simulateRemoved404 = false,
  });

  /// Fetches alternative textbooks sharing the same [courseCode] (`M-BOOK-02`)
  /// for `04-05` (Sold) and `04-07` (`404`).
  Future<List<BookAlternativeItem>> fetchCourseAlternatives({
    required String courseCode,
    required String excludeListingId,
    int limit = 4,
  });

  /// Toggles favorite status (`M-BOOK-03`) and returns the updated favorite count.
  Future<int> toggleFavorite({
    required String listingId,
    required bool targetFavorite,
  });

  /// Fetches the student's favorited textbooks list (`M-BOOK-04`, `04-03`).
  Future<List<FavoriteListingItem>> fetchFavorites();

  /// Returns locally cached book detail for `04-06` offline read-only mode.
  BookDetailData? loadCachedBookDetail(String listingId);
}
