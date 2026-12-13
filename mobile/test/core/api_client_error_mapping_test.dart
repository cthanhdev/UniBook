import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unibook_mobile/core/network/network.dart';
import 'package:unibook_mobile/features/auth/data/mock_auth_repository.dart';
import 'package:unibook_mobile/features/auth/data/remote_auth_repository.dart';
import 'package:unibook_mobile/features/auth/presentation/auth_providers.dart';
import 'package:unibook_mobile/features/discovery/data/mock_discovery_repository.dart';
import 'package:unibook_mobile/features/discovery/data/remote_discovery_repository.dart';
import 'package:unibook_mobile/features/discovery/presentation/discovery_providers.dart';
import 'package:unibook_mobile/features/splash/data/mock_session_bootstrap_repository.dart';
import 'package:unibook_mobile/features/splash/data/remote_session_bootstrap_repository.dart';
import 'package:unibook_mobile/features/splash/domain/session_bootstrap_repository.dart';
import 'package:unibook_mobile/features/splash/presentation/splash_providers.dart';

class _FakeNotificationPermissionAdapter
    implements NotificationPermissionAdapter {
  const _FakeNotificationPermissionAdapter();

  @override
  Future<bool> hasPermission() async => false;

  @override
  Future<bool> requestPermission() async => false;
}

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

ResponseBody _jsonResponse(
  Object body,
  int statusCode, {
  Map<String, List<String>>? headers,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      ...?headers,
    },
  );
}

void main() {
  group('ApiClient single-flight 401 refresh & error mapping', () {
    test('concurrent 401 calls share one refresh request and replay cleanly',
        () async {
      final storage = InMemoryTokenStorage(
        initialAccessToken: 'access-expired',
        initialRefreshToken: 'refresh-valid',
      );

      var refreshCount = 0;
      final seenAuthHeaders = <String?>[];

      final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        final auth = options.headers['Authorization'] as String?;
        seenAuthHeaders.add(auth);
        if (auth == 'Bearer access-expired') {
          return _jsonResponse(
            <String, Object?>{'message': 'Token expired'},
            401,
          );
        }
        return _jsonResponse(
          <String, Object?>{'path': options.path, 'ok': true},
          200,
        );
      });

      final refreshDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      refreshDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        refreshCount += 1;
        await Future<void>.delayed(const Duration(milliseconds: 25));
        expect(options.path, '/api/v1/auth/refresh');
        expect(options.data, <String, dynamic>{
          'refreshToken': 'refresh-valid',
        });
        return _jsonResponse(<String, Object?>{
          'accessToken': 'access-fresh',
          'refreshToken': 'refresh-fresh',
        }, 200);
      });

      final client = ApiClient(
        tokenStorage: storage,
        dio: mainDio,
        refreshDio: refreshDio,
      );

      final responses = await Future.wait<Response<Map<String, dynamic>>>([
        client.get<Map<String, dynamic>>('/api/v1/auth/me'),
        client.get<Map<String, dynamic>>('/api/v1/me/capabilities'),
      ]);

      expect(refreshCount, 1);
      expect(responses[0].data?['path'], '/api/v1/auth/me');
      expect(responses[1].data?['path'], '/api/v1/me/capabilities');
      expect(await storage.readAccessToken(), 'access-fresh');
      expect(await storage.readRefreshToken(), 'refresh-fresh');
      expect(
        seenAuthHeaders,
        containsAllInOrder(<String?>[
          'Bearer access-expired',
          'Bearer access-expired',
          'Bearer access-fresh',
          'Bearer access-fresh',
        ]),
      );
    });

    test('failed refresh clears tokens and throws SessionExpired401Exception',
        () async {
      final storage = InMemoryTokenStorage(
        initialAccessToken: 'access-expired',
        initialRefreshToken: 'refresh-revoked',
      );

      final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        return _jsonResponse(<String, Object?>{'message': 'Expired'}, 401);
      });

      final refreshDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      refreshDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        return _jsonResponse(
          <String, Object?>{'message': 'Refresh token revoked'},
          401,
        );
      });

      final client = ApiClient(
        tokenStorage: storage,
        dio: mainDio,
        refreshDio: refreshDio,
      );

      await expectLater(
        client.get<Map<String, dynamic>>('/api/v1/me/capabilities'),
        throwsA(isA<SessionExpired401Exception>()),
      );
      expect(await storage.readAccessToken(), isNull);
      expect(await storage.readRefreshToken(), isNull);
    });

    test(
        'transient network/timeout/5xx error during refresh preserves tokens and avoids false 401',
        () async {
      for (final scenario in <({
        String label,
        _AdapterHandler handler,
        Matcher matcher,
      })>[
        (
          label: 'connectionError',
          handler: (options, _) async => throw DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
              ),
          matcher: isA<OfflineException>(),
        ),
        (
          label: 'receiveTimeout',
          handler: (options, _) async => throw DioException(
                requestOptions: options,
                type: DioExceptionType.receiveTimeout,
              ),
          matcher: isA<Timeout15sException>(),
        ),
        (
          label: 'http503',
          handler: (options, _) async => _jsonResponse(
                <String, Object?>{'message': 'Service unavailable'},
                503,
              ),
          matcher: isA<ServerApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            503,
          ),
        ),
      ]) {
        final storage = InMemoryTokenStorage(
          initialAccessToken: 'access-expired',
          initialRefreshToken: 'refresh-still-valid',
        );
        final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
        mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
          return _jsonResponse(<String, Object?>{'message': 'Expired'}, 401);
        });
        final refreshDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
        refreshDio.httpClientAdapter = _FakeHttpClientAdapter(scenario.handler);

        final client = ApiClient(
          tokenStorage: storage,
          dio: mainDio,
          refreshDio: refreshDio,
        );

        await expectLater(
          client.get<Map<String, dynamic>>('/api/v1/me/capabilities'),
          throwsA(scenario.matcher),
        );
        expect(
          await storage.readRefreshToken(),
          'refresh-still-valid',
          reason: '${scenario.label} must not clear refreshToken',
        );
      }
    });

    test('maps HTTP 500/502/503 to ServerApiException', () async {
      for (final code in const <int>[500, 502, 503]) {
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
        dio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
          return _jsonResponse(
            <String, Object?>{'message': 'Lỗi máy chủ $code'},
            code,
          );
        });
        final client = ApiClient(
          tokenStorage: InMemoryTokenStorage(),
          dio: dio,
          refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
        );
        await expectLater(
          client.get<void>('/api/v1/listings/feed'),
          throwsA(
            isA<ServerApiException>()
                .having((e) => e.statusCode, 'statusCode', code)
                .having((e) => e.message, 'message', 'Lỗi máy chủ $code'),
          ),
        );
      }
    });

    test('public auth paths omit Authorization and do not trigger refresh',
        () async {
      final storage = InMemoryTokenStorage(
        initialAccessToken: 'existing-access',
        initialRefreshToken: 'existing-refresh',
      );
      var refreshCalled = false;

      final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        expect(options.headers.containsKey('Authorization'), isFalse);
        return _jsonResponse(
          <String, Object?>{'message': 'Invalid reauth OTP'},
          401,
        );
      });

      final refreshDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      refreshDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        refreshCalled = true;
        return _jsonResponse(<String, Object?>{}, 200);
      });

      final client = ApiClient(
        tokenStorage: storage,
        dio: mainDio,
        refreshDio: refreshDio,
      );

      await expectLater(
        client.post<Map<String, dynamic>>('/api/v1/auth/reauth', data: {}),
        throwsA(isA<SessionExpired401Exception>()),
      );
      expect(refreshCalled, isFalse);
    });

    test('maps 403, 404, 409, 422, and 429 HTTP statuses cleanly', () async {
      ApiClient buildClientForResponse(
        int status,
        Map<String, Object?> body, {
        Map<String, List<String>>? headers,
      }) {
        final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
        mainDio.httpClientAdapter = _FakeHttpClientAdapter(
          (options, _) async => _jsonResponse(body, status, headers: headers),
        );
        return ApiClient(
          tokenStorage: InMemoryTokenStorage(),
          dio: mainDio,
          refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
        );
      }

      // 403 AUTH_403_UNVERIFIED -> Unverified403Exception
      await expectLater(
        buildClientForResponse(403, <String, Object?>{
          'code': 'AUTH_403_UNVERIFIED',
          'message': 'Cần xác thực sinh viên',
        }).post<void>('/api/v1/listings'),
        throwsA(
          isA<Unverified403Exception>().having(
            (e) => e.message,
            'message',
            'Cần xác thực sinh viên',
          ),
        ),
      );

      // 403 ownership / permission -> Forbidden403Exception
      await expectLater(
        buildClientForResponse(403, <String, Object?>{
          'code': 'FORBIDDEN_403',
          'message': 'Bạn không có quyền chỉnh sửa tin đăng này.',
        }).patch<void>('/api/v1/listings/lst-1'),
        throwsA(
          isA<Forbidden403Exception>().having(
            (e) => e.message,
            'message',
            'Bạn không có quyền chỉnh sửa tin đăng này.',
          ),
        ),
      );

      // 403 permission message even with legacy AUTH_403_UNVERIFIED code -> Forbidden403Exception
      await expectLater(
        buildClientForResponse(403, <String, Object?>{
          'code': 'AUTH_403_UNVERIFIED',
          'message': 'Bạn không có quyền thực hiện thao tác này',
        }).delete<void>('/api/v1/listings/lst-1'),
        throwsA(isA<Forbidden403Exception>()),
      );

      // 404 -> NotFound404Exception
      await expectLater(
        buildClientForResponse(404, <String, Object?>{
          'message': 'Listing not found',
          'resourceId': 'bk-missing-01',
        }).get<void>('/api/v1/listings/bk-missing-01'),
        throwsA(
          isA<NotFound404Exception>().having(
            (e) => e.resourceId,
            'resourceId',
            'bk-missing-01',
          ),
        ),
      );

      // 409 -> Conflict409Exception
      await expectLater(
        buildClientForResponse(409, <String, Object?>{
          'message': 'Already approved',
        }).delete<void>('/api/v1/verification/id-card/sub-1'),
        throwsA(
          isA<Conflict409Exception>().having(
            (e) => e.message,
            'message',
            'Already approved',
          ),
        ),
      );

      // 422 -> ValidationApiException
      await expectLater(
        buildClientForResponse(422, <String, Object?>{
          'message': 'Validation failed',
          'fieldErrors': <String, String>{
            'email': 'Phải dùng email @hcmut.edu.vn',
          },
        }).post<void>('/api/v1/auth/otp/request'),
        throwsA(
          isA<ValidationApiException>().having(
            (e) => e.fieldErrors['email'],
            'fieldErrors[email]',
            'Phải dùng email @hcmut.edu.vn',
          ),
        ),
      );

      // 429 -> RateLimitLockedException (JSON field + Retry-After fallback)
      await expectLater(
        buildClientForResponse(429, <String, Object?>{
          'message': 'Locked 15m',
          'retryAfterSeconds': 900,
        }).post<void>('/api/v1/auth/otp/verify'),
        throwsA(
          isA<RateLimitLockedException>().having(
            (e) => e.retryAfter,
            'retryAfter',
            const Duration(seconds: 900),
          ),
        ),
      );

      await expectLater(
        buildClientForResponse(
          429,
          <String, Object?>{'message': 'Too fast'},
          headers: <String, List<String>>{
            'retry-after': <String>['120'],
          },
        ).post<void>('/api/v1/auth/otp/request'),
        throwsA(
          isA<RateLimitLockedException>().having(
            (e) => e.retryAfter,
            'retryAfter',
            const Duration(seconds: 120),
          ),
        ),
      );
    });

    test('maps timeouts and offline connectionError cleanly', () async {
      for (final timeoutType in const <DioExceptionType>[
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.transformTimeout,
      ]) {
        final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
        mainDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
          throw DioException(requestOptions: options, type: timeoutType);
        });
        final client = ApiClient(
          tokenStorage: InMemoryTokenStorage(),
          dio: mainDio,
          refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
        );
        await expectLater(
          client.get<void>('/api/v1/listings/feed'),
          throwsA(
            isA<Timeout15sException>().having(
              (e) => e.timeout,
              'timeout',
              const Duration(seconds: 15),
            ),
          ),
        );
      }

      final offlineDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      offlineDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      });
      final offlineClient = ApiClient(
        tokenStorage: InMemoryTokenStorage(),
        dio: offlineDio,
        refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
      );
      await expectLater(
        offlineClient.get<void>('/api/v1/listings/feed'),
        throwsA(isA<OfflineException>()),
      );
    });

    test('putToPresignedUrl omits Authorization and maps 15s sendTimeout',
        () async {
      final uploadDio = Dio();
      var uploadedLength = 0;
      uploadDio.httpClientAdapter = _FakeHttpClientAdapter((options, stream) async {
        expect(options.headers.containsKey('Authorization'), isFalse);
        expect(options.headers[Headers.contentTypeHeader], 'image/webp');
        if (options.uri.toString().contains('timeout')) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.sendTimeout,
          );
        }
        if (stream != null) {
          await for (final chunk in stream) {
            uploadedLength += chunk.length;
          }
        }
        return ResponseBody.fromString('', 200);
      });

      final client = ApiClient(
        tokenStorage: InMemoryTokenStorage(initialAccessToken: 'secret-jwt'),
        dio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
        refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
        uploadDio: uploadDio,
      );

      final bytes = Uint8List.fromList(<int>[1, 2, 3, 4, 5]);
      await client.putToPresignedUrl(
        uploadUrl: 'http://minio:9000/unibook/id.webp?X-Amz-Signature=abc',
        bytes: bytes,
        contentType: 'image/webp',
      );
      expect(uploadedLength, 5);

      await expectLater(
        client.putToPresignedUrl(
          uploadUrl: 'http://minio:9000/unibook/timeout.webp',
          bytes: bytes,
          contentType: 'image/webp',
        ),
        throwsA(isA<Timeout15sException>()),
      );
    });

    test('provider switches swap Mock and Remote repositories by useMockApi',
        () {
      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(InMemoryTokenStorage()),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(mockEnvProvider).useMockApi, isTrue);
      expect(
        container.read(sessionBootstrapRepositoryProvider),
        isA<MockSessionBootstrapRepository>(),
      );
      expect(
        container.read(authRepositoryProvider),
        isA<MockAuthRepository>(),
      );
      expect(
        container.read(discoveryRepositoryProvider),
        isA<MockDiscoveryRepository>(),
      );

      container.read(mockEnvProvider.notifier).setUseMockApi(false);

      expect(
        container.read(sessionBootstrapRepositoryProvider),
        isA<RemoteSessionBootstrapRepository>(),
      );
      expect(
        container.read(authRepositoryProvider),
        isA<RemoteAuthRepository>(),
      );
      expect(
        container.read(discoveryRepositoryProvider),
        isA<RemoteDiscoveryRepository>(),
      );
    });

    test(
        'AUD-27: RemoteSessionBootstrapRepository falls back cleanly on timeout and 5xx',
        () async {
      final tokenDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      tokenDio.httpClientAdapter = _FakeHttpClientAdapter((options, _) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        );
      });
      final timeoutClient = ApiClient(
        tokenStorage: InMemoryTokenStorage(initialAccessToken: 'cached-jwt'),
        dio: tokenDio,
        refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
      );
      final timeoutRepo = RemoteSessionBootstrapRepository(
        timeoutClient,
        notificationAdapter: const _FakeNotificationPermissionAdapter(),
      );
      final timeoutStatus = await timeoutRepo.checkSession();
      expect(timeoutStatus.startupState, SessionStartupState.authenticated);
      expect(timeoutStatus.hasCompletedOnboarding, isTrue);

      final serverErrorDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
      serverErrorDio.httpClientAdapter = _FakeHttpClientAdapter(
        (options, _) async => _jsonResponse(<String, Object?>{
          'code': 'SERVICE_UNAVAILABLE',
          'message': 'Upstream maintenance',
        }, 503),
      );
      final serverErrorClient = ApiClient(
        tokenStorage: InMemoryTokenStorage(),
        dio: serverErrorDio,
        refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
      );
      final serverErrorRepo = RemoteSessionBootstrapRepository(
        serverErrorClient,
        notificationAdapter: const _FakeNotificationPermissionAdapter(),
      );
      final serverErrorStatus = await serverErrorRepo.checkSession();
      expect(serverErrorStatus.startupState, SessionStartupState.firstLaunch);
      expect(serverErrorStatus.isVerifiedStudent, isFalse);
    });
  });
}
