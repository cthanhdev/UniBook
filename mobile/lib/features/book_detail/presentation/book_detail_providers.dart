import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../discovery/presentation/discovery_providers.dart';
import '../data/mock_book_detail_repository.dart';
import '../data/remote_book_detail_repository.dart';
import '../domain/book_detail_repository.dart';

/// Shared favorites store provider synchronized across Cluster 4 (`03-01`) and
/// Cluster 5 (`04-01`, `04-03`).
final favoritesStoreProvider = Provider<InMemoryFavoritesStore>((ref) {
  final shared = ref.read(sharedFavoriteIdsProvider);
  return InMemoryFavoritesStore(shared);
});

/// Pure synchronous QA toggles surfaced on `/dev/components` so showcase builds
/// do not eagerly trigger book detail network timers.
class BookDetailQaFlags {
  /// Creates a [BookDetailQaFlags].
  const BookDetailQaFlags({
    this.simulateSold = false,
    this.simulateRemoved404 = false,
    this.simulatePartialError = false,
  });

  /// Simulates `04-05` Sold textbook + alternative match cards.
  final bool simulateSold;

  /// Simulates `04-07` `404` removed textbook recovery screen.
  final bool simulateRemoved404;

  /// Simulates `04-07` `ST-07` partial seller-block error while keeping book body.
  final bool simulatePartialError;

  /// Returns an updated copy preserving omitted flags.
  BookDetailQaFlags copyWith({
    bool? simulateSold,
    bool? simulateRemoved404,
    bool? simulatePartialError,
  }) {
    return BookDetailQaFlags(
      simulateSold: simulateSold ?? this.simulateSold,
      simulateRemoved404: simulateRemoved404 ?? this.simulateRemoved404,
      simulatePartialError: simulatePartialError ?? this.simulatePartialError,
    );
  }
}

/// Controller for [bookDetailQaFlagsProvider].
class BookDetailQaFlagsNotifier extends Notifier<BookDetailQaFlags> {
  @override
  BookDetailQaFlags build() => const BookDetailQaFlags();

  /// Sets [BookDetailQaFlags.simulateSold].
  void setSimulateSold(bool value) {
    state = state.copyWith(simulateSold: value);
  }

  /// Sets [BookDetailQaFlags.simulateRemoved404].
  void setSimulateRemoved404(bool value) {
    state = state.copyWith(simulateRemoved404: value);
  }

  /// Sets [BookDetailQaFlags.simulatePartialError].
  void setSimulatePartialError(bool value) {
    state = state.copyWith(simulatePartialError: value);
  }
}

/// Provider holding QA preview flags for Cluster 5 (`04-05`, `04-07`).
final bookDetailQaFlagsProvider =
    NotifierProvider<BookDetailQaFlagsNotifier, BookDetailQaFlags>(
  BookDetailQaFlagsNotifier.new,
);

/// Single DI swap point for [BookDetailRepository].
///
/// MOCK-API [M-BOOK-01..04]: Trả về [MockBookDetailRepository] khi
/// `useMockApi == true`. Khi nối Backend Spring Boot thật, thay nhánh `false`
/// bằng `RemoteBookDetailRepository(dio, cache)`.
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-book-01
final bookDetailRepositoryProvider = Provider<BookDetailRepository>((ref) {
  var isDisposed = false;
  ref.onDispose(() => isDisposed = true);
  final useMockApi = ref.watch(mockEnvProvider.select((env) => env.useMockApi));
  final store = ref.watch(favoritesStoreProvider);
  if (useMockApi) {
    return MockBookDetailRepository(
      readEnv: () => isDisposed
          ? const MockEnvironmentConfig()
          : ref.read(mockEnvProvider),
      favoritesStore: store,
    );
  }

  return RemoteBookDetailRepository(
    ref.watch(apiClientProvider),
    favoritesStore: store,
  );
});

/// UI state driving `04-01`, `04-04`..`04-07` (`BookDetailPage`).
class BookDetailState {
  /// Creates a [BookDetailState].
  const BookDetailState({
    required this.listingId,
    this.isLoading = true,
    this.isOffline = false,
    this.isNotFound404 = false,
    this.isAlternativesLoading = false,
    this.detail,
    this.alternatives = const <BookAlternativeItem>[],
    this.errorMessage,
    this.lastActionFeedback,
  });

  /// Active listing ID.
  final String listingId;

  /// Shows `04-04` CLS=0 skeleton while true.
  final bool isLoading;

  /// True when loaded from offline read-only cache (`04-06`) or network down.
  final bool isOffline;

  /// True when listing returned `NotFound404Exception` (`04-07`).
  final bool isNotFound404;

  /// True while reloading alternative textbooks (`M-BOOK-02`).
  final bool isAlternativesLoading;

  /// Transparent detail payload when available / sold / cached offline.
  final BookDetailData? detail;

  /// Same-course alternative listings (`04-05` & `04-07`).
  final List<BookAlternativeItem> alternatives;

  /// Blocking error message when neither remote nor cache succeeded.
  final String? errorMessage;

  /// Transient snackbar/action notice (`RB-06` rollback or inspector report).
  final String? lastActionFeedback;

  /// Returns an updated copy preserving omitted fields.
  BookDetailState copyWith({
    bool? isLoading,
    bool? isOffline,
    bool? isNotFound404,
    bool? isAlternativesLoading,
    BookDetailData? detail,
    bool clearDetail = false,
    List<BookAlternativeItem>? alternatives,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? lastActionFeedback,
    bool clearLastActionFeedback = false,
  }) {
    return BookDetailState(
      listingId: listingId,
      isLoading: isLoading ?? this.isLoading,
      isOffline: isOffline ?? this.isOffline,
      isNotFound404: isNotFound404 ?? this.isNotFound404,
      isAlternativesLoading:
          isAlternativesLoading ?? this.isAlternativesLoading,
      detail: clearDetail ? null : (detail ?? this.detail),
      alternatives: alternatives ?? this.alternatives,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      lastActionFeedback: clearLastActionFeedback
          ? null
          : (lastActionFeedback ?? this.lastActionFeedback),
    );
  }
}

/// Family controller loading `M-BOOK-01`..`M-BOOK-03` per listing ID.
class BookDetailController extends Notifier<BookDetailState> {
  /// Creates a [BookDetailController] scoped to [listingId].
  BookDetailController(this.listingId);

  /// Target listing ID passed from `/books/:id`.
  final String listingId;

  @override
  BookDetailState build() {
    ref.listen<BookDetailQaFlags>(bookDetailQaFlagsProvider, (_, _) {
      load();
    });
    Future<void>.microtask(load);
    return BookDetailState(listingId: listingId);
  }

  /// Loads `M-BOOK-01` detail + `M-BOOK-02` alternatives when sold or `404`.
  Future<void> load({bool showSkeleton = true}) async {
    if (!ref.mounted) return;
    final repo = ref.read(bookDetailRepositoryProvider);
    final qa = ref.read(bookDetailQaFlagsProvider);
    if (showSkeleton) {
      state = state.copyWith(
        isLoading: true,
        isNotFound404: false,
        clearErrorMessage: true,
        clearLastActionFeedback: true,
      );
    }

    try {
      final fetched = await repo.fetchBookDetail(
        listingId,
        simulatePartialError: qa.simulatePartialError,
        simulateSold: qa.simulateSold,
        simulateRemoved404: qa.simulateRemoved404,
      );
      if (!ref.mounted) return;
      List<BookAlternativeItem> alts = const <BookAlternativeItem>[];
      if (fetched.status == BookListingStatus.sold) {
        alts = await repo.fetchCourseAlternatives(
          courseCode: fetched.courseCode,
          excludeListingId: fetched.id,
        );
        if (!ref.mounted) return;
      }
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        isNotFound404: false,
        detail: fetched,
        alternatives: alts,
        clearErrorMessage: true,
      );
    } on NotFound404Exception catch (e) {
      if (!ref.mounted) return;
      final inferredCode =
          listingId.toUpperCase().contains('MT') ? 'MT2013' : 'CO2003';
      List<BookAlternativeItem> alts = const <BookAlternativeItem>[];
      try {
        alts = await repo.fetchCourseAlternatives(
          courseCode: inferredCode,
          excludeListingId: listingId,
        );
      } on Exception {
        alts = const <BookAlternativeItem>[];
      }
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        isNotFound404: true,
        clearDetail: true,
        alternatives: alts,
        errorMessage: e.message,
      );
    } on OfflineException catch (e) {
      if (!ref.mounted) return;
      final cached = repo.loadCachedBookDetail(listingId);
      state = state.copyWith(
        isLoading: false,
        isOffline: true,
        isNotFound404: false,
        detail: cached,
        errorMessage: cached == null ? e.message : null,
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        isNotFound404: false,
        errorMessage: e.message,
      );
    } on Exception {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        isNotFound404: false,
        errorMessage: 'Không thể tải thông tin sách lúc này. Vui lòng thử lại.',
      );
    }
  }

  /// Retries the localized `ST-07` seller/ratings section without full page reset.
  Future<void> retrySellerSectionOnly() async {
    if (!ref.mounted) return;
    final repo = ref.read(bookDetailRepositoryProvider);
    final current = state.detail;
    if (current == null) {
      await load();
      return;
    }
    try {
      final refreshed = await repo.fetchBookDetail(
        listingId,
        simulatePartialError: false,
        simulateSold: current.status == BookListingStatus.sold,
      );
      if (!ref.mounted) return;
      state = state.copyWith(detail: refreshed);
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(lastActionFeedback: e.message);
    } on Exception {
      if (!ref.mounted) return;
      state = state.copyWith(
        lastActionFeedback: 'Không thể tải lại đánh giá người bán.',
      );
    }
  }

  /// Optimistic UI `<100ms` favorite toggle with automatic rollback (`RB-06`).
  Future<bool> toggleFavorite() async {
    final current = state.detail;
    if (current == null) return false;

    final targetFavorite = !current.isFavorite;
    final optimisticCount = targetFavorite
        ? current.favoriteCount + 1
        : (current.favoriteCount > 0 ? current.favoriteCount - 1 : 0);

    state = state.copyWith(
      detail: current.copyWith(
        isFavorite: targetFavorite,
        favoriteCount: optimisticCount,
      ),
      clearLastActionFeedback: true,
    );
    _syncDiscoveryAndFavorites(current.id, targetFavorite);

    final repo = ref.read(bookDetailRepositoryProvider);
    try {
      final confirmedCount = await repo.toggleFavorite(
        listingId: current.id,
        targetFavorite: targetFavorite,
      );
      if (!ref.mounted) return true;
      final latest = state.detail;
      if (latest != null) {
        state = state.copyWith(
          detail: latest.copyWith(
            isFavorite: targetFavorite,
            favoriteCount: confirmedCount,
          ),
        );
      }
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        detail: current,
        lastActionFeedback: '${e.message} Đã hoàn tác thả tim.',
      );
      _syncDiscoveryAndFavorites(current.id, current.isFavorite);
      return false;
    } on Exception {
      if (!ref.mounted) return false;
      state = state.copyWith(
        detail: current,
        lastActionFeedback: 'Không thể cập nhật yêu thích. Đã hoàn tác thả tim.',
      );
      _syncDiscoveryAndFavorites(current.id, current.isFavorite);
      return false;
    }
  }

  void _syncDiscoveryAndFavorites(String id, bool isFavorite) {
    ref.read(favoritesStoreProvider).setFavorite(id, isFavorite);
    ref.read(sharedFavoriteIdsProvider.notifier).setFavorite(id, isFavorite);
  }

  /// Clears transient action notice after displaying feedback.
  void clearFeedback() {
    state = state.copyWith(clearLastActionFeedback: true);
  }
}

/// Family provider for [BookDetailController].
final bookDetailControllerProvider = NotifierProvider.autoDispose
    .family<BookDetailController, BookDetailState, String>(
  BookDetailController.new,
);

/// UI state backing `04-03` Saved Favorites List (`M-BOOK-04`).
class FavoritesListState {
  /// Creates a [FavoritesListState].
  const FavoritesListState({
    this.isLoading = true,
    this.isOffline = false,
    this.items = const <FavoriteListingItem>[],
    this.selectedCourseFilter,
    this.errorMessage,
  });

  /// Loading indicator for initial fetch.
  final bool isLoading;

  /// Offline indicator if `M-BOOK-04` cannot reach mock backend.
  final bool isOffline;

  /// Favorited textbooks.
  final List<FavoriteListingItem> items;

  /// Optional quick filter (`CO2003`, `MT2013`, or `available`).
  final String? selectedCourseFilter;

  /// Offline/network error message.
  final String? errorMessage;

  /// Filtered list matching [selectedCourseFilter].
  List<FavoriteListingItem> get filteredItems {
    final filter = selectedCourseFilter;
    if (filter == null || filter.isEmpty) return items;
    if (filter == 'AVAILABLE') {
      return items
          .where((item) => item.status == BookListingStatus.available)
          .toList(growable: false);
    }
    return items
        .where((item) => item.courseCode.toUpperCase() == filter)
        .toList(growable: false);
  }

  /// Returns an updated copy preserving omitted fields.
  FavoritesListState copyWith({
    bool? isLoading,
    bool? isOffline,
    List<FavoriteListingItem>? items,
    Object? selectedCourseFilter = _unset,
    Object? errorMessage = _unset,
  }) {
    return FavoritesListState(
      isLoading: isLoading ?? this.isLoading,
      isOffline: isOffline ?? this.isOffline,
      items: items ?? this.items,
      selectedCourseFilter: selectedCourseFilter == _unset
          ? this.selectedCourseFilter
          : selectedCourseFilter as String?,
      errorMessage:
          errorMessage == _unset ? this.errorMessage : errorMessage as String?,
    );
  }
}

const Object _unset = Object();

/// Controller managing `04-03` Saved Favorites List + `8s` Undo (`RB-02`).
class FavoritesListController extends Notifier<FavoritesListState> {
  bool _isSyncingLocal = false;

  @override
  FavoritesListState build() {
    ref.listen<Set<String>>(sharedFavoriteIdsProvider, (prev, next) {
      if (_isSyncingLocal || prev == next) return;
      if (ref.mounted) {
        Future<void>.microtask(load);
      }
    });
    Future<void>.microtask(load);
    return const FavoritesListState();
  }

  /// Fetches saved textbooks from `M-BOOK-04`.
  Future<void> load() async {
    if (!ref.mounted) return;
    final useMockApi = ref.read(mockEnvProvider).useMockApi;
    final accessToken =
        useMockApi ? 'mock' : await ref.read(tokenStorageProvider).readAccessToken();
    if (!ref.mounted) return;
    if (accessToken == null || accessToken.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        items: const <FavoriteListingItem>[],
        errorMessage: null,
      );
      return;
    }

    state = state.copyWith(isLoading: true, errorMessage: null);
    final repo = ref.read(bookDetailRepositoryProvider);
    try {
      final fetched = await repo.fetchFavorites();
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        items: fetched,
        errorMessage: null,
      );
    } on OfflineException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: true,
        errorMessage: e.message,
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        errorMessage: e.message,
      );
    } on Exception {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        errorMessage: 'Không thể tải danh sách đã lưu lúc này.',
      );
    }
  }

  /// Sets quick filter (`CO2003`, `MT2013`, `AVAILABLE`, or `null` for all).
  void setCourseFilter(String? filter) {
    state = state.copyWith(selectedCourseFilter: filter);
  }

  /// Optimistically removes a textbook from `04-03` so caller can display
  /// `UniBookUndoSnackbar` `8s` (`RB-02`), rolling back on offline error (`RB-06`).
  Future<bool> removeFavorite(FavoriteListingItem item) async {
    final previous = state.items;
    final nextItems =
        previous.where((e) => e.id != item.id).toList(growable: false);
    state = state.copyWith(items: nextItems, errorMessage: null);
    _syncDiscovery(item.id, false);

    final repo = ref.read(bookDetailRepositoryProvider);
    try {
      await repo.toggleFavorite(listingId: item.id, targetFavorite: false);
      if (!ref.mounted) return true;
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        items: previous,
        errorMessage: '${e.message} Đã hoàn tác bỏ tim.',
      );
      _syncDiscovery(item.id, true);
      return false;
    } on Exception {
      if (!ref.mounted) return false;
      state = state.copyWith(
        items: previous,
        errorMessage: 'Không thể bỏ tim lúc này. Đã hoàn tác bỏ tim.',
      );
      _syncDiscovery(item.id, true);
      return false;
    }
  }

  /// Restores [item] at [index] when the user taps Undo within `8s` (`RB-02`).
  Future<void> restoreFavorite(FavoriteListingItem item, [int? index]) async {
    if (state.items.any((e) => e.id == item.id)) return;
    final updated = List<FavoriteListingItem>.from(state.items);
    if (index != null && index >= 0 && index <= updated.length) {
      updated.insert(index, item);
    } else {
      updated.add(item);
    }
    state = state.copyWith(items: updated);
    _syncDiscovery(item.id, true);

    final repo = ref.read(bookDetailRepositoryProvider);
    try {
      await repo.toggleFavorite(listingId: item.id, targetFavorite: true);
    } on AppApiException {
      // Local restore already retained; ignore transient error during undo preview.
    } on Exception {
      // Local restore already retained.
    }
  }

  void _syncDiscovery(String id, bool isFavorite) {
    _isSyncingLocal = true;
    try {
      ref.read(favoritesStoreProvider).setFavorite(id, isFavorite);
      ref.read(sharedFavoriteIdsProvider.notifier).setFavorite(id, isFavorite);
    } finally {
      _isSyncingLocal = false;
    }
  }
}

/// Global Riverpod provider driving `04-03` Saved Favorites List.
final favoritesListControllerProvider =
    NotifierProvider<FavoritesListController, FavoritesListState>(
  FavoritesListController.new,
);
