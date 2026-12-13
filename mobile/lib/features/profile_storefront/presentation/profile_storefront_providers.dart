import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../discovery/presentation/discovery_providers.dart';
import '../../listing_wizard/domain/listing_wizard_repository.dart';
import '../../listing_wizard/presentation/listing_wizard_providers.dart';
import '../data/mock_profile_storefront_repository.dart';
import '../data/remote_profile_storefront_repository.dart';
import '../domain/profile_storefront_repository.dart';

/// Synchronous QA flags toggled from `/dev/components` (`07-09`, `08-04`, `07-06`).
class ProfileStorefrontQaFlags {
  /// Creates [ProfileStorefrontQaFlags].
  const ProfileStorefrontQaFlags({
    this.simulateNewMemberEmpty = false,
    this.simulateReviewsPartialError = false,
    this.simulateSeller404 = false,
  });

  /// Simulates `07-09` New Member profile with 0 active/sold/favorite items.
  final bool simulateNewMemberEmpty;

  /// Simulates `ST-07` partial error on `08-04` Reviews list.
  final bool simulateReviewsPartialError;

  /// Simulates `404` disabled public seller on `07-06`.
  final bool simulateSeller404;

  /// Returns an updated copy.
  ProfileStorefrontQaFlags copyWith({
    bool? simulateNewMemberEmpty,
    bool? simulateReviewsPartialError,
    bool? simulateSeller404,
  }) {
    return ProfileStorefrontQaFlags(
      simulateNewMemberEmpty:
          simulateNewMemberEmpty ?? this.simulateNewMemberEmpty,
      simulateReviewsPartialError:
          simulateReviewsPartialError ?? this.simulateReviewsPartialError,
      simulateSeller404: simulateSeller404 ?? this.simulateSeller404,
    );
  }
}

/// Controller for [profileStorefrontQaFlagsProvider].
class ProfileStorefrontQaFlagsNotifier
    extends Notifier<ProfileStorefrontQaFlags> {
  @override
  ProfileStorefrontQaFlags build() => const ProfileStorefrontQaFlags();

  /// Sets [ProfileStorefrontQaFlags.simulateNewMemberEmpty].
  void setSimulateNewMemberEmpty(bool value) {
    state = state.copyWith(simulateNewMemberEmpty: value);
  }

  /// Sets [ProfileStorefrontQaFlags.simulateReviewsPartialError].
  void setSimulateReviewsPartialError(bool value) {
    state = state.copyWith(simulateReviewsPartialError: value);
  }

  /// Sets [ProfileStorefrontQaFlags.simulateSeller404].
  void setSimulateSeller404(bool value) {
    state = state.copyWith(simulateSeller404: value);
  }
}

/// Global QA flags provider for Cluster 7.
final profileStorefrontQaFlagsProvider = NotifierProvider<
    ProfileStorefrontQaFlagsNotifier, ProfileStorefrontQaFlags>(
  ProfileStorefrontQaFlagsNotifier.new,
);

/// Offline profile cache swap seam (`ADR-0001`).
final localProfileCacheProvider = Provider<LocalProfileCache>((ref) {
  final useMockApi = ref.watch(mockEnvProvider.select((env) => env.useMockApi));
  return InMemoryLocalProfileCache(seedMockProfile: useMockApi);
});

/// Single DI swap point for [ProfileStorefrontRepository].
///
/// MOCK-API [M-PROF-01], [M-PROF-02], [M-PROF-04], [M-LIST-01], [M-LIST-04]:
/// Trả về [MockProfileStorefrontRepository] khi `useMockApi == true`.
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-prof-01
final profileStorefrontRepositoryProvider =
    Provider<ProfileStorefrontRepository>((ref) {
  var isDisposed = false;
  ref.onDispose(() => isDisposed = true);
  final useMockApi = ref.watch(mockEnvProvider.select((env) => env.useMockApi));
  final draftStore = ref.watch(localListingDraftStoreProvider);
  final cache = ref.watch(localProfileCacheProvider);
  if (useMockApi) {
    return MockProfileStorefrontRepository(
      readEnv: () => isDisposed
          ? const MockEnvironmentConfig()
          : ref.read(mockEnvProvider),
      draftStore: draftStore,
      profileCache: cache,
    );
  }

  return RemoteProfileStorefrontRepository(
    ref.watch(apiClientProvider),
    draftStore: draftStore,
    profileCache: cache,
  );
});

/// State for `07-01` / `07-08` / `07-09` / `07-10` Profile Hub.
class ProfileHubState {
  /// Creates a [ProfileHubState].
  const ProfileHubState({
    this.isLoading = true,
    this.summary,
    this.isOffline = false,
    this.isGuest = false,
    this.errorMessage,
  });

  final bool isLoading;
  final StudentProfileSummary? summary;
  final bool isOffline;
  final bool isGuest;
  final String? errorMessage;

  ProfileHubState copyWith({
    bool? isLoading,
    Object? summary = _unset,
    bool? isOffline,
    bool? isGuest,
    Object? errorMessage = _unset,
  }) {
    return ProfileHubState(
      isLoading: isLoading ?? this.isLoading,
      summary: summary == _unset
          ? this.summary
          : summary as StudentProfileSummary?,
      isOffline: isOffline ?? this.isOffline,
      isGuest: isGuest ?? this.isGuest,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}

/// Controller for `07-01` / `07-08`..`10` Student Profile Hub.
class ProfileHubController extends Notifier<ProfileHubState> {
  @override
  ProfileHubState build() {
    ref.listen<ProfileStorefrontQaFlags>(profileStorefrontQaFlagsProvider, (_, _) {
      if (ref.mounted) {
        Future<void>.microtask(load);
      }
    });
    ref.listen<Set<String>>(sharedFavoriteIdsProvider, (prev, next) {
      if (!ref.mounted) return;
      final current = state.summary;
      if (current == null || prev == null) return;
      final useMockApi = ref.read(mockEnvProvider).useMockApi;
      final nextCount = useMockApi
          ? next.length
          : (current.favoriteCount + (next.length - prev.length))
              .clamp(0, 999999);
      state = state.copyWith(
        summary: current.copyWith(favoriteCount: nextCount),
      );
    });
    Future<void>.microtask(load);
    return const ProfileHubState(isLoading: true);
  }

  /// Loads personal profile (`M-PROF-01`), falling back to cache on offline (`07-10`).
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
        isGuest: true,
        summary: null,
        errorMessage: null,
      );
      return;
    }

    final repo = ref.read(profileStorefrontRepositoryProvider);
    final flags = ref.read(profileStorefrontQaFlagsProvider);
    final favCount = ref.read(sharedFavoriteIdsProvider).length;

    state = state.copyWith(isLoading: true, isGuest: false, errorMessage: null);
    try {
      final fetched = await repo.fetchMyProfile(
        simulateNewMemberEmpty: flags.simulateNewMemberEmpty,
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        isGuest: false,
        summary: fetched.copyWith(
          favoriteCount: flags.simulateNewMemberEmpty
              ? 0
              : (useMockApi ? favCount : fetched.favoriteCount),
        ),
        errorMessage: null,
      );
    } on OfflineException catch (e) {
      if (!ref.mounted) return;
      final cached = repo.loadCachedProfile();
      state = state.copyWith(
        isLoading: false,
        isOffline: true,
        isGuest: false,
        summary: cached?.copyWith(
          isCachedOffline: true,
          favoriteCount: useMockApi ? favCount : cached.favoriteCount,
        ),
        errorMessage: e.message,
      );
    } on SessionExpired401Exception {
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        isGuest: true,
        summary: null,
        errorMessage: null,
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      final cached = repo.loadCachedProfile();
      state = state.copyWith(
        isLoading: false,
        isOffline: false,
        isGuest: false,
        summary: cached,
        errorMessage: e.message,
      );
    }
  }
}

/// Global provider driving `07-01` / `07-08`..`10` Profile Hub.
final profileHubControllerProvider =
    NotifierProvider<ProfileHubController, ProfileHubState>(
  ProfileHubController.new,
);

/// State for `07-02` / `05-09..11` 4-tab Storefront Manager.
class MyStorefrontState {
  /// Creates a [MyStorefrontState].
  const MyStorefrontState({
    this.selectedTab = StorefrontTab.active,
    this.items = const <StorefrontListingItem>[],
    this.isLoading = true,
    this.errorMessage,
    this.conflictBannerMessage,
  });

  final StorefrontTab selectedTab;
  final List<StorefrontListingItem> items;
  final bool isLoading;
  final String? errorMessage;
  final String? conflictBannerMessage;

  List<StorefrontListingItem> byTab(StorefrontTab tab) =>
      items.where((e) => e.tab == tab).toList(growable: false);

  MyStorefrontState copyWith({
    StorefrontTab? selectedTab,
    List<StorefrontListingItem>? items,
    bool? isLoading,
    Object? errorMessage = _unset,
    Object? conflictBannerMessage = _unset,
  }) {
    return MyStorefrontState(
      selectedTab: selectedTab ?? this.selectedTab,
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
      conflictBannerMessage: conflictBannerMessage == _unset
          ? this.conflictBannerMessage
          : conflictBannerMessage as String?,
    );
  }
}

/// Controller coordinating 4 storefront tabs + Tier 1/2/3 actions.
class MyStorefrontController extends Notifier<MyStorefrontState> {
  @override
  MyStorefrontState build() {
    Future<void>.microtask(load);
    return const MyStorefrontState(isLoading: true);
  }

  /// Loads all storefront tabs (`M-LIST-04`).
  Future<void> load() async {
    if (!ref.mounted) return;
    state = state.copyWith(isLoading: true, errorMessage: null);
    final repo = ref.read(profileStorefrontRepositoryProvider);
    try {
      final fetched = await repo.fetchStorefrontListings();
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        items: fetched,
        errorMessage: null,
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  /// Switches active tab (`Đang mở bán` / `Bản nháp` / `Đã bán / Đổi` / `Thùng rác`).
  void selectTab(StorefrontTab tab) {
    state = state.copyWith(selectedTab: tab, conflictBannerMessage: null);
  }

  /// Clears any active conflict warning banner.
  void clearConflictBanner() {
    state = state.copyWith(conflictBannerMessage: null);
  }

  /// Saves edits from `05-09` (`M-LIST-01`).
  Future<bool> updateListing({
    required String listingId,
    required int priceVnd,
    required List<PickedListingPhoto> photos,
    required List<String> highlightTags,
  }) async {
    final repo = ref.read(profileStorefrontRepositoryProvider);
    try {
      final updated = await repo.updateStorefrontListing(
        listingId: listingId,
        priceVnd: priceVnd,
        photos: photos,
        highlightTags: highlightTags,
      );
      if (!ref.mounted) return false;
      state = state.copyWith(
        items: state.items
            .map((e) => e.id == listingId ? updated : e)
            .toList(growable: false),
      );
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(errorMessage: e.message);
      return false;
    }
  }

  /// Toggles temporary hidden visibility (`05-09`, `Tier 1` + Undo `8s`).
  Future<bool> setHidden({
    required String listingId,
    required bool hidden,
  }) async {
    final repo = ref.read(profileStorefrontRepositoryProvider);
    try {
      final updated = await repo.setListingHidden(
        listingId: listingId,
        hidden: hidden,
      );
      if (!ref.mounted) return false;
      state = state.copyWith(
        items: state.items
            .map((e) => e.id == listingId ? updated : e)
            .toList(growable: false),
      );
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(errorMessage: e.message);
      return false;
    }
  }

  /// Marks active listing sold or reopens a sold listing (`07-02` / `05-10`).
  Future<bool> setSold({
    required String listingId,
    required bool sold,
  }) async {
    final repo = ref.read(profileStorefrontRepositoryProvider);
    try {
      final updated = await repo.markListingSold(
        listingId: listingId,
        sold: sold,
      );
      if (!ref.mounted) return false;
      state = state.copyWith(
        items: state.items
            .map((e) => e.id == listingId ? updated : e)
            .toList(growable: false),
      );
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(errorMessage: e.message);
      return false;
    }
  }

  bool _isLocalDraft(StorefrontListingItem item) =>
      item.draftPayload != null || item.tab == StorefrontTab.draft;

  /// Moves listing to 30-day Trash (`RB-03`). Local drafts are deleted locally
  /// without entering server Trash (`AUD-25`). Returns null if local draft or blocked by `409`.
  Future<StorefrontListingItem?> softDelete(String listingId) async {
    final existing = state.items
        .cast<StorefrontListingItem?>()
        .firstWhere((e) => e?.id == listingId, orElse: () => null);
    if (existing != null && _isLocalDraft(existing)) {
      deleteDraft(existing);
      return null;
    }

    final repo = ref.read(profileStorefrontRepositoryProvider);
    try {
      final trashed = await repo.softDeleteListing(listingId);
      if (!ref.mounted) return null;
      state = state.copyWith(
        conflictBannerMessage: null,
        items: state.items
            .map((e) => e.id == listingId ? trashed : e)
            .toList(growable: false),
      );
      return trashed;
    } on Conflict409Exception catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(conflictBannerMessage: e.message);
      return null;
    } on AppApiException catch (e) {
      if (!ref.mounted) return null;
      state = state.copyWith(errorMessage: e.message);
      return null;
    }
  }

  /// Restores a trashed listing (`05-11` Tier 2 / Undo `8s`).
  Future<bool> restoreFromTrash(String listingId) async {
    final existing = state.items
        .cast<StorefrontListingItem?>()
        .firstWhere((e) => e?.id == listingId, orElse: () => null);
    if (existing != null && _isLocalDraft(existing)) {
      restoreDraft(existing);
      return true;
    }

    final repo = ref.read(profileStorefrontRepositoryProvider);
    try {
      final restored = await repo.restoreFromTrash(listingId);
      if (!ref.mounted) return false;
      state = state.copyWith(
        items: state.items
            .map((e) => e.id == listingId ? restored : e)
            .toList(growable: false),
      );
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(errorMessage: e.message);
      return false;
    }
  }

  /// Permanently purges a trashed listing after matching Course Code (`05-11` Tier 3).
  Future<String?> permanentlyDelete({
    required String listingId,
    required String confirmCourseCode,
  }) async {
    final existing = state.items
        .cast<StorefrontListingItem?>()
        .firstWhere((e) => e?.id == listingId, orElse: () => null);
    if (existing != null && _isLocalDraft(existing)) {
      deleteDraft(existing);
      return null;
    }

    final repo = ref.read(profileStorefrontRepositoryProvider);
    try {
      await repo.permanentlyDeleteListing(
        listingId: listingId,
        confirmCourseCode: confirmCourseCode,
      );
      if (!ref.mounted) return null;
      state = state.copyWith(
        items: state.items
            .where((e) => e.id != listingId)
            .toList(growable: false),
      );
      return null;
    } on ValidationApiException catch (e) {
      return e.fieldErrors['confirmCourseCode'] ?? e.message;
    } on AppApiException catch (e) {
      return e.message;
    }
  }

  /// Deletes a local draft (`05-10` + `RB-02` Undo `8s`).
  void deleteDraft(StorefrontListingItem entry) {
    ref.read(localListingDraftStoreProvider).deleteDraft(entry.id);
    state = state.copyWith(
      items: state.items.where((e) => e.id != entry.id).toList(growable: false),
    );
  }

  /// Restores a deleted draft when Undo `8s` is tapped (`RB-02`).
  void restoreDraft(StorefrontListingItem entry) {
    final payload = entry.draftPayload;
    if (payload != null) {
      ref.read(localListingDraftStoreProvider).saveDraft(payload);
    }
    if (state.items.any((e) => e.id == entry.id)) return;
    state = state.copyWith(
      items: <StorefrontListingItem>[...state.items, entry],
    );
  }
}

/// Global provider driving `MyStorefrontPage` (`07-02`, `05-09..11`).
final myStorefrontControllerProvider =
    NotifierProvider<MyStorefrontController, MyStorefrontState>(
  MyStorefrontController.new,
);

/// State for `07-06` Public Seller Profile.
class PublicSellerState {
  /// Creates a [PublicSellerState].
  const PublicSellerState({
    this.isLoading = true,
    this.isNotFound404 = false,
    this.profile,
    this.errorMessage,
  });

  final bool isLoading;
  final bool isNotFound404;
  final PublicSellerProfileData? profile;
  final String? errorMessage;
}

/// Family controller for `07-06` Public Seller Profile.
final publicSellerControllerProvider = FutureProvider.autoDispose
    .family<PublicSellerProfileData, String>((ref, sellerId) async {
  final flags = ref.watch(profileStorefrontQaFlagsProvider);
  final repo = ref.watch(profileStorefrontRepositoryProvider);
  return repo.fetchPublicSellerProfile(
    sellerId,
    simulateNotFound404: flags.simulateSeller404,
  );
});

/// State for `08-04` All Student Reviews.
class StudentReviewsState {
  /// Creates a [StudentReviewsState].
  const StudentReviewsState({
    this.isLoading = true,
    this.filter = ReviewRoleFilter.all,
    this.data,
    this.errorMessage,
  });

  final bool isLoading;
  final ReviewRoleFilter filter;
  final StudentReviewsData? data;
  final String? errorMessage;

  List<StudentReviewItem> get filteredItems {
    final raw = data?.items ?? const <StudentReviewItem>[];
    return switch (filter) {
      ReviewRoleFilter.all => raw,
      ReviewRoleFilter.asSeller =>
        raw.where((e) => e.isSellerRole).toList(growable: false),
      ReviewRoleFilter.asBuyer =>
        raw.where((e) => !e.isSellerRole).toList(growable: false),
      ReviewRoleFilter.swapOnly =>
        raw.where((e) => e.isSwap).toList(growable: false),
    };
  }

  StudentReviewsState copyWith({
    bool? isLoading,
    ReviewRoleFilter? filter,
    StudentReviewsData? data,
    Object? errorMessage = _unset,
  }) {
    return StudentReviewsState(
      isLoading: isLoading ?? this.isLoading,
      filter: filter ?? this.filter,
      data: data ?? this.data,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
    );
  }
}

/// Family controller for `08-04` Student Reviews supporting filter chips + `ST-07` partial retry.
class StudentReviewsController extends Notifier<StudentReviewsState> {
  /// Creates a [StudentReviewsController] scoped to [sellerId].
  StudentReviewsController(this.sellerId);

  /// Target seller ID.
  final String sellerId;

  @override
  StudentReviewsState build() {
    ref.watch(profileStorefrontQaFlagsProvider);
    Future<void>.microtask(() => load());
    return const StudentReviewsState(isLoading: true);
  }

  /// Loads reviews summary + list (`M-PROF-04`).
  Future<void> load({bool forceClearPartialError = false}) async {
    if (!ref.mounted) return;
    state = state.copyWith(isLoading: true, errorMessage: null);
    final flags = ref.read(profileStorefrontQaFlagsProvider);
    final repo = ref.read(profileStorefrontRepositoryProvider);
    try {
      final res = await repo.fetchStudentReviews(
        sellerId,
        simulatePartialError:
            !forceClearPartialError && flags.simulateReviewsPartialError,
      );
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, data: res, errorMessage: null);
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  /// Changes selected filter chip (`Tất cả` / `Người bán` / `Người mua` / `Đổi sách`).
  void setFilter(ReviewRoleFilter filter) {
    state = state.copyWith(filter: filter);
  }
}

/// Family provider for `08-04` Student Reviews.
final studentReviewsControllerProvider = NotifierProvider.autoDispose.family<
    StudentReviewsController, StudentReviewsState, String>(
  StudentReviewsController.new,
);

const Object _unset = Object();
