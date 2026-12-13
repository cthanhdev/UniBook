import '../../../core/network/api_client.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../../listing_wizard/data/remote_listing_wizard_repository.dart';
import '../../listing_wizard/domain/listing_wizard_repository.dart';
import '../domain/profile_storefront_repository.dart';
import 'mock_profile_storefront_repository.dart';

/// Spring Boot implementation of [ProfileStorefrontRepository] (`M-PROF-01`,
/// `M-PROF-02`, `M-PROF-04`, `M-LIST-01` update, `M-LIST-04`).
class RemoteProfileStorefrontRepository implements ProfileStorefrontRepository {
  /// Creates a [RemoteProfileStorefrontRepository] backed by [ApiClient],
  /// [LocalListingDraftStore], and [LocalProfileCache].
  RemoteProfileStorefrontRepository(
    this._apiClient, {
    required this.draftStore,
    LocalProfileCache? profileCache,
  }) : _profileCache = profileCache ?? InMemoryLocalProfileCache();

  final ApiClient _apiClient;

  /// Local draft storage merged into the `Bản nháp` tab of `My Storefront`.
  final LocalListingDraftStore draftStore;
  final LocalProfileCache _profileCache;

  @override
  Future<StudentProfileSummary> fetchMyProfile({
    bool simulateNewMemberEmpty = false,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/api/v1/me/profile',
    );
    final summary = _parseProfileSummary(
      response.data ?? const <String, dynamic>{},
    );
    _profileCache.saveProfile(summary);
    return summary;
  }

  @override
  StudentProfileSummary? loadCachedProfile() => _profileCache.readProfile();

  @override
  Future<List<StorefrontListingItem>> fetchStorefrontListings() async {
    final response = await _apiClient.get<List<dynamic>>('/api/v1/me/listings');
    final raw = response.data ?? const <dynamic>[];
    final remoteItems = raw
        .whereType<Map<dynamic, dynamic>>()
        .map(_parseStorefrontListing)
        .toList(growable: false);

    final draftItems = draftStore.loadDrafts().map(_draftToStorefrontItem);
    return <StorefrontListingItem>[...remoteItems, ...draftItems];
  }

  @override
  Future<StorefrontListingItem> updateStorefrontListing({
    required String listingId,
    required int priceVnd,
    required List<PickedListingPhoto> photos,
    required List<String> highlightTags,
  }) async {
    final resolvedPhotos =
        await RemoteListingWizardRepository.presignAndUploadPendingPhotos(
      _apiClient,
      photos,
    );

    final payload = <String, dynamic>{
      'priceVnd': priceVnd,
      'highlightTags': highlightTags,
      if (resolvedPhotos.isNotEmpty)
        'images': resolvedPhotos
            .map(
              (p) => <String, dynamic>{
                'objectKey': p.uploadedObjectKey,
                'label': p.label,
                'isCover': p.isCover,
              },
            )
            .toList(growable: false),
    };

    final patchResponse = await _apiClient.patch<Map<String, dynamic>>(
      '/api/v1/listings/$listingId',
      data: payload,
    );

    final refreshedList = await fetchStorefrontListings();
    for (final item in refreshedList) {
      if (item.id == listingId) {
        return item;
      }
    }

    final detailData = patchResponse.data ?? const <String, dynamic>{};
    return StorefrontListingItem(
      id: detailData['id']?.toString() ?? listingId,
      courseCode: detailData['courseCode']?.toString() ?? '',
      title: detailData['title']?.toString() ?? '',
      paletteName: detailData['paletteName']?.toString() ?? 'blue',
      mode: _parseExchangeMode(detailData['mode']?.toString()),
      priceVnd: (detailData['priceVnd'] as num?)?.toInt() ?? priceVnd,
      conditionPercent:
          (detailData['conditionPercent'] as num?)?.toInt() ?? 85,
      tab: StorefrontTab.active,
      photos: photos,
      highlightTags: highlightTags,
    );
  }

  @override
  Future<StorefrontListingItem> setListingHidden({
    required String listingId,
    required bool hidden,
  }) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '/api/v1/listings/$listingId/state',
      data: <String, dynamic>{'hidden': hidden},
    );
    return _parseStorefrontListing(response.data ?? const <String, dynamic>{});
  }

  @override
  Future<StorefrontListingItem> markListingSold({
    required String listingId,
    required bool sold,
  }) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      '/api/v1/listings/$listingId/state',
      data: <String, dynamic>{'sold': sold},
    );
    return _parseStorefrontListing(response.data ?? const <String, dynamic>{});
  }

  @override
  Future<StorefrontListingItem> softDeleteListing(String listingId) async {
    final existingDraft = draftStore.loadDrafts().cast<ListingWizardDraft?>().firstWhere(
          (d) => d?.draftId == listingId,
          orElse: () => null,
        );
    if (existingDraft != null) {
      draftStore.deleteDraft(listingId);
      return _draftToStorefrontItem(existingDraft).copyWith(
        tab: StorefrontTab.trash,
        daysRemainingInTrash: 30,
      );
    }

    final response = await _apiClient.delete<Map<String, dynamic>>(
      '/api/v1/listings/$listingId',
    );
    return _parseStorefrontListing(response.data ?? const <String, dynamic>{});
  }

  @override
  Future<StorefrontListingItem> restoreFromTrash(String listingId) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/api/v1/listings/$listingId/restore',
    );
    return _parseStorefrontListing(response.data ?? const <String, dynamic>{});
  }

  @override
  Future<void> permanentlyDeleteListing({
    required String listingId,
    required String confirmCourseCode,
  }) async {
    await _apiClient.delete<void>(
      '/api/v1/listings/$listingId/permanent',
      data: <String, dynamic>{
        'confirmCourseCode': confirmCourseCode.trim().toUpperCase(),
      },
    );
  }

  @override
  Future<PublicSellerProfileData> fetchPublicSellerProfile(
    String sellerId, {
    bool simulateNotFound404 = false,
  }) async {
    if (simulateNotFound404) {
      throw const NotFound404Exception(
        'Người bán không tồn tại hoặc đã khóa tài khoản.',
      );
    }

    final response = await _apiClient.get<Map<String, dynamic>>(
      '/api/v1/users/$sellerId/public-profile',
    );
    final data = response.data ?? const <String, dynamic>{};

    final rawListings = data['activeListings'];
    final activeListings = rawListings is List
        ? rawListings
            .whereType<Map<dynamic, dynamic>>()
            .map(_parseStorefrontListing)
            .toList(growable: false)
        : const <StorefrontListingItem>[];

    final rawReviews = data['recentReviews'];
    final recentReviews = rawReviews is List
        ? rawReviews
            .whereType<Map<dynamic, dynamic>>()
            .map(_parseReviewItem)
            .toList(growable: false)
        : const <StudentReviewItem>[];

    return PublicSellerProfileData(
      sellerId: data['sellerId']?.toString() ?? sellerId,
      displayName: data['displayName']?.toString() ?? '',
      initials: data['initials']?.toString() ?? '',
      campusCohortBadge: data['campusCohortBadge']?.toString() ?? '',
      isVerified: data['isVerified'] as bool? ?? false,
      ratingAvg: (data['ratingAvg'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (data['reviewCount'] as num?)?.toInt() ?? 0,
      completedDealsCount: (data['completedDealsCount'] as num?)?.toInt() ?? 0,
      updatedAgoLabel: data['updatedAgoLabel']?.toString() ?? '',
      activeListings: activeListings,
      recentReviews: recentReviews,
    );
  }

  @override
  Future<StudentReviewsData> fetchStudentReviews(
    String sellerId, {
    bool simulatePartialError = false,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/api/v1/users/$sellerId/reviews',
    );
    final data = response.data ?? const <String, dynamic>{};
    final rawItems = data['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map<dynamic, dynamic>>()
            .map(_parseReviewItem)
            .toList(growable: false)
        : const <StudentReviewItem>[];

    return StudentReviewsData(
      sellerId: data['sellerId']?.toString() ?? sellerId,
      ratingAvg: (data['ratingAvg'] as num?)?.toDouble() ?? 0.0,
      totalCount: (data['totalCount'] as num?)?.toInt() ?? 0,
      fiveStarCount: (data['fiveStarCount'] as num?)?.toInt() ?? 0,
      fourStarCount: (data['fourStarCount'] as num?)?.toInt() ?? 0,
      sellerRoleCount: (data['sellerRoleCount'] as num?)?.toInt() ?? 0,
      buyerRoleCount: (data['buyerRoleCount'] as num?)?.toInt() ?? 0,
      swapCount: (data['swapCount'] as num?)?.toInt() ?? 0,
      items: items,
      partialErrorMessage: simulatePartialError
          ? 'Không thể tải thêm nhận xét chi tiết lúc này.'
          : null,
    );
  }

  StudentProfileSummary _parseProfileSummary(Map<dynamic, dynamic> json) {
    return StudentProfileSummary(
      userId: json['userId']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? '',
      initials: json['initials']?.toString() ?? '',
      universityBadge: json['universityBadge']?.toString() ?? '',
      isVerified: json['isVerified'] as bool? ?? false,
      ratingAvg: (json['ratingAvg'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      semesterLabel: json['semesterLabel']?.toString() ?? '',
      activeCount: (json['activeCount'] as num?)?.toInt() ?? 0,
      soldCount: (json['soldCount'] as num?)?.toInt() ?? 0,
      favoriteCount: (json['favoriteCount'] as num?)?.toInt() ?? 0,
      featuredListingTitle: json['featuredListingTitle']?.toString(),
      featuredCourseCode: json['featuredCourseCode']?.toString(),
      featuredPriceLabel: json['featuredPriceLabel']?.toString(),
      featuredConditionPercent:
          (json['featuredConditionPercent'] as num?)?.toInt(),
      isCachedOffline: false,
    );
  }

  StorefrontListingItem _parseStorefrontListing(Map<dynamic, dynamic> json) {
    final tabRaw = (json['tab']?.toString() ?? 'ACTIVE').toUpperCase();
    final tab = switch (tabRaw) {
      'DRAFT' => StorefrontTab.draft,
      'SOLD' => StorefrontTab.sold,
      'TRASH' => StorefrontTab.trash,
      _ => StorefrontTab.active,
    };

    final rawPhotos = json['photos'];
    final photos = rawPhotos is List
        ? rawPhotos
            .whereType<Map<dynamic, dynamic>>()
            .map(
              (photoJson) => PickedListingPhoto(
                id: photoJson['id']?.toString() ?? '',
                label: photoJson['label']?.toString() ?? 'Ảnh giáo trình',
                isCover: photoJson['isCover'] as bool? ?? false,
                sizeKb: 185,
                uploadedObjectKey: photoJson['objectKey']?.toString(),
              ),
            )
            .toList(growable: false)
        : const <PickedListingPhoto>[];

    final rawTags = json['highlightTags'];
    final tags = rawTags is List
        ? rawTags.map((e) => e.toString()).toList(growable: false)
        : const <String>[];

    return StorefrontListingItem(
      id: json['id']?.toString() ?? '',
      courseCode: json['courseCode']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      paletteName: json['paletteName']?.toString() ?? 'blue',
      mode: _parseExchangeMode(json['mode']?.toString()),
      priceVnd: (json['priceVnd'] as num?)?.toInt() ?? 0,
      conditionPercent: (json['conditionPercent'] as num?)?.toInt() ?? 85,
      tab: tab,
      highlightSummary: json['highlightSummary']?.toString(),
      freebieSummary: json['freebieSummary']?.toString(),
      viewsCount: (json['viewsCount'] as num?)?.toInt() ?? 0,
      likesCount: (json['likesCount'] as num?)?.toInt() ?? 0,
      isHidden: json['isHidden'] as bool? ?? false,
      hasActiveDeal: json['hasActiveDeal'] as bool? ?? false,
      daysRemainingInTrash:
          (json['daysRemainingInTrash'] as num?)?.toInt() ?? 30,
      statusCaption: json['statusCaption']?.toString() ?? '',
      completedRatingLabel: json['completedRatingLabel']?.toString(),
      photos: photos,
      highlightTags: tags,
    );
  }

  StudentReviewItem _parseReviewItem(Map<dynamic, dynamic> json) {
    return StudentReviewItem(
      id: json['id']?.toString() ?? '',
      reviewerName: json['reviewerName']?.toString() ?? '',
      reviewerInitials: json['reviewerInitials']?.toString() ?? '',
      reviewerCohortBadge: json['reviewerCohortBadge']?.toString() ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      timeAgoLabel: json['timeAgoLabel']?.toString() ?? '',
      courseCode: json['courseCode']?.toString() ?? '',
      handoffBadgeLabel: json['handoffBadgeLabel']?.toString() ?? '',
      isSwap: json['isSwap'] as bool? ?? false,
      isSellerRole: json['isSellerRole'] as bool? ?? true,
      comment: json['comment']?.toString() ?? '',
    );
  }

  StorefrontListingItem _draftToStorefrontItem(ListingWizardDraft draft) {
    return StorefrontListingItem(
      id: draft.draftId,
      courseCode:
          draft.courseCode.isEmpty ? 'CHƯA CHỌN' : draft.courseCode,
      title: draft.title.isEmpty
          ? 'Bản nháp giáo trình (${draft.courseCode})'
          : draft.title,
      paletteName: draft.mode == ListingExchangeMode.swap ? 'peach' : 'sand',
      mode: draft.mode,
      priceVnd: draft.priceVnd ?? 0,
      conditionPercent: draft.conditionPercent,
      tab: StorefrontTab.draft,
      statusCaption: draft.isOfflineFallback
          ? 'Lưu ngoại tuyến • Còn thiếu ảnh/bước 2'
          : 'Bản nháp cục bộ • Chạm Tiếp tục để đăng',
      photos: draft.photos,
      highlightTags: draft.highlightTags,
      draftPayload: draft,
    );
  }

  ListingExchangeMode _parseExchangeMode(String? raw) {
    return switch ((raw ?? 'SELL').toUpperCase()) {
      'SWAP' => ListingExchangeMode.swap,
      'FREEBIE' => ListingExchangeMode.freebie,
      _ => ListingExchangeMode.sell,
    };
  }
}
