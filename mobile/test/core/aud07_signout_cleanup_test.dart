import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unibook_mobile/core/network/network.dart';
import 'package:unibook_mobile/features/auth/domain/auth_repository.dart';
import 'package:unibook_mobile/features/auth/presentation/auth_providers.dart';
import 'package:unibook_mobile/features/book_detail/presentation/book_detail_providers.dart';
import 'package:unibook_mobile/features/discovery/domain/discovery_repository.dart'
    as disc;
import 'package:unibook_mobile/features/discovery/presentation/discovery_providers.dart';
import 'package:unibook_mobile/features/listing_wizard/domain/listing_wizard_repository.dart';
import 'package:unibook_mobile/features/listing_wizard/presentation/listing_wizard_providers.dart';
import 'package:unibook_mobile/features/profile_storefront/domain/profile_storefront_repository.dart';
import 'package:unibook_mobile/features/profile_storefront/presentation/profile_storefront_providers.dart';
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

void main() {
  test('AUD-07: signOutToWelcome calls /auth/logout, awaits clearTokens, and clears caches',
      () async {
    var logoutCalled = false;
    String? authHeader;
    final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    mainDio.httpClientAdapter = _Adapter((options) async {
      if (options.path == '/api/v1/auth/logout') {
        logoutCalled = true;
        authHeader = options.headers['Authorization']?.toString();
        return _json(<String, Object?>{'revoked': true}, 200);
      }
      if (options.path == '/api/v1/auth/me') {
        return _json(<String, Object?>{
          'startupState': 'AUTHENTICATED',
          'hasCompletedOnboarding': true,
          'isVerifiedStudent': true,
        }, 200);
      }
      return _json(<Object?>[], 200);
    });

    final tokenStorage = InMemoryTokenStorage(
      initialAccessToken: 'access-user-a',
      initialRefreshToken: 'refresh-user-a',
    );
    final client = ApiClient(
      tokenStorage: tokenStorage,
      dio: mainDio,
      refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
    );

    final container = ProviderContainer(
      overrides: [
        mockEnvProvider.overrideWith(_LiveMockEnvNotifier.new),
        tokenStorageProvider.overrideWithValue(tokenStorage),
        apiClientProvider.overrideWithValue(client),
      ],
    );
    addTearDown(container.dispose);

    // Populate user-scoped caches and local stores for User A.
    container.read(localDraftStorageProvider).saveAuthDraft(
          AuthDraft(
            mode: AuthFormMode.register,
            universityId: 'hcmut',
            email: 'a@hcmut.edu.vn',
            mssv: '2210001',
            savedAt: DateTime(2026, 12, 1),
          ),
        );
    container.read(localDiscoveryCacheProvider).saveCachedListings(
          const <disc.ListingSummary>[
            disc.ListingSummary(
              id: 'bk-a',
              courseCode: 'CO2003',
              title: 'Sách A',
              coverShortTitle: 'CO2003',
              coverSubtitle: 'HCMUT',
              paletteName: 'blue',
              mode: disc.ListingExchangeMode.sell,
              priceVnd: 50000,
              conditionPercent: 90,
              highlightLabel: 'Ít đánh dấu (1 mục)',
              sellerName: 'User A',
              sellerInitials: 'UA',
              sellerRating: 5.0,
              campusId: 'cs1',
            ),
          ],
        );
    container.read(localProfileCacheProvider).saveProfile(
          const StudentProfileSummary(
            userId: 'user-a',
            displayName: 'User A',
            initials: 'UA',
            universityBadge: 'HCMUT',
            isVerified: true,
            ratingAvg: 5.0,
            reviewCount: 1,
            semesterLabel: 'HK2',
            activeCount: 1,
            soldCount: 0,
            favoriteCount: 1,
            featuredListingTitle: 'Sách A',
            featuredCourseCode: 'CO2003',
            featuredPriceLabel: '50.000đ',
            featuredConditionPercent: 90,
          ),
        );
    container.read(favoritesStoreProvider).setFavorite('bk-a', true);
    container.read(sharedFavoriteIdsProvider.notifier).setFavorite('bk-a', true);
    container.read(localListingDraftStoreProvider).saveDraft(
          ListingWizardDraft(
            draftId: 'draft-a',
            courseCode: 'CO2003',
            title: 'Nháp A',
            updatedAt: DateTime(2026, 12, 1),
          ),
        );

    await container.read(sessionBootstrapControllerProvider.future);
    await container
        .read(sessionBootstrapControllerProvider.notifier)
        .signOutToWelcome();

    expect(logoutCalled, isTrue);
    expect(authHeader, 'Bearer access-user-a');
    expect(await tokenStorage.readAccessToken(), isNull);
    expect(await tokenStorage.readRefreshToken(), isNull);
    expect(container.read(localDraftStorageProvider).loadAuthDraft(), isNull);
    expect(
      container.read(localDiscoveryCacheProvider).loadCachedListings(),
      isEmpty,
    );
    expect(container.read(localProfileCacheProvider).readProfile(), isNull);
    expect(container.read(favoritesStoreProvider).ids, isEmpty);
    expect(container.read(localListingDraftStoreProvider).loadDrafts(), isEmpty);

    final status = container.read(sessionBootstrapControllerProvider).asData?.value;
    expect(status?.startupState, SessionStartupState.firstLaunch);
    expect(status?.isVerifiedStudent, isFalse);
  });

  test('AUD-07: signOutToWelcome still clears tokens when /auth/logout returns 503',
      () async {
    final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    mainDio.httpClientAdapter = _Adapter((options) async {
      if (options.path == '/api/v1/auth/logout') {
        return _json(<String, Object?>{'message': 'Down'}, 503);
      }
      return _json(<String, Object?>{
        'startupState': 'AUTHENTICATED',
        'hasCompletedOnboarding': true,
        'isVerifiedStudent': true,
      }, 200);
    });
    final tokenStorage = InMemoryTokenStorage(
      initialAccessToken: 'access-user-a',
      initialRefreshToken: 'refresh-user-a',
    );
    final client = ApiClient(
      tokenStorage: tokenStorage,
      dio: mainDio,
      refreshDio: Dio(BaseOptions(baseUrl: 'http://localhost:8080')),
    );
    final container = ProviderContainer(
      overrides: [
        mockEnvProvider.overrideWith(_LiveMockEnvNotifier.new),
        tokenStorageProvider.overrideWithValue(tokenStorage),
        apiClientProvider.overrideWithValue(client),
      ],
    );
    addTearDown(container.dispose);

    await container.read(sessionBootstrapControllerProvider.future);
    await container
        .read(sessionBootstrapControllerProvider.notifier)
        .signOutToWelcome();

    expect(await tokenStorage.readAccessToken(), isNull);
    expect(await tokenStorage.readRefreshToken(), isNull);
  });
}
