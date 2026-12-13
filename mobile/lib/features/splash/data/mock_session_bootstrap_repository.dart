import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../domain/session_bootstrap_repository.dart';

/// In-memory mock implementation of [NotificationPermissionAdapter] for
/// Cluster 1 onboarding and QA without invoking native OS permission dialogs.
class MockNotificationPermissionAdapter
    implements NotificationPermissionAdapter {
  /// Creates a [MockNotificationPermissionAdapter].
  MockNotificationPermissionAdapter({
    bool initialGranted = false,
    this.grantOnRequest = true,
  }) : _granted = initialGranted;

  bool _granted;

  /// Controls the result returned when [requestPermission] is invoked.
  final bool grantOnRequest;

  @override
  Future<bool> hasPermission() async => _granted;

  @override
  Future<bool> requestPermission() async {
    _granted = grantOnRequest;
    return _granted;
  }
}

/// MOCK-API [M-APP-01]: Giả lập kiểm tra phiên khởi động (GET /api/v1/auth/me) và lưu cờ onboarding/quyền thông báo.
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-app-01
/// Contract: `docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-app-01`
/// Swap target: `RemoteSessionBootstrapRepository` -> `GET /api/v1/auth/me` & `PATCH /api/v1/students/me/preferences`
class MockSessionBootstrapRepository implements SessionBootstrapRepository {
  /// Creates a [MockSessionBootstrapRepository] backed by [mockEnvProvider]
  /// and a [NotificationPermissionAdapter].
  MockSessionBootstrapRepository(
    this._ref, {
    required this.notificationAdapter,
    SessionBootstrapStatus initialStatus = const SessionBootstrapStatus(),
  }) : _status = initialStatus;

  static const String _defaultCampusName = 'Cơ sở 1 — Lý Thường Kiệt';

  final Ref _ref;

  /// Platform-agnostic notification permission boundary (ADR-0001).
  final NotificationPermissionAdapter notificationAdapter;
  SessionBootstrapStatus _status;

  /// MOCK-API [M-APP-01]: Kiểm tra phiên khởi động (`GET /api/v1/auth/me`).
  /// Contract: `docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-app-01`
  @override
  Future<SessionBootstrapStatus> checkSession() async {
    final env = _ref.read(mockEnvProvider);
    final hasNotificationPermission =
        await notificationAdapter.hasPermission();

    try {
      return await runMockCall<SessionBootstrapStatus>(
        env,
        () async {
          _status = _status.copyWith(
            notificationPermissionGranted: hasNotificationPermission,
          );
          return _status;
        },
        requiresAuth: true,
      );
    } on SessionExpired401Exception {
      // Fallback gracefully to firstLaunch/welcome instead of blocking Splash (FLOW-01).
      _status = _status.copyWith(
        startupState: SessionStartupState.firstLaunch,
        isVerifiedStudent: false,
        notificationPermissionGranted: hasNotificationPermission,
        clearCampusName: true,
      );
      return _status;
    }
  }

  /// MOCK-API [M-APP-01]: Đánh dấu đã hoàn tất hoặc bỏ qua Onboarding (`PATCH /api/v1/students/me/preferences`).
  /// Contract: `docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-app-01`
  @override
  Future<void> completeOnboarding() async {
    final env = _ref.read(mockEnvProvider);
    _status = _status.copyWith(hasCompletedOnboarding: true);

    try {
      await runMockCall<void>(
        env,
        () async {},
        requiresAuth: false,
      );
    } on OfflineException {
      // Keep local onboarding flag even when offline so Onboarding never dead-ends (FLOW-01).
    }
  }

  /// MOCK-API [M-APP-01]: Chuyển sang chế độ xem thử chỉ đọc (`02-01` -> `03-01`).
  /// Contract: `docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-app-01`
  @override
  Future<void> enterGuestReadOnly() async {
    final env = _ref.read(mockEnvProvider);
    _status = _status.copyWith(
      startupState: SessionStartupState.guestReadOnly,
      hasCompletedOnboarding: true,
      isVerifiedStudent: false,
      campusName: _status.campusName ?? _defaultCampusName,
    );

    try {
      await runMockCall<void>(
        env,
        () async {},
        requiresAuth: false,
      );
    } on OfflineException {
      // Guest preview transition remains available locally without network (FLOW-01).
    }
  }

  /// MOCK-API [M-APP-01]: Xin quyền thông báo đẩy qua adapter và đồng bộ preference (`PATCH /api/v1/students/me/preferences`).
  /// Contract: `docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-app-01`
  @override
  Future<bool> requestNotifications() async {
    final env = _ref.read(mockEnvProvider);
    final granted = await notificationAdapter.requestPermission();
    _status = _status.copyWith(notificationPermissionGranted: granted);

    try {
      await runMockCall<bool>(
        env,
        () async => granted,
        requiresAuth: false,
      );
    } on OfflineException {
      // Preserve local OS permission result even if remote preference sync fails offline.
    }

    return granted;
  }

  @override
  Future<void> signOut() async {
    setDebugStartupState(SessionStartupState.firstLaunch);
  }

  @override
  void setDebugStartupState(SessionStartupState state) {
    switch (state) {
      case SessionStartupState.firstLaunch:
        _status = _status.copyWith(
          startupState: SessionStartupState.firstLaunch,
          hasCompletedOnboarding: false,
          isVerifiedStudent: false,
          clearCampusName: true,
        );
      case SessionStartupState.authenticated:
        _status = _status.copyWith(
          startupState: SessionStartupState.authenticated,
          hasCompletedOnboarding: true,
          isVerifiedStudent: true,
          campusName: _status.campusName ?? _defaultCampusName,
        );
      case SessionStartupState.guestReadOnly:
        _status = _status.copyWith(
          startupState: SessionStartupState.guestReadOnly,
          hasCompletedOnboarding: true,
          isVerifiedStudent: false,
          campusName: _status.campusName ?? _defaultCampusName,
        );
    }
  }
}
