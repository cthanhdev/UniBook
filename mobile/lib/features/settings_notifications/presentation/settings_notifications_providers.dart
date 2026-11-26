import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../../discovery/presentation/discovery_providers.dart';
import '../data/mock_settings_notifications_repository.dart';
import '../domain/settings_notifications_repository.dart';

/// Synchronous QA flags for Cluster 11 (`08-06`).
class SettingsQaFlags {
  /// Creates [SettingsQaFlags].
  const SettingsQaFlags({this.simulateNotificationsEmpty = false});

  final bool simulateNotificationsEmpty;

  SettingsQaFlags copyWith({bool? simulateNotificationsEmpty}) {
    return SettingsQaFlags(
      simulateNotificationsEmpty:
          simulateNotificationsEmpty ?? this.simulateNotificationsEmpty,
    );
  }
}

/// Controller for [settingsQaFlagsProvider].
class SettingsQaFlagsNotifier extends Notifier<SettingsQaFlags> {
  @override
  SettingsQaFlags build() => const SettingsQaFlags();

  void setSimulateNotificationsEmpty(bool v) =>
      state = state.copyWith(simulateNotificationsEmpty: v);
}

/// Global QA flags provider for Cluster 11.
final settingsQaFlagsProvider =
    NotifierProvider<SettingsQaFlagsNotifier, SettingsQaFlags>(
  SettingsQaFlagsNotifier.new,
);

/// Single DI swap point for [SettingsNotificationsRepository].
///
/// MOCK-API [M-SETT-01..05]:
/// Trả về [MockSettingsNotificationsRepository] khi `useMockApi == true`.
final settingsNotificationsRepositoryProvider =
    Provider<SettingsNotificationsRepository>((ref) {
  var isDisposed = false;
  ref.onDispose(() => isDisposed = true);
  return MockSettingsNotificationsRepository(
    readEnv: () =>
        isDisposed ? const MockEnvironmentConfig() : ref.read(mockEnvProvider),
  );
});

/// Filter tab for `08-01` Notifications list.
enum NotificationFilterTab { all, unread }

/// State for `08-01` & `08-06` Notifications + Audit Log.
class NotificationsState {
  /// Creates a [NotificationsState].
  const NotificationsState({
    this.isLoading = true,
    this.items = const <AppNotificationItem>[],
    this.logs = const <ActivityLogEntry>[],
    this.filterTab = NotificationFilterTab.all,
    this.errorMessage,
  });

  final bool isLoading;
  final List<AppNotificationItem> items;
  final List<ActivityLogEntry> logs;
  final NotificationFilterTab filterTab;
  final String? errorMessage;

  int get unreadCount => items.where((n) => !n.isRead).length;

  List<AppNotificationItem> get visibleItems =>
      filterTab == NotificationFilterTab.unread
          ? items.where((n) => !n.isRead).toList(growable: false)
          : items;

  NotificationsState copyWith({
    bool? isLoading,
    List<AppNotificationItem>? items,
    List<ActivityLogEntry>? logs,
    NotificationFilterTab? filterTab,
    Object? errorMessage = _unset,
  }) {
    return NotificationsState(
      isLoading: isLoading ?? this.isLoading,
      items: items ?? this.items,
      logs: logs ?? this.logs,
      filterTab: filterTab ?? this.filterTab,
      errorMessage:
          errorMessage == _unset ? this.errorMessage : errorMessage as String?,
    );
  }
}

/// Controller driving `08-01` & `08-06` Notifications + Audit Trail.
class NotificationsController extends Notifier<NotificationsState> {
  Set<String> _lastUnreadSnapshot = <String>{};

  @override
  NotificationsState build() {
    ref.watch(settingsQaFlagsProvider);
    Future<void>.microtask(load);
    return const NotificationsState(isLoading: true);
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    final repo = ref.read(settingsNotificationsRepositoryProvider);
    final flags = ref.read(settingsQaFlagsProvider);
    try {
      final list = await repo.fetchNotifications(
        simulateEmpty: flags.simulateNotificationsEmpty,
      );
      final logs = await repo.fetchActivityLog();
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        items: list,
        logs: logs,
        errorMessage: null,
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  void setFilterTab(NotificationFilterTab tab) {
    state = state.copyWith(filterTab: tab);
  }

  Future<bool> markAllRead() async {
    if (state.unreadCount == 0) return false;
    final repo = ref.read(settingsNotificationsRepositoryProvider);
    _lastUnreadSnapshot = await repo.markAllNotificationsRead();
    if (!ref.mounted) return false;
    state = state.copyWith(
      items: state.items
          .map((n) => n.copyWith(isRead: true))
          .toList(growable: false),
    );
    return true;
  }

  Future<void> undoMarkAllRead() async {
    final repo = ref.read(settingsNotificationsRepositoryProvider);
    final restored = await repo.restoreUnreadSnapshot(_lastUnreadSnapshot);
    if (!ref.mounted) return;
    state = state.copyWith(items: restored);
  }

  /// Marks a single notification as read when opened (`08-01`).
  void markAsRead(String notificationId) {
    state = state.copyWith(
      items: state.items
          .map(
            (n) => n.id == notificationId ? n.copyWith(isRead: true) : n,
          )
          .toList(growable: false),
    );
  }
}

/// Global provider driving `08-01` & `UniBookTopBar.home(hasUnreadNotifications)`.
final notificationsControllerProvider =
    NotifierProvider<NotificationsController, NotificationsState>(
  NotificationsController.new,
);

/// State for `08-02` Campus Switcher & App Settings (`M-SETT-03`).
class AppSettingsState {
  /// Creates an [AppSettingsState].
  const AppSettingsState({
    this.isLoading = true,
    this.prefs = const UserAppPreferences(
      preferredCampusId: 'cs1',
      preferredCampusName: 'Cơ sở 1 (268 Lý Thường Kiệt, Q.10)',
    ),
    this.errorMessage,
  });

  final bool isLoading;
  final UserAppPreferences prefs;
  final String? errorMessage;

  AppSettingsState copyWith({
    bool? isLoading,
    UserAppPreferences? prefs,
    Object? errorMessage = _unset,
  }) {
    return AppSettingsState(
      isLoading: isLoading ?? this.isLoading,
      prefs: prefs ?? this.prefs,
      errorMessage:
          errorMessage == _unset ? this.errorMessage : errorMessage as String?,
    );
  }
}

/// Controller driving `08-02` & syncing campus switch to `DiscoveryController`.
class AppSettingsController extends Notifier<AppSettingsState> {
  UserAppPreferences? _prevPrefs;

  @override
  AppSettingsState build() {
    Future<void>.microtask(load);
    return const AppSettingsState(isLoading: true);
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    final repo = ref.read(settingsNotificationsRepositoryProvider);
    try {
      final p = await repo.fetchPreferences();
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, prefs: p, errorMessage: null);
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  Future<void> switchCampus({
    required String campusId,
    required String campusName,
  }) async {
    _prevPrefs = state.prefs;
    final next = state.prefs.copyWith(
      preferredCampusId: campusId,
      preferredCampusName: campusName,
    );
    state = state.copyWith(prefs: next);
    await ref.read(settingsNotificationsRepositoryProvider).updatePreferences(next);
    // Sync DiscoveryController feed campus filter if matching option exists.
    final discCtrl = ref.read(discoveryControllerProvider.notifier);
    await discCtrl.selectCampus(campusId);
  }

  Future<void> undoCampusSwitch() async {
    final prev = _prevPrefs;
    if (prev == null) return;
    state = state.copyWith(prefs: prev);
    await ref.read(settingsNotificationsRepositoryProvider).updatePreferences(prev);
    final discCtrl = ref.read(discoveryControllerProvider.notifier);
    await discCtrl.selectCampus(prev.preferredCampusId);
  }

  Future<void> updateToggles({
    bool? matchAlertEnabled,
    bool? chatSoundEnabled,
    bool? pushEnabled,
  }) async {
    final next = state.prefs.copyWith(
      matchAlertEnabled: matchAlertEnabled,
      chatSoundEnabled: chatSoundEnabled,
      pushEnabled: pushEnabled,
    );
    state = state.copyWith(prefs: next);
    await ref.read(settingsNotificationsRepositoryProvider).updatePreferences(next);
  }
}

/// Global provider driving `08-02`.
final appSettingsControllerProvider =
    NotifierProvider<AppSettingsController, AppSettingsState>(
  AppSettingsController.new,
);

/// State for `08-05` Security Sessions & 14-day Account Deletion (`M-SETT-04..05`).
class SecurityPrivacyState {
  /// Creates a [SecurityPrivacyState].
  const SecurityPrivacyState({
    this.isLoading = true,
    this.errorMessage,
    this.sessions = const <ActiveDeviceSession>[],
    this.deletion = const AccountDeletionRequestState(isPendingDeletion: false),
    this.exportBannerMessage,
    this.deletionError,
    this.errorShakeEpoch = 0,
  });

  final bool isLoading;
  final String? errorMessage;
  final List<ActiveDeviceSession> sessions;
  final AccountDeletionRequestState deletion;
  final String? exportBannerMessage;
  final String? deletionError;
  final int errorShakeEpoch;

  SecurityPrivacyState copyWith({
    bool? isLoading,
    Object? errorMessage = _unset,
    List<ActiveDeviceSession>? sessions,
    AccountDeletionRequestState? deletion,
    Object? exportBannerMessage = _unset,
    Object? deletionError = _unset,
    int? errorShakeEpoch,
  }) {
    return SecurityPrivacyState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage == _unset
          ? this.errorMessage
          : errorMessage as String?,
      sessions: sessions ?? this.sessions,
      deletion: deletion ?? this.deletion,
      exportBannerMessage: exportBannerMessage == _unset
          ? this.exportBannerMessage
          : exportBannerMessage as String?,
      deletionError: deletionError == _unset
          ? this.deletionError
          : deletionError as String?,
      errorShakeEpoch: errorShakeEpoch ?? this.errorShakeEpoch,
    );
  }
}

/// Controller driving `08-05` Security Sessions & Privacy (`SEC-04`, `SEC-05`).
class SecurityPrivacyController extends Notifier<SecurityPrivacyState> {
  @override
  SecurityPrivacyState build() {
    Future<void>.microtask(load);
    return const SecurityPrivacyState(isLoading: true);
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    state = state.copyWith(isLoading: true, errorMessage: null);
    final repo = ref.read(settingsNotificationsRepositoryProvider);
    try {
      final list = await repo.fetchActiveSessions();
      if (!ref.mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: null,
        sessions: list,
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    }
  }

  Future<void> revokeSession(String sessionId) async {
    final repo = ref.read(settingsNotificationsRepositoryProvider);
    try {
      final list = await repo.revokeSession(sessionId);
      if (!ref.mounted) return;
      state = state.copyWith(sessions: list, errorMessage: null);
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(errorMessage: e.message);
    }
  }

  Future<void> revokeAllOthers() async {
    final repo = ref.read(settingsNotificationsRepositoryProvider);
    try {
      final list = await repo.revokeAllOtherSessions();
      if (!ref.mounted) return;
      state = state.copyWith(sessions: list, errorMessage: null);
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(errorMessage: e.message);
    }
  }

  Future<void> requestExport() async {
    try {
      final msg = await ref
          .read(settingsNotificationsRepositoryProvider)
          .requestDataExport();
      if (!ref.mounted) return;
      state = state.copyWith(exportBannerMessage: msg, errorMessage: null);
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(errorMessage: e.message);
    }
  }

  Future<bool> requestDeletion(String confirmStudentId) async {
    try {
      final next = await ref
          .read(settingsNotificationsRepositoryProvider)
          .requestAccountDeletion(confirmStudentId);
      if (!ref.mounted) return false;
      state = state.copyWith(
        deletion: next,
        deletionError: null,
        errorMessage: null,
      );
      return true;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        deletionError: e.message,
        errorShakeEpoch: state.errorShakeEpoch + 1,
      );
      return false;
    }
  }

  Future<void> cancelDeletion() async {
    try {
      final next = await ref
          .read(settingsNotificationsRepositoryProvider)
          .cancelAccountDeletion();
      if (!ref.mounted) return;
      state = state.copyWith(
        deletion: next,
        deletionError: null,
        errorMessage: null,
      );
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(errorMessage: e.message);
    }
  }
}

/// Global provider driving `08-05`.
final securityPrivacyControllerProvider =
    NotifierProvider<SecurityPrivacyController, SecurityPrivacyState>(
  SecurityPrivacyController.new,
);

const Object _unset = Object();
