import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/discovery/presentation/discovery_providers.dart';
import 'package:unibook_mobile/features/settings_notifications/domain/settings_notifications_repository.dart';
import 'package:unibook_mobile/features/settings_notifications/presentation/app_settings_campus_page.dart';
import 'package:unibook_mobile/features/settings_notifications/presentation/notifications_center_page.dart';
import 'package:unibook_mobile/features/settings_notifications/presentation/security_sessions_privacy_page.dart';
import 'package:unibook_mobile/features/settings_notifications/presentation/settings_notifications_providers.dart';

class _PresetMockEnvNotifier extends MockEnvironmentNotifier {
  _PresetMockEnvNotifier(this._initial);

  final MockEnvironmentConfig _initial;

  @override
  MockEnvironmentConfig build() => _initial;
}

Widget _wrapStandalone({
  required Widget child,
  required bool isDark,
}) {
  return ProviderScope(
    child: UniBookMotionPolicy(
      reduceMotionOverride: false,
      enableGlassBlur: true,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: UniBookTheme.light(),
        darkTheme: UniBookTheme.dark(),
        themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
        home: child,
      ),
    ),
  );
}

const List<AppNotificationItem> _sampleNotifs = <AppNotificationItem>[
  AppNotificationItem(
    id: 'n1',
    category: NotificationCategory.nextSemesterMatch,
    title: 'Khớp môn Kỳ 2 • CO2003',
    body: 'Có 2 giáo trình mới đăng gần Thư viện CS1.',
    timestampLabel: '5 phút trước',
    isRead: false,
    deepLinkRoute: '/books/bk-co2003-01',
  ),
  AppNotificationItem(
    id: 'n2',
    category: NotificationCategory.campusMeetup,
    title: 'Nhắc lịch hẹn 14:00',
    body: 'Thư viện Trung tâm CS1 • Bàn tự học Tầng 2.',
    timestampLabel: '30 phút trước',
    isRead: true,
    deepLinkRoute: '/chats/th-co2003-01',
  ),
];

const List<ActivityLogEntry> _sampleLogs = <ActivityLogEntry>[
  ActivityLogEntry(
    id: 'l1',
    actionTitle: '11:38 • Chuyển tin MT1005 vào Thùng rác 30 ngày',
    detailLabel: 'Thao tác từ Gian hàng',
    timestampLabel: '11:38',
    categoryTag: 'Gian hàng',
    deviceLabel: 'iPhone 15 Pro',
  ),
];

const List<ActiveDeviceSession> _sampleSessions = <ActiveDeviceSession>[
  ActiveDeviceSession(
    sessionId: 's-cur',
    deviceName: 'iPhone 15 Pro • Thiết bị này',
    platformLabel: 'iOS 18',
    locationLabel: 'TP.HCM',
    lastActiveLabel: 'Đang hoạt động',
    isCurrentDevice: true,
  ),
  ActiveDeviceSession(
    sessionId: 's-other',
    deviceName: 'Chrome trên Windows',
    platformLabel: 'Web',
    locationLabel: 'KTX Khu B',
    lastActiveLabel: '21/11/2026',
    isCurrentDevice: false,
  ),
];

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Cụm 11: Light/Dark & 390x844 / 360x780 overflow matrix (4 screens)', () {
    const viewports = <Size>[Size(390, 844), Size(360, 780)];

    for (final size in viewports) {
      for (final isDark in <bool>[false, true]) {
        final modeLabel = isDark ? 'Dark' : 'Light';
        final vpLabel = '${size.width.toInt()}x${size.height.toInt()}';

        testWidgets(
          '08-01, 08-06, 08-02, 08-05 render with 0 overflow ($modeLabel $vpLabel)',
          (WidgetTester tester) async {
            await tester.binding.setSurfaceSize(size);
            addTearDown(() => tester.binding.setSurfaceSize(null));

            // 08-01 Notifications Center
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: NotificationsCenterPage(
                  isLoading: false,
                  notifications: _sampleNotifs,
                  logs: _sampleLogs,
                  unreadCount: 1,
                  filterTab: NotificationFilterTab.all,
                  onBack: () {},
                  onFilterChanged: (_) {},
                  onMarkAllRead: () async => true,
                  onUndoMarkAllRead: () async {},
                  onOpenDeepLink: (_) {},
                  onExplorePressed: () {},
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 08-06 Empty Notifications & Audit Log
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: NotificationsCenterPage(
                  isLoading: false,
                  notifications: const <AppNotificationItem>[],
                  logs: _sampleLogs,
                  unreadCount: 0,
                  filterTab: NotificationFilterTab.all,
                  initialShowActivityLog: true,
                  onBack: () {},
                  onFilterChanged: (_) {},
                  onMarkAllRead: () async => false,
                  onUndoMarkAllRead: () async {},
                  onOpenDeepLink: (_) {},
                  onExplorePressed: () {},
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 08-02 App Settings & Campus Switcher
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: AppSettingsCampusPage(
                  prefs: const UserAppPreferences(
                    preferredCampusId: 'cs1',
                    preferredCampusName: 'Cơ sở 1',
                  ),
                  onBack: () {},
                  onSwitchCampus: (_, _) async {},
                  onUndoCampusSwitch: () async {},
                  onUpdateToggles: ({matchAlertEnabled, chatSoundEnabled, pushEnabled}) async {},
                  onOpenSecurity: () {},
                  onOpenSafetyCenter: () {},
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 08-05 Security Sessions & Deletion
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: SecuritySessionsPrivacyPage(
                  isLoading: false,
                  sessions: _sampleSessions,
                  deletion: const AccountDeletionRequestState(isPendingDeletion: false),
                  errorShakeEpoch: 0,
                  onBack: () {},
                  onRevokeSession: (_) {},
                  onRevokeAllOthers: () {},
                  onRequestExport: () {},
                  onRequestDeletion: (_) async => true,
                  onCancelDeletion: () {},
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });

  group('Cụm 11 E2E Flows', () {
    testWidgets(
      '08-01 Mark All Read + Undo 8s -> 08-06 Audit Log -> Empty State',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final container = ProviderContainer(
          overrides: [
            mockEnvProvider.overrideWith(
              () => _PresetMockEnvNotifier(
                const MockEnvironmentConfig(simulatedLatency: Duration.zero),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const UniBookApp(initialLocation: '/notifications'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Thông báo (2)'), findsOneWidget);

        // Tap Đọc tất cả -> triggers 8s Undo snackbar
        await tester.tap(find.byKey(const ValueKey<String>('notif_mark_all_read_button')));
        await tester.pumpAndSettle();
        expect(find.text('Thông báo (0)'), findsOneWidget);

        // Tap Undo within 8s -> restores unread count (2)
        await tester.tap(find.text('Hoàn tác'));
        await tester.pumpAndSettle();
        expect(find.text('Thông báo (2)'), findsOneWidget);

        // Drain 8s snackbar cleanly
        await tester.pump(const Duration(seconds: 9));
        await tester.pumpAndSettle();

        // Switch to 08-06 Activity Log
        await tester.tap(find.byKey(const ValueKey<String>('notif_tab_activity_log')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Nhật ký thao tác gần đây'), findsOneWidget);

        // Enable simulateNotificationsEmpty & switch back to Notifications tab
        container
            .read(settingsQaFlagsProvider.notifier)
            .setSimulateNotificationsEmpty(true);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('notif_tab_notifications')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('notifications_empty_state')), findsOneWidget);
      },
    );

    testWidgets(
      '08-02 Switch Campus CS1 -> CS2 syncs DiscoveryController & Undo 8s reverts CS1',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final container = ProviderContainer(
          overrides: [
            mockEnvProvider.overrideWith(
              () => _PresetMockEnvNotifier(
                const MockEnvironmentConfig(simulatedLatency: Duration.zero),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const UniBookApp(initialLocation: '/settings'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('settings_campus_cs2')));
        await tester.pumpAndSettle();

        expect(
          container.read(discoveryControllerProvider).filter.campusId,
          'cs2',
        );

        await tester.tap(find.text('Hoàn tác'));
        await tester.pumpAndSettle();
        expect(
          container.read(discoveryControllerProvider).filter.campusId,
          'cs1',
        );

        await tester.pump(const Duration(seconds: 9));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      '08-05 Revoke all remote sessions SEC-05, Export data, & Tier 3 MSSV 14d Deletion',
      (WidgetTester tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mockEnvProvider.overrideWith(
                () => _PresetMockEnvNotifier(
                  const MockEnvironmentConfig(simulatedLatency: Duration.zero),
                ),
              ),
            ],
            child: const UniBookApp(initialLocation: '/settings/security'),
          ),
        );
        await tester.pumpAndSettle();

        final scroll = find
            .descendant(
              of: find.byKey(const ValueKey<String>('security_privacy_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;

        expect(find.text('Thiết bị đang đăng nhập (3)'), findsOneWidget);

        // Revoke all other sessions (`SEC-05`)
        final revokeAllBtn = find.byKey(const ValueKey<String>('revoke_all_others_button'));
        await tester.scrollUntilVisible(revokeAllBtn, 160, scrollable: scroll);
        await tester.tap(revokeAllBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('confirm_revoke_all_dialog_button')));
        await tester.pumpAndSettle();

        expect(find.text('Thiết bị đang đăng nhập (1)'), findsOneWidget);

        // Data export
        final exportBtn = find.byKey(const ValueKey<String>('export_personal_data_button'));
        await tester.scrollUntilVisible(exportBtn, 160, scrollable: scroll);
        await tester.tap(exportBtn);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('export_data_ready_banner')), findsOneWidget);

        // Account deletion Tier 3 (`SEC-04`)
        final openDeleteBtn = find.byKey(const ValueKey<String>('open_delete_account_form_button'));
        await tester.scrollUntilVisible(openDeleteBtn, 200, scrollable: scroll);
        await tester.tap(openDeleteBtn);
        await tester.pumpAndSettle();

        final mssvInput = find.byKey(const ValueKey<String>('delete_account_mssv_input'));
        await tester.scrollUntilVisible(mssvInput, 160, scrollable: scroll);
        await tester.enterText(mssvInput, '9999999');
        final confirmDeleteBtn = find.byKey(const ValueKey<String>('confirm_delete_account_button'));
        await tester.scrollUntilVisible(confirmDeleteBtn, 160, scrollable: scroll);
        await tester.tap(confirmDeleteBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('Mã số sinh viên không khớp'), findsOneWidget);

        // Enter exact MSSV 2210482 -> enters 14-day grace window
        await tester.enterText(mssvInput, '2210482');
        await tester.tap(confirmDeleteBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('cửa sổ chờ xóa 14 ngày'), findsOneWidget);

        // Cancel deletion request
        final cancelDelBtn = find.byKey(const ValueKey<String>('cancel_account_deletion_button'));
        await tester.scrollUntilVisible(cancelDelBtn, 160, scrollable: scroll);
        await tester.tap(cancelDelBtn);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('open_delete_account_form_button')), findsOneWidget);
      },
    );
  });
}
