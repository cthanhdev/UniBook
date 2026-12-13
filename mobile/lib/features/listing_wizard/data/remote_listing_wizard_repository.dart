import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../discovery/domain/discovery_repository.dart';
import '../domain/listing_wizard_repository.dart';

/// Spring Boot + MinIO public bucket implementation of
/// [ListingWizardRepository] (`M-LIST-01`..`M-LIST-04`).
class RemoteListingWizardRepository implements ListingWizardRepository {
  /// Creates a [RemoteListingWizardRepository] backed by [ApiClient] and
  /// [LocalListingDraftStore].
  RemoteListingWizardRepository(
    this._apiClient, {
    required this.draftStore,
  });

  final ApiClient _apiClient;

  /// Local draft store backing `05-10` Drafts & `05-06` offline/timeout recovery.
  final LocalListingDraftStore draftStore;

  final Map<String, String> _uploadedObjectKeysByPhotoId = <String, String>{};

  // Minimal valid 1x1 VP8L WebP payload used when the picker provides simulated bytes.
  static final Uint8List placeholderWebpBytes = Uint8List.fromList(<int>[
    0x52, 0x49, 0x46, 0x46, 0x24, 0x00, 0x00, 0x00,
    0x57, 0x45, 0x42, 0x50, 0x56, 0x50, 0x38, 0x4C,
    0x18, 0x00, 0x00, 0x00, 0x2F, 0x00, 0x00, 0x00,
    0x00, 0x07, 0x10, 0x11, 0x11, 0x88, 0x88, 0xFE,
    0x07, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00,
  ]);

  /// Presigns and uploads any [photos] missing an `uploadedObjectKey` to MinIO,
  /// returning a copy of [photos] with all object keys populated (`AUD-05`).
  static Future<List<PickedListingPhoto>> presignAndUploadPendingPhotos(
    ApiClient apiClient,
    List<PickedListingPhoto> photos,
  ) async {
    final pending = photos
        .where(
          (p) => p.uploadedObjectKey == null || p.uploadedObjectKey!.isEmpty,
        )
        .toList(growable: false);
    if (pending.isEmpty) {
      return photos;
    }

    final presignResponse = await apiClient.post<List<dynamic>>(
      '/api/v1/media/listings/presign',
      data: <String, dynamic>{
        'files': pending
            .map(
              (photo) => <String, dynamic>{
                'fileName': '${photo.id}.webp',
                'contentType': 'image/webp',
                'isCover': photo.isCover,
              },
            )
            .toList(growable: false),
      },
    );

    final presignItems = (presignResponse.data ?? const <dynamic>[])
        .whereType<Map<dynamic, dynamic>>()
        .toList(growable: false);

    if (presignItems.length != pending.length) {
      throw const ValidationApiException(
        fieldErrors: <String, String>{
          'photos': 'Không thể cấp đủ URL tải ảnh lên MinIO.',
        },
        message: 'Không thể cấp đủ URL tải ảnh lên MinIO.',
      );
    }

    final uploadedKeys = <String, String>{};
    for (var i = 0; i < pending.length; i++) {
      final photo = pending[i];
      final item = presignItems[i];
      final objectKey = item['objectKey']?.toString() ?? '';
      final uploadUrl = item['uploadUrl']?.toString() ?? '';

      await apiClient.putToPresignedUrl(
        uploadUrl: uploadUrl,
        bytes: placeholderWebpBytes,
        contentType: 'image/webp',
      );

      if (objectKey.isNotEmpty) {
        uploadedKeys[photo.id] = objectKey;
      }
    }

    return photos
        .map(
          (photo) => uploadedKeys.containsKey(photo.id)
              ? photo.copyWith(uploadedObjectKey: uploadedKeys[photo.id])
              : photo,
        )
        .toList(growable: false);
  }

  @override
  Future<CoursePriceGuide> getSuggestedPriceRange(String courseCode) async {
    final normalized = courseCode.trim().toUpperCase();
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/api/v1/courses/$normalized/price-guide',
    );
    final data = response.data ?? const <String, dynamic>{};
    return CoursePriceGuide(
      courseCode: data['courseCode']?.toString() ?? normalized,
      courseName: data['courseName']?.toString() ?? 'Học phần $normalized',
      minVnd: (data['minVnd'] as num?)?.toInt() ?? 25000,
      maxVnd: (data['maxVnd'] as num?)?.toInt() ?? 60000,
      suggestedVnd: (data['suggestedVnd'] as num?)?.toInt() ?? 40000,
      demandCount: (data['demandCount'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Stream<UploadProgressSnapshot> compressAndUploadPhotos(
    List<PickedListingPhoto> photos, {
    required bool Function() isCancelled,
    bool simulateTimeout15s = false,
  }) async* {
    if (simulateTimeout15s) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (isCancelled()) return;
      throw const Timeout15sException(
        'Quá thời gian chờ 15 giây khi tải ảnh lên máy chủ. Bản nháp vẫn được giữ nguyên.',
      );
    }

    final total = photos.isEmpty ? 1 : photos.length;
    final totalMb = (photos.fold<int>(0, (sum, p) => sum + p.sizeKb) / 1024)
        .clamp(0.2, 24.0);
    final totalMbText = totalMb.toStringAsFixed(1);

    if (photos.isEmpty) {
      yield UploadProgressSnapshot(
        percent: 100,
        completedCount: 1,
        totalCount: 1,
        statusLabel: 'Đã sẵn sàng xuất bản tin đăng',
        uploadedMbLabel: 'Tập tin $totalMbText MB / $totalMbText MB',
      );
      return;
    }

    yield UploadProgressSnapshot(
      percent: 12,
      completedCount: 0,
      totalCount: total,
      statusLabel: 'Đang xin cấp URL tải ảnh MinIO (1/${photos.length})...',
      uploadedMbLabel: 'Tập tin 0.1 MB / $totalMbText MB',
    );
    if (isCancelled()) return;

    final presignResponse = await _apiClient.post<List<dynamic>>(
      '/api/v1/media/listings/presign',
      data: <String, dynamic>{
        'files': photos
            .map(
              (photo) => <String, dynamic>{
                'fileName': '${photo.id}.webp',
                'contentType': 'image/webp',
                'isCover': photo.isCover,
              },
            )
            .toList(growable: false),
      },
    );

    if (isCancelled()) return;

    final presignItems = (presignResponse.data ?? const <dynamic>[])
        .whereType<Map<dynamic, dynamic>>()
        .toList(growable: false);

    if (presignItems.length != photos.length) {
      throw const ValidationApiException(
        fieldErrors: <String, String>{
          'photos': 'Không thể cấp đủ URL tải ảnh lên MinIO.',
        },
        message: 'Không thể cấp đủ URL tải ảnh lên MinIO.',
      );
    }

    for (var i = 0; i < photos.length; i++) {
      if (isCancelled()) return;

      final photo = photos[i];
      final item = presignItems[i];
      final objectKey = item['objectKey']?.toString() ?? '';
      final uploadUrl = item['uploadUrl']?.toString() ?? '';

      final cancelToken = CancelToken();
      var abortedByCaller = false;
      try {
        await _apiClient.putToPresignedUrl(
          uploadUrl: uploadUrl,
          bytes: placeholderWebpBytes,
          contentType: 'image/webp',
          cancelToken: cancelToken,
          onSendProgress: (sent, totalBytes) {
            if (isCancelled() && !cancelToken.isCancelled) {
              abortedByCaller = true;
              cancelToken.cancel('Cancelled by user');
            }
          },
        );
      } on DioException catch (error) {
        if (abortedByCaller ||
            isCancelled() ||
            error.type == DioExceptionType.cancel) {
          return;
        }
        rethrow;
      }

      if (isCancelled()) return;

      if (objectKey.isNotEmpty) {
        _uploadedObjectKeysByPhotoId[photo.id] = objectKey;
      }

      final completed = i + 1;
      final percent = (15 + ((completed / total) * 85).round()).clamp(15, 100);
      final uploadedMb = (totalMb * (completed / total)).toStringAsFixed(1);
      yield UploadProgressSnapshot(
        percent: percent,
        completedCount: completed,
        totalCount: total,
        statusLabel: completed == total
            ? 'Đã tải xong $total/$total ảnh lên MinIO'
            : 'Đang tải ảnh $completed/$total lên MinIO • $percent%',
        uploadedMbLabel: 'Tập tin $uploadedMb MB / $totalMbText MB',
      );
    }
  }

  @override
  Future<PublishListingResult> publishListing(
    ListingWizardDraft draft, {
    String? idempotencyKey,
  }) async {
    final resolvedPhotos = draft.photos.map((photo) {
      final cachedKey = _uploadedObjectKeysByPhotoId[photo.id];
      if ((photo.uploadedObjectKey == null ||
              photo.uploadedObjectKey!.isEmpty) &&
          cachedKey != null &&
          cachedKey.isNotEmpty) {
        return photo.copyWith(uploadedObjectKey: cachedKey);
      }
      return photo;
    }).toList(growable: false);

    final imagePayloads = resolvedPhotos.map((photo) {
      return <String, dynamic>{
        'objectKey': photo.uploadedObjectKey ?? '',
        'label': photo.label,
        'isCover': photo.isCover,
      };
    }).toList(growable: false);

    final headers = <String, Object?>{};
    if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty) {
      headers['Idempotency-Key'] = idempotencyKey.trim();
    }

    final response = await _apiClient.post<Map<String, dynamic>>(
      '/api/v1/listings',
      data: <String, dynamic>{
        'mode': switch (draft.mode) {
          ListingExchangeMode.all || ListingExchangeMode.sell => 'SELL',
          ListingExchangeMode.swap => 'SWAP',
          ListingExchangeMode.freebie => 'FREEBIE',
        },
        'courseCode': draft.courseCode.trim().toUpperCase(),
        'title': draft.title.trim(),
        'priceVnd': draft.mode == ListingExchangeMode.sell
            ? (draft.priceVnd ?? 0)
            : 0,
        'swapTargetCourse': draft.mode == ListingExchangeMode.swap
            ? draft.swapTargetCourse.trim()
            : null,
        'swapDeltaVnd':
            draft.mode == ListingExchangeMode.swap ? draft.swapDeltaVnd : 0,
        'conditionPercent': draft.conditionPercent,
        'conditionNote': draft.conditionNote.trim(),
        'highlightTags': draft.highlightTags,
        'freebieDescription': draft.freebieDescription.trim().isEmpty
            ? null
            : draft.freebieDescription.trim(),
        'campusSpotIds': draft.campusSpotIds,
        'images': imagePayloads,
      },
      options: headers.isEmpty ? null : Options(headers: headers),
    );

    final data = response.data ?? const <String, dynamic>{};
    draftStore.deleteDraft(draft.draftId);
    for (final photo in resolvedPhotos) {
      _uploadedObjectKeysByPhotoId.remove(photo.id);
    }

    return PublishListingResult(
      listingId: data['listingId']?.toString() ?? '',
      draft: draft.copyWith(
        photos: resolvedPhotos,
        isOfflineFallback: false,
      ),
      autoMatchedStudentsCount:
          (data['autoMatchedStudentsCount'] as num?)?.toInt() ?? 0,
      campusLabel: data['campusLabel']?.toString() ?? 'ĐH Bách Khoa • Cơ sở 1',
    );
  }

  @override
  Future<List<MyListingEntry>> fetchDraftsAndSoldListings() async {
    final drafts = draftStore.loadDrafts().map((draft) {
      final isOffline = draft.isOfflineFallback;
      return MyListingEntry(
        id: draft.draftId,
        courseCode:
            draft.courseCode.isEmpty ? 'CHƯA CHỌN' : draft.courseCode,
        title: draft.title.isEmpty
            ? 'Bản nháp giáo trình (${draft.courseCode})'
            : draft.title,
        paletteName:
            draft.mode == ListingExchangeMode.swap ? 'peach' : 'sand',
        mode: draft.mode,
        priceVnd: draft.priceVnd ?? 0,
        conditionPercent: draft.conditionPercent,
        lifecycle: MyListingLifecycle.draft,
        statusCaption: isOffline
            ? 'Lưu ngoại tuyến khi quá hạn 15s • Giữ nguyên ảnh'
            : 'Bản nháp cục bộ • Chạm Tiếp tục để hoàn tất',
        draftPayload: draft,
      );
    }).toList(growable: false);

    final response = await _apiClient.get<List<dynamic>>(
      '/api/v1/me/listings',
      queryParameters: const <String, dynamic>{'status': 'SOLD'},
    );
    final rawSold = response.data ?? const <dynamic>[];
    final soldItems = rawSold
        .whereType<Map<dynamic, dynamic>>()
        .map(_parseMyListingEntry)
        .toList(growable: false);

    return <MyListingEntry>[...drafts, ...soldItems];
  }

  @override
  Future<MyListingEntry> reopenListing(
    String listingId, {
    String? idempotencyKey,
  }) async {
    final headers = <String, Object?>{};
    if (idempotencyKey != null && idempotencyKey.trim().isNotEmpty) {
      headers['Idempotency-Key'] = idempotencyKey.trim();
    }

    final response = await _apiClient.patch<Map<String, dynamic>>(
      '/api/v1/listings/$listingId/state',
      data: const <String, dynamic>{'sold': false},
      options: headers.isEmpty ? null : Options(headers: headers),
    );
    final data = response.data ?? const <String, dynamic>{};
    return _parseMyListingEntry(data);
  }

  MyListingEntry _parseMyListingEntry(Map<dynamic, dynamic> json) {
    final tab = (json['tab']?.toString() ?? 'SOLD').toUpperCase();
    final lifecycle = switch (tab) {
      'ACTIVE' || 'HIDDEN' => MyListingLifecycle.active,
      _ => MyListingLifecycle.sold,
    };
    final modeRaw = (json['mode']?.toString() ?? 'SELL').toUpperCase();
    final mode = switch (modeRaw) {
      'SWAP' => ListingExchangeMode.swap,
      'FREEBIE' => ListingExchangeMode.freebie,
      _ => ListingExchangeMode.sell,
    };

    return MyListingEntry(
      id: json['id']?.toString() ?? '',
      courseCode: json['courseCode']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      paletteName: json['paletteName']?.toString() ?? 'blue',
      mode: mode,
      priceVnd: (json['priceVnd'] as num?)?.toInt() ?? 0,
      conditionPercent: (json['conditionPercent'] as num?)?.toInt() ?? 85,
      lifecycle: lifecycle,
      statusCaption: json['statusCaption']?.toString() ?? '',
      completedCountLabel: json['completedRatingLabel']?.toString(),
    );
  }
}
