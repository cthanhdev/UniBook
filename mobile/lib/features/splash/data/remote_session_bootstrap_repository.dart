import 'dart:async';

import '../../../core/network/api_client.dart';
import '../../../core/network/mock_exceptions.dart';
import '../domain/session_bootstrap_repository.dart';

/// Spring Boot implementation of [SessionBootstrapRepository] (`M-APP-01`).
class RemoteSessionBootstrapRepository implements SessionBootstrapRepository {
  /// Creates a [RemoteSessionBootstrapRepository] backed by [ApiClient].
  RemoteSessionBootstrapRepository(
    this._apiClient, {
    required this.notificationAdapter,
  });

  final ApiClient _apiClient;

  /// Platform-agnostic notification permission boundary (`ADR-0001`).
  final NotificationPermissionAdapter notificationAdapter;

  @override
  Future<SessionBootstrapStatus> checkSession() async {
    final hasNotificationPermission = await notificationAdapter.hasPermission();
    final isGuest = await _apiClient.tokenStorage.isGuestReadOnly();
    final accessToken = await _apiClient.tokenStorage.readAccessToken();
    final hasToken = accessToken != null && accessToken.isNotEmpty;

    if (!hasToken && isGuest) {
      return SessionBootstrapStatus(
        startupState: SessionStartupState.guestReadOnly,
        hasCompletedOnboarding: true,
        isVerifiedStudent: false,
        notificationPermissionGranted: hasNotificationPermission,
      );
    }

    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        '/api/v1/auth/me',
      );
      final data = response.data ?? const <String, dynamic>{};
      final rawState = (data['startupState'] as String? ?? 'FIRST_LAUNCH')
          .toUpperCase();
      var startupState = switch (rawState) {
        'AUTHENTICATED' => SessionStartupState.authenticated,
        'GUEST_READ_ONLY' => SessionStartupState.guestReadOnly,
        _ => SessionStartupState.firstLaunch,
      };
      if (isGuest && startupState == SessionStartupState.firstLaunch) {
        startupState = SessionStartupState.guestReadOnly;
      }

      final isVerified = data['isVerifiedStudent'] as bool? ?? false;
      await _apiClient.tokenStorage.setLastKnownVerified(isVerified);

      return SessionBootstrapStatus(
        startupState: startupState,
        hasCompletedOnboarding:
            (data['hasCompletedOnboarding'] as bool? ?? false) || isGuest,
        isVerifiedStudent: isVerified,
        isIdCardPending24h: data['isIdCardPending24h'] as bool? ?? false,
        notificationPermissionGranted:
            (data['notificationPermissionGranted'] as bool? ?? false) ||
                hasNotificationPermission,
        campusName: data['campusName'] as String?,
      );
    } on SessionExpired401Exception {
      await _apiClient.tokenStorage.setLastKnownVerified(false);
      return SessionBootstrapStatus(
        startupState: isGuest
            ? SessionStartupState.guestReadOnly
            : SessionStartupState.firstLaunch,
        hasCompletedOnboarding: isGuest,
        isVerifiedStudent: false,
        notificationPermissionGranted: hasNotificationPermission,
      );
    } on AppApiException catch (error) {
      if (error is! OfflineException &&
          error is! Timeout15sException &&
          error is! ServerApiException) {
        rethrow;
      }
      final lastKnownVerified = hasToken
          ? await _apiClient.tokenStorage.readLastKnownVerified()
          : false;
      return SessionBootstrapStatus(
        startupState: hasToken
            ? SessionStartupState.authenticated
            : (isGuest
                ? SessionStartupState.guestReadOnly
                : SessionStartupState.firstLaunch),
        hasCompletedOnboarding: hasToken || isGuest,
        isVerifiedStudent: lastKnownVerified,
        notificationPermissionGranted: hasNotificationPermission,
      );
    }
  }

  @override
  Future<void> completeOnboarding() async {
    await _patchPreferencesIfAuthenticated(
      const <String, dynamic>{'hasCompletedOnboarding': true},
    );
  }

  @override
  Future<void> enterGuestReadOnly() async {
    await _apiClient.tokenStorage.setGuestReadOnly(true);
    await _patchPreferencesIfAuthenticated(
      const <String, dynamic>{'hasCompletedOnboarding': true},
    );
  }

  @override
  Future<bool> requestNotifications() async {
    final granted = await notificationAdapter.requestPermission();
    await _patchPreferencesIfAuthenticated(
      <String, dynamic>{'notificationPermissionGranted': granted},
    );
    return granted;
  }

  @override
  Future<void> signOut() async {
    try {
      final token = await _apiClient.tokenStorage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        await _apiClient.post<void>('/api/v1/auth/logout');
      }
    } on AppApiException {
      // Best-effort server session revocation; always clear local tokens below.
    } on Exception {
      // Never block local sign-out if network fails.
    } finally {
      await _apiClient.tokenStorage.clearTokens();
      await _apiClient.tokenStorage.setGuestReadOnly(false);
    }
  }

  @override
  void setDebugStartupState(SessionStartupState state) {
    switch (state) {
      case SessionStartupState.firstLaunch:
        unawaited(_apiClient.tokenStorage.clearTokens());
        unawaited(_apiClient.tokenStorage.setGuestReadOnly(false));
      case SessionStartupState.authenticated:
        unawaited(_apiClient.tokenStorage.setGuestReadOnly(false));
      case SessionStartupState.guestReadOnly:
        unawaited(_apiClient.tokenStorage.setGuestReadOnly(true));
    }
  }

  Future<void> _patchPreferencesIfAuthenticated(
    Map<String, dynamic> payload,
  ) async {
    final token = await _apiClient.tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) {
      return;
    }
    try {
      await _apiClient.patch<void>(
        '/api/v1/students/me/preferences',
        data: payload,
      );
    } on AppApiException {
      // Preserve local onboarding/notification progress if session expired or offline.
    }
  }
}
