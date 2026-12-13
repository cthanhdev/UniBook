import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unibook_mobile/core/network/mock_environment.dart';
import 'package:unibook_mobile/features/discovery/presentation/discovery_providers.dart';

class _InstantMockEnvNotifier extends MockEnvironmentNotifier {
  @override
  MockEnvironmentConfig build() =>
      const MockEnvironmentConfig(simulatedLatency: Duration.zero);
}

void main() {
  test('AUD-26: loadExploreFeed merges filtered items without wiping unrelated favoriteIds',
      () async {
    final container = ProviderContainer(
      overrides: [
        mockEnvProvider.overrideWith(_InstantMockEnvNotifier.new),
      ],
    );
    addTearDown(container.dispose);

    final ctrl = container.read(discoveryControllerProvider.notifier);
    await Future<void>.delayed(const Duration(milliseconds: 10));

    final initialFavs = Set<String>.from(
      container.read(discoveryControllerProvider).favoriteIds,
    );
    expect(initialFavs, contains('bk-co2003-01'));

    // Filter to MT2013 (which is NOT favorited). Unrelated favorites MUST remain intact.
    await ctrl.searchByCourseCode('MT2013');
    final filteredState = container.read(discoveryControllerProvider);
    expect(filteredState.feedResult.items, isNotEmpty);
    expect(
      filteredState.feedResult.items.every((item) => !item.isFavorite),
      isTrue,
    );
    expect(filteredState.favoriteIds, containsAll(initialFavs));
    expect(
      container.read(sharedFavoriteIdsProvider),
      containsAll(initialFavs),
    );
  });
}
