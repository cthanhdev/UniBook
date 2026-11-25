/// Category filter for `08-01` Notifications Center.
enum NotificationCategory {
  nextSemesterMatch('Gợi ý kỳ tới'),
  campusMeetup('Lịch hẹn & Giao dịch'),
  favoritePriceDrop('Giảm giá thả tim'),
  system('Hệ thống');

  const NotificationCategory(this.label);

  final String label;
}

/// Notification item (`08-01`, `M-SETT-01`).
class AppNotificationItem {
  /// Creates an [AppNotificationItem].
  const AppNotificationItem({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.timestampLabel,
    required this.isRead,
    required this.deepLinkRoute,
  });

  final String id;
  final NotificationCategory category;
  final String title;
  final String body;
  final String timestampLabel;
  final bool isRead;
  final String deepLinkRoute;

  AppNotificationItem copyWith({bool? isRead}) {
    return AppNotificationItem(
      id: id,
      category: category,
      title: title,
      body: body,
      timestampLabel: timestampLabel,
      isRead: isRead ?? this.isRead,
      deepLinkRoute: deepLinkRoute,
    );
  }
}

/// Immutable Audit Trail entry (`08-06`, `RB-10`, `M-SETT-02`).
class ActivityLogEntry {
  /// Creates an [ActivityLogEntry].
  const ActivityLogEntry({
    required this.id,
    required this.actionTitle,
    required this.detailLabel,
    required this.timestampLabel,
    required this.categoryTag,
    required this.deviceLabel,
    this.deepLinkRoute,
  });

  final String id;
  final String actionTitle;
  final String detailLabel;
  final String timestampLabel;
  final String categoryTag;
  final String deviceLabel;
  final String? deepLinkRoute;
}

/// User campus & notification preferences (`08-02`, `M-SETT-03`).
class UserAppPreferences {
  /// Creates [UserAppPreferences].
  const UserAppPreferences({
    required this.preferredCampusId,
    required this.preferredCampusName,
    this.radiusKm = 2,
    this.pushEnabled = true,
    this.matchAlertEnabled = true,
    this.chatSoundEnabled = true,
  });

  final String preferredCampusId;
  final String preferredCampusName;
  final int radiusKm;
  final bool pushEnabled;
  final bool matchAlertEnabled;
  final bool chatSoundEnabled;

  UserAppPreferences copyWith({
    String? preferredCampusId,
    String? preferredCampusName,
    int? radiusKm,
    bool? pushEnabled,
    bool? matchAlertEnabled,
    bool? chatSoundEnabled,
  }) {
    return UserAppPreferences(
      preferredCampusId: preferredCampusId ?? this.preferredCampusId,
      preferredCampusName: preferredCampusName ?? this.preferredCampusName,
      radiusKm: radiusKm ?? this.radiusKm,
      pushEnabled: pushEnabled ?? this.pushEnabled,
      matchAlertEnabled: matchAlertEnabled ?? this.matchAlertEnabled,
      chatSoundEnabled: chatSoundEnabled ?? this.chatSoundEnabled,
    );
  }
}

/// Logged-in device session (`08-05`, `SEC-05`, `M-SETT-04`).
class ActiveDeviceSession {
  /// Creates an [ActiveDeviceSession].
  const ActiveDeviceSession({
    required this.sessionId,
    required this.deviceName,
    required this.platformLabel,
    required this.locationLabel,
    required this.lastActiveLabel,
    required this.isCurrentDevice,
  });

  final String sessionId;
  final String deviceName;
  final String platformLabel;
  final String locationLabel;
  final String lastActiveLabel;
  final bool isCurrentDevice;
}

/// 14-day soft-deletion grace state (`08-05`, `SEC-04`, `M-SETT-05`).
class AccountDeletionRequestState {
  /// Creates an [AccountDeletionRequestState].
  const AccountDeletionRequestState({
    required this.isPendingDeletion,
    this.scheduledDeleteDateLabel,
    this.graceDays = 14,
  });

  final bool isPendingDeletion;
  final String? scheduledDeleteDateLabel;
  final int graceDays;
}

/// Clean repository contract covering `M-SETT-01..05`.
abstract interface class SettingsNotificationsRepository {
  /// Loads notification feed (`08-01`, `M-SETT-01`).
  Future<List<AppNotificationItem>> fetchNotifications({
    bool simulateEmpty = false,
  });

  /// Marks all notifications read and returns previous unread IDs snapshot (`RB-02`).
  Future<Set<String>> markAllNotificationsRead();

  /// Restores unread snapshot if user taps 8s Undo (`RB-02`).
  Future<List<AppNotificationItem>> restoreUnreadSnapshot(Set<String> unreadIds);

  /// Loads Audit Trail log (`08-06`, `RB-10`, `M-SETT-02`).
  Future<List<ActivityLogEntry>> fetchActivityLog();

  /// Loads campus & notification settings (`08-02`, `M-SETT-03`).
  Future<UserAppPreferences> fetchPreferences();

  /// Updates preferred campus or notification switches (`08-02`, `M-SETT-03`).
  Future<UserAppPreferences> updatePreferences(UserAppPreferences next);

  /// Loads active Redis/JWT device sessions (`08-05`, `SEC-05`, `M-SETT-04`).
  Future<List<ActiveDeviceSession>> fetchActiveSessions();

  /// Revokes a single non-current device session (`SEC-05`, `M-SETT-04`).
  Future<List<ActiveDeviceSession>> revokeSession(String sessionId);

  /// Revokes all non-current device sessions at once (`SEC-05`, `M-SETT-04`).
  Future<List<ActiveDeviceSession>> revokeAllOtherSessions();

  /// Requests JSON/PDF personal data archive (`M-SETT-05`).
  Future<String> requestDataExport();

  /// Schedules 14-day grace deletion after exact student ID match (`SEC-04`, `M-SETT-05`).
  Future<AccountDeletionRequestState> requestAccountDeletion(
    String confirmStudentId,
  );

  /// Cancels pending account deletion within the 14-day grace window (`M-SETT-05`).
  Future<AccountDeletionRequestState> cancelAccountDeletion();
}
