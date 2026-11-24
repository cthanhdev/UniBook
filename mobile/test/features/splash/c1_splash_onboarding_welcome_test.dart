import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/splash/data/mock_session_bootstrap_repository.dart';
import 'package:unibook_mobile/features/splash/domain/session_bootstrap_repository.dart';
import 'package:unibook_mobile/features/splash/presentation/onboarding_page.dart';
import 'package:unibook_mobile/features/splash/presentation/splash_flow_routes.dart';
import 'package:unibook_mobile/features/splash/presentation/splash_page.dart';
import 'package:unibook_mobile/features/splash/presentation/splash_providers.dart';
import 'package:unibook_mobile/features/splash/presentation/welcome_pitch_page.dart';

class _PresetMockEnvNotifier extends MockEnvironmentNotifier {
  _PresetMockEnvNotifier(this._initial);

  final MockEnvironmentConfig _initial;

  @override
  MockEnvironmentConfig build() => _initial;
}

Widget _wrapStandalone({
  required Widget child,
  required bool isDark,
  bool disableAnimations = false,
  bool reduceMotionOverride = false,
}) {
  return MaterialApp(
    theme: isDark ? UniBookTheme.dark() : UniBookTheme.light(),
    builder: (context, appChild) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: disableAnimations,
        ),
        child: UniBookMotionPolicy(
          reduceMotionOverride: reduceMotionOverride,
          child: appChild ?? const SizedBox.shrink(),
        ),
      );
    },
    home: child,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<void> setViewport(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  final matrix = <({String themeName, bool isDark, Size viewport})>[
    (themeName: 'Light', isDark: false, viewport: const Size(390, 844)),
    (themeName: 'Light', isDark: false, viewport: const Size(360, 780)),
    (themeName: 'Dark', isDark: true, viewport: const Size(390, 844)),
    (themeName: 'Dark', isDark: true, viewport: const Size(360, 780)),
  ];

  group('SplashPage (01-01, 01-02)', () {
    for (final cfg in matrix) {
      testWidgets(
        'renders 01-01 & 01-02 without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          var completed = 0;
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: SplashPage(
                isCheckingSession: false,
                showReplayButton: true,
                onAnimationComplete: () => completed++,
              ),
            ),
          );

          await tester.pump(const Duration(milliseconds: 200));
          expect(find.text('UniBook'), findsOneWidget);
          expect(find.text('Campus Exchange'), findsOneWidget);
          expect(find.text('Bỏ qua'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Completes within <= 900ms.
          await tester.pump(const Duration(milliseconds: 700));
          expect(completed, 1);

          // Calm launch state (01-02).
          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: const SplashPage(isCheckingSession: true),
            ),
          );
          await tester.pump(const Duration(milliseconds: 250));
          expect(find.text('Đang kiểm tra phiên...'), findsOneWidget);
          expect(find.text('Tiếp tục'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    }

    testWidgets(
      'skip button has >= 44x44 touch target (PT-06) and triggers callbacks',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));
        var skipped = 0;
        var completed = 0;

        await tester.pumpWidget(
          _wrapStandalone(
            isDark: false,
            child: SplashPage(
              onSkipPressed: () => skipped++,
              onAnimationComplete: () => completed++,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        final skipText = find.text('Bỏ qua');
        final pressable = find.ancestor(
          of: skipText,
          matching: find.byType(UniBookSpringPressable),
        );
        final size = tester.getSize(pressable);
        expect(size.width, greaterThanOrEqualTo(44));
        expect(size.height, greaterThanOrEqualTo(44));

        await tester.tap(pressable);
        await tester.pump();
        expect(skipped, 1);
        expect(completed, 1);
      },
    );

    testWidgets(
      'honors Reduce Motion by completing in fadeQuick (180ms) and stays calm when isCheckingSession is true',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        var completed = 0;
        await tester.pumpWidget(
          _wrapStandalone(
            isDark: false,
            disableAnimations: true,
            child: SplashPage(
              isCheckingSession: false,
              onAnimationComplete: () => completed++,
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 180));
        expect(completed, 1);

        // When isCheckingSession is true, SplashPage remains in calm launch state.
        var checkingCompleted = 0;
        await tester.pumpWidget(
          _wrapStandalone(
            isDark: false,
            reduceMotionOverride: true,
            child: SplashPage(
              isCheckingSession: true,
              onAnimationComplete: () => checkingCompleted++,
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 1000));
        expect(checkingCompleted, 0);
        expect(find.text('Đang kiểm tra phiên...'), findsOneWidget);
      },
    );

    testWidgets(
      'Dark Mode SplashPage renders soft ambient glow with blur enabled and disabled (PERF-05)',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        for (final blurEnabled in <bool>[true, false]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: UniBookTheme.dark(),
              builder: (context, appChild) {
                return UniBookMotionPolicy(
                  enableGlassBlur: blurEnabled,
                  child: appChild ?? const SizedBox.shrink(),
                );
              },
              home: const SplashPage(isCheckingSession: true),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('UniBook'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('OnboardingPage (01-03, 01-04, 01-05)', () {
    for (final cfg in matrix) {
      testWidgets(
        'renders all 3 steps without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          for (var step = 0; step < 3; step++) {
            await tester.pumpWidget(
              _wrapStandalone(
                isDark: cfg.isDark,
                child: OnboardingPage(
                  key: ValueKey<int>(step),
                  initialPage: step,
                  onFinishToWelcome: () {},
                  onSkip: () {},
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 150));

            if (step == 0) {
              expect(find.text('Xem rõ trang đánh dấu & đồ tặng kèm'), findsOneWidget);
              expect(find.text('Mới 92%'), findsOneWidget);
              expect(find.text('Tr. 42–48'), findsAtLeastNWidgets(1));
              expect(find.text('Đồ tặng kèm'), findsOneWidget);
            } else if (step == 1) {
              expect(
                find.text('Gợi ý sách kỳ tới & Giao dịch an toàn'),
                findsOneWidget,
              );
              expect(find.text('Campus Meetup'), findsOneWidget);
              expect(find.text('COD đồng kiểm 0đ cọc'), findsOneWidget);
            } else {
              expect(
                find.text('Sẵn sàng kết nối sinh viên cùng trường'),
                findsOneWidget,
              );
              expect(find.text('Cho phép thông báo & Tiếp tục'), findsOneWidget);
              expect(find.text('Để sau, tiếp tục'), findsOneWidget);
            }
            expect(tester.takeException(), isNull);
          }

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    }

    testWidgets(
      'supports 1:1 swipe transitions, >= 44x44 skip (FLOW-01), PopScope step 3 -> 2 -> 1, and Step 3 CTAs',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));
        var skipCalls = 0;
        var finishCalls = 0;
        var notificationRequests = 0;

        await tester.pumpWidget(
          _wrapStandalone(
            isDark: false,
            child: OnboardingPage(
              onSkip: () => skipCalls++,
              onRequestNotifications: () async {
                notificationRequests++;
                return true;
              },
              onFinishToWelcome: () => finishCalls++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Check "Bỏ qua" touch target >= 44x44.
        final skipButton = find.ancestor(
          of: find.text('Bỏ qua'),
          matching: find.byType(UniBookSpringPressable),
        );
        final skipSize = tester.getSize(skipButton);
        expect(skipSize.width, greaterThanOrEqualTo(44));
        expect(skipSize.height, greaterThanOrEqualTo(44));

        // Step 1 -> Step 2 via 1:1 horizontal swipe.
        expect(find.text('Xem rõ trang đánh dấu & đồ tặng kèm'), findsOneWidget);
        await tester.drag(find.byType(PageView), const Offset(-320, 0));
        await tester.pumpAndSettle();
        expect(find.text('Gợi ý sách kỳ tới & Giao dịch an toàn'), findsOneWidget);

        // Step 2 -> Step 3 via "Tiếp theo".
        await tester.tap(find.text('Tiếp theo'));
        await tester.pumpAndSettle();
        expect(find.text('Sẵn sàng kết nối sinh viên cùng trường'), findsOneWidget);

        // PopScope: system back on Step 3 -> Step 2 -> Step 1.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Gợi ý sách kỳ tới & Giao dịch an toàn'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Xem rõ trang đánh dấu & đồ tặng kèm'), findsOneWidget);

        // Advance back to Step 3 and test notification permission CTA.
        await tester.tap(find.text('Tiếp theo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tiếp theo'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Cho phép thông báo & Tiếp tục'));
        await tester.pumpAndSettle();
        expect(notificationRequests, 1);
        expect(finishCalls, 1);

        // Test "Để sau, tiếp tục" without dead-end.
        await tester.tap(find.text('Để sau, tiếp tục'));
        await tester.pumpAndSettle();
        expect(finishCalls, 2);

        // Test "Bỏ qua".
        await tester.tap(skipButton);
        await tester.pumpAndSettle();
        expect(skipCalls, 1);
      },
    );

    testWidgets(
      'Onboarding back button animates smoothly from hidden (Step 1) to visible with 12dp gap before logo (Step 2)',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          _wrapStandalone(
            isDark: false,
            child: OnboardingPage(
              onFinishToWelcome: () {},
              onSkip: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        // On Step 1 (page 0), back button is collapsed & transparent.
        final backFinder = find.byType(UniBookBackButton);
        expect(backFinder, findsOneWidget);
        final step1Opacity = tester.widget<Opacity>(
          find.ancestor(of: backFinder, matching: find.byType(Opacity)).first,
        );
        expect(step1Opacity.opacity, 0.0);

        // Advance to Step 2 -> back button becomes fully visible with >= 12dp gap before logo.
        await tester.tap(find.text('Tiếp theo'));
        await tester.pumpAndSettle();

        final step2Opacity = tester.widget<Opacity>(
          find.ancestor(of: backFinder, matching: find.byType(Opacity)).first,
        );
        expect(step2Opacity.opacity, 1.0);

        final backRect = tester.getRect(backFinder);
        final logoRect = tester.getRect(find.byType(UniBookLogo));
        expect(logoRect.left - backRect.right, greaterThanOrEqualTo(11.5));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('WelcomePitchPage (02-01)', () {
    for (final cfg in matrix) {
      testWidgets(
        'renders without overflow (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          await tester.pumpWidget(
            _wrapStandalone(
              isDark: cfg.isDark,
              child: WelcomePitchPage(
                onVerifyStudent: () {},
                onSignIn: () {},
                onGuestPreview: () {},
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 150));

          expect(
            find.text('Trao đổi & Mua lại giáo trình ngay trong trường'),
            findsOneWidget,
          );
          expect(find.text('Xác minh sinh viên ngay'), findsOneWidget);
          expect(find.text('Đã có tài khoản? Đăng nhập'), findsOneWidget);
          expect(find.text('Xem thử giáo trình (Chỉ đọc)'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    }

    testWidgets(
      'all 3 CTA touch targets are >= 44x44 (48dp buttons) and invoke callbacks',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));
        var verifyCalls = 0;
        var signInCalls = 0;
        var guestCalls = 0;

        await tester.pumpWidget(
          _wrapStandalone(
            isDark: false,
            child: WelcomePitchPage(
              onVerifyStudent: () => verifyCalls++,
              onSignIn: () => signInCalls++,
              onGuestPreview: () => guestCalls++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final verifyFinder = find.ancestor(
          of: find.text('Xác minh sinh viên ngay'),
          matching: find.byType(UniBookButton),
        );
        final signInFinder = find.ancestor(
          of: find.text('Đã có tài khoản? Đăng nhập'),
          matching: find.byType(UniBookButton),
        );
        final guestFinder = find.ancestor(
          of: find.text('Xem thử giáo trình (Chỉ đọc)'),
          matching: find.byType(UniBookSpringPressable),
        );

        final verifySize = tester.getSize(verifyFinder);
        final signInSize = tester.getSize(signInFinder);
        final guestSize = tester.getSize(guestFinder);

        expect(verifySize.height, greaterThanOrEqualTo(48));
        expect(verifySize.width, greaterThanOrEqualTo(44));
        expect(signInSize.height, greaterThanOrEqualTo(48));
        expect(signInSize.width, greaterThanOrEqualTo(44));
        expect(guestSize.height, greaterThanOrEqualTo(44));
        expect(guestSize.width, greaterThanOrEqualTo(44));

        await tester.tap(verifyFinder);
        await tester.pump();
        await tester.tap(signInFinder);
        await tester.pump();
        await tester.tap(guestFinder);
        await tester.pump();

        expect(verifyCalls, 1);
        expect(signInCalls, 1);
        expect(guestCalls, 1);
      },
    );
  });

  group('M-APP-01 Mock & Flow Integration', () {
    testWidgets(
      'firstLaunch -> /onboarding -> /welcome -> /home (Guest Read-Only)',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mockEnvProvider.overrideWith(
                () => _PresetMockEnvNotifier(
                  const MockEnvironmentConfig(
                    simulatedLatency: Duration(milliseconds: 20),
                  ),
                ),
              ),
            ],
            child: const UniBookApp(),
          ),
        );

        // Splash -> /onboarding after <= 900ms.
        await tester.pump(const Duration(milliseconds: 950));
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingPage), findsOneWidget);

        // Complete all 3 steps -> /welcome.
        await tester.tap(find.text('Tiếp theo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tiếp theo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cho phép thông báo & Tiếp tục'));
        await tester.pumpAndSettle();
        expect(find.byType(WelcomePitchPage), findsOneWidget);

        // Verify /auth/verify & /auth/signin have zero dead-end back to /welcome.
        await tester.tap(find.text('Xác minh sinh viên ngay'));
        await tester.pumpAndSettle();
        expect(find.byType(UniBookBackButton), findsOneWidget);
        await tester.tap(find.byType(UniBookBackButton));
        await tester.pumpAndSettle();
        expect(find.byType(WelcomePitchPage), findsOneWidget);

        // Enter Guest Read-Only -> /home.
        await tester.tap(find.text('Xem thử giáo trình (Chỉ đọc)'));
        await tester.pumpAndSettle();
        expect(find.byType(HomePlaceholderPage), findsOneWidget);
        expect(find.text('Guest Read-Only'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('home_explore_scroll_view')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'authenticated session routes directly from /splash to /home',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mockEnvProvider.overrideWith(
                () => _PresetMockEnvNotifier(
                  const MockEnvironmentConfig(
                    simulatedLatency: Duration(milliseconds: 20),
                  ),
                ),
              ),
              sessionBootstrapRepositoryProvider.overrideWith((ref) {
                return MockSessionBootstrapRepository(
                  ref,
                  notificationAdapter: MockNotificationPermissionAdapter(
                    initialGranted: true,
                  ),
                  initialStatus: const SessionBootstrapStatus(
                    startupState: SessionStartupState.authenticated,
                    hasCompletedOnboarding: true,
                    isVerifiedStudent: true,
                    notificationPermissionGranted: true,
                    campusName: 'Cơ sở 1 — Lý Thường Kiệt',
                  ),
                );
              }),
            ],
            child: const UniBookApp(),
          ),
        );

        await tester.pump(const Duration(milliseconds: 950));
        await tester.pumpAndSettle();

        expect(find.byType(HomePlaceholderPage), findsOneWidget);
        expect(find.text('Verified Student'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('home_explore_scroll_view')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'simulateOffline: true shows UniBookAlertBanner.offline retry UI and recovers cleanly',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        final container = ProviderContainer(
          overrides: [
            mockEnvProvider.overrideWith(
              () => _PresetMockEnvNotifier(
                const MockEnvironmentConfig(
                  simulatedLatency: Duration(milliseconds: 20),
                  simulateOffline: true,
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const UniBookApp(),
          ),
        );

        await tester.pump(const Duration(milliseconds: 950));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('splash_offline_banner')),
          findsOneWidget,
        );
        expect(find.text('Thử lại'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('splash_offline_welcome_button')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Restore network and tap [Thử lại] -> routes cleanly to /onboarding.
        container.read(mockEnvProvider.notifier).setSimulateOffline(false);
        await tester.tap(find.text('Thử lại'));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '401 expired session falls back gracefully to /onboarding without blocking Splash',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mockEnvProvider.overrideWith(
                () => _PresetMockEnvNotifier(
                  const MockEnvironmentConfig(
                    simulatedLatency: Duration(milliseconds: 20),
                    simulate401Expired: true,
                  ),
                ),
              ),
            ],
            child: const UniBookApp(),
          ),
        );

        await tester.pump(const Duration(milliseconds: 950));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      '/dev/components open_splash_flow_button navigates to /splash cleanly',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          const ProviderScope(
            child: UniBookApp(initialLocation: AppRoutes.devComponents),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));

        final verticalScrollable = find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        );
        final openSplashButton = find.byKey(
          const ValueKey<String>('open_splash_flow_button'),
        );
        await tester.scrollUntilVisible(
          openSplashButton,
          400,
          scrollable: verticalScrollable,
        );
        await tester.ensureVisible(openSplashButton);
        await tester.pumpAndSettle();

        await tester.tap(openSplashButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(SplashPage), findsOneWidget);

        // Drain the <= 900ms splash sequence & 250ms mock session timer cleanly.
        await tester.pump(const Duration(milliseconds: 950));
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingPage), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
