import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../domain/settings_notifications_repository.dart';

/// Deterministic mock implementation of [SettingsNotificationsRepository].
///
/// MOCK-API [M-SETT-01..05]:
/// Thay bằng Spring Boot REST/Redis implementation tại `settingsNotificationsRepositoryProvider`.
class MockSettingsNotificationsRepository
    implements SettingsNotificationsRepository {
  /// Creates a [MockSettingsNotificationsRepository].
  MockSettingsNotificationsRepository({required this.readEnv});

  final MockEnvironmentConfig Function() readEnv;

  static const String expectedStudentId = '2210482';

  List<AppNotificationItem> _notifications = <AppNotificationItem>[
    const AppNotificationItem(
      id: 'ntf-1',
      category: NotificationCategory.nextSemesterMatch,
      title: 'Khớp môn Kỳ 2 • CO2003',
      body:
          'Có 2 giáo trình CTDL & Giải thuật mới đăng gần Thư viện CS1 (từ 45.000đ).',
      timestampLabel: '5 phút trước',
      isRead: false,
      deepLinkRoute: '/books/bk-co2003-01',
    ),
    const AppNotificationItem(
      id: 'ntf-2',
      category: NotificationCategory.campusMeetup,
      title: 'Nhắc lịch hẹn nhận sách • 14:00',
      body:
          'Hẹn với Trần Hoàng Nam tại Bàn tự học Tầng 2 Thư viện CS1 (COD/Meetup 0đ cọc).',
      timestampLabel: '30 phút trước',
      isRead: false,
      deepLinkRoute: '/chats/th-co2003-01',
    ),
    const AppNotificationItem(
      id: 'ntf-3',
      category: NotificationCategory.favoritePriceDrop,
      title: 'Sách thả tim vừa giảm -38%',
      body: 'Kiến trúc Máy tính bạn thả tim giảm còn 40.000đ.',
      timestampLabel: '2 giờ trước',
      isRead: true,
      deepLinkRoute: '/books/bk-co2003-01',
    ),
    const AppNotificationItem(
      id: 'ntf-4',
      category: NotificationCategory.system,
      title: 'Nhắc đồng kiểm COD 0đ',
      body:
          'Luôn mở hộp kiểm tra trang highlight trước khi trả tiền mặt shipper.',
      timestampLabel: 'Hôm qua',
      isRead: true,
      deepLinkRoute: '/safety/center',
    ),
  ];

  final List<ActivityLogEntry> _logs = <ActivityLogEntry>[
    const ActivityLogEntry(
      id: 'log-1',
      actionTitle: '11:38 • Chuyển tin MT1005 vào Thùng rác 30 ngày',
      detailLabel: 'Thao tác từ Gian hàng cá nhân • Hỗ trợ khôi phục',
      timestampLabel: '11:38',
      categoryTag: 'Gian hàng',
      deviceLabel: 'iPhone 15 Pro',
      deepLinkRoute: '/listings/storefront',
    ),
    const ActivityLogEntry(
      id: 'log-2',
      actionTitle: '10:15 • Đề xuất lịch hẹn CO2003 (Thư viện CS1)',
      detailLabel: 'An toàn tại trường • Bán kính 2km',
      timestampLabel: '10:15',
      categoryTag: 'Giao nhận',
      deviceLabel: 'iPhone 15 Pro',
      deepLinkRoute: '/chats/th-co2003-01',
    ),
    const ActivityLogEntry(
      id: 'log-3',
      actionTitle: 'Hôm qua • Chặn tài khoản nghi vấn cọc STK',
      detailLabel: 'Báo cáo BQT SLA 2 giờ (#UB-902)',
      timestampLabel: 'Hôm qua',
      categoryTag: 'An toàn',
      deviceLabel: 'Chrome trên Windows',
      deepLinkRoute: '/safety/center',
    ),
  ];

  UserAppPreferences _prefs = const UserAppPreferences(
    preferredCampusId: 'cs1',
    preferredCampusName: 'Cơ sở 1 (268 Lý Thường Kiệt, Q.10)',
    radiusKm: 2,
    pushEnabled: true,
    matchAlertEnabled: true,
    chatSoundEnabled: true,
  );

  List<ActiveDeviceSession> _sessions = <ActiveDeviceSession>[
    const ActiveDeviceSession(
      sessionId: 'sess-current',
      deviceName: 'iPhone 15 Pro • Thiết bị này',
      platformLabel: 'iOS 18',
      locationLabel: 'TP.HCM • Đã ghi nhớ phiên 30 ngày',
      lastActiveLabel: 'Đang hoạt động',
      isCurrentDevice: true,
    ),
    const ActiveDeviceSession(
      sessionId: 'sess-win-chrome',
      deviceName: 'Chrome trên Windows',
      platformLabel: 'Web Desktop',
      locationLabel: 'KTX Khu B, Thủ Đức',
      lastActiveLabel: '21/11/2026 • 19:40',
      isCurrentDevice: false,
    ),
    const ActiveDeviceSession(
      sessionId: 'sess-mac-safari',
      deviceName: 'Safari trên MacBook Air',
      platformLabel: 'macOS',
      locationLabel: 'Thư viện CS1, Q.10',
      lastActiveLabel: '18/11/2026 • 09:12',
      isCurrentDevice: false,
    ),
  ];

  AccountDeletionRequestState _deletion = const AccountDeletionRequestState(
    isPendingDeletion: false,
  );

  /// MOCK-API [M-SETT-01]: GET /api/v1/notifications (`08-01`).
  @override
  Future<List<AppNotificationItem>> fetchNotifications({
    bool simulateEmpty = false,
  }) {
    return runMockCall(
      readEnv(),
      () async => simulateEmpty
          ? const <AppNotificationItem>[]
          : List<AppNotificationItem>.unmodifiable(_notifications),
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-SETT-01]: POST /api/v1/notifications/read-all (`RB-02`).
  @override
  Future<Set<String>> markAllNotificationsRead() async {
    final prevUnread = _notifications
        .where((n) => !n.isRead)
        .map((n) => n.id)
        .toSet();
    _notifications = _notifications
        .map((n) => n.copyWith(isRead: true))
        .toList(growable: false);
    return prevUnread;
  }

  /// MOCK-API [M-SETT-01]: Restores unread snapshot on Undo `8s`.
  @override
  Future<List<AppNotificationItem>> restoreUnreadSnapshot(
    Set<String> unreadIds,
  ) async {
    _notifications = _notifications
        .map((n) => unreadIds.contains(n.id) ? n.copyWith(isRead: false) : n)
        .toList(growable: false);
    return List<AppNotificationItem>.unmodifiable(_notifications);
  }

  /// MOCK-API [M-SETT-02]: GET /api/v1/me/activity-log (`08-06` `RB-10`).
  @override
  Future<List<ActivityLogEntry>> fetchActivityLog() {
    return runMockCall(
      readEnv(),
      () async => List<ActivityLogEntry>.unmodifiable(_logs),
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-SETT-03]: GET /api/v1/me/preferences (`08-02`).
  @override
  Future<UserAppPreferences> fetchPreferences() {
    return runMockCall(readEnv(), () async => _prefs, requiresAuth: false);
  }

  /// MOCK-API [M-SETT-03]: PATCH /api/v1/me/preferences (`08-02`).
  @override
  Future<UserAppPreferences> updatePreferences(UserAppPreferences next) {
    return runMockCall(
      readEnv(),
      () async {
        _prefs = next;
        return _prefs;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-SETT-04]: GET /api/v1/auth/sessions (`08-05` `SEC-05`).
  @override
  Future<List<ActiveDeviceSession>> fetchActiveSessions() {
    return runMockCall(
      readEnv(),
      () async => List<ActiveDeviceSession>.unmodifiable(_sessions),
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-SETT-04]: DELETE /api/v1/auth/sessions/{sessionId} (`SEC-05`).
  @override
  Future<List<ActiveDeviceSession>> revokeSession(String sessionId) {
    return runMockCall(
      readEnv(),
      () async {
        _sessions = _sessions
            .where((s) => s.isCurrentDevice || s.sessionId != sessionId)
            .toList(growable: false);
        return List<ActiveDeviceSession>.unmodifiable(_sessions);
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-SETT-04]: DELETE /api/v1/auth/sessions/others (`SEC-05`).
  @override
  Future<List<ActiveDeviceSession>> revokeAllOtherSessions() {
    return runMockCall(
      readEnv(),
      () async {
        _sessions = _sessions
            .where((s) => s.isCurrentDevice)
            .toList(growable: false);
        return List<ActiveDeviceSession>.unmodifiable(_sessions);
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-SETT-05]: POST /api/v1/me/data-export (`08-05`).
  @override
  Future<String> requestDataExport() {
    return runMockCall(
      readEnv(),
      () async =>
          'Gói dữ liệu JSON/PDF (unibook_2210482_export.zip) đã sẵn sàng tải xuống.',
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-SETT-05]: POST /api/v1/me/deletion-request (`08-05` `SEC-04` 14d).
  @override
  Future<AccountDeletionRequestState> requestAccountDeletion(
    String confirmStudentId,
  ) {
    return runMockCall(
      readEnv(),
      () async {
        if (confirmStudentId.trim() != expectedStudentId) {
          throw const Conflict409Exception(
            'Mã số sinh viên không khớp (nhập đúng 2210482 để xác nhận).',
          );
        }
        _deletion = const AccountDeletionRequestState(
          isPendingDeletion: true,
          scheduledDeleteDateLabel: '09/12/2026 (sau 14 ngày chờ)',
          graceDays: 14,
        );
        return _deletion;
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-SETT-05]: DELETE /api/v1/me/deletion-request (`08-05`).
  @override
  Future<AccountDeletionRequestState> cancelAccountDeletion() {
    return runMockCall(
      readEnv(),
      () async {
        _deletion = const AccountDeletionRequestState(isPendingDeletion: false);
        return _deletion;
      },
      requiresAuth: false,
    );
  }
}
