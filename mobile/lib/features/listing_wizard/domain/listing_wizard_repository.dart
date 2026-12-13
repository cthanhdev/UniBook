import '../../discovery/domain/discovery_repository.dart';

/// Suggested student price corridor for a course code (`M-LIST-01`, `05-01`).
class CoursePriceGuide {
  /// Creates a [CoursePriceGuide].
  const CoursePriceGuide({
    required this.courseCode,
    required this.courseName,
    required this.minVnd,
    required this.maxVnd,
    required this.suggestedVnd,
    required this.demandCount,
  });

  /// Canonical course code (`MT1005`, `CO2003`, ...).
  final String courseCode;

  /// Human-readable course title.
  final String courseName;

  /// Recommended student floor price in VND.
  final int minVnd;

  /// Recommended student ceiling price in VND.
  final int maxVnd;

  /// Median suggested asking price in VND.
  final int suggestedVnd;

  /// Number of next-semester students watching this course code (`Zero Cold Start`).
  final int demandCount;
}

/// Locally picked & WebP-compressible listing photo (`M-LIST-02`).
class PickedListingPhoto {
  /// Creates a [PickedListingPhoto].
  const PickedListingPhoto({
    required this.id,
    required this.label,
    required this.isCover,
    required this.sizeKb,
    this.uploadedObjectKey,
  });

  /// Unique local photo ID.
  final String id;

  /// User-facing preview label (`Ảnh bìa`, `Highlight Tr. 48`, ...).
  final String label;

  /// Whether this is the primary front cover image.
  final bool isCover;

  /// Compressed WebP file size estimate in KB.
  final int sizeKb;

  /// Returned MinIO object key once uploaded via `M-LIST-02`.
  final String? uploadedObjectKey;

  /// Returns a copy with [uploadedObjectKey] attached.
  PickedListingPhoto copyWith({String? uploadedObjectKey}) {
    return PickedListingPhoto(
      id: id,
      label: label,
      isCover: isCover,
      sizeKb: sizeKb,
      uploadedObjectKey: uploadedObjectKey ?? this.uploadedObjectKey,
    );
  }
}

/// Live WebP compression & upload progress event (`05-05`, `M-LIST-02`).
class UploadProgressSnapshot {
  /// Creates an [UploadProgressSnapshot].
  const UploadProgressSnapshot({
    required this.percent,
    required this.completedCount,
    required this.totalCount,
    required this.statusLabel,
    required this.uploadedMbLabel,
  });

  /// Percentage in `0..100` rendered with `tabular-nums`.
  final int percent;

  /// Completed photo count.
  final int completedCount;

  /// Total photos queued.
  final int totalCount;

  /// Human-readable upload status line.
  final String statusLabel;

  /// Size summary (`Tập tin 1.4 MB / 1.9 MB`).
  final String uploadedMbLabel;
}

/// Full local & in-progress 2-step listing draft (`05-01..07`, `05-10`).
class ListingWizardDraft {
  /// Creates a [ListingWizardDraft].
  const ListingWizardDraft({
    required this.draftId,
    this.mode = ListingExchangeMode.sell,
    this.courseCode = 'MT1005',
    this.title = '',
    this.priceVnd,
    this.swapTargetCourse = '',
    this.swapDeltaVnd = 0,
    this.conditionPercent = 90,
    this.conditionNote = 'Bìa phẳng, chỉ sờn nhẹ gáy sách',
    this.highlightTags = const <String>[
      'Chương 2 (Tr. 45–60)',
      'Chương 4 (Tr. 112)',
    ],
    this.freebieDescription = '',
    this.campusSpotIds = const <String>['cs1'],
    this.photos = const <PickedListingPhoto>[],
    this.updatedAt,
    this.isOfflineFallback = false,
    this.idempotencyKey,
  });

  /// Stable local draft identifier.
  final String draftId;

  /// Listing transaction mode (`sell`, `swap`, `freebie`).
  final ListingExchangeMode mode;

  /// Selected course code (`MT1005`, `CO2003`, ...).
  final String courseCode;

  /// Listing book title.
  final String title;

  /// Asking price in VND when `mode == sell`.
  final int? priceVnd;

  /// Desired swap course/book when `mode == swap` (`05-07`).
  final String swapTargetCourse;

  /// Allowed cash top-up/refund within `±15.000đ` (`-15000..15000`).
  final int swapDeltaVnd;

  /// Physical condition score in percent (`70..98`).
  final int conditionPercent;

  /// Short condition summary (`05-02`).
  final String conditionNote;

  /// Marked highlight page chips (`Tr. 45–60: ...`).
  final List<String> highlightTags;

  /// Optional bundled gift / exam pack description.
  final String freebieDescription;

  /// Selected campus meetup / COD handoff options (`cs1`, `cs2`, `cod`).
  final List<String> campusSpotIds;

  /// Picked cover & highlight photos (`>= 1` required to publish).
  final List<PickedListingPhoto> photos;

  /// Timestamp of last autosave / offline fallback.
  final DateTime? updatedAt;

  /// True if preserved after `15s` timeout or offline (`05-06`).
  final bool isOfflineFallback;

  /// Stable idempotency key preserved across timeout/offline retries (`AUD-24`).
  final String? idempotencyKey;

  /// Returns an updated copy preserving omitted fields.
  ListingWizardDraft copyWith({
    String? draftId,
    ListingExchangeMode? mode,
    String? courseCode,
    String? title,
    Object? priceVnd = _unset,
    String? swapTargetCourse,
    int? swapDeltaVnd,
    int? conditionPercent,
    String? conditionNote,
    List<String>? highlightTags,
    String? freebieDescription,
    List<String>? campusSpotIds,
    List<PickedListingPhoto>? photos,
    Object? updatedAt = _unset,
    bool? isOfflineFallback,
    Object? idempotencyKey = _unset,
  }) {
    return ListingWizardDraft(
      draftId: draftId ?? this.draftId,
      mode: mode ?? this.mode,
      courseCode: courseCode ?? this.courseCode,
      title: title ?? this.title,
      priceVnd: priceVnd == _unset ? this.priceVnd : priceVnd as int?,
      swapTargetCourse: swapTargetCourse ?? this.swapTargetCourse,
      swapDeltaVnd: swapDeltaVnd ?? this.swapDeltaVnd,
      conditionPercent: conditionPercent ?? this.conditionPercent,
      conditionNote: conditionNote ?? this.conditionNote,
      highlightTags: highlightTags ?? this.highlightTags,
      freebieDescription: freebieDescription ?? this.freebieDescription,
      campusSpotIds: campusSpotIds ?? this.campusSpotIds,
      photos: photos ?? this.photos,
      updatedAt: updatedAt == _unset ? this.updatedAt : updatedAt as DateTime?,
      isOfflineFallback: isOfflineFallback ?? this.isOfflineFallback,
      idempotencyKey: idempotencyKey == _unset
          ? this.idempotencyKey
          : idempotencyKey as String?,
    );
  }
}

const Object _unset = Object();

/// Server confirmation after publishing a textbook (`M-LIST-03`, `05-03`).
class PublishListingResult {
  /// Creates a [PublishListingResult].
  const PublishListingResult({
    required this.listingId,
    required this.draft,
    required this.autoMatchedStudentsCount,
    required this.campusLabel,
  });

  /// Newly created listing ID routable to `/books/:id`.
  final String listingId;

  /// Final published snapshot rendered in `05-03` preview card.
  final ListingWizardDraft draft;

  /// Count of next-semester students notified automatically (`Zero Cold Start`).
  final int autoMatchedStudentsCount;

  /// Formatted campus label (`ĐH Bách Khoa • Cơ sở 1`).
  final String campusLabel;
}

/// Lifecycle state for `05-10` My Listings tabs.
enum MyListingLifecycle {
  /// Active listing on Marketplace.
  active,

  /// Incomplete or offline-saved local draft.
  draft,

  /// Sold or swapped listing eligible for 1-tap relist (`M-LIST-04`).
  sold,
}

/// Item displayed inside `05-10` Drafts & Sold management tabs (`M-LIST-04`).
class MyListingEntry {
  /// Creates a [MyListingEntry].
  const MyListingEntry({
    required this.id,
    required this.courseCode,
    required this.title,
    required this.paletteName,
    required this.mode,
    required this.priceVnd,
    required this.conditionPercent,
    required this.lifecycle,
    required this.statusCaption,
    this.completedCountLabel,
    this.draftPayload,
  });

  /// Listing or draft ID.
  final String id;

  /// Subject course code.
  final String courseCode;

  /// Listing headline.
  final String title;

  /// Cover palette key (`blue`, `mint`, `peach`, `sand`).
  final String paletteName;

  /// Exchange mode.
  final ListingExchangeMode mode;

  /// Price in VND (`0` for swap/freebie).
  final int priceVnd;

  /// Physical condition percentage.
  final int conditionPercent;

  /// Lifecycle tab bucket (`draft`, `sold`, `active`).
  final MyListingLifecycle lifecycle;

  /// Subtitle timestamp or missing-step hint (`Lưu ngoại tuyến • Còn thiếu bước 2`).
  final String statusCaption;

  /// Optional completed rating summary on sold items (`Xem đánh giá 5.0 ★`).
  final String? completedCountLabel;

  /// Full draft payload when [lifecycle] == [MyListingLifecycle.draft].
  final ListingWizardDraft? draftPayload;
}

/// OS abstraction for picking/capturing listing cover & highlight photos (`ADR-0001`).
abstract class ListingPhotoPickerAdapter {
  /// Picks or captures a textbook photo. Returns `null` if user cancelled.
  Future<PickedListingPhoto?> pickListingPhoto({required bool isCover});
}

/// Local draft storage seam (`ADR-0001` — replace with Drift later).
abstract class LocalListingDraftStore {
  /// Returns all locally saved drafts (`05-10`).
  List<ListingWizardDraft> loadDrafts();

  /// Saves or updates [draft] locally.
  void saveDraft(ListingWizardDraft draft);

  /// Removes a draft by [draftId].
  void deleteDraft(String draftId);

  /// Clears all locally stored drafts (e.g., on sign-out).
  void clear();
}

/// Repository contract for Batch 7 / Cluster 6 (`M-LIST-01`..`M-LIST-04`).
abstract class ListingWizardRepository {
  /// Fetches student price guidance for [courseCode] (`M-LIST-01`).
  Future<CoursePriceGuide> getSuggestedPriceRange(String courseCode);

  /// Compresses and uploads [photos] in WebP format emitting progress events
  /// (`M-LIST-02`, `05-05`), cancelling cleanly via [isCancelled] (`RB-08`) or
  /// throwing [Timeout15sException] / [OfflineException] (`05-06`).
  Stream<UploadProgressSnapshot> compressAndUploadPhotos(
    List<PickedListingPhoto> photos, {
    required bool Function() isCancelled,
    bool simulateTimeout15s = false,
  });

  /// Publishes [draft] (`M-LIST-03`, `05-03`) with `Idempotency-Key`.
  Future<PublishListingResult> publishListing(
    ListingWizardDraft draft, {
    String? idempotencyKey,
  });

  /// Fetches saved drafts & sold listings for `05-10` (`M-LIST-04`).
  Future<List<MyListingEntry>> fetchDraftsAndSoldListings();

  /// Reopens a sold listing (`M-LIST-04` *"Mở bán lại 1 chạm"*).
  Future<MyListingEntry> reopenListing(
    String listingId, {
    String? idempotencyKey,
  });
}
