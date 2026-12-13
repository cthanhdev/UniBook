import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unibook_mobile/core/network/network.dart';
import 'package:unibook_mobile/features/auth/presentation/auth_providers.dart';
import 'package:unibook_mobile/features/book_detail/presentation/book_detail_providers.dart';
import 'package:unibook_mobile/features/discovery/presentation/discovery_providers.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this._handler);
  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _handler(options);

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
  test('AUD-19: AuthFlowController resets isSubmitting on 503 and survives mid-flight dispose',
      () async {
    final otpCompleter = Completer<ResponseBody>();
    final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    mainDio.httpClientAdapter = _Adapter((options) async {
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
        return _json(<Object?>[], 200);
      }
      if (options.path == '/api/v1/auth/otp/request') {
        return otpCompleter.future;
      }
      return _json(<String, Object?>{'message': 'Unexpected'}, 500);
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

    final ctrl = container.read(authFlowControllerProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    ctrl.updateEmail('sv22@hcmut.edu.vn');
    ctrl.updateMssv('2212345');

    final future = ctrl.submitRequestOtp();
    expect(container.read(authFlowControllerProvider).isSubmitting, isTrue);

    otpCompleter.complete(
      _json(<String, Object?>{'message': 'Service busy'}, 503),
    );
    final ok = await future;
    expect(ok, isFalse);
    final state = container.read(authFlowControllerProvider);
    expect(state.isSubmitting, isFalse);
    expect(state.otpError, 'Service busy');

    // Dispose mid-flight must not throw after ref.mounted guards.
    final pendingCompleter = Completer<ResponseBody>();
    final pendingDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    pendingDio.httpClientAdapter = _Adapter((options) async {
      if (options.path == '/api/v1/auth/otp/request') {
        return pendingCompleter.future;
      }
      return _json(<Object?>[], 200);
    });
    final pendingClient = ApiClient(
      tokenStorage: InMemoryTokenStorage(),
      dio: pendingDio,
      refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
    );
    final disposedContainer = ProviderContainer(
      overrides: [
        mockEnvProvider.overrideWith(_LiveMockEnvNotifier.new),
        tokenStorageProvider.overrideWithValue(pendingClient.tokenStorage),
        apiClientProvider.overrideWithValue(pendingClient),
      ],
    );
    final disposedCtrl =
        disposedContainer.read(authFlowControllerProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    disposedCtrl.updateEmail('sv22@hcmut.edu.vn');
    disposedCtrl.updateMssv('2212345');
    final inFlight = disposedCtrl.submitRequestOtp();
    disposedContainer.dispose();
    pendingCompleter.complete(_json(<String, Object?>{'message': 'Late'}, 500));
    await expectLater(inFlight, completion(isFalse));
  });

  test('AUD-19: DiscoveryController and BookDetailController handle 5xx/403 with rollback and spinner reset',
      () async {
    final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    mainDio.httpClientAdapter = _Adapter((options) async {
      if (options.path == '/api/v1/listings/feed') {
        return _json(<String, Object?>{
          'items': <Map<String, Object?>>[
            <String, Object?>{
              'id': 'bk-1',
              'title': 'Giải tích 1',
              'courseCode': 'MT1003',
              'courseName': 'Giải tích 1',
              'priceVnd': 45000,
              'conditionLabel': 'Tốt',
              'conditionLevel': 'GOOD',
              'sellerTrust': 'Đã xác thực',
              'campusName': 'Cơ sở 1',
              'hasHandwrittenNotes': false,
              'isFavorite': false,
            },
          ],
          'totalCampusBooks': 1,
          'nextSemesterMatchCount': 0,
        }, 200);
      }
      if (options.path == '/api/v1/favorites/bk-1') {
        return _json(<String, Object?>{'message': 'Unverified student'}, 403);
      }
      if (options.path == '/api/v1/alerts/courses/CO2003') {
        return _json(<String, Object?>{'message': 'Server down'}, 500);
      }
      if (options.path == '/api/v1/listings/bk-fail') {
        return _json(<String, Object?>{'message': 'Internal error'}, 500);
      }
      if (options.path == '/api/v1/campuses' ||
          options.path == '/api/v1/courses') {
        return _json(<Object?>[], 200);
      }
      return _json(<String, Object?>{'message': 'Unexpected path'}, 500);
    });

    final client = ApiClient(
      tokenStorage: InMemoryTokenStorage(initialAccessToken: 'jwt-valid'),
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

    final discCtrl = container.read(discoveryControllerProvider.notifier);
    await Future<void>.delayed(Duration.zero);

    final favOk = await discCtrl.toggleFavorite('bk-1');
    expect(favOk, isFalse);
    final discState = container.read(discoveryControllerProvider);
    expect(discState.favoriteIds.contains('bk-1'), isFalse);
    expect(discState.lastActionError, contains('Đã hoàn tác thả tim'));

    await discCtrl.subscribeCourseAlert('CO2003');
    expect(
      container.read(discoveryControllerProvider).subscribedAlerts.contains('CO2003'),
      isFalse,
    );

    final detailSub = container.listen(
      bookDetailControllerProvider('bk-fail'),
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(detailSub.close);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    final detailState = container.read(bookDetailControllerProvider('bk-fail'));
    expect(detailState.isLoading, isFalse);
    expect(detailState.errorMessage, 'Internal error');
  });
}
