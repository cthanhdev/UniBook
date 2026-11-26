import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/safe_chat/presentation/safe_chat_providers.dart';
import 'package:unibook_mobile/features/safety/domain/safety_repository.dart';
import 'package:unibook_mobile/features/safety/presentation/report_and_block_scammer_page.dart';
import 'package:unibook_mobile/features/safety/presentation/report_confirmed_protected_page.dart';
import 'package:unibook_mobile/features/safety/presentation/report_inaccurate_listing_page.dart';
import 'package:unibook_mobile/features/safety/presentation/safety_center_blocked_accounts_page.dart';
import 'package:unibook_mobile/features/safety/presentation/safety_providers.dart';
import 'package:unibook_mobile/features/safety/presentation/widgets/anti_scam_guardrail_banner.dart';

class _PresetMockEnvNotifier extends MockEnvironmentNotifier {
  _PresetMockEnvNotifier(this._initial);

  final MockEnvironmentConfig _initial;

  @override
  MockEnvironmentConfig build() => _initial;
}

class _PresetSafeChatQaNotifier extends SafeChatQaFlagsNotifier {
  _PresetSafeChatQaNotifier(this._initial);

  final SafeChatQaFlags _initial;

  @override
  SafeChatQaFlags build() => _initial;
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

const List<BlockedAccountEntry> _sampleBlocked = <BlockedAccountEntry>[
  BlockedAccountEntry(
    userId: 'usr-scam-902',
    displayName: 'Nguyễn Văn X • K23',
    initials: 'NX',
    blockedAtLabel: 'Hôm nay 14:05',
    reasonSummary: 'Chặn do đòi cọc STK Techcombank',
  ),
  BlockedAccountEntry(
    userId: 'usr-noshow-411',
    displayName: 'Trần Minh V • K22',
    initials: 'TV',
    blockedAtLabel: '12/03/2026',
    reasonSummary: 'Bom hẹn CS1 nhiều lần',
  ),
];

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Cụm 10: Light/Dark & 390x844 / 360x780 overflow matrix (5 screens)', () {
    const viewports = <Size>[Size(390, 844), Size(360, 780)];

    for (final size in viewports) {
      for (final isDark in <bool>[false, true]) {
        final modeLabel = isDark ? 'Dark' : 'Light';
        final vpLabel = '${size.width.toInt()}x${size.height.toInt()}';

        testWidgets(
          '06-03, 06-12, 07-04, 07-05, 08-03 render with 0 overflow ($modeLabel $vpLabel)',
          (WidgetTester tester) async {
            await tester.binding.setSurfaceSize(size);
            addTearDown(() => tester.binding.setSurfaceSize(null));

            // 06-03 Anti-Scam Level 3 Banner
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: AntiScamGuardrailBanner(
                      maskedPreview: '[Nội dung chuyển khoản đã bị che]',
                      onReportAndBlock: () {},
                      onOpenSafetyCenter: () {},
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 06-12 Report Inaccurate Listing
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: ReportInaccurateListingPage(
                  listingId: 'bk-1',
                  courseCode: 'CO2003',
                  bookTitle: 'Giáo trình CTDL & Giải thuật',
                  sellerSubtitle: '45.000đ • Trần Hoàng Nam',
                  onPickEvidencePhoto: () async => null,
                  onSubmitReport: ({required reason, required description, required evidencePhotos}) async =>
                      const ReportSubmissionResult(
                    reportId: 'REP-1',
                    slaHours: 2,
                    blockedUser: false,
                    canUndo10s: true,
                  ),
                  onUndoReport: (_) async {},
                  onBack: () {},
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 07-04 Report & Block Scammer
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: ReportAndBlockScammerPage(
                  targetUserId: 'usr-scam',
                  targetUserName: 'Nguyễn Văn X',
                  threadId: 'th-1',
                  autoAttachedSnippet: 'STK 19038472910 Techcombank',
                  onPickEvidencePhoto: () async => null,
                  onSubmitBlock: ({required reason, required note, required blockImmediately, required evidencePhotos}) async =>
                      const ReportSubmissionResult(
                    reportId: 'UB-101',
                    slaHours: 2,
                    blockedUser: true,
                    canUndo10s: false,
                  ),
                  onBack: () {},
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 07-05 Report Confirmed Protected
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: ReportConfirmedProtectedPage(
                  reportId: 'UB-101',
                  targetUserName: 'Nguyễn Văn X',
                  slaHours: 2,
                  onOpenBlockedList: () {},
                  onGoExplore: () {},
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            // 08-03 Safety Center & Blocked Accounts
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: isDark,
                child: SafetyCenterBlockedAccountsPage(
                  isLoading: false,
                  blockedAccounts: _sampleBlocked,
                  onBack: () {},
                  onRetry: () {},
                  onUnblock: (_) {},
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

  group('Cụm 10 E2E Safety Flows', () {
    testWidgets(
      '06-03 STK guardrail -> 07-04 report & block -> 07-05 SLA 2h -> 08-03 unblock Tier 2',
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
              safeChatQaFlagsProvider.overrideWith(
                () => _PresetSafeChatQaNotifier(
                  const SafeChatQaFlags(enableAutoReplyBot: false),
                ),
              ),
            ],
            child: const UniBookApp(initialLocation: '/chats/th-co2003-01'),
          ),
        );
        await tester.pumpAndSettle();

        // Send message with STK / transfer keywords -> 06-03 Level 3 Banner triggers
        await tester.enterText(
          find.byKey(const ValueKey<String>('chat_message_input')),
          'Chuyển khoản cọc trước 30k vào STK 19038472910 Techcombank nhé',
        );
        await tester.tap(find.byKey(const ValueKey<String>('chat_send_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('anti_scam_level3_banner')),
          findsOneWidget,
        );
        expect(find.text('CẢNH BÁO AN TOÀN • CẤM CHUYỂN KHOẢN'), findsOneWidget);

        // Tap Report & Block -> 07-04
        await tester.tap(find.byKey(const ValueKey<String>('anti_scam_report_block_button')));
        await tester.pumpAndSettle();
        expect(find.byType(ReportAndBlockScammerPage), findsOneWidget);

        // Tier 3 confirmation required before submitting block & report (`RB-04`).
        final scamScroll = find
            .descendant(
              of: find.byKey(const ValueKey<String>('report_scammer_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;
        final tier3Confirm = find.byKey(
          const ValueKey<String>('report_scam_tier3_confirm'),
        );
        await tester.scrollUntilVisible(tier3Confirm, 200, scrollable: scamScroll);
        await tester.pumpAndSettle();
        await tester.tap(tier3Confirm);
        await tester.pumpAndSettle();

        // Submit -> 07-05
        await tester.tap(find.byKey(const ValueKey<String>('report_scammer_submit_button')));
        await tester.pumpAndSettle();
        expect(find.byType(ReportConfirmedProtectedPage), findsOneWidget);
        expect(find.textContaining('2 giờ'), findsAtLeastNWidgets(1));

        // Open Blocked Accounts -> 08-03 -> Unblock Trần Hoàng Nam
        await tester.tap(find.byKey(const ValueKey<String>('report_confirmed_blocked_button')));
        await tester.pumpAndSettle();
        expect(find.byType(SafetyCenterBlockedAccountsPage), findsOneWidget);
        expect(find.text('Trần Hoàng Nam'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('unblock_button_usr-nam-01')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('confirm_unblock_usr-nam-01')));
        await tester.pumpAndSettle();
        expect(find.text('Trần Hoàng Nam'), findsNothing);
      },
    );

    testWidgets(
      '06-12 Inaccurate Listing Report Timeout15s RB-07 keeps draft & 10s Undo restores cleanly',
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
            child: const UniBookApp(initialLocation: '/safety/report-listing/bk-co2003-01'),
          ),
        );
        await tester.pumpAndSettle();

        final scroll = find
            .descendant(
              of: find.byKey(const ValueKey<String>('report_listing_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;

        // Add 1 photo & simulate 15s upload timeout
        final addPhoto = find.byKey(const ValueKey<String>('report_listing_add_photo'));
        await tester.scrollUntilVisible(addPhoto, 200, scrollable: scroll);
        await tester.tap(addPhoto);
        await tester.pumpAndSettle();

        container
            .read(safetyQaFlagsProvider.notifier)
            .setSimulateEvidenceUploadTimeout15s(true);
        await tester.tap(find.byKey(const ValueKey<String>('report_listing_submit_button')));
        await tester.pumpAndSettle();

        expect(find.textContaining('Quá thời gian 15 giây'), findsOneWidget);

        // Recover & submit successfully -> Undo within 10s
        container
            .read(safetyQaFlagsProvider.notifier)
            .setSimulateEvidenceUploadTimeout15s(false);
        await tester.tap(find.byKey(const ValueKey<String>('report_listing_submit_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('report_listing_submitted_card')), findsOneWidget);

        final undoFinder = find.text('Hoàn tác');
        expect(undoFinder, findsOneWidget);
        await tester.tap(undoFinder);
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey<String>('report_listing_undone_banner')), findsOneWidget);

        // Drain 10s snackbar cleanly
        await tester.pump(const Duration(seconds: 11));
        await tester.pumpAndSettle();
      },
    );
  });
}
