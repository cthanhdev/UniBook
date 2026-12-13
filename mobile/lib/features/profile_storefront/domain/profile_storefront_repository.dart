import '../../discovery/domain/discovery_repository.dart';
import '../../listing_wizard/domain/listing_wizard_repository.dart';

/// Four tabs of `My Storefront` (`07-02`, `05-10`, `05-11`).
enum StorefrontTab {
  /// Active listings (`Đang mở bán` — `07-02`).
  active,

  /// Incomplete / offline drafts (`Bản nháp` — `05-10`).
  draft,

  /// Sold / swapped listings (`Đã bán / Đổi` — `05-10`).
  sold,

  /// Soft-deleted items retained for 30 days (`Thùng rác` — `05-11`).
  trash,
}

/// Filter chips on `All Student Reviews` (`08-04`).
enum ReviewRoleFilter {
  /// All transactions.
  all,

  /// Reviews received while acting as Seller.
  asSeller,

  /// Reviews received while acting as Buyer.
  asBuyer,

  /// 1-1 Textbook Swap reviews.
  swapOnly,
}

/// Verified student profile & storefront counters (`07-01`, `07-08`..`10`).
class StudentProfileSummary {
  /// Creates a [StudentProfileSummary].
  const StudentProfileSummary({
    required this.userId,
    required this.displayName,
    required this.initials,
    required this.universityBadge,
    required this.isVerified,
    required this.ratingAvg,
    required this.reviewCount,
    required this.semesterLabel,
    required this.activeCount,
    required this.soldCount,
    required this.favoriteCount,
    this.featuredListingTitle,
    this.featuredCourseCode,
    this.featuredPriceLabel,
    this.featuredConditionPercent,
    this.isCachedOffline = false,
  });

  /// Stable student account identifier.
  final String userId;

  /// Display name (`Nguyễn Minh Anh`).
  final String displayName;

  /// Two-letter avatar initials (`MA`).
  final String initials;

  /// Campus verification label (`Đã xác minh SV • ĐH Bách Khoa (K22)`).
  final String universityBadge;

  /// Whether student verification is active.
  final bool isVerified;

  /// Aggregated rating average (`4.9`).
  final double ratingAvg;

  /// Total review count (`16`, or `0` for new member `07-09`).
  final int reviewCount;

  /// Current academic semester label.
  final String semesterLabel;

  /// Active listings count (`tabular-nums`).
  final int activeCount;

  /// Completed sold/swapped count (`tabular-nums`).
  final int soldCount;

  /// Favorite items count (`tabular-nums`).
  final int favoriteCount;

  /// Optional highlighted active listing preview title (`07-01`).
  final String? featuredListingTitle;

  /// Featured course code (`MT1005`).
  final String? featuredCourseCode;

  /// Featured formatted price label (`45.000đ`).
  final String? featuredPriceLabel;

  /// Featured condition percent (`90`).
  final int? featuredConditionPercent;

  /// Whether rendered from offline read-only cache (`07-10`).
  final bool isCachedOffline;

  /// Returns a copy with updated counters or offline cache flag.
  StudentProfileSummary copyWith({
    int? activeCount,
    int? soldCount,
    int? favoriteCount,
    bool? isCachedOffline,
  }) {
    return StudentProfileSummary(
      userId: userId,
      displayName: displayName,
      initials: initials,
      universityBadge: universityBadge,
      isVerified: isVerified,
      ratingAvg: ratingAvg,
      reviewCount: reviewCount,
      semesterLabel: semesterLabel,
      activeCount: activeCount ?? this.activeCount,
      soldCount: soldCount ?? this.soldCount,
      favoriteCount: favoriteCount ?? this.favoriteCount,
      featuredListingTitle: featuredListingTitle,
      featuredCourseCode: featuredCourseCode,
      featuredPriceLabel: featuredPriceLabel,
      featuredConditionPercent: featuredConditionPercent,
      isCachedOffline: isCachedOffline ?? this.isCachedOffline,
    );
  }
}

/// Listing card item managed inside `My Storefront` (`07-02`, `05-09..11`).
class StorefrontListingItem {
  /// Creates a [StorefrontListingItem].
  const StorefrontListingItem({
    required this.id,
    required this.courseCode,
    required this.title,
    required this.paletteName,
    required this.mode,
    required this.priceVnd,
    required this.conditionPercent,
    required this.tab,
    this.highlightSummary,
    this.freebieSummary,
    this.viewsCount = 0,
    this.likesCount = 0,
    this.isHidden = false,
    this.hasActiveDeal = false,
    this.daysRemainingInTrash = 30,
    this.statusCaption = '',
    this.completedRatingLabel,
    this.photos = const <PickedListingPhoto>[],
    this.highlightTags = const <String>[],
    this.draftPayload,
  });

  /// Listing or local draft ID.
  final String id;

  /// Canonical course code (`MT1005`, `CO2003`, ...).
  final String courseCode;

  /// Textbook headline.
  final String title;

  /// Cover palette (`blue`, `mint`, `peach`, `sand`).
  final String paletteName;

  /// Exchange mode (`sell`, `swap`, `freebie`).
  final ListingExchangeMode mode;

  /// Price in VND (`0` for swap/freebie).
  final int priceVnd;

  /// Condition percent (`70..98`).
  final int conditionPercent;

  /// Tab bucket (`active`, `draft`, `sold`, `trash`).
  final StorefrontTab tab;

  /// Short highlight summary badge (`Highlight Chương 1–3`).
  final String? highlightSummary;

  /// Bundled freebie badge (`Tặng đề cương`).
  final String? freebieSummary;

  /// View counter (`tabular-nums`).
  final int viewsCount;

  /// Favorite counter (`tabular-nums`).
  final int likesCount;

  /// Temporarily hidden from Explore (`05-09` Tier 1 Undo `8s`).
  final bool isHidden;

  /// Blocks deletion with `409 Conflict` when Meetup/COD/Swap is active (`RB-05`).
  final bool hasActiveDeal;

  /// Days remaining before auto-purge in Trash (`05-11`, default `30`).
  final int daysRemainingInTrash;

  /// Descriptive status subtitle.
  final String statusCaption;

  /// Optional completed rating badge (`Xem đánh giá 5.0 ★`).
  final String? completedRatingLabel;

  /// Attached photos edited inside `05-09`.
  final List<PickedListingPhoto> photos;

  /// Attached highlight page tags edited inside `05-09`.
  final List<String> highlightTags;

  /// Original local draft payload when [tab] == [StorefrontTab.draft].
  final ListingWizardDraft? draftPayload;

  /// Returns an updated copy preserving omitted fields.
  StorefrontListingItem copyWith({
    String? title,
    int? priceVnd,
    int? conditionPercent,
    StorefrontTab? tab,
    bool? isHidden,
    int? daysRemainingInTrash,
    String? statusCaption,
    List<PickedListingPhoto>? photos,
    List<String>? highlightTags,
  }) {
    return StorefrontListingItem(
      id: id,
      courseCode: courseCode,
      title: title ?? this.title,
      paletteName: paletteName,
      mode: mode,
      priceVnd: priceVnd ?? this.priceVnd,
      conditionPercent: conditionPercent ?? this.conditionPercent,
      tab: tab ?? this.tab,
      highlightSummary: highlightSummary,
      freebieSummary: freebieSummary,
      viewsCount: viewsCount,
      likesCount: likesCount,
      isHidden: isHidden ?? this.isHidden,
      hasActiveDeal: hasActiveDeal,
      daysRemainingInTrash: daysRemainingInTrash ?? this.daysRemainingInTrash,
      statusCaption: statusCaption ?? this.statusCaption,
      completedRatingLabel: completedRatingLabel,
      photos: photos ?? this.photos,
      highlightTags: highlightTags ?? this.highlightTags,
      draftPayload: draftPayload,
    );
  }
}

/// Student review item shown on `07-06` and `08-04`.
class StudentReviewItem {
  /// Creates a [StudentReviewItem].
  const StudentReviewItem({
    required this.id,
    required this.reviewerName,
    required this.reviewerInitials,
    required this.reviewerCohortBadge,
    required this.rating,
    required this.timeAgoLabel,
    required this.courseCode,
    required this.handoffBadgeLabel,
    required this.isSwap,
    required this.isSellerRole,
    required this.comment,
  });

  /// Unique review ID.
  final String id;

  /// Reviewer display name.
  final String reviewerName;

  /// Two-letter avatar initials.
  final String reviewerInitials;

  /// Verified cohort tag (`Đã xác minh SV • K22`).
  final String reviewerCohortBadge;

  /// Numeric rating (`4.8`, `5.0`, ...).
  final double rating;

  /// Relative timestamp (`2 ngày trước`).
  final String timeAgoLabel;

  /// Subject course code (`CO2003`, ...).
  final String courseCode;

  /// Handover tag (`Thư viện CS1`, `Đổi sách • Sảnh A1`, ...).
  final String handoffBadgeLabel;

  /// Whether this review came from a `1-1` swap.
  final bool isSwap;

  /// True if the reviewed student acted as seller; false if buyer.
  final bool isSellerRole;

  /// Review comment text.
  final String comment;
}

/// Public seller profile response (`M-PROF-02`, `07-06`).
class PublicSellerProfileData {
  /// Creates a [PublicSellerProfileData].
  const PublicSellerProfileData({
    required this.sellerId,
    required this.displayName,
    required this.initials,
    required this.campusCohortBadge,
    required this.isVerified,
    required this.ratingAvg,
    required this.reviewCount,
    required this.completedDealsCount,
    required this.updatedAgoLabel,
    required this.activeListings,
    required this.recentReviews,
  });

  /// Seller user ID.
  final String sellerId;

  /// Seller display name.
  final String displayName;

  /// Two-letter initials.
  final String initials;

  /// Cohort badge (`Đã xác minh SV • ĐH Bách Khoa (K21)`).
  final String campusCohortBadge;

  /// Whether seller is verified.
  final bool isVerified;

  /// Aggregated rating (`4.9`).
  final double ratingAvg;

  /// Total review count (`18`).
  final int reviewCount;

  /// Completed deals counter (`22`).
  final int completedDealsCount;

  /// Freshness subtitle (`Cập nhật 2 giờ trước`).
  final String updatedAgoLabel;

  /// Publicly listed active textbooks.
  final List<StorefrontListingItem> activeListings;

  /// Preview list of recent student reviews.
  final List<StudentReviewItem> recentReviews;
}

/// Aggregated reviews page response (`M-PROF-04`, `08-04`).
class StudentReviewsData {
  /// Creates a [StudentReviewsData].
  const StudentReviewsData({
    required this.sellerId,
    required this.ratingAvg,
    required this.totalCount,
    required this.fiveStarCount,
    required this.fourStarCount,
    required this.sellerRoleCount,
    required this.buyerRoleCount,
    required this.swapCount,
    required this.items,
    this.partialErrorMessage,
  });

  /// Target student ID.
  final String sellerId;

  /// Average rating (`4.9`).
  final double ratingAvg;

  /// Total review count (`18`).
  final int totalCount;

  /// 5-star review count (`16`).
  final int fiveStarCount;

  /// 4-star review count (`2`).
  final int fourStarCount;

  /// Seller-role count (`14`).
  final int sellerRoleCount;

  /// Buyer-role count (`4`).
  final int buyerRoleCount;

  /// Swap count (`5`).
  final int swapCount;

  /// Review cards.
  final List<StudentReviewItem> items;

  /// Non-blocking partial error when review comments list fails (`ST-07`).
  final String? partialErrorMessage;
}

/// Offline read-only profile cache (`ADR-0001`, `07-10`).
abstract class LocalProfileCache {
  /// Returns last cached [StudentProfileSummary] or null if never cached.
  StudentProfileSummary? readProfile();

  /// Saves latest [summary] locally for offline viewing.
  void saveProfile(StudentProfileSummary summary);

  /// Clears cached profile (e.g., on sign-out).
  void clear();
}

/// Boundary for Cluster 7 Profile, Storefront, 30d Trash & Public Reviews.
abstract class ProfileStorefrontRepository {
  /// Fetches personal student profile summary (`M-PROF-01`).
  Future<StudentProfileSummary> fetchMyProfile({
    bool simulateNewMemberEmpty = false,
  });

  /// Reads cached profile offline without network call (`07-10`).
  StudentProfileSummary? loadCachedProfile();

  /// Fetches all listings across `ACTIVE`, `DRAFT`, `SOLD`, `TRASH` (`M-LIST-04`).
  Future<List<StorefrontListingItem>> fetchStorefrontListings();

  /// Updates an existing listing's title, price, photos, or highlight tags (`M-LIST-01`, `05-09`).
  Future<StorefrontListingItem> updateStorefrontListing({
    required String listingId,
    required int priceVnd,
    required List<PickedListingPhoto> photos,
    required List<String> highlightTags,
  });

  /// Toggles temporary hide visibility (`M-LIST-04`, `05-09` Tier 1 Undo `8s`).
  Future<StorefrontListingItem> setListingHidden({
    required String listingId,
    required bool hidden,
  });

  /// Marks an active listing as sold/swapped or reverts (`M-LIST-04`, `07-02`).
  Future<StorefrontListingItem> markListingSold({
    required String listingId,
    required bool sold,
  });

  /// Moves a listing to 30-day Trash (`M-LIST-04`, `RB-03`, `05-09`/`05-11`).
  ///
  /// Throws `Conflict409Exception` if `hasActiveDeal == true` (`RB-05`).
  Future<StorefrontListingItem> softDeleteListing(String listingId);

  /// Restores a trashed listing back to `ACTIVE` (`M-LIST-04`, `05-11` Tier 2).
  Future<StorefrontListingItem> restoreFromTrash(String listingId);

  /// Permanently purges a trashed listing (`M-LIST-04`, `05-11` Tier 3).
  ///
  /// Requires [confirmCourseCode] to match `listing.courseCode`.
  Future<void> permanentlyDeleteListing({
    required String listingId,
    required String confirmCourseCode,
  });

  /// Fetches public seller profile (`M-PROF-02`, `07-06`).
  Future<PublicSellerProfileData> fetchPublicSellerProfile(
    String sellerId, {
    bool simulateNotFound404 = false,
  });

  /// Fetches all student reviews & breakdown (`M-PROF-04`, `08-04`).
  Future<StudentReviewsData> fetchStudentReviews(
    String sellerId, {
    bool simulatePartialError = false,
  });
}
