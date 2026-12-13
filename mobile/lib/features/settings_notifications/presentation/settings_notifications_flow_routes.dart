import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../splash/presentation/splash_flow_routes.dart';
import '../../splash/presentation/splash_providers.dart';
import 'app_settings_campus_page.dart';
import 'notifications_center_page.dart';
import 'security_sessions_privacy_page.dart';
import 'settings_notifications_providers.dart';

/// Host connecting `/notifications` & `/notifications/activity-log` (`08-01`, `08-06`).
class NotificationsCenterHost extends ConsumerWidget {
  /// Creates a [NotificationsCenterHost].
  const NotificationsCenterHost({
    super.key,
    this.initialShowActivityLog = false,
  });

  final bool initialShowActivityLog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(notificationsControllerProvider);
    final ctrl = ref.read(notificationsControllerProvider.notifier);

    return NotificationsCenterPage(
      isLoading: state.isLoading,
      notifications: state.visibleItems,
      logs: state.logs,
      unreadCount: state.unreadCount,
      filterTab: state.filterTab,
      initialShowActivityLog: initialShowActivityLog,
      errorMessage: state.errorMessage,
      onRetry: ctrl.load,
      onMarkNotificationRead: ctrl.markAsRead,
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.home),
      onFilterChanged: ctrl.setFilterTab,
      onMarkAllRead: ctrl.markAllRead,
      onUndoMarkAllRead: ctrl.undoMarkAllRead,
      onOpenDeepLink: (route) => context.push(route),
      onExplorePressed: () => context.go(AppRoutes.home),
    );
  }
}

/// Host connecting `/settings` (`08-02`).
class AppSettingsHost extends ConsumerWidget {
  /// Creates an [AppSettingsHost].
  const AppSettingsHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appSettingsControllerProvider);
    final ctrl = ref.read(appSettingsControllerProvider.notifier);
    final authState = ref.watch(authFlowControllerProvider);
    final mssv =
        authState.mssv.trim().isNotEmpty ? authState.mssv.trim() : '2210482';

    return AppSettingsCampusPage(
      prefs: state.prefs,
      isLoading: state.isLoading,
      errorMessage: state.errorMessage,
      studentMetaLabel: 'K22 Khoa KH&KT Máy tính • MSSV $mssv',
      onRetry: ctrl.load,
      onSignOut: () async {
        await ref
            .read(sessionBootstrapControllerProvider.notifier)
            .signOutToWelcome();
        if (!context.mounted) return;
        context.go(AppRoutes.welcome);
      },
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.home),
      onSwitchCampus: (id, name) =>
          ctrl.switchCampus(campusId: id, campusName: name),
      onUndoCampusSwitch: ctrl.undoCampusSwitch,
      onUpdateToggles: ctrl.updateToggles,
      onOpenSecurity: () => context.push(AppRoutes.securitySettings),
      onOpenSafetyCenter: () => context.push(AppRoutes.safetyCenter),
    );
  }
}

/// Host connecting `/settings/security` (`08-05`).
class SecurityPrivacyHost extends ConsumerWidget {
  /// Creates a [SecurityPrivacyHost].
  const SecurityPrivacyHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(securityPrivacyControllerProvider);
    final ctrl = ref.read(securityPrivacyControllerProvider.notifier);
    final authState = ref.watch(authFlowControllerProvider);
    final resolvedStudentId =
        authState.mssv.trim().isNotEmpty ? authState.mssv : '2210482';

    return SecuritySessionsPrivacyPage(
      isLoading: state.isLoading,
      errorMessage: state.errorMessage,
      studentId: resolvedStudentId,
      sessions: state.sessions,
      deletion: state.deletion,
      exportBannerMessage: state.exportBannerMessage,
      deletionError: state.deletionError,
      errorShakeEpoch: state.errorShakeEpoch,
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.home),
      onRetry: ctrl.load,
      onRevokeSession: ctrl.revokeSession,
      onRevokeAllOthers: ctrl.revokeAllOthers,
      onRequestExport: ctrl.requestExport,
      onRequestDeletion: ctrl.requestDeletion,
      onCancelDeletion: ctrl.cancelDeletion,
    );
  }
}
