import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unibook_mobile/core/network/network.dart';
import 'package:unibook_mobile/features/auth/presentation/auth_providers.dart';
import 'package:unibook_mobile/features/book_detail/data/mock_book_detail_repository.dart';
import 'package:unibook_mobile/features/book_detail/data/remote_book_detail_repository.dart';
import 'package:unibook_mobile/features/discovery/presentation/discovery_providers.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this._onRequest);
  final Future<ResponseBody> Function(RequestOptions options) _onRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _onRequest(options);

  @override
  void close({bool force = false}) {}
}

class _LiveMockEnvNotifier extends MockEnvironmentNotifier {
  @override
  MockEnvironmentConfig build() => const MockEnvironmentConfig(useMockApi: false);
}

ResponseBody _json(Object body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: const <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

Map<String, Object?> _listingJson(String id, String code, {bool fav = false}) =>
    <String, Object?>{
      'id': id,
      'courseCode': code,
      'title': 'Sách $code',
      'coverShortTitle': code,
      'coverSubtitle': 'HUST',
      'paletteName': 'blue',
      'mode': 'SELL',
      'priceVnd': 40000,
      'conditionPercent': 90,
      'highlightLabel': 'Chưa viết',
      'sellerName': 'SV Test',
      'sellerInitials': 'ST',
      'isSellerVerified': true,
      'sellerRating': 5.0,
      'campusId': 'cs1',
      'isFavorite': fav,
    };

void main() {
  test('AUD-09: dynamic universityId, pagination load-more, isCachedOffline false on live, and otpCode error mapping',
      () async {
    final requestedPaths = <String>[];
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    dio.httpClientAdapter = _Adapter((options) async {
      requestedPaths.add('${options.path}?${options.queryParameters}');
      if (options.path == '/api/v1/universities') {
        return _json(<Map<String, Object?>>[
          <String, Object?>{
            'id': 'hust',
            'name': 'ĐH Bách Khoa Hà Nội',
            'shortCode': 'HUST',
            'allowedEmailDomain': 'sis.hust.edu.vn',
            'isSupported': true,
          },
        ], 200);
      }
      if (options.path == '/api/v1/universities/hust/courses') {
        return _json(<Map<String, Object?>>[
          <String, Object?>{
            'code': 'IT3011',
            'name': 'DSA',
            'credits': 3,
            'semesterLabel': 'HK2',
            'matchedListingsCount': 1,
          },
        ], 200);
      }
      if (options.path == '/api/v1/campuses') {
        return _json(<Object?>[], 200);
      }
      if (options.path == '/api/v1/courses') {
        return _json(<Object?>[], 200);
      }
      if (options.path == '/api/v1/listings/feed') {
        final page = (options.queryParameters['page'] as num?)?.toInt() ?? 0;
        if (page == 0) {
          return _json(<String, Object?>{
            'items': <Map<String, Object?>>[_listingJson('bk-p0', 'IT3011', fav: true)],
            'totalCampusBooks': 2,
            'nextSemesterMatchCount': 0,
            'page': 0,
            'size': 1,
            'totalElements': 2,
            'totalPages': 2,
            'hasNext': true,
          }, 200);
        }
        return _json(<String, Object?>{
          'items': <Map<String, Object?>>[_listingJson('bk-p1', 'IT3080', fav: false)],
          'totalCampusBooks': 2,
          'nextSemesterMatchCount': 0,
          'page': 1,
          'size': 1,
          'totalElements': 2,
          'totalPages': 2,
          'hasNext': false,
        }, 200);
      }
      if (options.path == '/api/v1/auth/otp/request') {
        return _json(<String, Object?>{
          'otpSessionId': 'otp-1',
          'email': 'sv@sis.hust.edu.vn',
          'expiresInSeconds': 300,
          'resendCooldownSeconds': 119,
          'attemptsRemaining': 5,
        }, 201);
      }
      if (options.path == '/api/v1/auth/otp/verify') {
        return _json(<String, Object?>{
          'message': 'Validation error',
          'fieldErrors': <String, String>{
            'otpCode': 'Mã OTP không đúng (từ BE).',
          },
        }, 422);
      }
      if (options.path == '/api/v1/listings/11111111-1111-1111-1111-111111111111') {
        return _json(<String, Object?>{
          'id': '11111111-1111-1111-1111-111111111111',
          'courseCode': 'IT3011',
          'title': 'DSA HUST',
          'coverShortTitle': 'DSA',
          'coverSubtitle': 'HUST',
          'publisherTag': 'HUST',
          'paletteName': 'blue',
          'postedAgoLabel': 'Vừa xong',
          'mode': 'SELL',
          'priceVnd': 40000,
          'conditionPercent': 90,
          'conditionDescription': 'Mới',
          'highlightPages': const <Object?>[],
          'status': 'AVAILABLE',
          'isFavorite': false,
          'favoriteCount': 0,
        }, 200);
      }
      return _json(<String, Object?>{}, 404);
    });

    final client = ApiClient(
      tokenStorage: InMemoryTokenStorage(),
      dio: dio,
      refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
    );

    final container = ProviderContainer(
      overrides: [
        mockEnvProvider.overrideWith(_LiveMockEnvNotifier.new),
        tokenStorageProvider.overrideWithValue(client.tokenStorage),
        apiClientProvider.overrideWithValue(client),
      ],
    );
    addTearDown(container.dispose);

    final authCtrl = container.read(authFlowControllerProvider.notifier);
    authCtrl.selectUniversity('hust');
    authCtrl.updateEmail('sv@sis.hust.edu.vn');
    authCtrl.updateMssv('20220001');

    final discCtrl = container.read(discoveryControllerProvider.notifier);
    for (var i = 0;
        i < 40 &&
            (container.read(discoveryControllerProvider).isLoading ||
                !requestedPaths.any(
                  (p) => p.contains('/api/v1/universities/hust/courses'),
                ));
        i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }

    // Dynamic universityId used for metadata courses hydration.
    expect(
      requestedPaths.any((p) => p.contains('/api/v1/universities/hust/courses')),
      isTrue,
    );

    final page0State = container.read(discoveryControllerProvider);
    expect(page0State.feedResult.items.single.id, 'bk-p0');
    expect(page0State.feedResult.items.single.isCachedOffline, isFalse);
    expect(page0State.feedResult.hasNext, isTrue);
    expect(page0State.favoriteIds, contains('bk-p0'));

    // Offline snapshot marks cached items with isCachedOffline: true.
    final offlineSnap = container.read(discoveryRepositoryProvider).loadOfflineSnapshot();
    expect(offlineSnap.single.isCachedOffline, isTrue);

    // Pagination appends page 1 and marks hasNext: false.
    await discCtrl.loadMoreExploreFeed();
    final page1State = container.read(discoveryControllerProvider);
    expect(page1State.feedResult.items.map((e) => e.id), <String>['bk-p0', 'bk-p1']);
    expect(page1State.feedResult.page, 1);
    expect(page1State.feedResult.hasNext, isFalse);
    expect(page1State.favoriteIds, contains('bk-p0'));

    // Book detail live fetch returns isCachedOffline: false; cached returns true.
    final bookRepo = RemoteBookDetailRepository(
      client,
      favoritesStore: InMemoryFavoritesStore(<String>{}),
    );
    final liveDetail = await bookRepo.fetchBookDetail('11111111-1111-1111-1111-111111111111');
    expect(liveDetail.isCachedOffline, isFalse);
    expect(
      bookRepo.loadCachedBookDetail('11111111-1111-1111-1111-111111111111')?.isCachedOffline,
      isTrue,
    );

    // fieldErrors['otpCode'] surfaces accurately on OTP verify failure.
    await authCtrl.submitRequestOtp();
    authCtrl.updateOtpInput('999999');
    final verified = await authCtrl.submitVerifyOtp();
    expect(verified, isFalse);
    expect(
      container.read(authFlowControllerProvider).otpError,
      'Mã OTP không đúng (từ BE).',
    );
  });
}
