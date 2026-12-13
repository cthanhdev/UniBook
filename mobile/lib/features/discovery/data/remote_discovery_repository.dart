import 'dart:async';

import '../../../core/network/api_client.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/discovery_repository.dart';
import 'mock_discovery_repository.dart';

/// Spring Boot implementation of [DiscoveryRepository] (`M-DISC-01..04`, `M-PROF-05`).
class RemoteDiscoveryRepository implements DiscoveryRepository {
  /// Creates a [RemoteDiscoveryRepository] backed by [ApiClient] and [LocalDiscoveryCache].
  RemoteDiscoveryRepository(
    this._apiClient, {
    LocalDiscoveryCache? cache,
    this.universityId = 'hcmut',
  }) : _cache = cache ?? InMemoryLocalDiscoveryCache();

  final ApiClient _apiClient;
  final LocalDiscoveryCache _cache;

  /// Active university ID used to fetch course metadata (`AUD-09`).
  final String universityId;

  List<CampusOption> _campuses = _fallbackCampuses;
  List<CourseOption> _courseCatalog = _fallbackCourses;
  bool _metadataHydrated = false;

  static const List<CampusOption> _fallbackCampuses = <CampusOption>[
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
  ];

  static const List<CourseOption> _fallbackCourses = <CourseOption>[
    CourseOption(
      code: 'CO2003',
      name: 'Cấu trúc dữ liệu & Giải thuật',
      credits: 4,
      semesterLabel: 'Kỳ 2 (2026–2027)',
      matchedListingsCount: 0,
    ),
    CourseOption(
      code: 'MT2013',
      name: 'Xác suất & Thống kê',
      credits: 3,
      semesterLabel: 'Kỳ 2 (2026–2027)',
      matchedListingsCount: 0,
    ),
    CourseOption(
      code: 'MT1005',
      name: 'Giải tích 2',
      credits: 4,
      semesterLabel: 'Kỳ 2 (2026–2027)',
      matchedListingsCount: 0,
    ),
  ];

  @override
  List<CampusOption> getCampuses() => List<CampusOption>.unmodifiable(_campuses);

  @override
  List<CourseOption> getAvailableCoursesCatalog() =>
      List<CourseOption>.unmodifiable(_courseCatalog);

  @override
  Future<DiscoveryFeedResult> fetchExploreFeed({
    required DiscoveryFilter filter,
    required List<String> nextSemesterCourseCodes,
    int page = 0,
    int size = 20,
    bool simulateNewCampusEmpty = false,
    bool simulatePartialBannerError = false,
  }) async {
    if (!_metadataHydrated) {
      unawaited(_hydrateMetadataQuietly());
    }

    final hasFilter = filter.query.trim().isNotEmpty ||
        filter.mode != ListingExchangeMode.all ||
        filter.minCondition85 ||
        filter.hasFreebie ||
        filter.lowHighlight ||
        (filter.courseCodeFilter?.trim().isNotEmpty ?? false) ||
        filter.campusId != 'all';

    final endpoint =
        hasFilter ? '/api/v1/listings/search' : '/api/v1/listings/feed';
    final queryParams = <String, dynamic>{
      ..._buildFilterQueryParams(filter),
      'page': page,
      'size': size,
    };

    final response = await _apiClient.get<Map<String, dynamic>>(
      endpoint,
      queryParameters: queryParams,
    );

    final data = response.data ?? const <String, dynamic>{};
    final rawItems = data['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map<dynamic, dynamic>>()
            .map(_parseListingSummary)
            .toList(growable: false)
        : const <ListingSummary>[];

    if (items.isNotEmpty && page == 0) {
      _cache.saveCachedListings(items);
    }

    final resolvedPage = (data['page'] as num?)?.toInt() ?? page;
    final resolvedSize = (data['size'] as num?)?.toInt() ?? size;
    final totalElements =
        (data['totalElements'] as num?)?.toInt() ?? items.length;
    final totalPages = (data['totalPages'] as num?)?.toInt() ?? 1;
    final hasNext = data['hasNext'] as bool? ?? false;

    return DiscoveryFeedResult(
      items: items,
      totalCampusBooks: (data['totalCampusBooks'] as num?)?.toInt() ?? 0,
      nextSemesterMatchCount:
          (data['nextSemesterMatchCount'] as num?)?.toInt() ?? 0,
      page: resolvedPage,
      size: resolvedSize,
      totalElements: totalElements,
      totalPages: totalPages,
      hasNext: hasNext,
      isNewCampusEmpty: data['isNewCampusEmpty'] as bool? ?? false,
      hasPartialBannerError:
          (data['hasPartialBannerError'] as bool? ?? false) ||
              simulatePartialBannerError,
    );
  }

  @override
  Future<int> previewFilterCount(DiscoveryFilter filter) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/api/v1/listings/search/count',
      queryParameters: _buildFilterQueryParams(filter),
    );
    final data = response.data ?? const <String, dynamic>{};
    return (data['count'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<List<NextSemesterCourseGroup>> fetchNextSemesterRecommendations(
    List<String> courseCodes,
  ) async {
    final cleanedCodes = courseCodes
        .map((c) => c.trim().toUpperCase())
        .where((c) => c.isNotEmpty)
        .toList(growable: false);
    if (cleanedCodes.isEmpty) {
      return const <NextSemesterCourseGroup>[];
    }

    final response = await _apiClient.get<List<dynamic>>(
      '/api/v1/recommendations/next-semester',
      queryParameters: <String, dynamic>{
        'courseCodes': cleanedCodes,
      },
    );

    final rawGroups = response.data ?? const <dynamic>[];
    return rawGroups.whereType<Map<dynamic, dynamic>>().map((groupJson) {
      final rawListings = groupJson['listings'];
      final listings = rawListings is List
          ? rawListings
              .whereType<Map<dynamic, dynamic>>()
              .map(_parseListingSummary)
              .toList(growable: false)
          : const <ListingSummary>[];

      return NextSemesterCourseGroup(
        courseCode: groupJson['courseCode']?.toString() ?? '',
        courseName: groupJson['courseName']?.toString() ?? '',
        listings: listings,
      );
    }).toList(growable: false);
  }

  @override
  Future<void> subscribeCourseAlert(String courseCode) async {
    final normalized = courseCode.trim().toUpperCase();
    await _apiClient.post<void>('/api/v1/alerts/courses/$normalized');
  }

  @override
  Future<void> unsubscribeCourseAlert(String courseCode) async {
    final normalized = courseCode.trim().toUpperCase();
    await _apiClient.delete<void>('/api/v1/alerts/courses/$normalized');
  }

  @override
  Future<NextSemesterSettings> fetchNextSemesterSettings() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/api/v1/me/next-semester-courses',
    );
    return _parseNextSemesterSettings(
      response.data ?? const <String, dynamic>{},
    );
  }

  @override
  Future<NextSemesterSettings> updateNextSemesterSettings(
    NextSemesterSettings settings,
  ) async {
    final response = await _apiClient.put<Map<String, dynamic>>(
      '/api/v1/me/next-semester-courses',
      data: <String, dynamic>{
        'courseCodes': settings.courseCodes,
        'autoNotifyNewMatches': settings.autoNotifyNewMatches,
        'notifyFreebieMatches': settings.notifyFreebieMatches,
      },
    );
    return _parseNextSemesterSettings(
      response.data ?? const <String, dynamic>{},
    );
  }

  @override
  Future<void> toggleFavorite({
    required String listingId,
    required bool targetFavorite,
  }) async {
    if (targetFavorite) {
      await _apiClient.put<void>('/api/v1/favorites/$listingId');
    } else {
      await _apiClient.delete<void>('/api/v1/favorites/$listingId');
    }
  }

  @override
  List<ListingSummary> loadOfflineSnapshot() => _cache
      .loadCachedListings()
      .map((item) => item.copyWith(isCachedOffline: true))
      .toList(growable: false);

  Future<void> _hydrateMetadataQuietly() async {
    try {
      final campusesResponse =
          await _apiClient.get<List<dynamic>>('/api/v1/campuses');
      final rawCampuses = campusesResponse.data ?? const <dynamic>[];
      final parsedCampuses = rawCampuses
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (json) => CampusOption(
              id: json['id']?.toString() ?? '',
              shortLabel: json['shortLabel']?.toString() ?? '',
              fullName: json['fullName']?.toString() ?? '',
              isNewLaunchEmpty: json['isNewLaunchEmpty'] as bool? ?? false,
            ),
          )
          .where((c) => c.id.isNotEmpty)
          .toList(growable: false);
      if (parsedCampuses.isNotEmpty) {
        _campuses = parsedCampuses;
      }

      final coursesResponse = await _apiClient.get<List<dynamic>>(
        '/api/v1/universities/${universityId.trim().isEmpty ? 'hcmut' : universityId.trim()}/courses',
      );
      final rawCourses = coursesResponse.data ?? const <dynamic>[];
      final parsedCourses = rawCourses
          .whereType<Map<dynamic, dynamic>>()
          .map(
            (json) => CourseOption(
              code: json['code']?.toString() ?? '',
              name: json['name']?.toString() ?? '',
              credits: (json['credits'] as num?)?.toInt() ?? 0,
              semesterLabel: json['semesterLabel']?.toString() ?? '',
              matchedListingsCount:
                  (json['matchedListingsCount'] as num?)?.toInt() ?? 0,
            ),
          )
          .where((c) => c.code.isNotEmpty)
          .toList(growable: false);
      if (parsedCourses.isNotEmpty) {
        _courseCatalog = parsedCourses;
      }
      _metadataHydrated = true;
    } catch (_) {
      // Retain fallback metadata when offline or before backend warms up.
    }
  }

  Map<String, dynamic> _buildFilterQueryParams(DiscoveryFilter filter) {
    final params = <String, dynamic>{
      'campusId': filter.campusId,
      'mode': switch (filter.mode) {
        ListingExchangeMode.all => 'ALL',
        ListingExchangeMode.sell => 'SELL',
        ListingExchangeMode.swap => 'SWAP',
        ListingExchangeMode.freebie => 'FREEBIE',
      },
      'minCondition85': filter.minCondition85,
      'hasFreebie': filter.hasFreebie,
      'lowHighlight': filter.lowHighlight,
    };

    final trimmedQuery = filter.query.trim();
    if (trimmedQuery.isNotEmpty) {
      params['q'] = trimmedQuery;
    }

    final courseFilter = filter.courseCodeFilter?.trim();
    if (courseFilter != null && courseFilter.isNotEmpty) {
      params['courseCode'] = courseFilter;
    }

    return params;
  }

  ListingSummary _parseListingSummary(Map<dynamic, dynamic> json) {
    final rawMode = (json['mode']?.toString() ?? 'SELL').toUpperCase();
    final mode = switch (rawMode) {
      'SWAP' => ListingExchangeMode.swap,
      'FREEBIE' => ListingExchangeMode.freebie,
      _ => ListingExchangeMode.sell,
    };

    final rawCoverUrl = json['coverImageUrl']?.toString().trim();
    return ListingSummary(
      id: json['id']?.toString() ?? '',
      courseCode: json['courseCode']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      coverShortTitle: json['coverShortTitle']?.toString() ?? '',
      coverSubtitle: json['coverSubtitle']?.toString() ?? '',
      paletteName: json['paletteName']?.toString() ?? 'blue',
      mode: mode,
      priceVnd: (json['priceVnd'] as num?)?.toInt() ?? 0,
      exchangeLabel: json['exchangeLabel']?.toString(),
      conditionPercent: (json['conditionPercent'] as num?)?.toInt() ?? 85,
      highlightLabel: json['highlightLabel']?.toString() ?? '',
      freebieLabel: json['freebieLabel']?.toString(),
      sellerName: json['sellerName']?.toString() ?? '',
      sellerInitials: json['sellerInitials']?.toString() ?? '',
      isSellerVerified: json['isSellerVerified'] as bool? ?? false,
      sellerRating: (json['sellerRating'] as num?)?.toDouble() ?? 5.0,
      useWarmSellerAvatar: json['useWarmSellerAvatar'] as bool? ?? false,
      campusId: json['campusId']?.toString() ?? 'cs1',
      isFavorite: json['isFavorite'] as bool? ?? false,
      isCachedOffline: false,
      coverImageUrl:
          rawCoverUrl != null && rawCoverUrl.isNotEmpty ? rawCoverUrl : null,
    );
  }

  NextSemesterSettings _parseNextSemesterSettings(Map<dynamic, dynamic> json) {
    final rawCodes = json['courseCodes'];
    final codes = rawCodes is List
        ? rawCodes.map((e) => e.toString()).toList(growable: false)
        : const <String>[];
    return NextSemesterSettings(
      courseCodes: codes,
      autoNotifyNewMatches: json['autoNotifyNewMatches'] as bool? ?? true,
      notifyFreebieMatches: json['notifyFreebieMatches'] as bool? ?? true,
    );
  }
}
