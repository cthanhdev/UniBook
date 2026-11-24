import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../discovery/presentation/discovery_providers.dart';
import '../data/mock_book_detail_repository.dart';
import '../domain/book_detail_repository.dart';

/// Synchronous QA flags toggled from `/dev/components` to preview Cluster 5 edge
/// states (`04-05` Sold, `04-07` 404, `ST-07` Partial Error) without side effects.
class BookDetailQaFlags {
  /// Creates [BookDetailQaFlags].
  const BookDetailQaFlags({
    this.simulateSoldBook = false,
    this.simulateRemoved404 = false,
    this.simulatePartialSellerError = false,
  });

  /// Forces `bk-sold-01` (`04-05`) presentation when viewing book details.
  final bool simulateSoldBook;

  /// Forces `404` (`04-07`) presentation when viewing book details.
  final bool simulateRemoved404;

  /// Forces `ST-07` seller partial-error retry card (`04-07`) while keeping core book info.
  final bool simulatePartialSellerError;

  /// Returns a copy with updated QA flags.
  BookDetailQaFlags copyWith({
    bool? simulateSoldBook,
    bool? simulateRemoved404,
    bool? simulatePartialSellerError,
  }) {
    return BookDetailQaFlags(
      simulateSoldBook: simulateSoldBook ?? this.simulateSoldBook,
      simulateRemoved404: simulateRemoved404 ?? this.simulateRemoved404,
      simulatePartialSellerError:
          simulatePartialSellerError ?? this.simulatePartialSellerError,
    );
  }
}

/// Sync notifier holding Cluster 5 QA preview flags.
class BookDetailQaFlagsNotifier extends Notifier<BookDetailQaFlags> {
  @override
  BookDetailQaFlags build() => const BookDetailQaFlags();

  /// Sets [BookDetailQaFlags.simulateSoldBook].
  void setSimulateSoldBook(bool value) {
    state = state.copyWith(
      simulateSoldBook: value,
      simulateRemoved404: value ? false : state.simulateRemoved404,
    );
  }

  /// Sets [BookDetailQaFlags.simulateRemoved404].
  void setSimulateRemoved404(bool value) {
    state = state.copyWith(
      simulateRemoved404: value,
      simulateSoldBook: value ? false : state.simulateSoldBook,
    );
  }

  /// Sets [BookDetailQaFlags.simulatePartialSellerError].
  void setSimulatePartialSellerError(bool value) {
    state = state.copyWith(simulatePartialSellerError: value);
  }
}

/// Global provider for Cluster 5 QA preview switches (`/dev/components`).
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
  final discoveryCache = ref.watch(localDiscoveryCacheProvider);
  return MockBookDetailRepository(
    readEnv: () =>
        isDisposed ? const MockEnvironmentConfig() : ref.read(mockEnvProvider),
    discoveryCache: discoveryCache,
  );
});

/// UI state driving `04-01`, `04-02`, `04-04`, `04-05`, `04-06`, `04-07`.
class BookDetailState {
  /// Creates a [BookDetailState].
  const BookDetailState({
    required this.listingId,
    this.isLoading = true,
    this.isOffline = false,
    this.isNotFound404 = false,
    this.detail,
    this.alternatives = const <BookAlternativeItem>[],
    this.isLoadingAlternatives = false,
    this.alternativesError,
    this.isPartialSellerError = false,
    this.isRetryingSeller = false,
    this.selectedHighlightIndex = 0,
    this.lastActionError,
    this.errorMessage,
  });

  static const Object _unset = Object();

  /// Requested listing ID.
  final String listingId;

  /// True while `04-04` skeleton is displayed.
  final bool isLoading;

  /// True when offline cache mode (`04-06`) or offline no-cache fallback is active.
  final bool isOffline;

  /// True when `404` (`04-07`) occurred.
  final bool isNotFound404;

  /// Loaded book detail payload (online or offline cached).
  final BookDetailData? detail;

  /// Same-course alternatives (`M-BOOK-02`) shown for Sold (`04-05`) / `404` (`04-07`).
  final List<BookAlternativeItem> alternatives;

  /// Loading indicator for alternative textbooks block.
  final bool isLoadingAlternatives;

  /// Partial error message for the alternative suggestions section.
  final String? alternativesError;

  /// True when seller metadata failed partially (`ST-07`, `04-07`).
  final bool isPartialSellerError;

  /// True while retrying the seller section (`ST-07`).
  final bool isRetryingSeller;

  /// Active highlight page index when entering `04-02`.
  final int selectedHighlightIndex;

  /// Transient feedback message (e.g. `RB-06` rollback notice).
  final String? lastActionError;

  /// Optional blocking error message if offline with no cache.
  final String? errorMessage;

  /// Returns an updated copy of [BookDetailState].
  BookDetailState copyWith({
    bool? isLoading,
    bool? isOffline,
    bool? isNotFound404,
    Object? detail = _unset,
    List<BookAlternativeItem>? alternatives,
    bool? isLoadingAlternatives,
    Object? alternativesError = _unset,
    bool? isPartialSellerError,
    bool? isRetryingSeller,
    int? selectedHighlightIndex,
    Object? lastActionError = _unset,
    Object? errorMessage = _unset,
  }) {
    return BookDetailState(
      listingId: listingId,
      isLoading: isLoading ?? this.isLoading,
      isOffline: isOffline ?? this.isOffline,
      isNotFound404: isNotFound404 ?? this.isNotFound404,
      detail: detail == _unset ? this.detail : detail as BookDetailData?,
      alternatives: alternatives ?? this.alternatives,
      isLoadingAlternatives:
          isLoadingAlternatives ?? this.isLoadingAlternatives,
      alternativesError: alternativesError == _unset
          ? this.alternativesError
          : alternativesError as String?,
      isPartialSellerError: isPartialSellerError ?? this.isPartialSellerError,
      isRetryingSeller: isRetryingSeller ?? this.isRetryingSeller,
      selectedHighlightIndex:
          selectedHighlightIndex ?? this.selectedHighlightIndex,
      lastActionError: lastActionError == _unset
          ? this.lastActionError
          : lastActionError as String?,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}

/// Controller coordinating `M-BOOK-01..03` for a given `listingId`.
class BookDetailController extends Notifier<BookDetailState> {
  /// Creates a [BookDetailController] parameterized by [listingId].
  BookDetailController(this.listingId);

  /// Route parameter listing ID.
  final String listingId;

  @override
  BookDetailState build() {
    Future<void>.microtask(() => load(showSkeleton: true));
    return BookDetailState(listingId: listingId);
  }

  /// Resolves the effective listing ID respecting QA preview toggles when
  /// inspecting default listings.
  String get _effectiveListingId {
    final qa = ref.read(bookDetailQaFlagsProvider);
    if (qa.simulateRemoved404) return 'bk-removed-404';
    if (qa.simulateSoldBook) return 'bk-sold-01';
    return listingId;
  }

  /// Loads `M-BOOK-01` detail + `M-BOOK-02` alternatives when Sold or `404`.
  Future<void> load({bool showSkeleton = true}) async {
    if (!ref.mounted) return;
    final repo = ref.read(bookDetailRepositoryProvider);
    final qa = ref.read(bookDetailQaFlagsProvider);
    final targetId = _effectiveListingId;

    if (showSkeleton) {
      state = state.copyWith(
        isLoading: true,
        isNotFound404: false,
        lastActionError: null,
        errorMessage: null,
      );
    }

    try {
      final fetched = await repo.fetchBookDetail(
        targetId,
        simulatePartialError: qa.simulatePartialSellerError,
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        isNotFound404: false,
        detail: fetched,
        isPartialSellerError: fetched.hasPartialSellerError,
        errorMessage: null,
      );
      if (fetched.status == BookListingStatus.sold) {
        await _loadAlternatives(
          courseCode: fetched.courseCode,
          excludeListingId: fetched.id,
        );
      }
    } on NotFound404Exception catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        isNotFound404: true,
        detail: null,
        errorMessage: e.message,
      );
      await _loadAlternatives(
        courseCode: 'CO2003',
        excludeListingId: targetId,
      );
    } on OfflineException catch (e) {
      if (!ref.mounted) return;
      final cached = repo.loadCachedBookDetail(targetId);
      state = state.copyWith(
        isLoading: false,
        isOffline: true,
        isNotFound404: false,
        detail: cached,
        errorMessage: e.message,
      );
    }
  }

  Future<void> _loadAlternatives({
    required String courseCode,
    required String excludeListingId,
  }) async {
    if (!ref.mounted) return;
    final repo = ref.read(bookDetailRepositoryProvider);
    state = state.copyWith(
      isLoadingAlternatives: true,
      alternativesError: null,
    );
    try {
      final list = await repo.fetchCourseAlternatives(
        courseCode: courseCode,
        excludeListingId: excludeListingId,
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoadingAlternatives: false,
        alternatives: list,
      );
    } on OfflineException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoadingAlternatives: false,
        alternativesError: e.message,
      );
    }
  }

  /// Retries the partial-error seller block (`ST-07`) without discarding the page.
  Future<void> retrySellerSection() async {
    if (!ref.mounted || state.isRetryingSeller) return;
    state = state.copyWith(isRetryingSeller: true, lastActionError: null);
    final repo = ref.read(bookDetailRepositoryProvider);
    try {
      final refreshed = await repo.fetchBookDetail(
        state.detail?.id ?? _effectiveListingId,
        simulatePartialError: false,
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        isRetryingSeller: false,
        isOffline: false,
        isPartialSellerError: false,
        detail: refreshed,
      );
    } on OfflineException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isRetryingSeller: false,
        lastActionError: e.message,
      );
    }
  }

  /// Selects a highlight page index before/within `04-02`.
  void selectHighlightIndex(int index) {
    final maxLen = state.detail?.highlightPages.length ?? 0;
    if (maxLen == 0) return;
    final clamped = index.clamp(0, maxLen - 1);
    state = state.copyWith(selectedHighlightIndex: clamped);
  }

  /// Optimistic UI `<100ms` favorite toggle with `RB-06` rollback & Discovery sync.
  Future<bool> toggleFavorite() async {
    final currentDetail = state.detail;
    if (currentDetail == null) return false;
    final previousFav = currentDetail.isFavorite;
    final previousCount = currentDetail.favoriteCount;
    final targetFav = !previousFav;
    final optimisticCount = targetFav
        ? previousCount + 1
        : (previousCount > 0 ? previousCount - 1 : 0);

    state = state.copyWith(
      detail: currentDetail.copyWith(
        isFavorite: targetFav,
        favoriteCount: optimisticCount,
      ),
      lastActionError: null,
    );

    final repo = ref.read(bookDetailRepositoryProvider);
    try {
      final result = await repo.toggleFavorite(
        listingId: currentDetail.id,
        targetFavorite: targetFav,
      );
      if (!ref.mounted) return true;
      state = state.copyWith(
        detail: state.detail?.copyWith(
          isFavorite: result.isFavorite,
          favoriteCount: result.favoriteCount,
        ),
      );
      return true;
    } on OfflineException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        detail: state.detail?.copyWith(
          isFavorite: previousFav,
          favoriteCount: previousCount,
        ),
        lastActionError: '${e.message} Đã hoàn tác thả tim.',
      );
      return false;
    }
  }

  /// Clears transient error message after SnackBar/feedback is surfaced.
  void clearLastActionError() {
    state = state.copyWith(lastActionError: null);
  }
}

/// Family provider scoping [BookDetailController] cleanly per listing ID.
final bookDetailControllerProvider = NotifierProvider.autoDispose
    .family<BookDetailController, BookDetailState, String>(
  BookDetailController.new,
);

/// State for `04-03` Saved Favorites List (`M-BOOK-04`).
class FavoritesListState {
  /// Creates a [FavoritesListState].
  const FavoritesListState({
    this.isLoading = true,
    this.isOffline = false,
    this.items = const <FavoriteListingItem>[],
    this.selectedCourseFilter,
    this.lastRemovedItem,
    this.lastRemovedIndex,
    this.lastActionError,
  });

  static const Object _unset = Object();

  /// Loading skeleton flag.
  final bool isLoading;

  /// Offline indicator.
  final bool isOffline;

  /// Saved favorites items.
  final List<FavoriteListingItem> items;

  /// Optional active course code chip filter (`null` = all).
  final String? selectedCourseFilter;

  /// Most recently un-hearted item for Undo `8s` (`RB-02`).
  final FavoriteListingItem? lastRemovedItem;

  /// Original index of [lastRemovedItem] for clean Undo restoration.
  final int? lastRemovedIndex;

  /// Transient rollback notice (`RB-06`).
  final String? lastActionError;

  /// Filtered list matching [selectedCourseFilter].
  List<FavoriteListingItem> get filteredItems {
    if (selectedCourseFilter == null || selectedCourseFilter!.isEmpty) {
      return items;
    }
    return items
        .where((item) => item.listing.courseCode == selectedCourseFilter)
        .toList(growable: false);
  }

  /// Unique course codes present in [items] for quick filter chips.
  List<String> get availableCourseCodes {
    final seen = <String>{};
    for (final item in items) {
      seen.add(item.listing.courseCode);
    }
    return seen.toList(growable: false);
  }

  /// Returns an updated copy of [FavoritesListState].
  FavoritesListState copyWith({
    bool? isLoading,
    bool? isOffline,
    List<FavoriteListingItem>? items,
    Object? selectedCourseFilter = _unset,
    Object? lastRemovedItem = _unset,
    Object? lastRemovedIndex = _unset,
    Object? lastActionError = _unset,
  }) {
    return FavoritesListState(
      isLoading: isLoading ?? this.isLoading,
      isOffline: isOffline ?? this.isOffline,
      items: items ?? this.items,
      selectedCourseFilter: selectedCourseFilter == _unset
          ? this.selectedCourseFilter
          : selectedCourseFilter as String?,
      lastRemovedItem: lastRemovedItem == _unset
          ? this.lastRemovedItem
          : lastRemovedItem as FavoriteListingItem?,
      lastRemovedIndex: lastRemovedIndex == _unset
          ? this.lastRemovedIndex
          : lastRemovedIndex as int?,
      lastActionError: lastActionError == _unset
          ? this.lastActionError
          : lastActionError as String?,
    );
  }
}

/// Controller driving `04-03` Saved Favorites List (`M-BOOK-04` + Undo `8s` `RB-02`).
class FavoritesListController extends Notifier<FavoritesListState> {
  @override
  FavoritesListState build() {
    Future<void>.microtask(() => loadFavorites(showSkeleton: true));
    return const FavoritesListState();
  }

  /// Loads `M-BOOK-04` favorites list.
  Future<void> loadFavorites({bool showSkeleton = false}) async {
    if (!ref.mounted) return;
    if (showSkeleton) {
      state = state.copyWith(isLoading: true, lastActionError: null);
    }
    final repo = ref.read(bookDetailRepositoryProvider);
    try {
      final fetched = await repo.fetchFavorites();
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        items: fetched,
      );
    } on OfflineException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: true,
        lastActionError: e.message,
      );
    }
  }

  /// Filters favorites list by course code (`null` resets to all).
  void selectCourseFilter(String? courseCode) {
    state = state.copyWith(selectedCourseFilter: courseCode);
  }

  /// Optimistically un-hearts [listingId] (`<100ms`), tracks it for Undo `8s`,
  /// and rolls back on offline failure (`RB-06`).
  Future<FavoriteListingItem?> removeFavorite(String listingId) async {
    final idx = state.items.indexWhere((e) => e.listing.id == listingId);
    if (idx < 0) return null;
    final removed = state.items[idx];
    final nextItems = List<FavoriteListingItem>.from(state.items)..removeAt(idx);
    state = state.copyWith(
      items: List<FavoriteListingItem>.unmodifiable(nextItems),
      lastRemovedItem: removed,
      lastRemovedIndex: idx,
      lastActionError: null,
    );

    final repo = ref.read(bookDetailRepositoryProvider);
    try {
      await repo.toggleFavorite(listingId: listingId, targetFavorite: false);
      return removed;
    } on OfflineException catch (e) {
      if (!ref.mounted) return null;
      final restored = List<FavoriteListingItem>.from(state.items);
      final insertIdx = idx.clamp(0, restored.length);
      restored.insert(insertIdx, removed);
      state = state.copyWith(
        items: List<FavoriteListingItem>.unmodifiable(restored),
        lastRemovedItem: null,
        lastRemovedIndex: null,
        lastActionError: '${e.message} Đã hoàn tác bỏ thích.',
      );
      return null;
    }
  }

  /// Restores [lastRemovedItem] when user taps Undo `8s` (`RB-02`).
  Future<void> restoreLastRemoved() async {
    final item = state.lastRemovedItem;
    if (item == null) return;
    final idx = state.lastRemovedIndex ?? 0;
    final restored = List<FavoriteListingItem>.from(state.items);
    if (!restored.any((e) => e.listing.id == item.listing.id)) {
      restored.insert(idx.clamp(0, restored.length), item);
    }
    state = state.copyWith(
      items: List<FavoriteListingItem>.unmodifiable(restored),
      lastRemovedItem: null,
      lastRemovedIndex: null,
    );
    final repo = ref.read(bookDetailRepositoryProvider);
    try {
      await repo.toggleFavorite(
        listingId: item.listing.id,
        targetFavorite: true,
      );
    } on OfflineException catch (e) {
      if (!ref.mounted) return;
      final rolledBack = state.items
          .where((entry) => entry.listing.id != item.listing.id)
          .toList(growable: false);
      state = state.copyWith(
        items: rolledBack,
        lastActionError: e.message,
      );
    }
  }

  /// Clears transient error notice.
  void clearLastActionError() {
    state = state.copyWith(lastActionError: null);
  }
}

/// Global provider for `04-03` Saved Favorites List.
final favoritesListControllerProvider =
    NotifierProvider<FavoritesListController, FavoritesListState>(
  FavoritesListController.new,
);
