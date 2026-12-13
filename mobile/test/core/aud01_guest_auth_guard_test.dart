import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unibook_mobile/core/network/network.dart';
import 'package:unibook_mobile/features/auth/presentation/auth_providers.dart';
import 'package:unibook_mobile/features/book_detail/presentation/book_detail_providers.dart';
import 'package:unibook_mobile/features/discovery/presentation/discovery_providers.dart';
import 'package:unibook_mobile/features/profile_storefront/presentation/profile_storefront_providers.dart';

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

ResponseBody _json(Object body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: const <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

class _LiveMockEnvNotifier extends MockEnvironmentNotifier {
  @override
  MockEnvironmentConfig build() => const MockEnvironmentConfig(useMockApi: false);
}

void main() {
  test('AUD-01: Guest / first-launch in live mode skips JWT endpoints and avoids 401/infinite skeleton',
      () async {
    final requestedPaths = <String>[];
    final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    mainDio.httpClientAdapter = _Adapter((options) async {
      requestedPaths.add(options.path);
      if (options.path == '/api/v1/universities') {
        return _json(<Map<String, Object?>>[
          <String, Object?>{
            'id': 'hcmut',
            'name': 'ĐH Bách Khoa',
            'shortCode': 'HCMUT',
            'allowedEmailDomain': 'hcmut.edu.vn',
            'isSupported': true,
          },
        ], 200);
      }
      if (options.path == '/api/v1/universities/hcmut/courses') {
        return _json(<Map<String, Object?>>[
          <String, Object?>{
            'code': 'CO2003',
            'name': 'CTDL & GT',
            'credits': 4,
            'semesterLabel': 'Kỳ 2',
            'matchedListingsCount': 2,
          },
        ], 200);
      }
      if (options.path == '/api/v1/me/capabilities') {
        return _json(<String, Object?>{
          'isVerified': false,
          'idCardStatus': 'NONE',
          'canPostListing': false,
          'canChat': false,
        }, 200);
      }
      if (options.path == '/api/v1/campuses') {
        return _json(<Map<String, Object?>>[
          <String, Object?>{
            'id': 'all',
            'shortLabel': 'Tất cả cơ sở',
            'fullName': 'Toàn trường',
            'isNewLaunchEmpty': false,
          },
        ], 200);
      }
      if (options.path == '/api/v1/listings/feed') {
        return _json(<String, Object?>{
          'items': const <Object?>[],
          'totalCampusBooks': 0,
          'nextSemesterMatchCount': 0,
          'isNewCampusEmpty': false,
          'hasPartialBannerError': false,
        }, 200);
      }
      if (options.path == '/api/v1/recommendations/next-semester') {
        return _json(const <Object?>[], 200);
      }
      return _json(<String, Object?>{'code': 'AUTH_401_EXPIRED'}, 401);
    });

    final client = ApiClient(
      tokenStorage: InMemoryTokenStorage(),
      dio: mainDio,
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

    await container.read(authFlowControllerProvider.notifier).loadInitialData();
    final authState = container.read(authFlowControllerProvider);
    expect(authState.universities, hasLength(1));
    expect(authState.suggestedCourses, hasLength(1));

    await container.read(discoveryControllerProvider.notifier).loadInitial();
    expect(container.read(discoveryControllerProvider).isLoading, isFalse);

    await container.read(profileHubControllerProvider.notifier).load();
    final hubState = container.read(profileHubControllerProvider);
    expect(hubState.isLoading, isFalse);
    expect(hubState.isGuest, isTrue);
    expect(hubState.summary, isNull);

    await container.read(favoritesListControllerProvider.notifier).load();
    final favState = container.read(favoritesListControllerProvider);
    expect(favState.isLoading, isFalse);
    expect(favState.items, isEmpty);

    expect(requestedPaths, isNot(contains('/api/v1/verification/id-card/status')));
    expect(requestedPaths, isNot(contains('/api/v1/me/next-semester-courses')));
    expect(requestedPaths, isNot(contains('/api/v1/me/profile')));
    expect(requestedPaths, isNot(contains('/api/v1/me/favorites')));
  });
}
