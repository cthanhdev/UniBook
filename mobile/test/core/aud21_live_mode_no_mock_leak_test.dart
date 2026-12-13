import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unibook_mobile/core/network/network.dart';
import 'package:unibook_mobile/features/discovery/presentation/discovery_providers.dart';
import 'package:unibook_mobile/features/listing_wizard/presentation/listing_wizard_providers.dart';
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
  test('AUD-21: live mode starts with zero mock favorites/drafts/profile cache and ProfileHubController avoids refetching on favorite toggle',
      () async {
    var profileFetchCount = 0;
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    dio.httpClientAdapter = _Adapter((options) async {
      if (options.path == '/api/v1/me/profile') {
        profileFetchCount += 1;
        return _json(<String, Object?>{
          'userId': 'u-real-1',
          'displayName': 'Trần Thực Tế',
          'initials': 'TT',
          'universityBadge': 'HCMUT',
          'isVerified': true,
          'ratingAvg': 4.8,
          'reviewCount': 3,
          'semesterLabel': 'HK2',
          'activeCount': 1,
          'soldCount': 0,
          'favoriteCount': 5,
        }, 200);
      }
      return _json(<String, Object?>{}, 404);
    });

    final client = ApiClient(
      tokenStorage: InMemoryTokenStorage(initialAccessToken: 'jwt-real'),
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

    // 1. Live mode starts clean without mock favorites, drafts, or seeded profile cache.
    expect(container.read(sharedFavoriteIdsProvider), isEmpty);
    expect(container.read(localProfileCacheProvider).readProfile(), isNull);
    expect(container.read(localListingDraftStoreProvider).loadDrafts(), isEmpty);

    final wizardState = container.read(listingWizardControllerProvider);
    expect(wizardState.pendingResumeDraft, isNull);
    expect(wizardState.draft.title, isEmpty);
    expect(wizardState.draft.photos, isEmpty);

    // 2. ProfileHubController loads /me/profile once and updates favoriteCount via ref.listen without refetching.
    final sub = container.listen(profileHubControllerProvider, (_, _) {});
    addTearDown(sub.close);
    while (container.read(profileHubControllerProvider).isLoading) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }

    expect(profileFetchCount, 1);
    expect(container.read(profileHubControllerProvider).summary?.favoriteCount, 5);

    container.read(sharedFavoriteIdsProvider.notifier).setFavorite('bk-live-1', true);
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(profileFetchCount, 1);
    expect(container.read(profileHubControllerProvider).isLoading, isFalse);
    expect(container.read(profileHubControllerProvider).summary?.favoriteCount, 6);

    container.read(sharedFavoriteIdsProvider.notifier).setFavorite('bk-live-1', false);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(profileFetchCount, 1);
    expect(container.read(profileHubControllerProvider).summary?.favoriteCount, 5);
  });
}
