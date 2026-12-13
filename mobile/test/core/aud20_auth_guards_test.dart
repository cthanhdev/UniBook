import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/auth/data/mock_auth_repository.dart';
import 'package:unibook_mobile/features/auth/presentation/auth_providers.dart';
import 'package:unibook_mobile/features/auth/presentation/widgets/unverified_action_gate_sheet.dart';
import 'package:unibook_mobile/features/safe_chat/presentation/safe_chat_flow_routes.dart';
import 'package:unibook_mobile/features/splash/data/mock_session_bootstrap_repository.dart';
import 'package:unibook_mobile/features/splash/data/remote_session_bootstrap_repository.dart';
import 'package:unibook_mobile/features/splash/domain/session_bootstrap_repository.dart';
import 'package:unibook_mobile/features/splash/presentation/splash_providers.dart';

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

class _FakeNotificationAdapter implements NotificationPermissionAdapter {
  const _FakeNotificationAdapter();
  @override
  Future<bool> hasPermission() async => false;
  @override
  Future<bool> requestPermission() async => false;
}

class _PresetMockEnvNotifier extends MockEnvironmentNotifier {
  _PresetMockEnvNotifier(this._config);
  final MockEnvironmentConfig _config;
  @override
  MockEnvironmentConfig build() => _config;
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

void main() {
  test('AUD-20: offline bootstrap uses lastKnownVerified rather than inferring from hasToken',
      () async {
    var shouldThrowOffline = true;
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    dio.httpClientAdapter = _Adapter((options) async {
      if (shouldThrowOffline) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        );
      }
      return _json(<String, Object?>{
        'startupState': 'AUTHENTICATED',
        'hasCompletedOnboarding': true,
        'isVerifiedStudent': true,
      }, 200);
    });

    final tokenStorage = InMemoryTokenStorage(
      initialAccessToken: 'jwt-pending-card',
      initialLastKnownVerified: false,
    );
    final client = ApiClient(
      tokenStorage: tokenStorage,
      dio: dio,
      refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
    );
    final repo = RemoteSessionBootstrapRepository(
      client,
      notificationAdapter: const _FakeNotificationAdapter(),
    );

    final offlineUnverified = await repo.checkSession();
    expect(offlineUnverified.startupState, SessionStartupState.authenticated);
    expect(offlineUnverified.isVerifiedStudent, isFalse);

    // Online fetch observes isVerifiedStudent: true -> caches lastKnownVerified.
    shouldThrowOffline = false;
    final onlineVerified = await repo.checkSession();
    expect(onlineVerified.isVerifiedStudent, isTrue);
    expect(await tokenStorage.readLastKnownVerified(), isTrue);

    // Subsequent offline fallback preserves verified status.
    shouldThrowOffline = true;
    final offlineVerified = await repo.checkSession();
    expect(offlineVerified.isVerifiedStudent, isTrue);
  });

  testWidgets('AUD-20: HomeShell hides verified badge and blocks Tab 3 Inbox for unverified user',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mockEnvProvider.overrideWith(
            () => _PresetMockEnvNotifier(
              const MockEnvironmentConfig(simulatedLatency: Duration.zero),
            ),
          ),
          sessionBootstrapRepositoryProvider.overrideWith(
            (ref) => MockSessionBootstrapRepository(
              ref,
              notificationAdapter: ref.watch(
                notificationPermissionAdapterProvider,
              ),
              initialStatus: const SessionBootstrapStatus(
                startupState: SessionStartupState.authenticated,
                hasCompletedOnboarding: true,
                isVerifiedStudent: false,
                isIdCardPending24h: true,
              ),
            ),
          ),
          authRepositoryProvider.overrideWith(
            (ref) => MockAuthRepository(
              readEnv: () => ref.read(mockEnvProvider),
              initialVerified: false,
            ),
          ),
        ],
        child: const UniBookApp(initialLocation: AppRoutes.home),
      ),
    );
    await tester.pumpAndSettle();

    final topBar = tester.widget<UniBookTopBar>(find.byType(UniBookTopBar));
    expect(topBar.isCampusVerified, isFalse);

    await tester.tap(find.text('Tin nhắn'));
    await tester.pumpAndSettle();

    expect(find.byType(UnverifiedActionGateSheet), findsOneWidget);
    expect(find.byType(InboxHost), findsNothing);
  });

  testWidgets('AUD-20: GoRouter.redirect enforces auth and verification in live mode',
      (tester) async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    dio.httpClientAdapter = _Adapter((options) async {
      if (options.path == '/api/v1/auth/me') {
        return _json(<String, Object?>{
          'startupState': 'AUTHENTICATED',
          'hasCompletedOnboarding': true,
          'isVerifiedStudent': false,
          'isIdCardPending24h': true,
        }, 200);
      }
      if (options.path == '/api/v1/universities' ||
          options.path == '/api/v1/campuses' ||
          options.path == '/api/v1/courses' ||
          options.path.contains('/courses') && options.path.contains('/universities') ||
          options.path == '/api/v1/listings/recommendations' ||
          options.path == '/api/v1/me/listings' ||
          options.path == '/api/v1/me/favorites') {
        return _json(<Object?>[], 200);
      }
      if (options.path == '/api/v1/listings/feed') {
        return _json(<String, Object?>{
          'items': <Object?>[],
          'totalCampusBooks': 0,
          'nextSemesterMatchCount': 0,
        }, 200);
      }
      return _json(<String, Object?>{}, 200);
    });

    final client = ApiClient(
      tokenStorage: InMemoryTokenStorage(initialAccessToken: 'jwt-unverified'),
      dio: dio,
      refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
    );

    final container = ProviderContainer(
      overrides: [
        mockEnvProvider.overrideWith(
          () => _PresetMockEnvNotifier(
            const MockEnvironmentConfig(useMockApi: false),
          ),
        ),
        tokenStorageProvider.overrideWithValue(client.tokenStorage),
        apiClientProvider.overrideWithValue(client),
      ],
    );
    addTearDown(container.dispose);

    await tester.runAsync(() async {
      await container.read(sessionBootstrapControllerProvider.future);
    });
    final router = container.read(uniBookRouterFamilyProvider(AppRoutes.home));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.runAsync(() async {
      router.go(AppRoutes.myStorefront);
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      AppRoutes.authIdCardPending,
    );

    // Guest read-only redirected back to /home on protected routes.
    final guestStorage = InMemoryTokenStorage(initialGuestReadOnly: true);
    final guestClient = ApiClient(
      tokenStorage: guestStorage,
      dio: dio,
      refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
    );
    final guestContainer = ProviderContainer(
      overrides: [
        mockEnvProvider.overrideWith(
          () => _PresetMockEnvNotifier(
            const MockEnvironmentConfig(useMockApi: false),
          ),
        ),
        tokenStorageProvider.overrideWithValue(guestStorage),
        apiClientProvider.overrideWithValue(guestClient),
      ],
    );
    addTearDown(guestContainer.dispose);

    await tester.runAsync(() async {
      await guestContainer.read(sessionBootstrapControllerProvider.future);
    });
    final guestRouter =
        guestContainer.read(uniBookRouterFamilyProvider(AppRoutes.home));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: guestContainer,
        child: MaterialApp.router(routerConfig: guestRouter),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() async {
      guestRouter.go(AppRoutes.listingCreate);
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      guestRouter.routerDelegate.currentConfiguration.uri.path,
      AppRoutes.home,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
