import '../../auth/domain/auth_repository.dart';

/// Canonical course code pattern synced with BE (`^[A-Z0-9]{4,16}$`, `AUD-04`).
final RegExp kCourseCodePattern = RegExp(r'^[A-Z0-9]{4,16}$');

/// Returns true if [rawCode] matches `^[A-Z0-9]{4,16}$` after trimming & uppercasing.
bool isValidCourseCode(String rawCode) =>
    kCourseCodePattern.hasMatch(rawCode.trim().toUpperCase());

/// Exchange mode filter for Discovery Feed & Search (`03-01`, `03-02`).
enum ListingExchangeMode {
  /// Show all modes (`Tất cả`).
  all,

  /// Cash sale (`Bán lại`).
  sell,

  /// 1-on-1 textbook swap (`Trao đổi sách`).
  swap,

  /// Free giveaway (`Tặng 0đ`).
  freebie,
}

/// Campus handover zone selectable in header & filter sheet (`03-01`, `03-02`, `03-06`).
class CampusOption {
  /// Creates a [CampusOption].
  const CampusOption({
    required this.id,
    required this.shortLabel,
    required this.fullName,
    this.isNewLaunchEmpty = false,
  });

  /// Stable campus identifier (`'cs1'`, `'cs2'`, `'new_campus'`).
  final String id;

  /// Compact pill label shown in `UniBookTopBar.home`.
  final String shortLabel;

  /// Descriptive campus point shown in `03-02` filter sheet.
  final String fullName;

  /// Whether this campus represents a newly launched 0-listing campus (`03-06`).
  final bool isNewLaunchEmpty;
}

/// Textbook listing card summary used in Explore Feed (`03-01`), Next-Semester
/// Auto-Match (`03-03`), and Offline Cache (`03-08`).
class ListingSummary {
  /// Creates a [ListingSummary].
  const ListingSummary({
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
    required this.highlightLabel,
    this.freebieLabel,
    required this.sellerName,
    required this.sellerInitials,
    this.isSellerVerified = true,
    required this.sellerRating,
    this.useWarmSellerAvatar = false,
    required this.campusId,
    this.isFavorite = false,
    this.isCachedOffline = false,
    this.coverImageUrl,
  });

  /// Stable listing ID.
  final String id;

  /// Official course code (`'CO2003'`, `'MT2013'`, ...).
  final String courseCode;

  /// Full textbook title (rendered with `line-clamp-2`).
  final String title;

  /// Short cover title for offline-first [UniBookBookCover].
  final String coverShortTitle;

  /// University / faculty subtitle on cover.
  final String coverSubtitle;

  /// Cover palette (`'blue'`, `'mint'`, `'peach'`, `'sand'`, `'neutral'`).
  final String paletteName;

  /// Sale / swap / freebie mode.
  final ListingExchangeMode mode;

  /// Price in VND (`0` for giveaway / swap-only).
  final int priceVnd;

  /// Optional swap label (e.g. `'Nhận trao đổi'`).
  final String? exchangeLabel;

  /// Condition percentage (`80..99`).
  final int conditionPercent;

  /// Highlight badge label (`'Highlight 14 tr'`, `'Ít đánh dấu'`, `'Chưa viết'`).
  final String highlightLabel;

  /// Optional bundled gift badge (`'Tặng đề cương'`).
  final String? freebieLabel;

  /// Seller display name.
  final String sellerName;

  /// Seller avatar initials.
  final String sellerInitials;

  /// Verified student check icon.
  final bool isSellerVerified;

  /// Seller rating (`4.8`, `4.9`, ...).
  final double sellerRating;

  /// Uses warm peach seller avatar when true.
  final bool useWarmSellerAvatar;

  /// Campus ID (`'cs1'` or `'cs2'`).
  final String campusId;

  /// Favorite heart state.
  final bool isFavorite;

  /// Whether this listing detail/cover is cached for offline reading (`03-08`).
  final bool isCachedOffline;

  /// Optional remote cover image URL returned by BE (`coverImageUrl`, `AUD-29`).
  final String? coverImageUrl;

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
    return '${buffer.toString()}đ';
  }

  /// Returns a copy with overridden [isFavorite] or [isCachedOffline].
  ListingSummary copyWith({
    bool? isFavorite,
    bool? isCachedOffline,
  }) {
    return ListingSummary(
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
      highlightLabel: highlightLabel,
      freebieLabel: freebieLabel,
      sellerName: sellerName,
      sellerInitials: sellerInitials,
      isSellerVerified: isSellerVerified,
      sellerRating: sellerRating,
      useWarmSellerAvatar: useWarmSellerAvatar,
      campusId: campusId,
      isFavorite: isFavorite ?? this.isFavorite,
      isCachedOffline: isCachedOffline ?? this.isCachedOffline,
      coverImageUrl: coverImageUrl,
    );
  }
}

/// Filter & search query state driving `03-01`, `03-02`, and `03-04`.
class DiscoveryFilter {
  /// Creates a [DiscoveryFilter].
  const DiscoveryFilter({
    this.query = '',
    this.mode = ListingExchangeMode.all,
    this.minCondition85 = false,
    this.hasFreebie = false,
    this.lowHighlight = false,
    this.campusId = 'all',
    this.courseCodeFilter,
  });

  /// Search keyword or course code (`'MT3011'`, `'Giải tích'`).
  final String query;

  /// Selected exchange mode.
  final ListingExchangeMode mode;

  /// Only show listings with `conditionPercent >= 85`.
  final bool minCondition85;

  /// Only show listings with bundled freebies.
  final bool hasFreebie;

  /// Only show listings marked low highlight / clean pages.
  final bool lowHighlight;

  /// Selected campus ID (`'all'`, `'cs1'`, `'cs2'`, `'new_campus'`).
  final String campusId;

  /// Optional quick filter for a specific course code (`03-04` suggestion chip).
  final String? courseCodeFilter;

  /// Number of active filter dimensions excluding campus `'all'`.
  int get activeFilterCount {
    var count = 0;
    if (query.trim().isNotEmpty) count += 1;
    if (mode != ListingExchangeMode.all) count += 1;
    if (minCondition85) count += 1;
    if (hasFreebie) count += 1;
    if (lowHighlight) count += 1;
    if (campusId != 'all') count += 1;
    if (courseCodeFilter != null && courseCodeFilter!.isNotEmpty) count += 1;
    return count;
  }

  /// Whether any search or filter constraint is active (`03-04` vs `03-06`).
  bool get hasActiveFilters => activeFilterCount > 0;

  /// Clears all search & filter criteria (`RB-01` `"Xóa toàn bộ bộ lọc"`).
  DiscoveryFilter clearAll({String? keepCampusId}) {
    return DiscoveryFilter(
      campusId: keepCampusId ?? 'all',
    );
  }

  static const Object _unset = Object();

  /// Returns a copy with updated fields.
  DiscoveryFilter copyWith({
    String? query,
    ListingExchangeMode? mode,
    bool? minCondition85,
    bool? hasFreebie,
    bool? lowHighlight,
    String? campusId,
    Object? courseCodeFilter = _unset,
  }) {
    return DiscoveryFilter(
      query: query ?? this.query,
      mode: mode ?? this.mode,
      minCondition85: minCondition85 ?? this.minCondition85,
      hasFreebie: hasFreebie ?? this.hasFreebie,
      lowHighlight: lowHighlight ?? this.lowHighlight,
      campusId: campusId ?? this.campusId,
      courseCodeFilter: courseCodeFilter == _unset
          ? this.courseCodeFilter
          : courseCodeFilter as String?,
    );
  }
}

/// Explore Feed result payload (`M-DISC-01` / `M-DISC-02`).
class DiscoveryFeedResult {
  /// Creates a [DiscoveryFeedResult].
  const DiscoveryFeedResult({
    required this.items,
    required this.totalCampusBooks,
    required this.nextSemesterMatchCount,
    this.page = 0,
    this.size = 20,
    this.totalElements = 0,
    this.totalPages = 1,
    this.hasNext = false,
    this.isNewCampusEmpty = false,
    this.hasPartialBannerError = false,
    this.isFromOfflineCache = false,
  });

  /// Matched textbook listings.
  final List<ListingSummary> items;

  /// Total listings available at the active campus.
  final int totalCampusBooks;

  /// Matched listings count for the student's next-semester courses.
  final int nextSemesterMatchCount;

  /// Zero-based page index returned by the backend (`AUD-09`).
  final int page;

  /// Page size requested/returned (`AUD-09`).
  final int size;

  /// Total matched elements across all pages.
  final int totalElements;

  /// Total pages available.
  final int totalPages;

  /// Whether a subsequent page exists (`page + 1`).
  final bool hasNext;

  /// True when campus has zero listings yet (`03-06`).
  final bool isNewCampusEmpty;

  /// Localized fail-safe flag (`ST-07`) for the next-semester banner only.
  final bool hasPartialBannerError;

  /// True when loaded from local offline snapshot (`03-08`).
  final bool isFromOfflineCache;
}

/// Course-grouped recommendations shown on Tab 2 (`03-03`, `M-DISC-03`).
class NextSemesterCourseGroup {
  /// Creates a [NextSemesterCourseGroup].
  const NextSemesterCourseGroup({
    required this.courseCode,
    required this.courseName,
    required this.listings,
  });

  /// Course code header badge (`'CO2003'`).
  final String courseCode;

  /// Course display title (`'Cấu trúc dữ liệu & Giải thuật'`).
  final String courseName;

  /// Matched textbook listings for this course.
  final List<ListingSummary> listings;
}

/// Next-semester course preferences & alert toggles (`07-07`, `M-PROF-05`).
class NextSemesterSettings {
  /// Creates [NextSemesterSettings].
  const NextSemesterSettings({
    this.courseCodes = const <String>['CO2003', 'MT2013', 'MT1005'],
    this.autoNotifyNewMatches = true,
    this.notifyFreebieMatches = true,
  });

  /// Selected course codes (`Zero Cold Start`).
  final List<String> courseCodes;

  /// Auto-message / push alert when matching books are listed (`07-07`).
  final bool autoNotifyNewMatches;

  /// Extra alert when a listing includes bundled study notes (`07-07`).
  final bool notifyFreebieMatches;

  /// Returns a copy with overridden properties.
  NextSemesterSettings copyWith({
    List<String>? courseCodes,
    bool? autoNotifyNewMatches,
    bool? notifyFreebieMatches,
  }) {
    return NextSemesterSettings(
      courseCodes: courseCodes ?? this.courseCodes,
      autoNotifyNewMatches: autoNotifyNewMatches ?? this.autoNotifyNewMatches,
      notifyFreebieMatches: notifyFreebieMatches ?? this.notifyFreebieMatches,
    );
  }
}

/// Local offline cache interface (`ST-08`, `03-08`). Ready to swap to Drift.
abstract interface class LocalDiscoveryCache {
  /// Loads cached marketplace listings for read-only offline mode (`03-08`).
  List<ListingSummary> loadCachedListings();

  /// Persists the latest feed snapshot locally.
  void saveCachedListings(List<ListingSummary> listings);

  /// Clears cached listings (e.g., on sign-out).
  void clear();
}

/// Repository contract for Cluster 4 Discovery, Search/Filter, Next-Semester
/// Auto-Match, Course Alerts, and Course Settings (`M-DISC-01..04`, `M-PROF-05`).
abstract interface class DiscoveryRepository {
  /// Supported campus handover zones.
  List<CampusOption> getCampuses();

  /// Catalog of popular courses selectable in `07-07`.
  List<CourseOption> getAvailableCoursesCatalog();

  /// Fetches Explore Feed or filtered listings (`M-DISC-01` / `M-DISC-02`).
  Future<DiscoveryFeedResult> fetchExploreFeed({
    required DiscoveryFilter filter,
    required List<String> nextSemesterCourseCodes,
    int page = 0,
    int size = 20,
    bool simulateNewCampusEmpty = false,
    bool simulatePartialBannerError = false,
  });

  /// Live preview count for `Confirm-by-preview` button on `03-02` (`M-DISC-02`).
  Future<int> previewFilterCount(DiscoveryFilter filter);

  /// Fetches grouped next-semester recommendations for `03-03` (`M-DISC-03`).
  Future<List<NextSemesterCourseGroup>> fetchNextSemesterRecommendations(
    List<String> courseCodes,
  );

  /// Subscribes to new-listing alerts for [courseCode] (`M-DISC-04`).
  Future<void> subscribeCourseAlert(String courseCode);

  /// Unsubscribes from [courseCode] alerts (`RB-02` Undo `8s`, `M-DISC-04`).
  Future<void> unsubscribeCourseAlert(String courseCode);

  /// Loads current next-semester settings (`07-07`, `M-PROF-05`).
  Future<NextSemesterSettings> fetchNextSemesterSettings();

  /// Saves updated next-semester settings (`07-07`, `M-PROF-05`).
  Future<NextSemesterSettings> updateNextSemesterSettings(
    NextSemesterSettings settings,
  );

  /// Persists favorite heart toggle (`RB-06` optimistic rollback on error).
  Future<void> toggleFavorite({
    required String listingId,
    required bool targetFavorite,
  });

  /// Reads cached offline listings snapshot (`03-08`, `ST-08`).
  List<ListingSummary> loadOfflineSnapshot();
}
