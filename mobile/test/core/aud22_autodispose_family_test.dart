import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unibook_mobile/core/network/mock_environment.dart';
import 'package:unibook_mobile/features/handover/presentation/handover_providers.dart';
import 'package:unibook_mobile/features/profile_storefront/domain/profile_storefront_repository.dart';
import 'package:unibook_mobile/features/profile_storefront/presentation/profile_storefront_providers.dart';
import 'package:unibook_mobile/features/safe_chat/presentation/safe_chat_providers.dart';

class _InstantMockEnvNotifier extends MockEnvironmentNotifier {
  @override
  MockEnvironmentConfig build() =>
      const MockEnvironmentConfig(simulatedLatency: Duration.zero);
}

void main() {
  test('AUD-22: family providers autoDispose after listeners detach', () async {
    final container = ProviderContainer(
      overrides: [
        mockEnvProvider.overrideWith(_InstantMockEnvNotifier.new),
      ],
    );
    addTearDown(container.dispose);

    final reviewsProvider = studentReviewsControllerProvider('usr-nam-01');
    final chatProvider = chatThreadControllerProvider('th-co2003-01');
    final handoverProvider = handoverControllerProvider('th-co2003-01');

    final s1 = container.listen(reviewsProvider, (_, _) {});
    final s2 = container.listen(chatProvider, (_, _) {});
    final s3 = container.listen(handoverProvider, (_, _) {});

    await Future<void>.delayed(const Duration(milliseconds: 25));
    expect(container.read(reviewsProvider).isLoading, isFalse);
    expect(container.read(chatProvider).isLoading, isFalse);
    expect(container.read(handoverProvider).safePoints, isNotEmpty);

    container
        .read(reviewsProvider.notifier)
        .setFilter(ReviewRoleFilter.asSeller);
    expect(container.read(reviewsProvider).filter, ReviewRoleFilter.asSeller);

    s1.close();
    s2.close();
    s3.close();
    await Future<void>.delayed(const Duration(milliseconds: 25));

    // Re-reading after all listeners closed triggers fresh initialization (was disposed).
    final r2 = container.listen(reviewsProvider, (_, _) {});
    final c2 = container.listen(chatProvider, (_, _) {});
    final h2 = container.listen(handoverProvider, (_, _) {});
    addTearDown(r2.close);
    addTearDown(c2.close);
    addTearDown(h2.close);

    expect(container.read(reviewsProvider).isLoading, isTrue);
    expect(container.read(reviewsProvider).filter, ReviewRoleFilter.all);
    expect(container.read(chatProvider).isLoading, isTrue);
    expect(container.read(handoverProvider).safePoints, isEmpty);
  });
}
