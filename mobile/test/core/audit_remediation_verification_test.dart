import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/auth/presentation/auth_providers.dart';
import 'package:unibook_mobile/features/auth/presentation/widgets/reauth_lockout_sheet.dart';
import 'package:unibook_mobile/features/discovery/presentation/home_explore_page.dart';
import 'package:unibook_mobile/features/handover/domain/handover_repository.dart';
import 'package:unibook_mobile/features/handover/presentation/cod_reject_return_page.dart';
import 'package:unibook_mobile/features/handover/presentation/rate_transaction_page.dart';
import 'package:unibook_mobile/features/safe_chat/domain/safe_chat_repository.dart';
import 'package:unibook_mobile/features/safe_chat/presentation/widgets/swap_proposal_chat_card.dart';
import 'package:unibook_mobile/features/safety/domain/safety_repository.dart';
import 'package:unibook_mobile/features/safety/presentation/report_and_block_scammer_page.dart';
import 'package:unibook_mobile/features/settings_notifications/presentation/settings_notifications_providers.dart';

double _contrastRatio(Color fg, Color bg) {
  final l1 = fg.computeLuminance();
  final l2 = bg.computeLuminance();
  final bright = math.max(l1, l2);
  final dark = math.min(l1, l2);
  return (bright + 0.05) / (dark + 0.05);
}

class _PresetMockEnvNotifier extends MockEnvironmentNotifier {
  _PresetMockEnvNotifier(this._initial);

  final MockEnvironmentConfig _initial;

  @override
  MockEnvironmentConfig build() => _initial;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Wave 5 Audit Gate 1: WCAG 2.2 AA Contrast Ratios (Light & Dark)', () {
    test('All text and UI border tokens pass AA thresholds (>=4.5 text, >=3.0 UI)', () {
      for (final bg in const <Color>[
        UniBookColors.bgCanvas,
        UniBookColors.surfaceCard,
      ]) {
        expect(
          _contrastRatio(UniBookColors.textPrimary, bg),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(UniBookColors.textSecondary, bg),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(UniBookColors.textMuted, bg),
          greaterThanOrEqualTo(4.5),
        );
      }

      for (final bg in const <Color>[
        UniBookColors.darkBgCanvas,
        UniBookColors.darkSurfaceCard,
      ]) {
        expect(
          _contrastRatio(UniBookColors.darkTextPrimary, bg),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(UniBookColors.darkTextSecondary, bg),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(UniBookColors.darkTextMuted, bg),
          greaterThanOrEqualTo(4.5),
        );
      }

      expect(
        _contrastRatio(Colors.white, UniBookColors.brandCta),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(Colors.white, UniBookColors.darkBrandCta),
        greaterThanOrEqualTo(4.5),
      );

      for (final pair in const <UniBookColorPair>[
        UniBookColors.mintLight,
        UniBookColors.peachLight,
        UniBookColors.sandLight,
        UniBookColors.alertLight,
        UniBookColors.mintDark,
        UniBookColors.peachDark,
        UniBookColors.sandDark,
        UniBookColors.alertDark,
      ]) {
        expect(_contrastRatio(pair.text, pair.bg), greaterThanOrEqualTo(4.5));
      }

      expect(
        _contrastRatio(
          UniBookColors.inputBorderLight,
          UniBookColors.surfaceCard,
        ),
        greaterThanOrEqualTo(3.0),
      );
      expect(
        _contrastRatio(
          UniBookColors.inputBorderDark,
          UniBookColors.darkSurfaceCard,
        ),
        greaterThanOrEqualTo(3.0),
      );
    });
  });

  group('Wave 5 Audit Gate 2: Core Touch Targets >= 48x48dp', () {
    testWidgets('TopBar, BottomNav +, TextField, and Rate stars meet 48dp', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: UniBookTheme.light(),
            home: UniBookScaffold(
              topBar: UniBookTopBar.subpage(
                title: 'Kiểm tra Target',
                onBack: () {},
              ),
              bottomNavigationBar: UniBookBottomNav5Tab(
                currentIndex: 0,
                enableBlur: false,
                onTabSelected: (_) {},
              ),
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: const <Widget>[
                  UniBookTextField(
                    key: ValueKey<String>('audit_tf'),
                    label: 'Mã môn',
                    hintText: 'CO2003',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final backSize = tester.getSize(find.byType(UniBookBackButton));
      expect(backSize.width, greaterThanOrEqualTo(48));
      expect(backSize.height, greaterThanOrEqualTo(48));

      final plusNavSize = tester.getSize(
        find
            .ancestor(
              of: find.text('Đăng sách'),
              matching: find.byType(UniBookSpringPressable),
            )
            .first,
      );
      expect(plusNavSize.width, greaterThanOrEqualTo(48));
      expect(plusNavSize.height, greaterThanOrEqualTo(48));

      final tfSize = tester.getSize(find.byKey(const ValueKey<String>('audit_tf')));
      expect(tfSize.height, greaterThanOrEqualTo(48));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: UniBookTheme.light(),
            home: RateTransactionPage(
              transactionId: 'tx-1',
              targetUserId: 'u-1',
              targetUserName: 'Trần Hoàng Nam',
              courseCode: 'CO2003',
              bookTitle: 'Cấu trúc dữ liệu & Giải thuật',
              priceLabel: '65.000đ',
              onSubmitReview: (_) async => const SubmittedReviewResult(
                reviewId: 'r-1',
                createdAtLabel: 'Vừa xong',
              ),
              onDoneBack: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (var star = 1; star <= 5; star++) {
        final starSize = tester.getSize(
          find.byKey(ValueKey<String>('rate_star_$star')),
        );
        expect(starSize.width, greaterThanOrEqualTo(48));
        expect(starSize.height, greaterThanOrEqualTo(48));
      }
    });
  });

  group('Wave 5 Audit Gate 3: Responsive TextScaler 1.5x & 2.0x at 360x780', () {
    final coreRoutes = <String, String>{
      '03-01 Home': AppRoutes.home,
      '04-01 Book Detail': '/books/bk-co2003-01',
      '05-01 Listing Wizard': AppRoutes.listingCreate,
      '06-02 Safe Chat': AppRoutes.chatThreadFor('th-co2003-01'),
      '07-01 Storefront': AppRoutes.myStorefront,
      '08-05 Security Settings': AppRoutes.securitySettings,
    };

    for (final scale in const <double>[1.5, 2.0]) {
      for (final entry in coreRoutes.entries) {
        testWidgets(
          '${entry.key} (${entry.value}) renders at 360x780 with ${scale}x text scale without error',
          (WidgetTester tester) async {
            await tester.binding.setSurfaceSize(const Size(360, 780));
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(() {
              tester.binding.setSurfaceSize(null);
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });

            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  mockEnvProvider.overrideWith(
                    () => _PresetMockEnvNotifier(
                      const MockEnvironmentConfig(
                        simulatedLatency: Duration.zero,
                      ),
                    ),
                  ),
                ],
                child: UniBookApp(initialLocation: entry.value),
              ),
            );
            await tester.pump(const Duration(milliseconds: 300));
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);

            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump(const Duration(milliseconds: 500));
            await tester.pumpAndSettle();
          },
        );
      }
    }
  });

  group('Wave 5 Audit Gate 4: Wave 2 Critical Regression Checks', () {
    testWidgets('02-12 lockout timer counts down cleanly every second', (
      WidgetTester tester,
    ) async {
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

      final ctrl = container.read(authFlowControllerProvider.notifier);
      ctrl.updateEmail('sv2210482@hcmut.edu.vn');
      ctrl.updateMssv('2210482');
      await ctrl.submitRequestOtp();
      for (var i = 0; i < 5; i++) {
        ctrl.updateOtpInput('999999');
        await ctrl.submitVerifyOtp();
      }

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: UniBookTheme.light(),
            home: Scaffold(
              body: ReauthLockoutSheet(
                email: 'sv2210482@hcmut.edu.vn',
                draftSummary: 'sv2210482@hcmut.edu.vn • 2210482',
                draftTimeLabel: '10:00',
                lockoutSeconds: 900,
                onSwitchToIdCard: () {},
                onContactSupport: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('15:00'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      expect(find.textContaining('14:58'), findsOneWidget);
    });

    testWidgets('06-15 COD reject catches network error without stuck spinner', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: UniBookTheme.light(),
          home: CodRejectReturnPage(
            orderId: 'cod-1',
            trackingCode: 'UB-COD-1',
            totalCodVnd: 65000,
            onPickEvidencePhoto: () async => const PickedHandoverEvidencePhoto(
              id: 'ph-1',
              label: 'Ảnh 1',
              sizeKb: 240,
            ),
            onSubmitReject: ({
              required reason,
              required evidencePhotos,
              note,
            }) async {
              throw const OfflineException('Mất mạng thử nghiệm');
            },
            onBack: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final rejectScroll = find
          .descendant(
            of: find.byKey(const ValueKey<String>('cod_reject_form_scroll')),
            matching: find.byType(Scrollable),
          )
          .first;
      final addPhotoFinder = find.byKey(
        const ValueKey<String>('cod_reject_add_photo_button'),
      );
      await tester.scrollUntilVisible(
        addPhotoFinder,
        200,
        scrollable: rejectScroll,
      );
      await tester.tap(addPhotoFinder);
      await tester.pumpAndSettle();

      final submitFinder = find.byKey(
        const ValueKey<String>('cod_reject_submit_button'),
      );
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();

      expect(
        tester.widget<UniBookButton>(submitFinder).isLoading,
        isFalse,
      );
      expect(find.textContaining('Mất mạng thử nghiệm'), findsOneWidget);
    });

    testWidgets('06-13 SwapProposalChatCard formats dynamic +10.000đ and -5.000đ', (
      WidgetTester tester,
    ) async {
      SwapProposalCardData makeCard(int delta) => SwapProposalCardData(
            proposalId: 'sw-$delta',
            offeredListingId: 'bk-1',
            offeredCourseCode: 'MT1005',
            offeredTitle: 'Giải tích 2',
            offeredConditionPercent: 90,
            targetListingId: 'bk-2',
            targetCourseCode: 'CO2003',
            targetTitle: 'CTDL & GT',
            targetConditionPercent: 92,
            deltaVnd: delta,
            status: SwapProposalStatus.pending,
            isSenderMe: false,
            remainingTtlLabel: '23:59:00',
          );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: UniBookTheme.light(),
            home: Scaffold(
              body: Column(
                children: <Widget>[
                  SwapProposalChatCard(
                    card: makeCard(10000),
                    onAccept: () {},
                    onCounterOffer: (_) {},
                    onReject: () {},
                    onWithdraw: () {},
                    onPickAlternativeBook: () {},
                    onOpenMeetupPicker: () {},
                  ),
                  SwapProposalChatCard(
                    card: makeCard(-5000),
                    onAccept: () {},
                    onCounterOffer: (_) {},
                    onReject: () {},
                    onWithdraw: () {},
                    onPickAlternativeBook: () {},
                    onOpenMeetupPicker: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('+10.000đ'), findsOneWidget);
      expect(find.textContaining('-5.000đ'), findsOneWidget);
    });

    testWidgets('07-04 ReportAndBlockScammerPage locks submit until Tier 3 checked', (
      WidgetTester tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: UniBookTheme.light(),
          home: ReportAndBlockScammerPage(
            targetUserId: 'u-scam',
            targetUserName: 'Tài khoản nghi vấn',
            threadId: 'th-1',
            autoAttachedSnippet: 'Chuyển khoản cọc trước',
            onPickEvidencePhoto: () async => null,
            onSubmitBlock: ({
              required reason,
              required note,
              required blockImmediately,
              required evidencePhotos,
            }) async =>
                const ReportSubmissionResult(
                  reportId: 'rep-1',
                  slaHours: 2,
                  blockedUser: true,
                  canUndo10s: false,
                ),
            onBack: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final submitBtn = find.byKey(
        const ValueKey<String>('report_scammer_submit_button'),
      );
      expect(tester.widget<UniBookButton>(submitBtn).onPressed, isNull);
    });

    test('08-05 SecurityPrivacyController captures OfflineException in state', () async {
      final container = ProviderContainer(
        overrides: [
          mockEnvProvider.overrideWith(
            () => _PresetMockEnvNotifier(
              const MockEnvironmentConfig(simulateOffline: true),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(securityPrivacyControllerProvider.notifier).load();
      final state = container.read(securityPrivacyControllerProvider);
      expect(state.isLoading, isFalse);
      expect(state.errorMessage, isNotNull);
    });

    testWidgets('/home renders real HomeExplorePage instead of debug placeholder', (
      WidgetTester tester,
    ) async {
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
          child: const UniBookApp(initialLocation: AppRoutes.home),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(find.byType(HomeExplorePage), findsOneWidget);
      expect(find.textContaining('Placeholder'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
    });
  });
}
