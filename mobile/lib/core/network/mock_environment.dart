import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_config.dart';
import 'mock_exceptions.dart';

/// Immutable configuration controlling mock repository execution and fault
/// injection for Anti-Stuck & Rollback QA across UniBook Mobile.
///
/// See `docs/api/FE-MOCK-TO-BE-CONTRACT.md#mock-environment-config` for how
/// mock repositories transition to Spring Boot / STOMP / MinIO implementations.
@immutable
class MockEnvironmentConfig {
  /// Creates a [MockEnvironmentConfig] with safe defaults for local UI development.
  const MockEnvironmentConfig({
    this.useMockApi = ApiConfig.defaultUseMockApi,
    this.simulatedLatency = const Duration(milliseconds: 250),
    this.simulateOffline = false,
    this.simulateUploadTimeout15s = false,
    this.simulate401Expired = false,
    this.simulate403Unverified = false,
    this.simulateOtpLockout = false,
  });

  /// Whether feature repository providers resolve to local mock implementations.
  final bool useMockApi;

  /// Artificial round-trip delay applied by [runMockCall] to exercise skeletons
  /// and `<100ms` Optimistic UI / idempotency locks.
  final Duration simulatedLatency;

  /// Forces [runMockCall] to throw [OfflineException] (`ST-08`).
  final bool simulateOffline;

  /// Instructs upload mock calls (e.g., ID card / listing WebP upload) to
  /// trigger [Timeout15sException] (`FLOW-03`, `05-06`).
  final bool simulateUploadTimeout15s;

  /// Forces authenticated [runMockCall] calls (`requiresAuth: true`) to throw
  /// [SessionExpired401Exception] (`FLOW-11`, `02-12`).
  final bool simulate401Expired;

  /// Forces verified-student [runMockCall] calls (`requiresVerified: true`) to
  /// throw [Unverified403Exception] (`ST-09`, `02-13`).
  final bool simulate403Unverified;

  /// Instructs OTP verification mock calls to throw [RateLimitLockedException]
  /// with a 15-minute cooldown (`SEC-03`, `02-12`).
  final bool simulateOtpLockout;

  /// Returns a copy of this config with the provided fields replaced.
  MockEnvironmentConfig copyWith({
    bool? useMockApi,
    Duration? simulatedLatency,
    bool? simulateOffline,
    bool? simulateUploadTimeout15s,
    bool? simulate401Expired,
    bool? simulate403Unverified,
    bool? simulateOtpLockout,
  }) {
    return MockEnvironmentConfig(
      useMockApi: useMockApi ?? this.useMockApi,
      simulatedLatency: simulatedLatency ?? this.simulatedLatency,
      simulateOffline: simulateOffline ?? this.simulateOffline,
      simulateUploadTimeout15s:
          simulateUploadTimeout15s ?? this.simulateUploadTimeout15s,
      simulate401Expired: simulate401Expired ?? this.simulate401Expired,
      simulate403Unverified:
          simulate403Unverified ?? this.simulate403Unverified,
      simulateOtpLockout: simulateOtpLockout ?? this.simulateOtpLockout,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MockEnvironmentConfig &&
        other.useMockApi == useMockApi &&
        other.simulatedLatency == simulatedLatency &&
        other.simulateOffline == simulateOffline &&
        other.simulateUploadTimeout15s == simulateUploadTimeout15s &&
        other.simulate401Expired == simulate401Expired &&
        other.simulate403Unverified == simulate403Unverified &&
        other.simulateOtpLockout == simulateOtpLockout;
  }

  @override
  int get hashCode => Object.hash(
        useMockApi,
        simulatedLatency,
        simulateOffline,
        simulateUploadTimeout15s,
        simulate401Expired,
        simulate403Unverified,
        simulateOtpLockout,
      );

  @override
  String toString() {
    return 'MockEnvironmentConfig('
        'useMockApi: $useMockApi, '
        'simulatedLatency: ${simulatedLatency.inMilliseconds}ms, '
        'simulateOffline: $simulateOffline, '
        'simulateUploadTimeout15s: $simulateUploadTimeout15s, '
        'simulate401Expired: $simulate401Expired, '
        'simulate403Unverified: $simulate403Unverified, '
        'simulateOtpLockout: $simulateOtpLockout'
        ')';
  }
}

/// Manages runtime updates to [MockEnvironmentConfig] for QA toggles and tests.
class MockEnvironmentNotifier extends Notifier<MockEnvironmentConfig> {
  @override
  MockEnvironmentConfig build() => const MockEnvironmentConfig();

  /// Replaces the entire [MockEnvironmentConfig].
  void setConfig(MockEnvironmentConfig config) {
    state = config;
  }

  /// Updates the current config using an [updater] callback.
  void update(
    MockEnvironmentConfig Function(MockEnvironmentConfig current) updater,
  ) {
    state = updater(state);
  }

  /// Resets all flags back to the default [MockEnvironmentConfig].
  void reset() {
    state = const MockEnvironmentConfig();
  }

  /// Sets [MockEnvironmentConfig.useMockApi].
  void setUseMockApi(bool value) {
    state = state.copyWith(useMockApi: value);
  }

  /// Sets [MockEnvironmentConfig.simulatedLatency].
  void setSimulatedLatency(Duration latency) {
    state = state.copyWith(simulatedLatency: latency);
  }

  /// Sets [MockEnvironmentConfig.simulateOffline].
  void setSimulateOffline(bool value) {
    state = state.copyWith(simulateOffline: value);
  }

  /// Sets [MockEnvironmentConfig.simulateUploadTimeout15s].
  void setSimulateUploadTimeout15s(bool value) {
    state = state.copyWith(simulateUploadTimeout15s: value);
  }

  /// Sets [MockEnvironmentConfig.simulate401Expired].
  void setSimulate401Expired(bool value) {
    state = state.copyWith(simulate401Expired: value);
  }

  /// Sets [MockEnvironmentConfig.simulate403Unverified].
  void setSimulate403Unverified(bool value) {
    state = state.copyWith(simulate403Unverified: value);
  }

  /// Sets [MockEnvironmentConfig.simulateOtpLockout].
  void setSimulateOtpLockout(bool value) {
    state = state.copyWith(simulateOtpLockout: value);
  }
}

/// Global Riverpod provider exposing [MockEnvironmentConfig] and its
/// [MockEnvironmentNotifier] controls.
final mockEnvProvider =
    NotifierProvider<MockEnvironmentNotifier, MockEnvironmentConfig>(
  MockEnvironmentNotifier.new,
);

/// Executes a mock repository [action] after applying [env.simulatedLatency]
/// and enforcing simulated network/auth/verification fault gates.
///
/// Fault precedence:
/// 1. [MockEnvironmentConfig.simulateOffline] -> throws [OfflineException].
/// 2. [requiresAuth] && [MockEnvironmentConfig.simulate401Expired] -> throws
///    [SessionExpired401Exception].
/// 3. [requiresVerified] && [MockEnvironmentConfig.simulate403Unverified] ->
///    throws [Unverified403Exception].
Future<T> runMockCall<T>(
  MockEnvironmentConfig env,
  Future<T> Function() action, {
  bool requiresAuth = true,
  bool requiresVerified = false,
}) async {
  if (env.simulatedLatency > Duration.zero) {
    await Future<void>.delayed(env.simulatedLatency);
  }

  if (env.simulateOffline) {
    throw const OfflineException();
  }
  if (requiresAuth && env.simulate401Expired) {
    throw const SessionExpired401Exception();
  }
  if (requiresVerified && env.simulate403Unverified) {
    throw const Unverified403Exception();
  }

  return action();
}
