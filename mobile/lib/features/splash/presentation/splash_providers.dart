import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/mock_environment.dart';
import '../data/mock_session_bootstrap_repository.dart';
import '../data/remote_session_bootstrap_repository.dart';
import '../domain/session_bootstrap_repository.dart';

/// DI boundary for OS notification permissions (ADR-0001).
///
/// Swap or override with a platform adapter (e.g., `permission_handler` /
/// `firebase_messaging`) when integrating native push notifications.
final notificationPermissionAdapterProvider =
    Provider<NotificationPermissionAdapter>((ref) {
  return MockNotificationPermissionAdapter();
});

/// MOCK-API [M-APP-01]: Điểm chuyển mạch DI duy nhất cho [SessionBootstrapRepository].
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-app-01
/// Contract: `docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-app-01`
final sessionBootstrapRepositoryProvider =
    Provider<SessionBootstrapRepository>((ref) {
  final useMockApi = ref.watch(mockEnvProvider.select((env) => env.useMockApi));
  final notificationAdapter = ref.watch(notificationPermissionAdapterProvider);

  if (useMockApi) {
    return MockSessionBootstrapRepository(
      ref,
      notificationAdapter: notificationAdapter,
    );
  }

  return RemoteSessionBootstrapRepository(
    ref.watch(apiClientProvider),
    notificationAdapter: notificationAdapter,
  );
});

/// Coordinates Cluster 1 startup session checks, onboarding completion,
/// guest read-only entry, and notification permission requests.
class SessionBootstrapController
    extends AsyncNotifier<SessionBootstrapStatus> {
  SessionBootstrapRepository get _repository =>
      ref.read(sessionBootstrapRepositoryProvider);

  @override
  Future<SessionBootstrapStatus> build() async {
    return ref.watch(sessionBootstrapRepositoryProvider).checkSession();
  }

  /// Re-evaluates the startup session against [SessionBootstrapRepository].
  Future<void> refreshSession() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repository.checkSession());
  }

  /// Marks onboarding as completed and updates state immediately without
  /// triggering a blocking loading flash (`FLOW-01`).
  Future<void> completeOnboarding() async {
    await _repository.completeOnboarding();
    if (!ref.mounted) return;
    final current = state.asData?.value ?? const SessionBootstrapStatus();
    state = AsyncData(current.copyWith(hasCompletedOnboarding: true));
  }

  /// Enters read-only guest preview mode (`02-01` -> `03-01`).
  Future<void> enterGuestReadOnly() async {
    await _repository.enterGuestReadOnly();
    if (!ref.mounted) return;
    final current = state.asData?.value ?? const SessionBootstrapStatus();
    state = AsyncData(
      current.copyWith(
        startupState: SessionStartupState.guestReadOnly,
        hasCompletedOnboarding: true,
        isVerifiedStudent: false,
      ),
    );
  }

  /// Requests OS notification permission and updates the bootstrap state.
  Future<bool> requestNotificationPermission() async {
    final granted = await _repository.requestNotifications();
    if (!ref.mounted) return granted;
    final current = state.asData?.value ?? const SessionBootstrapStatus();
    state = AsyncData(
      current.copyWith(notificationPermissionGranted: granted),
    );
    return granted;
  }

  /// Updates the debug startup state and refreshes the session snapshot.
  Future<void> setDebugStartupState(SessionStartupState targetState) async {
    _repository.setDebugStartupState(targetState);
    await refreshSession();
  }

  /// Marks the active session as pending Student ID Card review (`02-10`, `24h`)
  /// while keeping `/home` in read-only mode (`FLOW-07`, `ST-09`).
  Future<void> markIdCardPending24h({String? campusName}) async {
    await _repository.enterGuestReadOnly();
    if (!ref.mounted) return;
    final current = state.asData?.value ?? const SessionBootstrapStatus();
    state = AsyncData(
      current.copyWith(
        startupState: SessionStartupState.guestReadOnly,
        hasCompletedOnboarding: true,
        isVerifiedStudent: false,
        isIdCardPending24h: true,
        campusName: campusName ?? current.campusName,
      ),
    );
  }

  /// Clears pending Student ID Card review flag when cancelled (`M-AUTH-07`).
  void clearIdCardPending() {
    final current = state.asData?.value ?? const SessionBootstrapStatus();
    state = AsyncData(
      current.copyWith(
        isIdCardPending24h: false,
      ),
    );
  }

  /// Marks the active session as a Verified Student after OTP or ID Card
  /// approval (`02-04`) without triggering a blocking reload.
  void markStudentVerified({String? campusName}) {
    _repository.setDebugStartupState(SessionStartupState.authenticated);
    final current = state.asData?.value ?? const SessionBootstrapStatus();
    state = AsyncData(
      current.copyWith(
        startupState: SessionStartupState.authenticated,
        hasCompletedOnboarding: true,
        isVerifiedStudent: true,
        isIdCardPending24h: false,
        campusName: campusName ?? current.campusName,
      ),
    );
  }

  /// Signs out of the active session back to Welcome (`08-02`).
  void signOutToWelcome() {
    _repository.setDebugStartupState(SessionStartupState.firstLaunch);
    final current = state.asData?.value ?? const SessionBootstrapStatus();
    state = AsyncData(
      current.copyWith(
        startupState: SessionStartupState.firstLaunch,
        isVerifiedStudent: false,
        isIdCardPending24h: false,
        clearCampusName: true,
      ),
    );
  }
}

/// Global Riverpod provider exposing [SessionBootstrapStatus] and its
/// [SessionBootstrapController] actions for Splash, Onboarding, and Welcome.
final sessionBootstrapControllerProvider =
    AsyncNotifierProvider<SessionBootstrapController, SessionBootstrapStatus>(
  SessionBootstrapController.new,
);
