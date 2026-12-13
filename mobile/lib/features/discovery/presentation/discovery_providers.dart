import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/mock_discovery_repository.dart';
import '../data/remote_discovery_repository.dart';
import '../domain/discovery_repository.dart';

/// Immutable UI & navigation state driving Cluster 4 (`03-01`..`03-08`, `07-07`),
/// preserving scroll offset & filters across `NAV-05` back navigation.
class DiscoveryState {
  /// Creates a [DiscoveryState].
  const DiscoveryState({
    this.filter = const DiscoveryFilter(),
    this.scrollOffset = 0.0,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.isOffline = false,
    this.offlineMessage,
    this.feedResult = const DiscoveryFeedResult(
      items: <ListingSummary>[],
      totalCampusBooks: 0,
      nextSemesterMatchCount: 0,
    ),
    this.previewCount = 0,
    this.isPreviewLoading = false,
    this.courseGroups = const <NextSemesterCourseGroup>[],
    this.settings = const NextSemesterSettings(),
    this.favoriteIds = const <String>{},
    this.subscribedAlerts = const <String>{},
    this.simulateNewCampusEmpty = false,
    this.simulatePartialBannerError = false,
    this.isSavingSettings = false,
    this.lastActionError,
  });

  /// Active search & filter criteria (`03-01`, `03-02`, `03-04`).
  final DiscoveryFilter filter;

  /// Preserved vertical scroll offset on Home Explore Feed (`NAV-05`).
  final double scrollOffset;

  /// Shows `CLS = 0` shimmer skeleton (`03-05`) during initial/filter load.
  final bool isLoading;

  /// True while appending the next page in `loadMoreExploreFeed()` (`AUD-09`).
  final bool isLoadingMore;

  /// Shows `03-08` Offline Cache presentation (`ST-08`).
  final bool isOffline;

  /// Optional offline banner message.
  final String? offlineMessage;

  /// Loaded or cached Explore Feed payload.
  final DiscoveryFeedResult feedResult;

  /// Live preview count for `Confirm-by-preview` CTA in `03-02`.
  final int previewCount;

  /// Whether `Confirm-by-preview` count request is currently in-flight.
  final bool isPreviewLoading;

  /// Course-grouped recommendations for Tab 2 (`03-03`).
  final List<NextSemesterCourseGroup> courseGroups;

  /// Selected next-semester courses and notification toggles (`07-07`).
  final NextSemesterSettings settings;

  /// Current set of favorited listing IDs (Optimistic `< 100ms` + rollback `RB-06`).
  final Set<String> favoriteIds;

  /// Subscribed course codes for new listing alerts (`03-04`, `M-DISC-04`).
  final Set<String> subscribedAlerts;

  /// QA simulation toggle for `03-06` New Campus Empty Launch.
  final bool simulateNewCampusEmpty;

  /// QA simulation toggle for `ST-07` Partial Banner Error.
  final bool simulatePartialBannerError;

  /// Single-flight guard when saving `07-07` course settings.
  final bool isSavingSettings;

  /// Transient rollback / error feedback message.
  final String? lastActionError;

  static const Object _unset = Object();

  /// Returns a copy with overridden properties.
  DiscoveryState copyWith({
    DiscoveryFilter? filter,
    double? scrollOffset,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isOffline,
    Object? offlineMessage = _unset,
    DiscoveryFeedResult? feedResult,
    int? previewCount,
    bool? isPreviewLoading,
    List<NextSemesterCourseGroup>? courseGroups,
    NextSemesterSettings? settings,
    Set<String>? favoriteIds,
    Set<String>? subscribedAlerts,
    bool? simulateNewCampusEmpty,
    bool? simulatePartialBannerError,
    bool? isSavingSettings,
    Object? lastActionError = _unset,
  }) {
    return DiscoveryState(
      filter: filter ?? this.filter,
      scrollOffset: scrollOffset ?? this.scrollOffset,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isOffline: isOffline ?? this.isOffline,
      offlineMessage: offlineMessage == _unset
          ? this.offlineMessage
          : offlineMessage as String?,
      feedResult: feedResult ?? this.feedResult,
      previewCount: previewCount ?? this.previewCount,
      isPreviewLoading: isPreviewLoading ?? this.isPreviewLoading,
      courseGroups: courseGroups ?? this.courseGroups,
      settings: settings ?? this.settings,
      favoriteIds: favoriteIds ?? this.favoriteIds,
      subscribedAlerts: subscribedAlerts ?? this.subscribedAlerts,
      simulateNewCampusEmpty:
          simulateNewCampusEmpty ?? this.simulateNewCampusEmpty,
      simulatePartialBannerError:
          simulatePartialBannerError ?? this.simulatePartialBannerError,
      isSavingSettings: isSavingSettings ?? this.isSavingSettings,
      lastActionError: lastActionError == _unset
          ? this.lastActionError
          : lastActionError as String?,
    );
  }
}

/// Swap boundary for offline cache (`ST-08`, `03-08`). Replace with Drift later.
final localDiscoveryCacheProvider = Provider<LocalDiscoveryCache>((ref) {
  return InMemoryLocalDiscoveryCache();
});

/// Lightweight synchronous QA flags toggled from `/dev/components` so opening
/// the showcase does not eagerly spin up Discovery mock API timers.
class DiscoveryQaFlags {
  const DiscoveryQaFlags({
    this.simulateNewCampusEmpty = false,
    this.simulatePartialBannerError = false,
  });

  final bool simulateNewCampusEmpty;
  final bool simulatePartialBannerError;

  DiscoveryQaFlags copyWith({
    bool? simulateNewCampusEmpty,
    bool? simulatePartialBannerError,
  }) {
    return DiscoveryQaFlags(
      simulateNewCampusEmpty:
          simulateNewCampusEmpty ?? this.simulateNewCampusEmpty,
      simulatePartialBannerError:
          simulatePartialBannerError ?? this.simulatePartialBannerError,
    );
  }
}

class DiscoveryQaFlagsNotifier extends Notifier<DiscoveryQaFlags> {
  @override
  DiscoveryQaFlags build() => const DiscoveryQaFlags();

  void setSimulateNewCampusEmpty(bool value) {
    state = state.copyWith(simulateNewCampusEmpty: value);
  }

  void setSimulatePartialBannerError(bool value) {
    state = state.copyWith(simulatePartialBannerError: value);
  }
}

final discoveryQaFlagsProvider =
    NotifierProvider<DiscoveryQaFlagsNotifier, DiscoveryQaFlags>(
  DiscoveryQaFlagsNotifier.new,
);

/// Shared synchronous favorite IDs synchronized across `03-01` (Explore),
/// `04-01` (Book Detail), and `04-03` (Saved Favorites List).
class SharedFavoriteIdsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final useMockApi = ref.watch(mockEnvProvider.select((env) => env.useMockApi));
    if (!useMockApi) {
      return const <String>{};
    }
    return const <String>{
      'bk-co2003-01',
      'bk-co2007-03',
      'bk-ph1003-06',
    };
  }

  /// Updates [listingId] favorite membership synchronously.
  void setFavorite(String listingId, bool isFavorite) {
    final next = Set<String>.from(state);
    if (isFavorite) {
      next.add(listingId);
    } else {
      next.remove(listingId);
    }
    state = Set<String>.unmodifiable(next);
  }

  /// Replaces the shared favorite set only when membership changed (`AUD-26`).
  void replaceAllIfChanged(Set<String> updated) {
    if (state.length == updated.length && state.containsAll(updated)) {
      return;
    }
    state = Set<String>.unmodifiable(updated);
  }
}

/// Canonical shared favorite IDs provider across Cluster 4 & Cluster 5.
final sharedFavoriteIdsProvider =
    NotifierProvider<SharedFavoriteIdsNotifier, Set<String>>(
  SharedFavoriteIdsNotifier.new,
);

/// Single DI swap point for [DiscoveryRepository].
///
/// MOCK-API [M-DISC-01..04]: Trả về [MockDiscoveryRepository] khi
/// `useMockApi == true`. Khi nối Backend Spring Boot thật, thay nhánh `false`
/// bằng `RemoteDiscoveryRepository(dio, cache)`.
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-disc-01
final discoveryRepositoryProvider = Provider<DiscoveryRepository>((ref) {
  var isDisposed = false;
  ref.onDispose(() => isDisposed = true);
  final useMockApi = ref.watch(mockEnvProvider.select((env) => env.useMockApi));
  final cache = ref.watch(localDiscoveryCacheProvider);
  if (useMockApi) {
    return MockDiscoveryRepository(
      readEnv: () => isDisposed
          ? const MockEnvironmentConfig()
          : ref.read(mockEnvProvider),
      cache: cache,
    );
  }

  final universityId = ref.watch(
    authFlowControllerProvider.select(
      (s) => s.verifiedStudent?.universityId ?? s.selectedUniversityId,
    ),
  );
  return RemoteDiscoveryRepository(
    ref.watch(apiClientProvider),
    cache: cache,
    universityId: universityId,
  );
});

/// Riverpod controller coordinating Discovery Feed (`03-01`), Search/Filter
/// Confirm-by-preview (`03-02`), Next-Semester Recommendations (`03-03`),
/// Empty/Offline views (`03-04..08`), and Course Settings (`07-07`).
class DiscoveryController extends Notifier<DiscoveryState> {
  Timer? _previewDebounceTimer;

  @override
  DiscoveryState build() {
    ref.onDispose(() {
      _previewDebounceTimer?.cancel();
    });

    final authCourses = ref.read(authFlowControllerProvider).selectedCourseCodes;
    final qaFlags = ref.read(discoveryQaFlagsProvider);
    final sharedFavs = ref.read(sharedFavoriteIdsProvider);
    ref.listen<Set<String>>(sharedFavoriteIdsProvider, (_, next) {
      if (state.favoriteIds.length != next.length ||
          !state.favoriteIds.containsAll(next)) {
        syncExternalFavoritesSet(next);
      }
    });
    ref.listen<DiscoveryQaFlags>(discoveryQaFlagsProvider, (_, next) {
      if (state.simulateNewCampusEmpty == next.simulateNewCampusEmpty &&
          state.simulatePartialBannerError == next.simulatePartialBannerError) {
        return;
      }
      state = state.copyWith(
        simulateNewCampusEmpty: next.simulateNewCampusEmpty,
        simulatePartialBannerError: next.simulatePartialBannerError,
      );
      loadExploreFeed(showSkeleton: false);
    });
    final initialSettings = NextSemesterSettings(
      courseCodes: List<String>.unmodifiable(authCourses),
    );

    Future<void>.microtask(loadInitial);

    return DiscoveryState(
      settings: initialSettings,
      favoriteIds: sharedFavs,
      simulateNewCampusEmpty: qaFlags.simulateNewCampusEmpty,
      simulatePartialBannerError: qaFlags.simulatePartialBannerError,
    );
  }

  List<CampusOption> get campuses =>
      ref.read(discoveryRepositoryProvider).getCampuses();

  List<CourseOption> get courseCatalog =>
      ref.read(discoveryRepositoryProvider).getAvailableCoursesCatalog();

  /// Loads initial Explore Feed, Next-Semester Recommendations, and `07-07` settings.
  Future<void> loadInitial() async {
    if (!ref.mounted) return;
    final repo = ref.read(discoveryRepositoryProvider);
    await Future.wait(<Future<void>>[
      loadExploreFeed(showSkeleton: true),
      loadRecommendations(),
    ]);
    if (!ref.mounted) return;
    final useMockApi = ref.read(mockEnvProvider).useMockApi;
    final accessToken =
        useMockApi ? 'mock' : await ref.read(tokenStorageProvider).readAccessToken();
    if (!ref.mounted) return;
    if (accessToken == null || accessToken.isEmpty) {
      return;
    }
    try {
      final fetchedSettings = await repo.fetchNextSemesterSettings();
      if (!ref.mounted) return;
      final authState = ref.read(authFlowControllerProvider);
      final syncedCodes = authState.verifiedStudent != null
          ? authState.selectedCourseCodes
          : fetchedSettings.courseCodes;
      state = state.copyWith(
        settings: fetchedSettings.copyWith(
          courseCodes: List<String>.unmodifiable(syncedCodes),
        ),
      );
      await loadRecommendations();
    } on AppApiException {
      // Keep local settings cleanly when offline, guest, or session expired.
    }
  }

  /// Fetches Explore Feed (`M-DISC-01`) with `CLS = 0` Skeleton or `03-08` Offline Cache.
  Future<void> loadExploreFeed({bool showSkeleton = false}) async {
    if (!ref.mounted) return;
    final repo = ref.read(discoveryRepositoryProvider);
    if (showSkeleton) {
      state = state.copyWith(isLoading: true, lastActionError: null);
    }

    try {
      final result = await repo.fetchExploreFeed(
        filter: state.filter,
        nextSemesterCourseCodes: state.settings.courseCodes,
        simulateNewCampusEmpty: state.simulateNewCampusEmpty,
        simulatePartialBannerError: state.simulatePartialBannerError,
      );
      if (!ref.mounted) return;
      final mergedFavs = Set<String>.from(state.favoriteIds);
      for (final item in result.items) {
        if (item.isFavorite) {
          mergedFavs.add(item.id);
        } else {
          mergedFavs.remove(item.id);
        }
      }
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        isOffline: false,
        offlineMessage: null,
        feedResult: result,
        previewCount: result.totalElements > 0
            ? result.totalElements
            : result.items.length,
        favoriteIds: mergedFavs,
      );
      ref
          .read(sharedFavoriteIdsProvider.notifier)
          .replaceAllIfChanged(mergedFavs);
    } on OfflineException catch (e) {
      if (!ref.mounted) return;
      final cached = repo.loadOfflineSnapshot();
      state = state.copyWith(
        isLoading: false,
        isOffline: true,
        offlineMessage: e.message,
        feedResult: DiscoveryFeedResult(
          items: cached,
          totalCampusBooks: cached.length,
          nextSemesterMatchCount: cached
              .where((item) => state.settings.courseCodes.contains(item.courseCode))
              .length,
          isFromOfflineCache: true,
        ),
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        lastActionError: e.message,
      );
    } on Exception {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        lastActionError: 'Không thể tải danh sách giáo trình lúc này.',
      );
    }
  }

  /// Appends the next page of Explore Feed listings when `hasNext == true` (`AUD-09`).
  Future<void> loadMoreExploreFeed() async {
    if (!ref.mounted ||
        state.isLoading ||
        state.isLoadingMore ||
        !state.feedResult.hasNext) {
      return;
    }
    state = state.copyWith(isLoadingMore: true);
    final repo = ref.read(discoveryRepositoryProvider);
    final nextPage = state.feedResult.page + 1;

    try {
      final nextResult = await repo.fetchExploreFeed(
        filter: state.filter,
        nextSemesterCourseCodes: state.settings.courseCodes,
        page: nextPage,
        size: state.feedResult.size,
        simulateNewCampusEmpty: state.simulateNewCampusEmpty,
        simulatePartialBannerError: state.simulatePartialBannerError,
      );
      if (!ref.mounted) return;

      final existingIds = state.feedResult.items.map((e) => e.id).toSet();
      final appended = <ListingSummary>[
        ...state.feedResult.items,
        ...nextResult.items.where((item) => !existingIds.contains(item.id)),
      ];
      final mergedFavs = Set<String>.from(state.favoriteIds);
      for (final item in nextResult.items) {
        if (item.isFavorite) {
          mergedFavs.add(item.id);
        } else {
          mergedFavs.remove(item.id);
        }
      }

      state = state.copyWith(
        isLoadingMore: false,
        feedResult: DiscoveryFeedResult(
          items: appended,
          totalCampusBooks: nextResult.totalCampusBooks,
          nextSemesterMatchCount: nextResult.nextSemesterMatchCount,
          page: nextResult.page,
          size: nextResult.size,
          totalElements: nextResult.totalElements,
          totalPages: nextResult.totalPages,
          hasNext: nextResult.hasNext,
          isNewCampusEmpty: nextResult.isNewCampusEmpty,
          hasPartialBannerError: nextResult.hasPartialBannerError,
          isFromOfflineCache: nextResult.isFromOfflineCache,
        ),
        favoriteIds: mergedFavs,
      );
      ref
          .read(sharedFavoriteIdsProvider.notifier)
          .replaceAllIfChanged(mergedFavs);
    } on AppApiException {
      if (!ref.mounted) return;
      state = state.copyWith(isLoadingMore: false);
    } on Exception {
      if (!ref.mounted) return;
      state = state.copyWith(isLoadingMore: false);
    }
  }

  /// Loads course-grouped recommendations (`M-DISC-03`, `03-03`).
  Future<void> loadRecommendations() async {
    final repo = ref.read(discoveryRepositoryProvider);
    if (state.settings.courseCodes.isEmpty) {
      state = state.copyWith(courseGroups: const <NextSemesterCourseGroup>[]);
      return;
    }
    try {
      final groups = await repo.fetchNextSemesterRecommendations(
        state.settings.courseCodes,
      );
      if (!ref.mounted) return;
      state = state.copyWith(courseGroups: groups);
    } on AppApiException {
      // Retain existing groups if offline or backend fails transiently.
    } on Exception {
      // Retain existing groups on unexpected failure.
    }
  }

  /// Preserves scroll position when navigating to book detail and popping back (`NAV-05`).
  void saveScrollOffset(double offset) {
    if (offset == state.scrollOffset) return;
    state = state.copyWith(scrollOffset: offset);
  }

  /// Applies a full [DiscoveryFilter] from `03-02` Search/Filter Sheet or quick chips.
  Future<void> applyFilter(DiscoveryFilter nextFilter) async {
    state = state.copyWith(
      filter: nextFilter,
      scrollOffset: 0.0,
    );
    await loadExploreFeed(showSkeleton: false);
  }

  /// Quick campus switcher from `UniBookTopBar.home` (`03-01` / `03-06`).
  Future<void> selectCampus(String campusId) async {
    await applyFilter(state.filter.copyWith(campusId: campusId));
  }

  /// Updates the debounced `Confirm-by-preview` count (`M-DISC-02`, `250ms`).
  void schedulePreviewCount(DiscoveryFilter candidate) {
    _previewDebounceTimer?.cancel();
    state = state.copyWith(isPreviewLoading: true);
    _previewDebounceTimer = Timer(const Duration(milliseconds: 120), () async {
      if (!ref.mounted) return;
      await refreshPreviewCountNow(candidate);
    });
  }

  /// Immediately computes `Confirm-by-preview` count for [candidate].
  Future<int> refreshPreviewCountNow(DiscoveryFilter candidate) async {
    final fallbackCount = state.previewCount;
    final repo = ref.read(discoveryRepositoryProvider);
    try {
      final count = await repo.previewFilterCount(candidate);
      if (!ref.mounted) return count;
      state = state.copyWith(
        previewCount: count,
        isPreviewLoading: false,
      );
      return count;
    } on AppApiException {
      if (!ref.mounted) return fallbackCount;
      state = state.copyWith(isPreviewLoading: false);
      return state.previewCount;
    } on Exception {
      if (!ref.mounted) return fallbackCount;
      state = state.copyWith(isPreviewLoading: false);
      return state.previewCount;
    }
  }

  /// One-tap filter reset (`RB-01` `"Xóa toàn bộ bộ lọc"` on `03-04`).
  Future<void> clearAllFilters() async {
    await applyFilter(state.filter.clearAll());
  }

  /// Applies a suggested course code chip directly from `03-04`.
  Future<void> searchByCourseCode(String courseCode) async {
    await applyFilter(
      state.filter.copyWith(
        query: courseCode,
        courseCodeFilter: null,
      ),
    );
  }

  /// Optimistic UI `<100ms` favorite toggle with automatic rollback (`RB-06`).
  Future<bool> toggleFavorite(String listingId) async {
    final currentlyFavorite = state.favoriteIds.contains(listingId);
    final targetFavorite = !currentlyFavorite;

    final optimistic = Set<String>.from(state.favoriteIds);
    if (targetFavorite) {
      optimistic.add(listingId);
    } else {
      optimistic.remove(listingId);
    }
    state = state.copyWith(
      favoriteIds: optimistic,
      lastActionError: null,
    );
    ref
        .read(sharedFavoriteIdsProvider.notifier)
        .setFavorite(listingId, targetFavorite);

    final repo = ref.read(discoveryRepositoryProvider);
    try {
      await repo.toggleFavorite(
        listingId: listingId,
        targetFavorite: targetFavorite,
      );
      if (!ref.mounted) return false;
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      final rolledBack = Set<String>.from(state.favoriteIds);
      if (currentlyFavorite) {
        rolledBack.add(listingId);
      } else {
        rolledBack.remove(listingId);
      }
      state = state.copyWith(
        favoriteIds: rolledBack,
        lastActionError: '${e.message} Đã hoàn tác thả tim.',
      );
      ref
          .read(sharedFavoriteIdsProvider.notifier)
          .setFavorite(listingId, currentlyFavorite);
      return false;
    } on Exception {
      if (!ref.mounted) return false;
      final rolledBack = Set<String>.from(state.favoriteIds);
      if (currentlyFavorite) {
        rolledBack.add(listingId);
      } else {
        rolledBack.remove(listingId);
      }
      state = state.copyWith(
        favoriteIds: rolledBack,
        lastActionError: 'Không thể cập nhật yêu thích. Đã hoàn tác thả tim.',
      );
      ref
          .read(sharedFavoriteIdsProvider.notifier)
          .setFavorite(listingId, currentlyFavorite);
      return false;
    }
  }

  /// Synchronizes favorite membership set when mutated from `04-01` or `04-03`.
  void syncExternalFavoritesSet(Set<String> updated) {
    final syncedItems = state.feedResult.items
        .map(
          (item) => item.copyWith(isFavorite: updated.contains(item.id)),
        )
        .toList(growable: false);
    state = state.copyWith(
      favoriteIds: updated,
      feedResult: DiscoveryFeedResult(
        items: syncedItems,
        totalCampusBooks: state.feedResult.totalCampusBooks,
        nextSemesterMatchCount: state.feedResult.nextSemesterMatchCount,
        isFromOfflineCache: state.feedResult.isFromOfflineCache,
        isNewCampusEmpty: state.feedResult.isNewCampusEmpty,
        hasPartialBannerError: state.feedResult.hasPartialBannerError,
      ),
    );
  }

  /// Subscribes to new textbook alerts for [courseCode] (`M-DISC-04`).
  Future<bool> subscribeCourseAlert(String courseCode) async {
    final normalized = courseCode.trim().toUpperCase();
    if (normalized.isEmpty) return false;
    final nextSet = Set<String>.from(state.subscribedAlerts)..add(normalized);
    state = state.copyWith(subscribedAlerts: nextSet, lastActionError: null);
    try {
      await ref
          .read(discoveryRepositoryProvider)
          .subscribeCourseAlert(normalized);
      if (!ref.mounted) return true;
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      final rollback = Set<String>.from(state.subscribedAlerts)
        ..remove(normalized);
      state = state.copyWith(
        subscribedAlerts: rollback,
        lastActionError: e.message,
      );
      return false;
    } on Exception {
      if (!ref.mounted) return false;
      final rollback = Set<String>.from(state.subscribedAlerts)
        ..remove(normalized);
      state = state.copyWith(
        subscribedAlerts: rollback,
        lastActionError: 'Không thể đăng ký thông báo môn học lúc này.',
      );
      return false;
    }
  }

  /// Unsubscribes from [courseCode] alerts (used by Undo `8s` `RB-02`).
  Future<void> unsubscribeCourseAlert(String courseCode) async {
    final normalized = courseCode.trim().toUpperCase();
    if (normalized.isEmpty) return;
    final nextSet = Set<String>.from(state.subscribedAlerts)
      ..remove(normalized);
    state = state.copyWith(subscribedAlerts: nextSet);
    try {
      await ref
          .read(discoveryRepositoryProvider)
          .unsubscribeCourseAlert(normalized);
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      final rollback = Set<String>.from(state.subscribedAlerts)..add(normalized);
      state = state.copyWith(
        subscribedAlerts: rollback,
        lastActionError: e.message,
      );
    } on Exception {
      if (!ref.mounted) return;
      final rollback = Set<String>.from(state.subscribedAlerts)..add(normalized);
      state = state.copyWith(
        subscribedAlerts: rollback,
        lastActionError: 'Không thể hủy đăng ký thông báo môn học lúc này.',
      );
    }
  }

  /// Syncs next-semester course selections made in `02-04` after verification (`A-HIGH-02`).
  void syncCoursesFromAuth(List<String> courseCodes) {
    final normalized = List<String>.unmodifiable(
      courseCodes.map((c) => c.trim().toUpperCase()).where((c) => c.isNotEmpty),
    );
    state = state.copyWith(
      settings: state.settings.copyWith(courseCodes: normalized),
    );
    if (ref.mounted) {
      Future<void>.microtask(loadRecommendations);
    }
  }

  /// Adds a course code to next-semester list (`07-07`, `AUD-04` `^[A-Z0-9]{4,16}$`).
  void addCourseCodeLocal(String rawCode) {
    final code = rawCode.trim().toUpperCase();
    if (!isValidCourseCode(code) || state.settings.courseCodes.contains(code)) {
      return;
    }
    final next = <String>[...state.settings.courseCodes, code];
    state = state.copyWith(
      settings: state.settings.copyWith(courseCodes: next),
    );
  }

  /// Removes a course code from next-semester list (`07-07`, supports Undo `8s`).
  void removeCourseCodeLocal(String rawCode) {
    final code = rawCode.trim().toUpperCase();
    final next = state.settings.courseCodes
        .where((item) => item != code)
        .toList(growable: false);
    state = state.copyWith(
      settings: state.settings.copyWith(courseCodes: next),
    );
  }

  /// Restores a course code at [index] when user taps Undo `8s` (`RB-02`).
  void restoreCourseCodeLocal(String rawCode, [int? index]) {
    final code = rawCode.trim().toUpperCase();
    if (state.settings.courseCodes.contains(code)) return;
    final next = List<String>.from(state.settings.courseCodes);
    if (index != null && index >= 0 && index <= next.length) {
      next.insert(index, code);
    } else {
      next.add(code);
    }
    state = state.copyWith(
      settings: state.settings.copyWith(courseCodes: next),
    );
  }

  /// Toggles notification preferences on `07-07`.
  void setSettingsToggles({
    bool? autoNotifyNewMatches,
    bool? notifyFreebieMatches,
  }) {
    state = state.copyWith(
      settings: state.settings.copyWith(
        autoNotifyNewMatches: autoNotifyNewMatches,
        notifyFreebieMatches: notifyFreebieMatches,
      ),
    );
  }

  /// Saves `07-07` settings (`M-PROF-05`) and invalidates/recomputes `03-03`.
  Future<bool> saveNextSemesterSettings() async {
    if (state.isSavingSettings) return false;
    state = state.copyWith(isSavingSettings: true, lastActionError: null);
    final repo = ref.read(discoveryRepositoryProvider);
    try {
      final saved = await repo.updateNextSemesterSettings(state.settings);
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSavingSettings: false,
        settings: saved,
      );
      await Future.wait(<Future<void>>[
        loadRecommendations(),
        loadExploreFeed(showSkeleton: false),
      ]);
      if (!ref.mounted) return true;
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSavingSettings: false,
        lastActionError: e.message,
      );
      return false;
    } on Exception {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSavingSettings: false,
        lastActionError: 'Không thể lưu cài đặt môn học kỳ tới lúc này.',
      );
      return false;
    }
  }

  /// Clears transient error notice after displaying feedback.
  void clearLastActionError() {
    state = state.copyWith(lastActionError: null);
  }

  /// QA flag toggling `03-06` New Campus Empty Launch.
  Future<void> setSimulateNewCampusEmpty(bool value) async {
    ref
        .read(discoveryQaFlagsProvider.notifier)
        .setSimulateNewCampusEmpty(value);
    state = state.copyWith(simulateNewCampusEmpty: value);
    await loadExploreFeed(showSkeleton: false);
  }

  /// QA flag toggling `ST-07` Partial Banner Error while keeping grid visible.
  Future<void> setSimulatePartialBannerError(bool value) async {
    ref
        .read(discoveryQaFlagsProvider.notifier)
        .setSimulatePartialBannerError(value);
    state = state.copyWith(simulatePartialBannerError: value);
    await loadExploreFeed(showSkeleton: false);
  }
}

/// Global Riverpod provider driving Cluster 4 Discovery & Next-Semester flow.
final discoveryControllerProvider =
    NotifierProvider<DiscoveryController, DiscoveryState>(
  DiscoveryController.new,
);
