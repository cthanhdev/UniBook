import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unibook_mobile/core/network/network.dart';
import 'package:unibook_mobile/features/auth/data/mock_auth_repository.dart';
import 'package:unibook_mobile/features/auth/data/remote_auth_repository.dart';
import 'package:unibook_mobile/features/auth/domain/auth_repository.dart';
import 'package:unibook_mobile/features/book_detail/data/mock_book_detail_repository.dart';
import 'package:unibook_mobile/features/book_detail/data/remote_book_detail_repository.dart';
import 'package:unibook_mobile/features/book_detail/domain/book_detail_repository.dart';
import 'package:unibook_mobile/features/book_detail/presentation/book_detail_providers.dart';
import 'package:unibook_mobile/features/discovery/data/mock_discovery_repository.dart';
import 'package:unibook_mobile/features/discovery/data/remote_discovery_repository.dart';
import 'package:unibook_mobile/features/discovery/domain/discovery_repository.dart';
import 'package:unibook_mobile/features/handover/data/mock_handover_repository.dart';
import 'package:unibook_mobile/features/handover/presentation/handover_providers.dart';
import 'package:unibook_mobile/features/listing_wizard/data/mock_listing_wizard_repository.dart';
import 'package:unibook_mobile/features/listing_wizard/data/remote_listing_wizard_repository.dart';
import 'package:unibook_mobile/features/listing_wizard/domain/listing_wizard_repository.dart';
import 'package:unibook_mobile/features/listing_wizard/presentation/listing_wizard_providers.dart';
import 'package:unibook_mobile/features/profile_storefront/data/mock_profile_storefront_repository.dart';
import 'package:unibook_mobile/features/profile_storefront/data/remote_profile_storefront_repository.dart';
import 'package:unibook_mobile/features/profile_storefront/domain/profile_storefront_repository.dart';
import 'package:unibook_mobile/features/profile_storefront/presentation/profile_storefront_providers.dart';
import 'package:unibook_mobile/features/safe_chat/data/mock_safe_chat_repository.dart';
import 'package:unibook_mobile/features/safe_chat/presentation/safe_chat_providers.dart';
import 'package:unibook_mobile/features/safety/data/mock_safety_repository.dart';
import 'package:unibook_mobile/features/safety/presentation/safety_providers.dart';
import 'package:unibook_mobile/features/settings_notifications/data/mock_settings_notifications_repository.dart';
import 'package:unibook_mobile/features/settings_notifications/presentation/settings_notifications_providers.dart';

typedef _AdapterHandler = Future<ResponseBody> Function(
  RequestOptions options,
  Stream<Uint8List>? requestStream,
);

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this._handler);

  final _AdapterHandler _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _handler(options, requestStream);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object? body, int statusCode) {
  return ResponseBody.fromString(
    body == null ? '' : jsonEncode(body),
    statusCode,
    headers: const <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

void main() {
  group('Phase 9 Remote Repositories DTO Parsing & Hybrid Switches', () {
    test('RemoteBookDetailRepository parses detail, alternatives, favorites, and cache',
        () async {
      const uuid1 = '11111111-1111-1111-1111-111111111111';
      const uuid2 = '22222222-2222-2222-2222-222222222222';
      final favoritesStore = InMemoryFavoritesStore(<String>{});

      final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        if (options.method == 'GET' &&
            options.path == '/api/v1/listings/$uuid1') {
          return _jsonResponse(<String, Object?>{
            'id': uuid1,
            'courseCode': 'CO2003',
            'title': 'Cấu trúc dữ liệu & Giải thuật',
            'coverShortTitle': 'Data Structures',
            'coverSubtitle': 'ĐH Bách Khoa',
            'publisherTag': 'CSE',
            'paletteName': 'blue',
            'postedAgoLabel': 'Đăng 2 giờ trước',
            'mode': 'SELL',
            'priceVnd': 45000,
            'originalPriceVnd': 95000,
            'conditionPercent': 92,
            'conditionDescription': 'Bìa đẹp, ít highlight',
            'highlightPages': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'pg-1',
                'pageNumberLabel': 'Tr. Bìa',
                'chapterLabel': 'Trang bìa',
                'chipSummary': 'Ảnh bìa trước',
                'sectionTitle': 'Mặt trước sách',
                'excerptText': 'NXB ĐHQG TP.HCM',
                'highlightNotePeach': '',
                'highlightFormulaSand': '',
                'formulaAsideNote': '',
                'marginHandwrittenNote': '',
                'cameraCaptureSummary': 'Ánh sáng tự nhiên',
                'publicUrl': 'http://localhost:9000/unibook/listings/u1/cover.webp',
                'footerCredit': '© ĐHQG',
                'isCover': true,
              },
            ],
            'freebieDescription': 'Tặng bộ đề cương',
            'seller': <String, Object?>{
              'sellerId': 'seller-1',
              'displayName': 'Hoàng Nam',
              'initials': 'HN',
              'campusCohortBadge': 'ĐH Bách Khoa K21',
              'isVerified': true,
              'rating': 4.9,
              'ratingCount': 18,
              'responseRateLabel': 'Phản hồi ~8 phút',
              'handoffSpots': <String>['Thư viện CS1'],
              'useWarmAvatar': false,
            },
            'status': 'AVAILABLE',
            'isFavorite': true,
            'favoriteCount': 7,
          }, 200);
        }

        if (options.method == 'GET' &&
            options.path == '/api/v1/listings/alternatives') {
          expect(options.queryParameters['courseCode'], 'CO2003');
          expect(options.queryParameters.containsKey('excludeListingId'), isFalse);
          return _jsonResponse(<Map<String, Object?>>[
            <String, Object?>{
              'id': uuid2,
              'courseCode': 'CO2003',
              'title': 'DSA Bản in mới',
              'coverShortTitle': 'DSA',
              'coverSubtitle': 'K22',
              'publisherTag': 'BK',
              'paletteName': 'mint',
              'conditionPercent': 95,
              'highlightTag': 'Chưa viết',
              'freebieTag': 'Tặng slide',
              'mode': 'SWAP',
              'priceVnd': 0,
              'exchangeLabel': 'Đổi lấy MT2013',
              'sellerName': 'Minh Anh',
              'sellerRating': 5.0,
              'campusLocation': 'Cơ sở 1',
            },
          ], 200);
        }

        if (options.method == 'DELETE' &&
            options.path == '/api/v1/favorites/$uuid1') {
          return _jsonResponse(<String, Object?>{
            'listingId': uuid1,
            'isFavorite': false,
            'favoriteCount': 6,
          }, 200);
        }

        if (options.method == 'GET' && options.path == '/api/v1/me/favorites') {
          return _jsonResponse(<Map<String, Object?>>[
            <String, Object?>{
              'id': uuid2,
              'courseCode': 'CO2003',
              'title': 'DSA Bản in mới',
              'coverShortTitle': 'DSA',
              'coverSubtitle': 'K22',
              'paletteName': 'mint',
              'mode': 'FREEBIE',
              'priceVnd': 0,
              'conditionPercent': 95,
              'highlightTag': 'Chưa viết',
              'sellerName': 'Minh Anh',
              'sellerInitials': 'MA',
              'sellerRating': 5.0,
              'status': 'SOLD',
              'savedAtLabel': 'Hôm qua',
            },
          ], 200);
        }

        return _jsonResponse(<String, Object?>{'message': 'Not mocked'}, 404);
      });

      final repo = RemoteBookDetailRepository(
        ApiClient(
          tokenStorage: InMemoryTokenStorage(initialAccessToken: 'jwt'),
          dio: mainDio,
          refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
        ),
        favoritesStore: favoritesStore,
      );

      final detail = await repo.fetchBookDetail(uuid1);
      expect(detail.id, uuid1);
      expect(detail.status, BookListingStatus.available);
      expect(detail.highlightPages.single.isCover, isTrue);
      expect(
        detail.highlightPages.single.imageUrl,
        'http://localhost:9000/unibook/listings/u1/cover.webp',
      );
      expect(detail.seller?.displayName, 'Hoàng Nam');
      expect(favoritesStore.contains(uuid1), isTrue);
      expect(repo.loadCachedBookDetail(uuid1)?.title, detail.title);

      final alts = await repo.fetchCourseAlternatives(
        courseCode: 'co2003',
        excludeListingId: 'not-a-uuid',
      );
      expect(alts.single.mode, ListingExchangeMode.swap);
      expect(alts.single.exchangeLabel, 'Đổi lấy MT2013');

      final newCount = await repo.toggleFavorite(
        listingId: uuid1,
        targetFavorite: false,
      );
      expect(newCount, 6);
      expect(favoritesStore.contains(uuid1), isFalse);
      expect(repo.loadCachedBookDetail(uuid1)?.isFavorite, isFalse);

      final favs = await repo.fetchFavorites();
      expect(favs.single.status, BookListingStatus.sold);
      expect(favs.single.mode, ListingExchangeMode.freebie);
      expect(favoritesStore.contains(uuid2), isTrue);
    });

    test('RemoteListingWizardRepository handles price guide, MinIO upload, publish, drafts, and reopen',
        () async {
      final draftStore = InMemoryListingDraftStore();
      var presignCalled = false;
      var putAuthPresent = false;
      var publishedBody = <String, dynamic>{};

      final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        if (options.method == 'GET' &&
            options.path == '/api/v1/courses/MT1005/price-guide') {
          return _jsonResponse(<String, Object?>{
            'courseCode': 'MT1005',
            'courseName': 'Giải tích 2',
            'minVnd': 25000,
            'maxVnd': 60000,
            'suggestedVnd': 40000,
            'demandCount': 19,
          }, 200);
        }

        if (options.method == 'POST' &&
            options.path == '/api/v1/media/listings/presign') {
          presignCalled = true;
          return _jsonResponse(<Map<String, Object?>>[
            <String, Object?>{
              'objectKey': 'listings/2026-12/cover-1.webp',
              'uploadUrl': 'http://10.0.2.2:9000/unibook-public/cover-1.webp',
              'publicUrl': 'http://10.0.2.2:9000/unibook-public/cover-1.webp',
              'expiresInSeconds': 300,
            },
          ], 200);
        }

        if (options.method == 'POST' && options.path == '/api/v1/listings') {
          publishedBody = options.data as Map<String, dynamic>;
          return _jsonResponse(<String, Object?>{
            'listingId': 'listing-uuid-123',
            'autoMatchedStudentsCount': 12,
            'campusLabel': 'HCMUT • Cơ sở 1',
          }, 201);
        }

        if (options.method == 'GET' && options.path == '/api/v1/me/listings') {
          expect(options.queryParameters['status'], 'SOLD');
          return _jsonResponse(<Map<String, Object?>>[
            <String, Object?>{
              'id': 'sold-1',
              'courseCode': 'CO2003',
              'title': 'DSA cũ',
              'paletteName': 'mint',
              'mode': 'SELL',
              'priceVnd': 40000,
              'conditionPercent': 88,
              'tab': 'SOLD',
              'statusCaption': 'Đã hoàn tất giao dịch',
              'completedRatingLabel': '5.0 ★',
            },
          ], 200);
        }

        if (options.method == 'PATCH' &&
            options.path == '/api/v1/listings/sold-1/state') {
          expect(options.data, <String, dynamic>{'sold': false});
          return _jsonResponse(<String, Object?>{
            'id': 'sold-1',
            'courseCode': 'CO2003',
            'title': 'DSA cũ',
            'paletteName': 'mint',
            'mode': 'SELL',
            'priceVnd': 40000,
            'conditionPercent': 88,
            'tab': 'ACTIVE',
            'statusCaption': 'Đã mở bán lại',
          }, 200);
        }

        return _jsonResponse(<String, Object?>{}, 404);
      });

      final uploadDio = Dio();
      uploadDio.httpClientAdapter = _FakeHttpClientAdapter((options, stream) async {
        putAuthPresent = options.headers.containsKey('Authorization');
        if (stream != null) {
          await stream.drain<void>();
        }
        return ResponseBody.fromString('', 200);
      });

      final repo = RemoteListingWizardRepository(
        ApiClient(
          tokenStorage: InMemoryTokenStorage(initialAccessToken: 'jwt'),
          dio: mainDio,
          refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
          uploadDio: uploadDio,
        ),
        draftStore: draftStore,
      );

      final guide = await repo.getSuggestedPriceRange('mt1005');
      expect(guide.suggestedVnd, 40000);
      expect(guide.demandCount, 19);

      const photo = PickedListingPhoto(
        id: 'photo-cover-1',
        label: 'Ảnh bìa trước',
        isCover: true,
        sizeKb: 220,
      );
      final snapshots = await repo
          .compressAndUploadPhotos(
            const <PickedListingPhoto>[photo],
            isCancelled: () => false,
          )
          .toList();
      expect(presignCalled, isTrue);
      expect(putAuthPresent, isFalse);
      expect(snapshots.last.percent, 100);

      final existingDraftId = draftStore.loadDrafts().first.draftId;
      final publishResult = await repo.publishListing(
        ListingWizardDraft(
          draftId: existingDraftId,
          mode: ListingExchangeMode.sell,
          courseCode: 'MT1005',
          title: 'Giải tích 2 chuẩn Bách Khoa',
          priceVnd: 45000,
          photos: const <PickedListingPhoto>[photo],
        ),
        idempotencyKey: 'idem-pub-1',
      );
      expect(publishResult.listingId, 'listing-uuid-123');
      expect(publishResult.autoMatchedStudentsCount, 12);
      final uploadedImages = publishedBody['images'] as List<dynamic>;
      expect(
        (uploadedImages.first as Map<String, dynamic>)['objectKey'],
        'listings/2026-12/cover-1.webp',
      );

      final merged = await repo.fetchDraftsAndSoldListings();
      expect(merged.any((e) => e.lifecycle == MyListingLifecycle.draft), isTrue);
      expect(merged.any((e) => e.lifecycle == MyListingLifecycle.sold), isTrue);

      final reopened = await repo.reopenListing('sold-1');
      expect(reopened.lifecycle, MyListingLifecycle.active);

      await expectLater(
        repo
            .compressAndUploadPhotos(
              const <PickedListingPhoto>[photo],
              isCancelled: () => false,
              simulateTimeout15s: true,
            )
            .toList(),
        throwsA(isA<Timeout15sException>()),
      );
    });

    test('RemoteProfileStorefrontRepository parses profile, storefront lifecycle, and reviews',
        () async {
      final draftStore = InMemoryListingDraftStore();
      final profileCache = InMemoryLocalProfileCache();

      final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        if (options.method == 'GET' && options.path == '/api/v1/me/profile') {
          return _jsonResponse(<String, Object?>{
            'userId': 'u-1',
            'displayName': 'Nguyễn Minh Anh',
            'initials': 'MA',
            'universityBadge': 'Đã xác minh SV • HCMUT (K22)',
            'isVerified': true,
            'ratingAvg': 4.9,
            'reviewCount': 8,
            'semesterLabel': 'Kỳ 2',
            'activeCount': 2,
            'soldCount': 1,
            'favoriteCount': 3,
            'featuredListingTitle': 'Giải tích 2',
            'featuredCourseCode': 'MT1005',
            'featuredPriceLabel': '45.000đ',
            'featuredConditionPercent': 90,
          }, 200);
        }

        if (options.method == 'GET' && options.path == '/api/v1/me/listings') {
          return _jsonResponse(<Map<String, Object?>>[
            <String, Object?>{
              'id': 'lst-1',
              'courseCode': 'CO2003',
              'title': 'DSA',
              'paletteName': 'blue',
              'mode': 'SELL',
              'priceVnd': 50000,
              'conditionPercent': 92,
              'tab': 'ACTIVE',
              'viewsCount': 15,
              'likesCount': 3,
              'isHidden': false,
              'hasActiveDeal': false,
              'daysRemainingInTrash': 30,
              'statusCaption': 'Đang hiển thị',
              'photos': <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'ph-1',
                  'label': 'Bìa trước',
                  'objectKey': 'listings/2026-12/a.webp',
                  'isCover': true,
                },
              ],
              'highlightTags': <String>['Chương 1'],
            },
          ], 200);
        }

        if (options.method == 'PATCH' &&
            options.path == '/api/v1/listings/lst-1/state') {
          return _jsonResponse(<String, Object?>{
            'id': 'lst-1',
            'courseCode': 'CO2003',
            'title': 'DSA',
            'paletteName': 'blue',
            'mode': 'SELL',
            'priceVnd': 50000,
            'conditionPercent': 92,
            'tab': (options.data as Map<String, dynamic>)['sold'] == true
                ? 'SOLD'
                : 'ACTIVE',
            'isHidden': (options.data as Map<String, dynamic>)['hidden'] ?? false,
            'statusCaption': 'Updated',
            'photos': const <Object?>[],
            'highlightTags': const <String>[],
          }, 200);
        }

        if (options.method == 'DELETE' &&
            options.path == '/api/v1/listings/lst-deal') {
          return _jsonResponse(
            <String, Object?>{'message': 'Đang có giao dịch'},
            409,
          );
        }

        if (options.method == 'POST' &&
            options.path == '/api/v1/listings/lst-1/restore') {
          return _jsonResponse(<String, Object?>{
            'id': 'lst-1',
            'courseCode': 'CO2003',
            'title': 'DSA',
            'paletteName': 'blue',
            'mode': 'SELL',
            'priceVnd': 50000,
            'conditionPercent': 92,
            'tab': 'ACTIVE',
            'statusCaption': 'Restored',
            'photos': const <Object?>[],
            'highlightTags': const <String>[],
          }, 200);
        }

        if (options.method == 'DELETE' &&
            options.path == '/api/v1/listings/lst-1/permanent') {
          expect(options.data, <String, dynamic>{
            'confirmCourseCode': 'CO2003',
          });
          return _jsonResponse(null, 204);
        }

        if (options.method == 'GET' &&
            options.path == '/api/v1/users/u-2/public-profile') {
          return _jsonResponse(<String, Object?>{
            'sellerId': 'u-2',
            'displayName': 'Quốc Huy',
            'initials': 'QH',
            'campusCohortBadge': 'K21',
            'isVerified': true,
            'ratingAvg': 4.8,
            'reviewCount': 5,
            'completedDealsCount': 7,
            'updatedAgoLabel': '1 giờ trước',
            'activeListings': const <Object?>[],
            'recentReviews': const <Object?>[],
          }, 200);
        }

        if (options.method == 'GET' &&
            options.path == '/api/v1/users/u-2/reviews') {
          return _jsonResponse(<String, Object?>{
            'sellerId': 'u-2',
            'ratingAvg': 4.8,
            'totalCount': 5,
            'fiveStarCount': 4,
            'fourStarCount': 1,
            'sellerRoleCount': 3,
            'buyerRoleCount': 2,
            'swapCount': 1,
            'items': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'rev-1',
                'reviewerName': 'Minh Anh',
                'reviewerInitials': 'MA',
                'reviewerCohortBadge': 'K22',
                'rating': 5.0,
                'timeAgoLabel': '2 ngày trước',
                'courseCode': 'CO2003',
                'handoffBadgeLabel': 'Thư viện CS1',
                'isSwap': false,
                'isSellerRole': true,
                'comment': 'Sách rất mới.',
              },
            ],
          }, 200);
        }

        return _jsonResponse(<String, Object?>{}, 404);
      });

      final repo = RemoteProfileStorefrontRepository(
        ApiClient(
          tokenStorage: InMemoryTokenStorage(initialAccessToken: 'jwt'),
          dio: mainDio,
          refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
        ),
        draftStore: draftStore,
        profileCache: profileCache,
      );

      final summary = await repo.fetchMyProfile();
      expect(summary.displayName, 'Nguyễn Minh Anh');
      expect(repo.loadCachedProfile()?.activeCount, 2);

      final storefront = await repo.fetchStorefrontListings();
      expect(storefront.any((e) => e.id == 'lst-1'), isTrue);
      expect(storefront.any((e) => e.tab == StorefrontTab.draft), isTrue);

      final hidden = await repo.setListingHidden(listingId: 'lst-1', hidden: true);
      expect(hidden.isHidden, isTrue);

      final sold = await repo.markListingSold(listingId: 'lst-1', sold: true);
      expect(sold.tab, StorefrontTab.sold);

      await expectLater(
        repo.softDeleteListing('lst-deal'),
        throwsA(isA<Conflict409Exception>()),
      );

      final restored = await repo.restoreFromTrash('lst-1');
      expect(restored.tab, StorefrontTab.active);

      await repo.permanentlyDeleteListing(
        listingId: 'lst-1',
        confirmCourseCode: 'co2003',
      );

      final sellerProfile = await repo.fetchPublicSellerProfile('u-2');
      expect(sellerProfile.displayName, 'Quốc Huy');

      final reviews = await repo.fetchStudentReviews('u-2');
      expect(reviews.items.single.comment, 'Sách rất mới.');
      expect(reviews.fiveStarCount, 4);
    });

    test('Hybrid switch swaps Phase 9 repos to Remote while keeping 4 non-LAB repos Mock',
        () {
      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(mockEnvProvider).useMockApi, isTrue);
      expect(container.read(bookDetailRepositoryProvider), isA<MockBookDetailRepository>());
      expect(container.read(listingWizardRepositoryProvider), isA<MockListingWizardRepository>());
      expect(
        container.read(profileStorefrontRepositoryProvider),
        isA<MockProfileStorefrontRepository>(),
      );

      container.read(mockEnvProvider.notifier).setUseMockApi(false);

      expect(container.read(bookDetailRepositoryProvider), isA<RemoteBookDetailRepository>());
      expect(
        container.read(listingWizardRepositoryProvider),
        isA<RemoteListingWizardRepository>(),
      );
      expect(
        container.read(profileStorefrontRepositoryProvider),
        isA<RemoteProfileStorefrontRepository>(),
      );

      // 4 out-of-LAB-scope repositories remain Mock safely without crashing.
      expect(container.read(safeChatRepositoryProvider), isA<MockSafeChatRepository>());
      expect(container.read(handoverRepositoryProvider), isA<MockHandoverRepository>());
      expect(container.read(safetyRepositoryProvider), isA<MockSafetyRepository>());
      expect(
        container.read(settingsNotificationsRepositoryProvider),
        isA<MockSettingsNotificationsRepository>(),
      );
    });

    test('RemoteDiscoveryRepository sends q and courseCode query parameters to search and count',
        () async {
      final recordedParams = <String, Map<String, dynamic>>{};
      final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        recordedParams[options.path] = Map<String, dynamic>.from(options.queryParameters);
        if (options.path == '/api/v1/listings/search/count') {
          return _jsonResponse(<String, Object?>{'count': 3}, 200);
        }
        if (options.path == '/api/v1/listings/search') {
          return _jsonResponse(<String, Object?>{
            'items': <Map<String, Object?>>[
              <String, Object?>{
                'id': 'lst-cov-1',
                'courseCode': 'CO2003',
                'title': 'DSA',
                'coverShortTitle': 'DSA',
                'coverSubtitle': 'HCMUT',
                'paletteName': 'blue',
                'mode': 'SELL',
                'priceVnd': 45000,
                'conditionPercent': 90,
                'highlightLabel': 'Ít đánh dấu (1 mục)',
                'coverImageUrl':
                    'http://localhost:9000/unibook/listings/u1/cover.webp',
                'sellerName': 'Nam',
                'sellerInitials': 'NA',
                'sellerRating': 5.0,
                'campusId': 'cs1',
              },
            ],
            'totalCampusBooks': 3,
            'nextSemesterMatchCount': 1,
            'isNewCampusEmpty': false,
            'hasPartialBannerError': false,
          }, 200);
        }
        return _jsonResponse(const <Object?>[], 200);
      });

      final repo = RemoteDiscoveryRepository(
        ApiClient(
          tokenStorage: InMemoryTokenStorage(),
          dio: mainDio,
          refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
        ),
        cache: InMemoryLocalDiscoveryCache(),
      );

      const filter = DiscoveryFilter(
        query: 'Cấu trúc dữ liệu',
        courseCodeFilter: 'CO2003',
        campusId: 'cs1',
        mode: ListingExchangeMode.sell,
        minCondition85: true,
      );

      final count = await repo.previewFilterCount(filter);
      expect(count, 3);
      final feedResult = await repo.fetchExploreFeed(
        filter: filter,
        nextSemesterCourseCodes: const <String>['CO2003'],
      );
      expect(
        feedResult.items.single.coverImageUrl,
        'http://localhost:9000/unibook/listings/u1/cover.webp',
      );

      for (final path in <String>[
        '/api/v1/listings/search/count',
        '/api/v1/listings/search',
      ]) {
        final params = recordedParams[path]!;
        expect(params['q'], 'Cấu trúc dữ liệu');
        expect(params['courseCode'], 'CO2003');
        expect(params.containsKey('query'), isFalse);
        expect(params.containsKey('courseCodeFilter'), isFalse);
        expect(params.containsKey('nextSemesterCourseCodes'), isFalse);
      }
    });

    test('RemoteAuthRepository requests REAUTH OTP mode and reauthenticates in place',
        () async {
      String? requestedMode;
      Map<String, dynamic>? reauthPayload;
      final tokenStorage = InMemoryTokenStorage();
      final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        if (options.method == 'POST' && options.path == '/api/v1/auth/otp/request') {
          requestedMode = (options.data as Map<String, dynamic>)['mode']?.toString();
          return _jsonResponse(<String, Object?>{
            'otpSessionId': '11111111-1111-1111-1111-111111111111',
            'email': 'sv@hcmut.edu.vn',
            'expiresInSeconds': 300,
            'resendCooldownSeconds': 119,
            'attemptsRemaining': 5,
          }, 200);
        }
        if (options.method == 'POST' && options.path == '/api/v1/auth/reauth') {
          reauthPayload = Map<String, dynamic>.from(options.data as Map);
          return _jsonResponse(<String, Object?>{
            'accessToken': 'new-access',
            'refreshToken': 'new-refresh',
          }, 200);
        }
        return _jsonResponse(<String, Object?>{}, 404);
      });

      final repo = RemoteAuthRepository(
        ApiClient(
          tokenStorage: tokenStorage,
          dio: mainDio,
          refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
        ),
        draftStorage: InMemoryLocalDraftStorage(),
      );

      final challenge = await repo.requestOtp(
        mode: AuthFormMode.reauth,
        universityId: 'hcmut',
        email: 'sv@hcmut.edu.vn',
        mssv: '2210482',
        idempotencyKey: 'reauth-1',
      );
      expect(requestedMode, 'REAUTH');

      await repo.reauthenticateInPlace(
        otpSessionId: challenge.otpSessionId,
        otpCode: '123456',
      );
      expect(reauthPayload?['otpSessionId'], '11111111-1111-1111-1111-111111111111');
      expect(reauthPayload?['otpCode'], '123456');
      expect(await tokenStorage.readAccessToken(), 'new-access');
    });

    test('AUD-05 (FE): updateStorefrontListing presigns/uploads new photos and sends images',
        () async {
      List<dynamic>? presignRequestedFiles;
      Map<String, dynamic>? patchPayload;
      var uploadPutCount = 0;

      final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        if (options.method == 'POST' &&
            options.path == '/api/v1/media/listings/presign') {
          presignRequestedFiles =
              (options.data as Map<String, dynamic>)['files'] as List<dynamic>?;
          return _jsonResponse(<Map<String, Object?>>[
            <String, Object?>{
              'objectKey': 'listings/u-1/2026-12/new-photo.webp',
              'uploadUrl': 'http://minio:9000/unibook/new-photo.webp',
              'publicUrl': 'http://localhost:9000/unibook/listings/u-1/2026-12/new-photo.webp',
            },
          ], 200);
        }
        if (options.method == 'PATCH' &&
            options.path == '/api/v1/listings/lst-edit-1') {
          patchPayload = Map<String, dynamic>.from(options.data as Map);
          return _jsonResponse(<String, Object?>{
            'id': 'lst-edit-1',
            'courseCode': 'CO2003',
            'title': 'DSA',
            'paletteName': 'blue',
            'mode': 'SELL',
            'priceVnd': 60000,
            'conditionPercent': 90,
          }, 200);
        }
        if (options.method == 'GET' && options.path == '/api/v1/me/listings') {
          return _jsonResponse(<Map<String, Object?>>[
            <String, Object?>{
              'id': 'lst-edit-1',
              'courseCode': 'CO2003',
              'title': 'DSA',
              'paletteName': 'blue',
              'mode': 'SELL',
              'priceVnd': 60000,
              'conditionPercent': 90,
              'tab': 'ACTIVE',
              'photos': <Map<String, Object?>>[
                <String, Object?>{
                  'id': 'ph-old',
                  'label': 'Bìa trước',
                  'objectKey': 'listings/u-1/2026-12/old-cover.webp',
                  'isCover': true,
                },
                <String, Object?>{
                  'id': 'ph-new',
                  'label': 'Trang highlight mới',
                  'objectKey': 'listings/u-1/2026-12/new-photo.webp',
                  'isCover': false,
                },
              ],
              'highlightTags': <String>['Chương 2'],
            },
          ], 200);
        }
        return _jsonResponse(<String, Object?>{}, 404);
      });

      final uploadDio = Dio();
      uploadDio.httpClientAdapter = _FakeHttpClientAdapter((options, stream) async {
        uploadPutCount += 1;
        if (stream != null) {
          await stream.drain<void>();
        }
        return ResponseBody.fromString('', 200);
      });

      final repo = RemoteProfileStorefrontRepository(
        ApiClient(
          tokenStorage: InMemoryTokenStorage(initialAccessToken: 'jwt-ok'),
          dio: mainDio,
          refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
          uploadDio: uploadDio,
        ),
        draftStore: InMemoryListingDraftStore(),
      );

      final updated = await repo.updateStorefrontListing(
        listingId: 'lst-edit-1',
        priceVnd: 60000,
        photos: const <PickedListingPhoto>[
          PickedListingPhoto(
            id: 'ph-old',
            label: 'Bìa trước',
            isCover: true,
            sizeKb: 200,
            uploadedObjectKey: 'listings/u-1/2026-12/old-cover.webp',
          ),
          PickedListingPhoto(
            id: 'ph-new',
            label: 'Trang highlight mới',
            isCover: false,
            sizeKb: 180,
          ),
        ],
        highlightTags: const <String>['Chương 2'],
      );

      expect(presignRequestedFiles?.length, 1);
      expect(uploadPutCount, 1);
      final imagesPayload = patchPayload?['images'] as List<dynamic>?;
      expect(imagesPayload?.length, 2);
      expect(
        (imagesPayload?[0] as Map)['objectKey'],
        'listings/u-1/2026-12/old-cover.webp',
      );
      expect(
        (imagesPayload?[1] as Map)['objectKey'],
        'listings/u-1/2026-12/new-photo.webp',
      );
      expect(updated.photos.length, 2);
    });

    test('AUD-06: submitStudentIdCard normalizes filename and contentType to image/webp matching bytes',
        () async {
      Map<String, dynamic>? presignData;
      String? uploadedContentType;
      List<int>? uploadedHeader;

      final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        if (options.method == 'POST' &&
            options.path == '/api/v1/verification/id-card/presign') {
          presignData = Map<String, dynamic>.from(options.data as Map);
          return _jsonResponse(<String, Object?>{
            'objectKey': 'id-cards/2026-12/card.webp',
            'uploadUrl': 'http://minio:9000/unibook/id-card.webp',
          }, 200);
        }
        if (options.method == 'POST' &&
            options.path == '/api/v1/verification/id-card') {
          return _jsonResponse(<String, Object?>{
            'accessToken': 'jwt-pending',
            'refreshToken': 'ref-pending',
            'submission': <String, Object?>{
              'submissionId': 'sub-1',
              'universityId': 'hcmut',
              'universityName': 'HCMUT',
              'fullName': 'Nguyễn Văn A',
              'mssv': '2210482',
              'status': 'PENDING_24H',
              'estimatedRemainingText': '~24:00',
              'maskedPreviewLabel': 'Đã che CCCD',
            },
          }, 201);
        }
        return _jsonResponse(<String, Object?>{}, 404);
      });

      final uploadDio = Dio();
      uploadDio.httpClientAdapter = _FakeHttpClientAdapter((options, stream) async {
        uploadedContentType = options.headers[Headers.contentTypeHeader]?.toString();
        final chunks = <int>[];
        if (stream != null) {
          await for (final c in stream) {
            chunks.addAll(c);
          }
        }
        uploadedHeader = chunks.take(12).toList();
        return ResponseBody.fromString('', 200);
      });

      final repo = RemoteAuthRepository(
        ApiClient(
          tokenStorage: InMemoryTokenStorage(),
          dio: mainDio,
          refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
          uploadDio: uploadDio,
        ),
        draftStorage: InMemoryLocalDraftStorage(),
      );

      final submission = await repo.submitStudentIdCard(
        universityId: 'hcmut',
        fullName: 'Nguyễn Văn A',
        mssv: '2210482',
        photo: PickedIdCardPhoto(
          id: 'id-1',
          fileName: 'front_card.jpg',
          sizeKb: 180,
          capturedAt: DateTime(2026, 12, 1),
        ),
        idempotencyKey: 'idemp-aud06',
      );

      expect(presignData?['contentType'], 'image/webp');
      expect(presignData?['fileName'], 'front_card.webp');
      expect(uploadedContentType, 'image/webp');
      expect(
        uploadedHeader?.sublist(0, 4),
        <int>[0x52, 0x49, 0x46, 0x46],
      );
      expect(
        uploadedHeader?.sublist(8, 12),
        <int>[0x57, 0x45, 0x42, 0x50],
      );
      expect(submission.status, IdCardReviewStatus.pending24h);
    });

    test('AUD-25: deleting local draft in MyStorefront removes it locally without Trash or UUID endpoints',
        () async {
      final calledMutations = <String>[];
      final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        if (options.method == 'GET' && options.path == '/api/v1/me/listings') {
          return _jsonResponse(<Object?>[], 200);
        }
        calledMutations.add('${options.method} ${options.path}');
        return _jsonResponse(<String, Object?>{'message': 'Invalid UUID'}, 422);
      });

      final draftStore = InMemoryListingDraftStore()..clear();
      draftStore.saveDraft(
        ListingWizardDraft(
          draftId: 'draft-local-non-uuid',
          courseCode: 'CO2003',
          title: 'Bản nháp cục bộ',
          updatedAt: DateTime(2026, 12, 1),
        ),
      );

      final client = ApiClient(
        tokenStorage: InMemoryTokenStorage(initialAccessToken: 'jwt-ok'),
        dio: mainDio,
        refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
      );

      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(client.tokenStorage),
          apiClientProvider.overrideWithValue(client),
          localListingDraftStoreProvider.overrideWithValue(draftStore),
        ],
      );
      addTearDown(container.dispose);
      container.read(mockEnvProvider.notifier).setUseMockApi(false);

      final sub = container.listen(myStorefrontControllerProvider, (_, _) {});
      addTearDown(sub.close);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final ctrl = container.read(myStorefrontControllerProvider.notifier);
      final trashed = await ctrl.softDelete('draft-local-non-uuid');

      expect(trashed, isNull);
      expect(calledMutations, isEmpty);
      expect(draftStore.loadDrafts(), isEmpty);
      final items = container.read(myStorefrontControllerProvider).items;
      expect(items, isEmpty);
    });

    test('AUD-08 (FE): resendOrSwitchEmail skips DELETE on resend and awaits DELETE before POST when switching email',
        () async {
      final trace = <String>[];
      var seq = 0;
      final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        trace.add('${options.method} ${options.path}');
        if (options.method == 'POST' &&
            options.path == '/api/v1/auth/otp/request') {
          seq += 1;
          final data = Map<String, dynamic>.from(options.data as Map);
          return _jsonResponse(<String, Object?>{
            'otpSessionId': 'otp-sess-$seq',
            'email': data['email'],
            'expiresInSeconds': 300,
            'resendCooldownSeconds': 119,
            'attemptsRemaining': 5,
          }, 201);
        }
        if (options.method == 'DELETE' &&
            options.path.startsWith('/api/v1/auth/otp/')) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          trace.add('DELETE_DONE ${options.path}');
          return _jsonResponse(null, 204);
        }
        return _jsonResponse(<String, Object?>{}, 404);
      });

      final repo = RemoteAuthRepository(
        ApiClient(
          tokenStorage: InMemoryTokenStorage(),
          dio: mainDio,
          refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
        ),
        draftStorage: InMemoryLocalDraftStorage(),
      );

      final first = await repo.requestOtp(
        mode: AuthFormMode.register,
        universityId: 'hcmut',
        email: 'a@hcmut.edu.vn',
        mssv: '2210001',
        idempotencyKey: 'k-1',
      );
      trace.clear();

      // Same email -> resend must NOT call DELETE /api/v1/auth/otp/{id}.
      final resent = await repo.resendOrSwitchEmail(
        previousOtpSessionId: first.otpSessionId,
        mode: AuthFormMode.register,
        universityId: 'hcmut',
        email: 'a@hcmut.edu.vn',
        mssv: '2210001',
        idempotencyKey: 'k-2',
      );
      expect(trace, <String>['POST /api/v1/auth/otp/request']);

      trace.clear();
      // Switching email -> DELETE must finish strictly BEFORE next POST /otp/request.
      await repo.resendOrSwitchEmail(
        previousOtpSessionId: resent.otpSessionId,
        mode: AuthFormMode.register,
        universityId: 'hcmut',
        email: 'b@hcmut.edu.vn',
        mssv: '2210001',
        idempotencyKey: 'k-3',
      );
      expect(
        trace,
        <String>[
          'DELETE /api/v1/auth/otp/otp-sess-2',
          'DELETE_DONE /api/v1/auth/otp/otp-sess-2',
          'POST /api/v1/auth/otp/request',
        ],
      );
    });

    test('AUD-24 (FE): ListingWizardController reuses Idempotency-Key across timeout retry and rotates on edit',
        () async {
      final seenIdempotencyKeys = <String>[];
      var attempt = 0;

      final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        if (options.path.endsWith('/price-guide')) {
          return _jsonResponse(<String, Object?>{
            'courseCode': 'MT1005',
            'courseName': 'Giải tích 2',
            'minVnd': 25000,
            'maxVnd': 60000,
            'suggestedVnd': 45000,
            'demandCount': 5,
          }, 200);
        }
        if (options.path == '/api/v1/media/listings/presign') {
          return _jsonResponse(<Map<String, Object?>>[
            <String, Object?>{
              'objectKey': 'listings/u-1/2026-12/cover.webp',
              'uploadUrl': 'http://minio:9000/unibook/cover.webp',
            },
          ], 200);
        }
        if (options.path == '/api/v1/listings') {
          attempt += 1;
          seenIdempotencyKeys.add(
            options.headers['Idempotency-Key']?.toString() ?? '',
          );
          if (attempt == 1) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.receiveTimeout,
            );
          }
          return _jsonResponse(<String, Object?>{
            'id': 'lst-created-$attempt',
            'courseCode': 'MT1005',
            'title': 'Giáo trình Giải tích 2',
            'autoMatchedStudentsCount': 4,
            'campusLabel': 'ĐH Bách Khoa • Cơ sở 1',
          }, 201);
        }
        return _jsonResponse(<String, Object?>{}, 404);
      });

      final uploadDio = Dio();
      uploadDio.httpClientAdapter = _FakeHttpClientAdapter((options, stream) async {
        if (stream != null) await stream.drain<void>();
        return ResponseBody.fromString('', 200);
      });

      final client = ApiClient(
        tokenStorage: InMemoryTokenStorage(initialAccessToken: 'jwt-ok'),
        dio: mainDio,
        refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
        uploadDio: uploadDio,
      );

      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(client.tokenStorage),
          apiClientProvider.overrideWithValue(client),
        ],
      );
      addTearDown(container.dispose);
      container.read(mockEnvProvider.notifier).setUseMockApi(false);

      final ctrl = container.read(listingWizardControllerProvider.notifier);
      ctrl.setCourseCode('MT1005');
      ctrl.setTitle('Giáo trình Giải tích 2');
      ctrl.setPriceInput('45000');
      await ctrl.pickPhoto(isCover: true);
      // Attempt 1 fails with receiveTimeout -> key must be saved on draft.
      final ok1 = await ctrl.submitListing();
      expect(ok1, isFalse);
      final savedKey = container.read(listingWizardControllerProvider).draft.idempotencyKey;
      expect(savedKey, isNotNull);

      // Retry without editing -> must reuse exact same Idempotency-Key.
      final ok2 = await ctrl.submitListing();
      expect(ok2, isTrue);
      expect(seenIdempotencyKeys.length, 2);
      expect(seenIdempotencyKeys[0], isNotEmpty);
      expect(seenIdempotencyKeys[1], seenIdempotencyKeys[0]);

      // Edit title -> next publish must rotate Idempotency-Key.
      ctrl.setTitle('Giáo trình Giải tích 2 (Bản mới 2026)');
      final ok3 = await ctrl.submitListing();
      expect(ok3, isTrue);
      expect(seenIdempotencyKeys.length, 3);
      expect(seenIdempotencyKeys[2], isNot(seenIdempotencyKeys[1]));
    });
  });
}
