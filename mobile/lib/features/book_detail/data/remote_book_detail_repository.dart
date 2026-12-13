import '../../../core/network/api_client.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../domain/book_detail_repository.dart';
import 'mock_book_detail_repository.dart';

/// Spring Boot implementation of [BookDetailRepository] (`M-BOOK-01..04`).
class RemoteBookDetailRepository implements BookDetailRepository {
  /// Creates a [RemoteBookDetailRepository] backed by [ApiClient] and
  /// [InMemoryFavoritesStore].
  RemoteBookDetailRepository(
    this._apiClient, {
    required this.favoritesStore,
  });

  final ApiClient _apiClient;

  /// Shared favorite IDs cache keeping Cluster 4 (`03-01`) and Cluster 5 (`04-01`, `04-03`) aligned.
  final InMemoryFavoritesStore favoritesStore;

  final Map<String, BookDetailData> _detailCache = <String, BookDetailData>{};

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  @override
  Future<BookDetailData> fetchBookDetail(
    String listingId, {
    bool simulatePartialError = false,
    bool simulateSold = false,
    bool simulateRemoved404 = false,
  }) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/api/v1/listings/$listingId',
    );
    final data = response.data ?? const <String, dynamic>{};
    final detail = _parseBookDetail(data);
    favoritesStore.setFavorite(detail.id, detail.isFavorite);
    _detailCache[detail.id] = detail;
    return detail;
  }

  @override
  Future<List<BookAlternativeItem>> fetchCourseAlternatives({
    required String courseCode,
    required String excludeListingId,
    int limit = 4,
  }) async {
    final normalizedCode = courseCode.trim().toUpperCase();
    if (normalizedCode.isEmpty) {
      return const <BookAlternativeItem>[];
    }

    final queryParams = <String, dynamic>{
      'courseCode': normalizedCode,
      'limit': limit,
    };
    if (_uuidRegex.hasMatch(excludeListingId.trim())) {
      queryParams['excludeListingId'] = excludeListingId.trim();
    }

    final response = await _apiClient.get<List<dynamic>>(
      '/api/v1/listings/alternatives',
      queryParameters: queryParams,
    );
    final raw = response.data ?? const <dynamic>[];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map(_parseAlternative)
        .toList(growable: false);
  }

  @override
  Future<int> toggleFavorite({
    required String listingId,
    required bool targetFavorite,
  }) async {
    final response = targetFavorite
        ? await _apiClient.put<Map<String, dynamic>>(
            '/api/v1/favorites/$listingId',
          )
        : await _apiClient.delete<Map<String, dynamic>>(
            '/api/v1/favorites/$listingId',
          );

    final data = response.data ?? const <String, dynamic>{};
    final isFavorite = data['isFavorite'] as bool? ?? targetFavorite;
    final favoriteCount = (data['favoriteCount'] as num?)?.toInt() ?? 0;

    favoritesStore.setFavorite(listingId, isFavorite);
    final cached = _detailCache[listingId];
    if (cached != null) {
      _detailCache[listingId] = cached.copyWith(
        isFavorite: isFavorite,
        favoriteCount: favoriteCount,
      );
    }
    return favoriteCount;
  }

  @override
  Future<List<FavoriteListingItem>> fetchFavorites() async {
    final response = await _apiClient.get<List<dynamic>>(
      '/api/v1/me/favorites',
    );
    final raw = response.data ?? const <dynamic>[];
    final items = raw
        .whereType<Map<dynamic, dynamic>>()
        .map(_parseFavoriteListing)
        .toList(growable: false);
    for (final item in items) {
      favoritesStore.setFavorite(item.id, true);
    }
    return items;
  }

  @override
  BookDetailData? loadCachedBookDetail(String listingId) =>
      _detailCache[listingId]?.copyWith(isCachedOffline: true);

  BookDetailData _parseBookDetail(Map<dynamic, dynamic> json) {
    final rawPages = json['highlightPages'];
    final pages = rawPages is List
        ? rawPages
            .whereType<Map<dynamic, dynamic>>()
            .map(_parseHighlightPage)
            .toList(growable: false)
        : const <HighlightPageDetail>[];

    final sellerJson = json['seller'];
    final seller = sellerJson is Map<dynamic, dynamic>
        ? _parseSellerSummary(sellerJson)
        : null;

    return BookDetailData(
      id: json['id']?.toString() ?? '',
      courseCode: json['courseCode']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      coverShortTitle: json['coverShortTitle']?.toString() ?? '',
      coverSubtitle: json['coverSubtitle']?.toString() ?? '',
      publisherTag: json['publisherTag']?.toString() ?? '',
      paletteName: json['paletteName']?.toString() ?? 'blue',
      postedAgoLabel: json['postedAgoLabel']?.toString() ?? '',
      mode: _parseExchangeMode(json['mode']?.toString()),
      priceVnd: (json['priceVnd'] as num?)?.toInt() ?? 0,
      originalPriceVnd: (json['originalPriceVnd'] as num?)?.toInt(),
      exchangeTargetLabel: json['exchangeTargetLabel']?.toString(),
      conditionPercent: (json['conditionPercent'] as num?)?.toInt() ?? 85,
      conditionDescription: json['conditionDescription']?.toString() ?? '',
      highlightPages: pages,
      freebieDescription: json['freebieDescription']?.toString(),
      seller: seller,
      status: _parseListingStatus(json['status']?.toString()),
      isFavorite: json['isFavorite'] as bool? ?? false,
      favoriteCount: (json['favoriteCount'] as num?)?.toInt() ?? 0,
      isCachedOffline: false,
    );
  }

  HighlightPageDetail _parseHighlightPage(Map<dynamic, dynamic> json) {
    final rawPublicUrl = json['publicUrl']?.toString().trim();
    return HighlightPageDetail(
      id: json['id']?.toString() ?? '',
      pageNumberLabel: json['pageNumberLabel']?.toString() ?? '',
      chapterLabel: json['chapterLabel']?.toString() ?? '',
      chipSummary: json['chipSummary']?.toString() ?? '',
      sectionTitle: json['sectionTitle']?.toString() ?? '',
      excerptText: json['excerptText']?.toString() ?? '',
      highlightNotePeach: json['highlightNotePeach']?.toString() ?? '',
      highlightFormulaSand: json['highlightFormulaSand']?.toString() ?? '',
      formulaAsideNote: json['formulaAsideNote']?.toString() ?? '',
      marginHandwrittenNote: json['marginHandwrittenNote']?.toString() ?? '',
      cameraCaptureSummary: json['cameraCaptureSummary']?.toString() ?? '',
      imageUrl:
          rawPublicUrl != null && rawPublicUrl.isNotEmpty ? rawPublicUrl : null,
      footerCredit: json['footerCredit']?.toString() ??
          '© Khoa KH&KT Máy Tính • ĐHQG TP.HCM',
      isCover: json['isCover'] as bool? ?? false,
    );
  }

  BookSellerSummary _parseSellerSummary(Map<dynamic, dynamic> json) {
    final rawSpots = json['handoffSpots'];
    final spots = rawSpots is List
        ? rawSpots.map((e) => e.toString()).toList(growable: false)
        : const <String>[];

    return BookSellerSummary(
      sellerId: json['sellerId']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? '',
      initials: json['initials']?.toString() ?? '',
      campusCohortBadge: json['campusCohortBadge']?.toString() ?? '',
      isVerified: json['isVerified'] as bool? ?? false,
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      responseRateLabel: json['responseRateLabel']?.toString() ?? '',
      handoffSpots: spots,
      useWarmAvatar: json['useWarmAvatar'] as bool? ?? false,
    );
  }

  BookAlternativeItem _parseAlternative(Map<dynamic, dynamic> json) {
    return BookAlternativeItem(
      id: json['id']?.toString() ?? '',
      courseCode: json['courseCode']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      coverShortTitle: json['coverShortTitle']?.toString() ?? '',
      coverSubtitle: json['coverSubtitle']?.toString() ?? '',
      publisherTag: json['publisherTag']?.toString() ?? '',
      paletteName: json['paletteName']?.toString() ?? 'blue',
      conditionPercent: (json['conditionPercent'] as num?)?.toInt() ?? 85,
      highlightTag: json['highlightTag']?.toString() ?? '',
      freebieTag: json['freebieTag']?.toString(),
      mode: _parseExchangeMode(json['mode']?.toString()),
      priceVnd: (json['priceVnd'] as num?)?.toInt() ?? 0,
      exchangeLabel: json['exchangeLabel']?.toString(),
      sellerName: json['sellerName']?.toString() ?? '',
      sellerRating: (json['sellerRating'] as num?)?.toDouble() ?? 5.0,
      campusLocation: json['campusLocation']?.toString() ?? '',
    );
  }

  FavoriteListingItem _parseFavoriteListing(Map<dynamic, dynamic> json) {
    return FavoriteListingItem(
      id: json['id']?.toString() ?? '',
      courseCode: json['courseCode']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      coverShortTitle: json['coverShortTitle']?.toString() ?? '',
      coverSubtitle: json['coverSubtitle']?.toString() ?? '',
      paletteName: json['paletteName']?.toString() ?? 'blue',
      mode: _parseExchangeMode(json['mode']?.toString()),
      priceVnd: (json['priceVnd'] as num?)?.toInt() ?? 0,
      exchangeLabel: json['exchangeLabel']?.toString(),
      conditionPercent: (json['conditionPercent'] as num?)?.toInt() ?? 85,
      highlightTag: json['highlightTag']?.toString() ?? '',
      freebieTag: json['freebieTag']?.toString(),
      sellerName: json['sellerName']?.toString() ?? '',
      sellerInitials: json['sellerInitials']?.toString() ?? '',
      sellerRating: (json['sellerRating'] as num?)?.toDouble() ?? 5.0,
      status: _parseListingStatus(json['status']?.toString()),
      savedAtLabel: json['savedAtLabel']?.toString() ?? 'Đã lưu gần đây',
    );
  }

  ListingExchangeMode _parseExchangeMode(String? raw) {
    return switch ((raw ?? 'SELL').toUpperCase()) {
      'SWAP' => ListingExchangeMode.swap,
      'FREEBIE' => ListingExchangeMode.freebie,
      _ => ListingExchangeMode.sell,
    };
  }

  BookListingStatus _parseListingStatus(String? raw) {
    return switch ((raw ?? 'AVAILABLE').toUpperCase()) {
      'SOLD' => BookListingStatus.sold,
      'REMOVED_404' || 'TRASH' => BookListingStatus.removed404,
      _ => BookListingStatus.available,
    };
  }
}
