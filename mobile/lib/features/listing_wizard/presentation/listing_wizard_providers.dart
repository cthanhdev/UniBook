import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../data/mock_listing_wizard_repository.dart';
import '../data/remote_listing_wizard_repository.dart';
import '../domain/listing_wizard_repository.dart';

/// Synchronous QA flags toggled from `/dev/components` so showcase boots
/// cleanly without side-effect upload timers.
class ListingWizardQaFlags {
  /// Creates [ListingWizardQaFlags].
  const ListingWizardQaFlags({
    this.simulateUploadTimeout15s = false,
  });

  /// Simulates `15s` hard WebP upload timeout falling back to `05-06`.
  final bool simulateUploadTimeout15s;

  /// Returns a copy with overridden flags.
  ListingWizardQaFlags copyWith({bool? simulateUploadTimeout15s}) {
    return ListingWizardQaFlags(
      simulateUploadTimeout15s:
          simulateUploadTimeout15s ?? this.simulateUploadTimeout15s,
    );
  }
}

/// Controller for [listingWizardQaFlagsProvider].
class ListingWizardQaFlagsNotifier extends Notifier<ListingWizardQaFlags> {
  @override
  ListingWizardQaFlags build() => const ListingWizardQaFlags();

  /// Sets [ListingWizardQaFlags.simulateUploadTimeout15s].
  void setSimulateUploadTimeout15s(bool value) {
    state = state.copyWith(simulateUploadTimeout15s: value);
  }
}

/// QA preview flags for Cluster 6 (`05-06`).
final listingWizardQaFlagsProvider =
    NotifierProvider<ListingWizardQaFlagsNotifier, ListingWizardQaFlags>(
  ListingWizardQaFlagsNotifier.new,
);

/// OS photo picker swap seam (`ADR-0001`).
final listingPhotoPickerAdapterProvider =
    Provider<ListingPhotoPickerAdapter>((ref) {
  return MockListingPhotoPickerAdapter();
});

/// Local draft storage swap seam (`ADR-0001`).
final localListingDraftStoreProvider = Provider<LocalListingDraftStore>((ref) {
  final useMockApi = ref.watch(mockEnvProvider.select((env) => env.useMockApi));
  return InMemoryListingDraftStore(seedMockDrafts: useMockApi);
});

/// Single DI swap point for [ListingWizardRepository].
///
/// MOCK-API [M-LIST-01..04]: Trả về [MockListingWizardRepository] khi
/// `useMockApi == true`. Khi nối Backend Spring Boot thật, thay nhánh `false`
/// bằng `RemoteListingWizardRepository(dio, draftStore)`.
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-list-01
final listingWizardRepositoryProvider =
    Provider<ListingWizardRepository>((ref) {
  var isDisposed = false;
  ref.onDispose(() => isDisposed = true);
  final useMockApi = ref.watch(mockEnvProvider.select((env) => env.useMockApi));
  final store = ref.watch(localListingDraftStoreProvider);
  if (useMockApi) {
    return MockListingWizardRepository(
      readEnv: () => isDisposed
          ? const MockEnvironmentConfig()
          : ref.read(mockEnvProvider),
      draftStore: store,
    );
  }

  return RemoteListingWizardRepository(
    ref.watch(apiClientProvider),
    draftStore: store,
  );
});

/// UI state driving the 2-step Listing Wizard (`05-01..07`).
class ListingWizardState {
  /// Creates a [ListingWizardState].
  const ListingWizardState({
    this.step = 1,
    required this.draft,
    this.priceGuide,
    this.validationErrors = const <String, String>{},
    this.firstErrorField,
    this.errorShakeEpoch = 0,
    this.isUploading = false,
    this.uploadProgress,
    this.isOfflineOrTimeoutFallback = false,
    this.fallbackBannerMessage,
    this.isRunningInBackground = false,
    this.publishedResult,
    this.lastActionFeedback,
    this.pendingResumeDraft,
  });

  /// Active wizard step (`1` or `2`).
  final int step;

  /// Current form draft preserved across steps, offline, and timeout fallback.
  final ListingWizardDraft draft;

  /// Suggested price guide for `draft.courseCode` (`M-LIST-01`).
  final CoursePriceGuide? priceGuide;

  /// Field-level validation errors (`05-04`).
  final Map<String, String> validationErrors;

  /// First field key to auto-scroll into view when validation fails (`05-04`).
  final String? firstErrorField;

  /// Incremented on validation errors to pulse `UniBookErrorShake < 300ms`.
  final int errorShakeEpoch;

  /// Displays `05-05` WebP upload progress card while true.
  final bool isUploading;

  /// Latest WebP upload progress snapshot (`% tabular-nums`).
  final UploadProgressSnapshot? uploadProgress;

  /// Displays `05-06` Timeout 15s / Offline Draft Fallback view while true.
  final bool isOfflineOrTimeoutFallback;

  /// Descriptive explanation shown in `05-06` offline/timeout banner.
  final String? fallbackBannerMessage;

  /// True when the user tapped `[Chạy nền]` on `05-05`.
  final bool isRunningInBackground;

  /// Non-null once `M-LIST-03` publishes (`05-03` Success screen).
  final PublishListingResult? publishedResult;

  /// Transient action notice (`Hủy tải lên`, `Chạy nền`, `Lưu nháp`).
  final String? lastActionFeedback;

  /// Most recent saved draft from [LocalListingDraftStore] offered for resume (`RB-07`).
  final ListingWizardDraft? pendingResumeDraft;

  /// Returns an updated copy preserving omitted fields.
  ListingWizardState copyWith({
    int? step,
    ListingWizardDraft? draft,
    CoursePriceGuide? priceGuide,
    Map<String, String>? validationErrors,
    Object? firstErrorField = _unset,
    int? errorShakeEpoch,
    bool? isUploading,
    Object? uploadProgress = _unset,
    bool? isOfflineOrTimeoutFallback,
    Object? fallbackBannerMessage = _unset,
    bool? isRunningInBackground,
    Object? publishedResult = _unset,
    Object? lastActionFeedback = _unset,
    Object? pendingResumeDraft = _unset,
  }) {
    return ListingWizardState(
      step: step ?? this.step,
      draft: draft ?? this.draft,
      priceGuide: priceGuide ?? this.priceGuide,
      validationErrors: validationErrors ?? this.validationErrors,
      firstErrorField: firstErrorField == _unset
          ? this.firstErrorField
          : firstErrorField as String?,
      errorShakeEpoch: errorShakeEpoch ?? this.errorShakeEpoch,
      isUploading: isUploading ?? this.isUploading,
      uploadProgress: uploadProgress == _unset
          ? this.uploadProgress
          : uploadProgress as UploadProgressSnapshot?,
      isOfflineOrTimeoutFallback:
          isOfflineOrTimeoutFallback ?? this.isOfflineOrTimeoutFallback,
      fallbackBannerMessage: fallbackBannerMessage == _unset
          ? this.fallbackBannerMessage
          : fallbackBannerMessage as String?,
      isRunningInBackground:
          isRunningInBackground ?? this.isRunningInBackground,
      publishedResult: publishedResult == _unset
          ? this.publishedResult
          : publishedResult as PublishListingResult?,
      lastActionFeedback: lastActionFeedback == _unset
          ? this.lastActionFeedback
          : lastActionFeedback as String?,
      pendingResumeDraft: pendingResumeDraft == _unset
          ? this.pendingResumeDraft
          : pendingResumeDraft as ListingWizardDraft?,
    );
  }
}

const Object _unset = Object();

/// Controller coordinating `05-01`..`05-07` & `M-LIST-01..03`.
class ListingWizardController extends Notifier<ListingWizardState> {
  bool _uploadCancelled = false;
  Timer? _priceGuideDebounce;

  @override
  ListingWizardState build() {
    ref.onDispose(() {
      _priceGuideDebounce?.cancel();
    });
    final useMockApi = ref.read(mockEnvProvider).useMockApi;
    if (useMockApi) {
      Future<void>.microtask(() => loadPriceGuide('MT1005'));
    }
    final savedDrafts = ref.read(localListingDraftStoreProvider).loadDrafts();
    return ListingWizardState(
      pendingResumeDraft: savedDrafts.isNotEmpty ? savedDrafts.first : null,
      draft: useMockApi
          ? const ListingWizardDraft(
              draftId: 'draft-active-wizard',
              title: 'Giáo trình Giải tích 2 — NXB ĐHQG',
              priceVnd: 45000,
              photos: <PickedListingPhoto>[
                PickedListingPhoto(
                  id: 'photo-default-cover',
                  label: 'Ảnh bìa trước',
                  isCover: true,
                  sizeKb: 215,
                ),
              ],
            )
          : ListingWizardDraft(
              draftId: 'draft-${DateTime.now().millisecondsSinceEpoch}',
              courseCode: '',
              conditionNote: '',
              highlightTags: const <String>[],
            ),
    );
  }

  /// Hydrates the wizard from [ListingWizardState.pendingResumeDraft] (`RB-07`).
  void acceptPendingResumeDraft() {
    final pending = state.pendingResumeDraft;
    if (pending == null) return;
    state = ListingWizardState(
      step: 1,
      draft: pending,
      priceGuide: state.priceGuide,
      lastActionFeedback: 'Đã khôi phục bản nháp ${pending.courseCode}.',
    );
    loadPriceGuide(pending.courseCode);
  }

  /// Dismisses the pending resume draft prompt without touching form inputs.
  void dismissPendingResumeDraft() {
    state = state.copyWith(pendingResumeDraft: null);
  }

  void _autosaveDraft() {
    final d = state.draft;
    if (d.title.trim().isEmpty && d.photos.isEmpty) return;
    final saved = d.copyWith(updatedAt: DateTime.now());
    ref.read(localListingDraftStoreProvider).saveDraft(saved);
    state = state.copyWith(draft: saved);
  }

  /// Persists the active draft on unexpected exit or Back (`FLOW-06`, `RB-07`).
  void saveDraftOnExit() {
    _autosaveDraft();
  }

  /// Loads recommended student price range for [courseCode] (`M-LIST-01`).
  Future<void> loadPriceGuide(String courseCode) async {
    if (!ref.mounted) return;
    final normalized = courseCode.trim().toUpperCase();
    if (!isValidCourseCode(normalized)) return;
    final repo = ref.read(listingWizardRepositoryProvider);
    try {
      final guide = await repo.getSuggestedPriceRange(normalized);
      if (!ref.mounted) return;
      state = state.copyWith(priceGuide: guide);
    } on AppApiException {
      // Retain existing price guide when offline or backend fails transiently.
    } on Exception {
      // Retain existing price guide cleanly.
    }
  }

  /// Picks cover or highlight photo through [ListingPhotoPickerAdapter].
  Future<void> pickPhoto({required bool isCover}) async {
    final picker = ref.read(listingPhotoPickerAdapterProvider);
    final picked = await picker.pickListingPhoto(isCover: isCover);
    if (picked == null || !ref.mounted) return;
    final nextPhotos = <PickedListingPhoto>[...state.draft.photos, picked];
    final nextErrors = Map<String, String>.from(state.validationErrors)
      ..remove('photos');
    state = state.copyWith(
      draft: state.draft.copyWith(photos: nextPhotos),
      validationErrors: nextErrors,
    );
    _autosaveDraft();
  }

  /// Removes a picked photo locally.
  void removePhoto(String photoId) {
    final nextPhotos = state.draft.photos
        .where((p) => p.id != photoId)
        .toList(growable: false);
    state = state.copyWith(
      draft: state.draft.copyWith(photos: nextPhotos),
    );
    _autosaveDraft();
  }

  /// Switches transaction mode (`sell` / `swap` / `freebie`, `05-01`/`05-07`).
  void setMode(ListingExchangeMode mode) {
    final nextErrors = Map<String, String>.from(state.validationErrors)
      ..remove('priceVnd')
      ..remove('swapTargetCourse');
    state = state.copyWith(
      draft: state.draft.copyWith(
        mode: mode,
        priceVnd: mode == ListingExchangeMode.sell
            ? ((state.draft.priceVnd ?? 0) > 0
                ? state.draft.priceVnd
                : (state.priceGuide?.suggestedVnd ?? 45000))
            : 0,
      ),
      validationErrors: nextErrors,
    );
    _autosaveDraft();
  }

  /// Updates course code and refreshes `M-LIST-01` price guidance (debounced `300ms`).
  void setCourseCode(String code) {
    final normalized = code.trim().toUpperCase();
    final nextErrors = Map<String, String>.from(state.validationErrors)
      ..remove('courseCode');
    state = state.copyWith(
      draft: state.draft.copyWith(courseCode: normalized),
      validationErrors: nextErrors,
    );
    _autosaveDraft();
    _priceGuideDebounce?.cancel();
    if (!isValidCourseCode(normalized)) return;
    _priceGuideDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!ref.mounted) return;
      loadPriceGuide(normalized);
    });
  }

  /// Updates textbook title.
  void setTitle(String title) {
    final nextErrors = Map<String, String>.from(state.validationErrors)
      ..remove('title');
    state = state.copyWith(
      draft: state.draft.copyWith(title: title),
      validationErrors: nextErrors,
    );
    _autosaveDraft();
  }

  /// Parses asking price input in VND.
  void setPriceInput(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    final parsed = digits.isEmpty ? null : int.tryParse(digits);
    final nextErrors = Map<String, String>.from(state.validationErrors)
      ..remove('priceVnd');
    state = state.copyWith(
      draft: state.draft.copyWith(priceVnd: parsed),
      validationErrors: nextErrors,
    );
    _autosaveDraft();
  }

  /// Applies suggested price directly from `M-LIST-01` pill.
  void applySuggestedPrice() {
    final suggested = state.priceGuide?.suggestedVnd ?? 45000;
    final nextErrors = Map<String, String>.from(state.validationErrors)
      ..remove('priceVnd');
    state = state.copyWith(
      draft: state.draft.copyWith(priceVnd: suggested),
      validationErrors: nextErrors,
    );
    _autosaveDraft();
  }

  /// Updates swap target course/book (`05-07`).
  void setSwapTargetCourse(String value) {
    final nextErrors = Map<String, String>.from(state.validationErrors)
      ..remove('swapTargetCourse');
    state = state.copyWith(
      draft: state.draft.copyWith(swapTargetCourse: value),
      validationErrors: nextErrors,
    );
    _autosaveDraft();
  }

  /// Sets cash delta within `±15.000đ` (`-15000..15000`) (`05-07`).
  void setSwapDeltaVnd(int deltaVnd) {
    final clamped = deltaVnd.clamp(-15000, 15000);
    state = state.copyWith(
      draft: state.draft.copyWith(swapDeltaVnd: clamped),
    );
    _autosaveDraft();
  }

  /// Sets physical condition percentage (`05-02`).
  void setConditionPercent(int percent) {
    state = state.copyWith(
      draft: state.draft.copyWith(conditionPercent: percent),
    );
    _autosaveDraft();
  }

  /// Updates physical condition summary (`05-02`).
  void setConditionNote(String note) {
    state = state.copyWith(
      draft: state.draft.copyWith(conditionNote: note),
    );
    _autosaveDraft();
  }

  /// Adds a highlight page breakdown chip (`05-02`).
  void addHighlightTag(String rawTag) {
    final tag = rawTag.trim();
    if (tag.isEmpty || state.draft.highlightTags.contains(tag)) return;
    state = state.copyWith(
      draft: state.draft.copyWith(
        highlightTags: <String>[...state.draft.highlightTags, tag],
      ),
    );
  }

  /// Removes a highlight page chip (`05-02`).
  void removeHighlightTag(String tag) {
    state = state.copyWith(
      draft: state.draft.copyWith(
        highlightTags: state.draft.highlightTags
            .where((item) => item != tag)
            .toList(growable: false),
      ),
    );
  }

  /// Updates bundled gift / exam materials description (`05-02`).
  void setFreebieDescription(String value) {
    state = state.copyWith(
      draft: state.draft.copyWith(freebieDescription: value),
    );
  }

  /// Toggles a campus meetup / COD handoff spot (`05-02`).
  void toggleCampusSpot(String spotId) {
    final current = List<String>.from(state.draft.campusSpotIds);
    if (current.contains(spotId)) {
      if (current.length > 1) {
        current.remove(spotId);
      }
    } else {
      current.add(spotId);
    }
    state = state.copyWith(
      draft: state.draft.copyWith(campusSpotIds: current),
    );
  }

  /// Validates Step 1 (`05-01`/`05-07` -> `05-02`) or triggers `05-04` shake
  /// and auto-scroll focus jump to the first invalid field.
  bool validateAndAdvanceStep1() {
    final d = state.draft;
    final errors = <String, String>{};
    String? firstError;

    void mark(String key, String message) {
      errors[key] = message;
      firstError ??= key;
    }

    if (d.photos.isEmpty) {
      mark('photos', 'Vui lòng chọn ít nhất 1 ảnh bìa hoặc trang highlight.');
    }
    if (!isValidCourseCode(d.courseCode)) {
      mark(
        'courseCode',
        'Mã môn phải gồm 4–16 ký tự chữ hoặc số (VD: MT1005).',
      );
    }
    if (d.title.trim().length < 5) {
      mark('title', 'Tên giáo trình cần tối thiểu 5 ký tự để dễ tìm kiếm.');
    }
    if (d.mode == ListingExchangeMode.sell) {
      final price = d.priceVnd ?? 0;
      if (price < 5000 || price > 500000) {
        mark(
          'priceVnd',
          'Giá bán sinh viên gợi ý từ 5.000đ đến 500.000đ.',
        );
      }
    } else if (d.mode == ListingExchangeMode.swap) {
      if (d.swapTargetCourse.trim().length < 3) {
        mark(
          'swapTargetCourse',
          'Nhập tên hoặc mã môn giáo trình bạn muốn đổi.',
        );
      }
    }

    if (errors.isNotEmpty) {
      state = state.copyWith(
        validationErrors: errors,
        firstErrorField: firstError,
        errorShakeEpoch: state.errorShakeEpoch + 1,
      );
      return false;
    }

    state = state.copyWith(
      step: 2,
      validationErrors: const <String, String>{},
      firstErrorField: null,
    );
    return true;
  }

  /// Navigates back from Step 2 (`05-02`) to Step 1 (`05-01`).
  void goBackToStep1() {
    state = state.copyWith(
      step: 1,
      isOfflineOrTimeoutFallback: false,
      fallbackBannerMessage: null,
    );
  }

  String _listingPayloadFingerprint(ListingWizardDraft draft) {
    final normalized = <String>[
      draft.mode.name,
      draft.courseCode.trim().toUpperCase(),
      draft.title.trim(),
      '${draft.priceVnd ?? 0}',
      draft.swapTargetCourse.trim(),
      '${draft.swapDeltaVnd}',
      '${draft.conditionPercent}',
      draft.conditionNote.trim(),
      draft.highlightTags.join(','),
      draft.freebieDescription.trim(),
      draft.campusSpotIds.join(','),
      draft.photos.map((p) => '${p.id}:${p.isCover}').join(','),
    ].join('|');
    return normalized.hashCode.toUnsigned(32).toRadixString(16);
  }

  /// Uploads WebP photos (`M-LIST-02` `05-05`) and publishes listing (`M-LIST-03` `05-03`),
  /// preserving draft & routing to `05-06` on timeout/offline (`RB-07`).
  Future<bool> submitListing() async {
    if (state.isUploading) return false;
    _uploadCancelled = false;
    final qa = ref.read(listingWizardQaFlagsProvider);
    final repo = ref.read(listingWizardRepositoryProvider);

    final fingerprint = _listingPayloadFingerprint(state.draft);
    final existingKey = state.draft.idempotencyKey;
    final activeIdempotencyKey = (existingKey != null &&
            existingKey.endsWith('-$fingerprint'))
        ? existingKey
        : 'pub-${DateTime.now().microsecondsSinceEpoch}-$fingerprint';

    var activeDraft = state.draft;
    if (existingKey != activeIdempotencyKey) {
      activeDraft = activeDraft.copyWith(idempotencyKey: activeIdempotencyKey);
    }

    state = state.copyWith(
      draft: activeDraft,
      isUploading: true,
      isOfflineOrTimeoutFallback: false,
      fallbackBannerMessage: null,
      isRunningInBackground: false,
      uploadProgress: UploadProgressSnapshot(
        percent: 10,
        completedCount: 0,
        totalCount: state.draft.photos.isEmpty ? 1 : state.draft.photos.length,
        statusLabel: 'Đang chuẩn bị nén ảnh WebP • 10%',
        uploadedMbLabel: 'Tập tin 0.2 MB / 1.9 MB',
      ),
      lastActionFeedback: null,
    );

    try {
      Future<void> runUploadAndPublish() async {
        await for (final snap in repo.compressAndUploadPhotos(
          state.draft.photos,
          isCancelled: () => _uploadCancelled || !ref.mounted,
          simulateTimeout15s: qa.simulateUploadTimeout15s,
        )) {
          if (_uploadCancelled || !ref.mounted) return;
          state = state.copyWith(uploadProgress: snap);
        }
        if (_uploadCancelled || !ref.mounted) return;

        final result = await repo.publishListing(
          state.draft,
          idempotencyKey: activeIdempotencyKey,
        );
        if (!ref.mounted) return;
        state = state.copyWith(
          isUploading: false,
          uploadProgress: null,
          isRunningInBackground: false,
          publishedResult: result,
        );
      }

      await runUploadAndPublish().timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw const Timeout15sException(
          'Quá thời gian chờ 15 giây khi tải ảnh. Bản nháp đã được lưu tự động trên máy.',
        ),
      );
      return !_uploadCancelled && state.publishedResult != null;
    } on Timeout15sException catch (e) {
      if (!ref.mounted) return false;
      _saveFallbackDraftToStore(isOffline: true);
      state = state.copyWith(
        isUploading: false,
        uploadProgress: null,
        isOfflineOrTimeoutFallback: true,
        fallbackBannerMessage: e.message,
      );
      return false;
    } on OfflineException catch (e) {
      if (!ref.mounted) return false;
      _saveFallbackDraftToStore(isOffline: true);
      state = state.copyWith(
        isUploading: false,
        uploadProgress: null,
        isOfflineOrTimeoutFallback: true,
        fallbackBannerMessage: e.message,
      );
      return false;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      _saveFallbackDraftToStore(isOffline: true);
      state = state.copyWith(
        isUploading: false,
        uploadProgress: null,
        isOfflineOrTimeoutFallback: true,
        fallbackBannerMessage: e.message,
      );
      return false;
    }
  }

  /// Immediately aborts active WebP upload cleanly without losing form data (`RB-08`).
  void cancelUploadNow() {
    _uploadCancelled = true;
    state = state.copyWith(
      isUploading: false,
      uploadProgress: null,
      isRunningInBackground: false,
      lastActionFeedback:
          'Đã hủy tải lên và dọn bộ nhớ tạm. Dữ liệu sách vẫn được giữ nguyên.',
    );
  }

  /// Switches upload into non-blocking background status (`05-05` UX).
  void continueUploadInBackground() {
    state = state.copyWith(
      isRunningInBackground: true,
      lastActionFeedback:
          'Đang tiếp tục tải ảnh ở chế độ nền. Bạn có thể duyệt chợ trong lúc chờ.',
    );
  }

  void _saveFallbackDraftToStore({bool isOffline = false}) {
    final saved = state.draft.copyWith(
      updatedAt: DateTime.now(),
      isOfflineFallback: isOffline,
    );
    ref.read(localListingDraftStoreProvider).saveDraft(saved);
    state = state.copyWith(draft: saved);
  }

  /// Explicitly saves draft locally and emits confirmation (`05-06` -> `05-10`).
  void saveOfflineDraftNow() {
    _saveFallbackDraftToStore(isOffline: state.isOfflineOrTimeoutFallback);
    state = state.copyWith(
      isOfflineOrTimeoutFallback: false,
      lastActionFeedback: 'Đã lưu vào Bản nháp trên máy.',
    );
  }

  /// Hydrates the wizard from a saved draft in `05-10`.
  void loadExistingDraft(ListingWizardDraft draft) {
    state = ListingWizardState(
      step: 1,
      draft: draft,
    );
    loadPriceGuide(draft.courseCode);
  }

  /// Resets the wizard cleanly after publishing (`05-03`) or starting fresh.
  void resetWizard() {
    _uploadCancelled = false;
    state = build();
  }

  /// Clears transient action feedback.
  void clearFeedback() {
    state = state.copyWith(lastActionFeedback: null);
  }
}

/// Global Riverpod provider driving Cluster 6 Listing Wizard (`05-01..07`).
final listingWizardControllerProvider =
    NotifierProvider<ListingWizardController, ListingWizardState>(
  ListingWizardController.new,
);

/// UI state backing `05-10` My Listings (Drafts & Sold tabs, `M-LIST-04`).
class MyDraftsAndSoldState {
  /// Creates a [MyDraftsAndSoldState].
  const MyDraftsAndSoldState({
    this.selectedTabIndex = 0,
    this.isLoading = true,
    this.entries = const <MyListingEntry>[],
    this.errorMessage,
  });

  /// `0` = Bản nháp, `1` = Đã bán/Đổi.
  final int selectedTabIndex;

  /// Loading state for initial fetch.
  final bool isLoading;

  /// All draft + sold + reopened entries.
  final List<MyListingEntry> entries;

  /// Optional offline error message.
  final String? errorMessage;

  /// Entries filtered to the Drafts tab (`0`).
  List<MyListingEntry> get draftEntries => entries
      .where((e) => e.lifecycle == MyListingLifecycle.draft)
      .toList(growable: false);

  /// Entries filtered to the Sold / Reopened tab (`1`).
  List<MyListingEntry> get soldEntries => entries
      .where((e) => e.lifecycle != MyListingLifecycle.draft)
      .toList(growable: false);

  /// Returns an updated copy preserving omitted fields.
  MyDraftsAndSoldState copyWith({
    int? selectedTabIndex,
    bool? isLoading,
    List<MyListingEntry>? entries,
    Object? errorMessage = _unset,
  }) {
    return MyDraftsAndSoldState(
      selectedTabIndex: selectedTabIndex ?? this.selectedTabIndex,
      isLoading: isLoading ?? this.isLoading,
      entries: entries ?? this.entries,
      errorMessage:
          errorMessage == _unset ? this.errorMessage : errorMessage as String?,
    );
  }
}

/// Controller driving `05-10` Drafts & Sold management (`M-LIST-04`).
class MyDraftsAndSoldController extends Notifier<MyDraftsAndSoldState> {
  @override
  MyDraftsAndSoldState build() {
    Future<void>.microtask(load);
    return const MyDraftsAndSoldState();
  }

  /// Fetches drafts & sold listings (`M-LIST-04`).
  Future<void> load() async {
    if (!ref.mounted) return;
    state = state.copyWith(isLoading: true, errorMessage: null);
    final repo = ref.read(listingWizardRepositoryProvider);
    try {
      final fetched = await repo.fetchDraftsAndSoldListings();
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        entries: fetched,
        errorMessage: null,
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  /// Switches tab index (`0` Bản nháp, `1` Đã bán/Đổi).
  void setTabIndex(int index) {
    state = state.copyWith(selectedTabIndex: index);
  }

  /// Deletes a local draft (`RB-02` Undo `8s` supported via [restoreDraft]).
  void deleteDraft(MyListingEntry entry) {
    ref.read(localListingDraftStoreProvider).deleteDraft(entry.id);
    state = state.copyWith(
      entries: state.entries
          .where((e) => e.id != entry.id)
          .toList(growable: false),
    );
  }

  /// Restores a deleted draft when Undo `8s` is tapped (`RB-02`).
  void restoreDraft(MyListingEntry entry, int index) {
    final payload = entry.draftPayload;
    if (payload != null) {
      ref.read(localListingDraftStoreProvider).saveDraft(payload);
    }
    if (state.entries.any((e) => e.id == entry.id)) return;
    final next = List<MyListingEntry>.from(state.entries);
    if (index >= 0 && index <= next.length) {
      next.insert(index, entry);
    } else {
      next.add(entry);
    }
    state = state.copyWith(entries: next);
  }

  /// Reopens a sold listing in 1 tap (`M-LIST-04` *"Mở bán lại 1 chạm"*).
  Future<bool> reopenListing(String listingId) async {
    final repo = ref.read(listingWizardRepositoryProvider);
    try {
      final updated = await repo.reopenListing(listingId);
      if (!ref.mounted) return false;
      final next = state.entries
          .map((e) => e.id == listingId ? updated : e)
          .toList(growable: false);
      state = state.copyWith(entries: next, errorMessage: null);
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(errorMessage: e.message);
      return false;
    }
  }
}

/// Global Riverpod provider driving `05-10` Drafts & Sold tabs.
final myDraftsAndSoldControllerProvider =
    NotifierProvider<MyDraftsAndSoldController, MyDraftsAndSoldState>(
  MyDraftsAndSoldController.new,
);
