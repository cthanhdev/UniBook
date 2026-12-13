import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unibook_mobile/core/network/network.dart';
import 'package:unibook_mobile/features/discovery/domain/discovery_repository.dart';
import 'package:unibook_mobile/features/discovery/presentation/discovery_providers.dart';
import 'package:unibook_mobile/features/listing_wizard/presentation/listing_wizard_providers.dart';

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
  test('AUD-04: courseCode regex enforces 4-16 alphanumeric and ListingWizardController debounces price-guide',
      () async {
    expect(isValidCourseCode('CO2'), isFalse);
    expect(isValidCourseCode('CO-2003'), isFalse);
    expect(isValidCourseCode('co2003'), isTrue);
    expect(isValidCourseCode('A' * 17), isFalse);

    final priceGuideCalls = <String>[];
    final mainDio = Dio(BaseOptions(baseUrl: 'http://localhost:8080'));
    mainDio.httpClientAdapter = _Adapter((options) async {
      if (options.path.endsWith('/price-guide')) {
        priceGuideCalls.add(options.path);
        if (options.path.contains('FAIL422')) {
          return _json(<String, Object?>{'message': 'Invalid course'}, 422);
        }
        return _json(<String, Object?>{
          'courseCode': 'CO3001',
          'courseName': 'Software Engineering',
          'minVnd': 30000,
          'maxVnd': 70000,
          'suggestedVnd': 50000,
          'demandCount': 12,
        }, 200);
      }
      return _json(<Object?>[], 200);
    });

    final client = ApiClient(
      tokenStorage: InMemoryTokenStorage(initialAccessToken: 'jwt'),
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

    final wizCtrl = container.read(listingWizardControllerProvider.notifier);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    priceGuideCalls.clear();

    // Typing < 4 characters must NOT fire any price-guide requests.
    wizCtrl.setCourseCode('C');
    wizCtrl.setCourseCode('CO');
    wizCtrl.setCourseCode('CO3');
    expect(wizCtrl.validateAndAdvanceStep1(), isFalse);
    expect(
      container.read(listingWizardControllerProvider).validationErrors['courseCode'],
      isNotNull,
    );

    // Rapid typing valid codes debounces to a single call for CO3001.
    wizCtrl.setCourseCode('CO30');
    wizCtrl.setCourseCode('CO300');
    wizCtrl.setCourseCode('CO3001');
    await Future<void>.delayed(const Duration(milliseconds: 310));
    for (var i = 0;
        i < 40 &&
            container
                    .read(listingWizardControllerProvider)
                    .priceGuide
                    ?.courseCode !=
                'CO3001';
        i++) {
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    expect(priceGuideCalls, <String>['/api/v1/courses/CO3001/price-guide']);
    expect(
      container.read(listingWizardControllerProvider).priceGuide?.courseCode,
      'CO3001',
    );

    // Non-offline AppApiException (422) from price-guide must not throw unhandled.
    await expectLater(wizCtrl.loadPriceGuide('FAIL422'), completes);

    // DiscoveryController rejects 3-char codes locally in 07-07.
    final discCtrl = container.read(discoveryControllerProvider.notifier);
    discCtrl.addCourseCodeLocal('CO2');
    expect(
      container.read(discoveryControllerProvider).settings.courseCodes.contains('CO2'),
      isFalse,
    );
    discCtrl.addCourseCodeLocal('co3001');
    expect(
      container.read(discoveryControllerProvider).settings.courseCodes.contains('CO3001'),
      isTrue,
    );
  });
}
