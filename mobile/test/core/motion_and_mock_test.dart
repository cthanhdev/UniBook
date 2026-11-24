import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';

Widget _wrapTestApp({
  required Widget child,
  ThemeData? theme,
  bool disableAnimations = false,
  bool reduceMotionOverride = false,
  bool enableGlassBlur = true,
}) {
  return ProviderScope(
    child: MaterialApp(
      theme: theme ?? UniBookTheme.light(),
      builder: (context, appChild) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: disableAnimations,
          ),
          child: UniBookMotionPolicy(
            reduceMotionOverride: reduceMotionOverride,
            enableGlassBlur: enableGlassBlur,
            child: appChild ?? const SizedBox.shrink(),
          ),
        );
      },
      home: Scaffold(body: child),
    ),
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

  group('UniBookMotionTokens', () {
    test('exposes exact Apple-Spring mass/stiffness/damping and <= 600ms budget', () {
      double expectedDamping(double mass, double stiffness, double ratio) =>
          2.0 * ratio * math.sqrt(mass * stiffness);

      expect(UniBookMotionTokens.springSnappy.mass, 1.0);
      expect(UniBookMotionTokens.springSnappy.stiffness, 500.0);
      expect(
        UniBookMotionTokens.springSnappy.damping,
        closeTo(expectedDamping(1.0, 500.0, 0.88), 1e-6),
      );

      expect(UniBookMotionTokens.springSmooth.mass, 1.0);
      expect(UniBookMotionTokens.springSmooth.stiffness, 224.0);
      expect(
        UniBookMotionTokens.springSmooth.damping,
        closeTo(expectedDamping(1.0, 224.0, 1.0), 1e-6),
      );

      expect(UniBookMotionTokens.springSheet.mass, 1.0);
      expect(UniBookMotionTokens.springSheet.stiffness, 171.0);
      expect(
        UniBookMotionTokens.springSheet.damping,
        closeTo(expectedDamping(1.0, 171.0, 0.88), 1e-6),
      );

      expect(UniBookMotionTokens.springBouncySoft.mass, 1.0);
      expect(UniBookMotionTokens.springBouncySoft.stiffness, 171.0);
      expect(
        UniBookMotionTokens.springBouncySoft.damping,
        closeTo(expectedDamping(1.0, 171.0, 0.70), 1e-6),
      );

      expect(UniBookMotionTokens.springRelease.mass, 1.0);
      expect(UniBookMotionTokens.springRelease.stiffness, 300.0);
      expect(
        UniBookMotionTokens.springRelease.damping,
        closeTo(expectedDamping(1.0, 300.0, 0.85), 1e-6),
      );

      expect(
        UniBookMotionTokens.maxBlockingDuration,
        lessThanOrEqualTo(const Duration(milliseconds: 600)),
      );
      expect(
        UniBookMotionTokens.errorShakeDuration,
        lessThan(const Duration(milliseconds: 300)),
      );
      expect(UniBookMotionTokens.minScaleFloor, 0.92);
      expect(
        UniBookMotionTokens.pressScaleButton,
        greaterThanOrEqualTo(UniBookMotionTokens.minScaleFloor),
      );
      expect(
        UniBookMotionTokens.pressScaleCard,
        greaterThanOrEqualTo(UniBookMotionTokens.minScaleFloor),
      );
    });
  });

  group('UniBookMotionPolicy & Reduce Motion', () {
    final reduceModes = <({String label, bool disableAnimations, bool reduceOverride})>[
      (
        label: 'MediaQuery(disableAnimations: true)',
        disableAnimations: true,
        reduceOverride: false,
      ),
      (
        label: 'UniBookMotionPolicy(reduceMotionOverride: true)',
        disableAnimations: false,
        reduceOverride: true,
      ),
    ];

    for (final mode in reduceModes) {
      testWidgets(
        '${mode.label} disables press scale, error shake, stagger, sheet slide, snackbar slide, and page slide',
        (WidgetTester tester) async {
          await setViewport(tester, const Size(390, 844));

          // 1. UniBookSpringPressable + UniBookErrorShake + UniBookStaggerEntrance
          var tapCount = 0;
          var shakeCount = 0;
          late StateSetter setLocalState;

          await tester.pumpWidget(
            _wrapTestApp(
              disableAnimations: mode.disableAnimations,
              reduceMotionOverride: mode.reduceOverride,
              child: StatefulBuilder(
                builder: (context, setState) {
                  setLocalState = setState;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      UniBookSpringPressable(
                        pressedScale: 0.93,
                        onTap: () => tapCount++,
                        child: const SizedBox(
                          width: 120,
                          height: 48,
                          child: Center(child: Text('Spring Target')),
                        ),
                      ),
                      UniBookErrorShake(
                        triggerCount: shakeCount,
                        enableHaptic: false,
                        child: Container(
                          key: const ValueKey<String>('shake_child'),
                          width: 120,
                          height: 40,
                          color: Colors.red,
                        ),
                      ),
                      UniBookStaggerEntrance(
                        index: 3,
                        child: const Text('Stagger Item 3'),
                      ),
                      Builder(
                        builder: (btnCtx) => Column(
                          children: <Widget>[
                            ElevatedButton(
                              onPressed: () {
                                UniBookBottomSheet.show<void>(
                                  context: btnCtx,
                                  title: 'Reduced Sheet',
                                  builder: (_) => const Text('Sheet Body'),
                                );
                              },
                              child: const Text('Open Sheet'),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                UniBookUndoSnackbar.show(
                                  btnCtx,
                                  message: 'Đã xóa sách',
                                );
                              },
                              child: const Text('Open Snackbar'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
          await tester.pump();

          // Stagger renders immediately without Opacity/Transform.translate wrapper.
          expect(
            find.ancestor(
              of: find.text('Stagger Item 3'),
              matching: find.byType(Opacity),
            ),
            findsNothing,
          );

          // SpringPressable keeps scale at 1.0 on pointer down under Reduce Motion.
          final gesture = await tester.startGesture(
            tester.getCenter(find.text('Spring Target')),
          );
          await tester.pump(const Duration(milliseconds: 40));
          final pressableTransform = tester.widget<Transform>(
            find.descendant(
              of: find.byType(UniBookSpringPressable),
              matching: find.byType(Transform),
            ),
          );
          expect(pressableTransform.transform.storage[0], 1.0);
          await gesture.up();
          await tester.pump();
          expect(tapCount, 1);

          // ErrorShake omits Transform.translate and keeps child stationary.
          final initialShakeTopLeft = tester.getTopLeft(
            find.byKey(const ValueKey<String>('shake_child')),
          );
          setLocalState(() => shakeCount++);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 40));
          expect(
            find.descendant(
              of: find.byType(UniBookErrorShake),
              matching: find.byType(Transform),
            ),
            findsNothing,
          );
          expect(
            tester.getTopLeft(find.byKey(const ValueKey<String>('shake_child'))),
            initialShakeTopLeft,
          );

          // BottomSheet.show uses FadeTransition instead of FractionalTranslation.
          await tester.tap(find.text('Open Sheet'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.text('Sheet Body'), findsOneWidget);
          expect(
            find.ancestor(
              of: find.byType(UniBookBottomSheet),
              matching: find.byType(FractionalTranslation),
            ),
            findsNothing,
          );
          expect(
            find.ancestor(
              of: find.byType(UniBookBottomSheet),
              matching: find.byType(FadeTransition),
            ),
            findsWidgets,
          );
          await tester.tapAt(const Offset(195, 20));
          await tester.pumpAndSettle();
          expect(find.text('Sheet Body'), findsNothing);

          // UndoSnackbar.show has zero vertical entrance translation under Reduce Motion.
          await tester.tap(find.text('Open Snackbar'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 40));
          expect(find.byType(UniBookUndoSnackbar), findsOneWidget);
          final snackTransform = tester.widget<Transform>(
            find.ancestor(
              of: find.byType(UniBookUndoSnackbar),
              matching: find.byType(Transform),
            ).first,
          );
          expect(snackTransform.transform.storage[13], 0.0);

          await tester.tap(find.text('Hoàn tác'));
          await tester.pumpAndSettle();
          expect(find.byType(UniBookUndoSnackbar), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        '${mode.label} forces UniBookPageTransitions hierarchical & modalScaleFade to fade fallback',
        (WidgetTester tester) async {
          await setViewport(tester, const Size(390, 844));

          final router = GoRouter(
            initialLocation: '/',
            routes: <RouteBase>[
              GoRoute(
                path: '/',
                pageBuilder: (context, state) =>
                    UniBookPageTransitions.tabCrossFade(
                  key: state.pageKey,
                  child: Scaffold(
                    body: Column(
                      children: <Widget>[
                        ElevatedButton(
                          onPressed: () => context.push('/detail'),
                          child: const Text('Push Detail'),
                        ),
                        ElevatedButton(
                          onPressed: () => context.push('/modal'),
                          child: const Text('Push Modal'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: '/detail',
                pageBuilder: (context, state) =>
                    UniBookPageTransitions.hierarchical(
                  key: state.pageKey,
                  child: const Scaffold(body: Text('Hierarchical Page')),
                ),
              ),
              GoRoute(
                path: '/modal',
                pageBuilder: (context, state) =>
                    UniBookPageTransitions.modalScaleFade(
                  key: state.pageKey,
                  child: const Scaffold(body: Text('Modal Page')),
                ),
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            MaterialApp.router(
              routerConfig: router,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  disableAnimations: mode.disableAnimations,
                ),
                child: UniBookMotionPolicy(
                  reduceMotionOverride: mode.reduceOverride,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Push Detail'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.text('Hierarchical Page'), findsOneWidget);
          expect(
            find.ancestor(
              of: find.text('Hierarchical Page'),
              matching: find.byType(SlideTransition),
            ),
            findsNothing,
          );
          await tester.pumpAndSettle();

          router.pop();
          await tester.pumpAndSettle();

          await tester.tap(find.text('Push Modal'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.text('Modal Page'), findsOneWidget);
          expect(
            find.ancestor(
              of: find.text('Modal Page'),
              matching: find.byType(ScaleTransition),
            ),
            findsNothing,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'UniBookPageTransitions uses SlideTransition & ScaleTransition when Reduce Motion is OFF',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        final router = GoRouter(
          initialLocation: '/',
          routes: <RouteBase>[
            GoRoute(
              path: '/',
              pageBuilder: (context, state) =>
                  UniBookPageTransitions.tabCrossFade(
                key: state.pageKey,
                child: Scaffold(
                  body: Column(
                    children: <Widget>[
                      ElevatedButton(
                        onPressed: () => context.push('/detail'),
                        child: const Text('Push Detail'),
                      ),
                      ElevatedButton(
                        onPressed: () => context.push('/modal'),
                        child: const Text('Push Modal'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/detail',
              pageBuilder: (context, state) =>
                  UniBookPageTransitions.hierarchical(
                key: state.pageKey,
                child: const Scaffold(body: Text('Detail Normal')),
              ),
            ),
            GoRoute(
              path: '/modal',
              pageBuilder: (context, state) =>
                  UniBookPageTransitions.modalScaleFade(
                key: state.pageKey,
                child: const Scaffold(body: Text('Modal Normal')),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            builder: (context, child) => UniBookMotionPolicy(
              reduceMotionOverride: false,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Push Detail'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        expect(
          find.ancestor(
            of: find.text('Detail Normal'),
            matching: find.byType(SlideTransition),
          ),
          findsWidgets,
        );
        await tester.pumpAndSettle();

        router.pop();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Push Modal'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        expect(
          find.ancestor(
            of: find.text('Modal Normal'),
            matching: find.byType(ScaleTransition),
          ),
          findsOneWidget,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('STATE-02 Interruptibility & PERF-05 Glass Blur', () {
    testWidgets(
      'UniBookSpringPressable interrupts smoothly on pointer cancel mid-animation without Ticker errors',
      (WidgetTester tester) async {
        var tapCount = 0;

        await tester.pumpWidget(
          _wrapTestApp(
            child: Center(
              child: UniBookSpringPressable(
                pressedScale: 0.94,
                enableHaptic: false,
                onTap: () => tapCount++,
                child: const SizedBox(
                  width: 140,
                  height: 48,
                  child: Center(child: Text('Interruptible')),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        double readScale() {
          final t = tester.widget<Transform>(
            find.descendant(
              of: find.byType(UniBookSpringPressable),
              matching: find.byType(Transform),
            ),
          );
          return t.transform.storage[0];
        }

        expect(readScale(), 1.0);

        final gesture = await tester.startGesture(
          tester.getCenter(find.text('Interruptible')),
        );
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(milliseconds: 24));
        final midScale = readScale();
        expect(midScale, lessThan(1.0));
        expect(midScale, greaterThanOrEqualTo(UniBookMotionTokens.minScaleFloor));

        // Cancel mid-flight (simulating scroll takeover) — must not throw Ticker errors.
        await gesture.cancel();
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pumpAndSettle();

        expect(tapCount, 0);
        expect(readScale(), closeTo(1.0, 0.005));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PERF-05: UniBookMotionPolicy(enableGlassBlur: false) omits BackdropFilter on TopBar, BottomNav5Tab, and StickyBottomBar',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        Widget buildBars({required bool enableGlassBlur}) {
          return _wrapTestApp(
            enableGlassBlur: enableGlassBlur,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                UniBookTopBar.home(
                  campusLabel: 'ĐH Bách Khoa',
                  frosted: true,
                ),
                UniBookStickyBottomBar.singleCta(
                  button: UniBookButton(label: 'Xác nhận', onPressed: () {}),
                ),
                UniBookBottomNav5Tab(
                  currentIndex: 0,
                  onTabSelected: (_) {},
                ),
              ],
            ),
          );
        }

        // Enabled -> all 3 frosted surfaces mount BackdropFilter.
        await tester.pumpWidget(buildBars(enableGlassBlur: true));
        await tester.pump();
        expect(find.byType(BackdropFilter), findsNWidgets(3));

        // Disabled -> zero BackdropFilter widgets in the tree.
        await tester.pumpWidget(buildBars(enableGlassBlur: false));
        await tester.pump();
        expect(find.byType(BackdropFilter), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'UniBookBackButton uses frosted glass BackdropFilter when blur enabled and omits it when disabled (PERF-05)',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        Widget buildBack({required bool enableGlassBlur}) {
          return _wrapTestApp(
            enableGlassBlur: enableGlassBlur,
            child: Center(
              child: UniBookBackButton(onPressed: () {}),
            ),
          );
        }

        await tester.pumpWidget(buildBack(enableGlassBlur: true));
        await tester.pump();
        expect(find.byType(BackdropFilter), findsOneWidget);
        final size = tester.getSize(find.byType(UniBookBackButton));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));

        await tester.pumpWidget(buildBack(enableGlassBlur: false));
        await tester.pump();
        expect(find.byType(BackdropFilter), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'UniBookScaffold extends frosted UniBookTopBar edge-to-edge under top status bar',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          MaterialApp(
            theme: UniBookTheme.light(),
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 844),
                padding: EdgeInsets.only(top: 44),
              ),
              child: UniBookScaffold(
                topBar: UniBookTopBar.home(
                  campusLabel: 'ĐH Bách Khoa',
                  frosted: true,
                ),
                body: const SizedBox.expand(),
              ),
            ),
          ),
        );
        await tester.pump();

        final topBarRect = tester.getRect(find.byType(UniBookTopBar));
        expect(topBarRect.top, 0.0);
        expect(
          topBarRect.height,
          greaterThanOrEqualTo(UniBookSpacing.topBarHeight + 44),
        );
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Controls & Sheet Interactions', () {
    testWidgets(
      'UniBookTextField triggers UniBookErrorShake when errorText transitions to non-empty',
      (WidgetTester tester) async {
        String? errorText;
        late StateSetter setLocalState;

        await tester.pumpWidget(
          _wrapTestApp(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: StatefulBuilder(
                builder: (context, setState) {
                  setLocalState = setState;
                  return UniBookTextField(
                    label: 'Email sinh viên',
                    errorText: errorText,
                  );
                },
              ),
            ),
          ),
        );
        await tester.pump();

        final boxFinder = find.descendant(
          of: find.byType(UniBookErrorShake),
          matching: find.byType(AnimatedContainer),
        );
        final restLeft = tester.getTopLeft(boxFinder).dx;

        setLocalState(() => errorText = 'Phải dùng email .edu.vn');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));

        // Mid-shake: horizontal translation is active.
        final shakingLeft = tester.getTopLeft(boxFinder).dx;
        expect((shakingLeft - restLeft).abs(), greaterThan(0.5));

        // Shake finishes within < 300ms and settles cleanly back to rest.
        await tester.pump(const Duration(milliseconds: 280));
        expect(tester.getTopLeft(boxFinder).dx, closeTo(restLeft, 0.01));
        expect(find.text('Phải dùng email .edu.vn'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'UniBookSegmentedTabs animates sliding pill smoothly across rapid switches',
      (WidgetTester tester) async {
        var selectedIndex = 0;
        late StateSetter setLocalState;

        await tester.pumpWidget(
          _wrapTestApp(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: StatefulBuilder(
                builder: (context, setState) {
                  setLocalState = setState;
                  return UniBookSegmentedTabs.segmented(
                    selectedIndex: selectedIndex,
                    items: const <UniBookTabItem>[
                      UniBookTabItem(label: 'Bán lại', count: 12),
                      UniBookTabItem(label: 'Trao đổi', count: 5),
                      UniBookTabItem(label: 'Tặng'),
                    ],
                    onChanged: (idx) => setLocalState(() => selectedIndex = idx),
                  );
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final pillFinder = find.descendant(
          of: find.byType(UniBookSegmentedTabs),
          matching: find.byType(Positioned),
        );
        expect(pillFinder, findsOneWidget);
        final initialLeft = tester.widget<Positioned>(pillFinder).left!;
        expect(initialLeft, 0.0);

        // Tap second segment and inspect mid-flight position.
        await tester.tap(find.text('Trao đổi (5)'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        final midLeft = tester.widget<Positioned>(pillFinder).left!;
        expect(midLeft, greaterThan(0.0));

        // Interrupt mid-flight to third segment.
        await tester.tap(find.text('Tặng'));
        await tester.pumpAndSettle();
        final finalLeft = tester.widget<Positioned>(pillFinder).left!;
        expect(finalLeft, greaterThan(midLeft));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'UniBookBottomSheet.show tracks 1:1 downward drag, snaps back on short drag, and dismisses on full drag',
      (WidgetTester tester) async {
        await setViewport(tester, const Size(390, 844));

        await tester.pumpWidget(
          _wrapTestApp(
            child: Builder(
              builder: (context) => UniBookButton(
                label: 'Mở BottomSheet',
                onPressed: () {
                  UniBookBottomSheet.show<void>(
                    context: context,
                    title: 'Bộ lọc sách',
                    builder: (_) => const SizedBox(
                      height: 280,
                      child: Center(child: Text('Kéo xuống để đóng')),
                    ),
                  );
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Mở BottomSheet'));
        await tester.pumpAndSettle();
        expect(find.text('Kéo xuống để đóng'), findsOneWidget);

        final sheetFinder = find.byType(UniBookBottomSheet);
        final initialTop = tester.getTopLeft(sheetFinder).dy;

        // 1. Short drag down (50px): moves 1:1 and snaps back cleanly on release.
        final dragPoint = tester.getCenter(find.text('Kéo xuống để đóng'));
        final shortDrag = await tester.startGesture(dragPoint);
        await shortDrag.moveBy(const Offset(0, 50));
        await tester.pump();
        final draggedTop = tester.getTopLeft(sheetFinder).dy;
        expect(draggedTop - initialTop, closeTo(50.0, 2.0));

        await shortDrag.up();
        await tester.pumpAndSettle();
        expect(find.text('Kéo xuống để đóng'), findsOneWidget);
        expect(tester.getTopLeft(sheetFinder).dy, closeTo(initialTop, 1.0));

        // 2. Full downward drag past threshold: dismisses the sheet.
        await tester.drag(
          find.text('Kéo xuống để đóng'),
          const Offset(0, 220),
        );
        await tester.pumpAndSettle();
        expect(find.text('Kéo xuống để đóng'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('MockEnvironmentConfig & runMockCall', () {
    test('default config, copyWith, and MockEnvironmentNotifier work properly', () {
      const defaults = MockEnvironmentConfig();
      expect(defaults.useMockApi, isTrue);
      expect(defaults.simulatedLatency, const Duration(milliseconds: 250));
      expect(defaults.simulateOffline, isFalse);
      expect(defaults.simulateUploadTimeout15s, isFalse);
      expect(defaults.simulate401Expired, isFalse);
      expect(defaults.simulate403Unverified, isFalse);
      expect(defaults.simulateOtpLockout, isFalse);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(mockEnvProvider), defaults);

      final notifier = container.read(mockEnvProvider.notifier);
      notifier.setSimulateOffline(true);
      notifier.setSimulate401Expired(true);
      notifier.setSimulate403Unverified(true);
      notifier.setSimulatedLatency(const Duration(milliseconds: 40));
      notifier.setUseMockApi(false);

      final updated = container.read(mockEnvProvider);
      expect(updated.simulateOffline, isTrue);
      expect(updated.simulate401Expired, isTrue);
      expect(updated.simulate403Unverified, isTrue);
      expect(updated.simulatedLatency, const Duration(milliseconds: 40));
      expect(updated.useMockApi, isFalse);

      notifier.reset();
      expect(container.read(mockEnvProvider), defaults);
    });

    test('runMockCall enforces simulatedLatency and Offline / 401 / 403 fault precedence', () async {
      const latency = Duration(milliseconds: 40);
      final sw = Stopwatch()..start();
      final ok = await runMockCall<String>(
        const MockEnvironmentConfig(simulatedLatency: latency),
        () async => 'payload',
      );
      sw.stop();

      expect(ok, 'payload');
      expect(sw.elapsedMilliseconds, greaterThanOrEqualTo(30));

      // OfflineException wins over 401 & 403 even when requiresAuth: false.
      await expectLater(
        runMockCall<void>(
          const MockEnvironmentConfig(
            simulatedLatency: Duration.zero,
            simulateOffline: true,
            simulate401Expired: true,
            simulate403Unverified: true,
          ),
          () async {},
          requiresAuth: false,
          requiresVerified: true,
        ),
        throwsA(
          isA<OfflineException>()
              .having((e) => e.code, 'code', 'NETWORK_OFFLINE')
              .having((e) => e.statusCode, 'statusCode', isNull),
        ),
      );

      // SessionExpired401Exception applies when requiresAuth is true and takes precedence over 403.
      await expectLater(
        runMockCall<void>(
          const MockEnvironmentConfig(
            simulatedLatency: Duration.zero,
            simulate401Expired: true,
            simulate403Unverified: true,
          ),
          () async {},
          requiresAuth: true,
          requiresVerified: true,
        ),
        throwsA(
          isA<SessionExpired401Exception>()
              .having((e) => e.code, 'code', 'AUTH_401_EXPIRED')
              .having((e) => e.statusCode, 'statusCode', 401),
        ),
      );

      // Unauthenticated call bypasses 401 gate.
      final publicRes = await runMockCall<int>(
        const MockEnvironmentConfig(
          simulatedLatency: Duration.zero,
          simulate401Expired: true,
        ),
        () async => 200,
        requiresAuth: false,
      );
      expect(publicRes, 200);

      // Unverified403Exception applies when requiresVerified is true.
      await expectLater(
        runMockCall<void>(
          const MockEnvironmentConfig(
            simulatedLatency: Duration.zero,
            simulate403Unverified: true,
          ),
          () async {},
          requiresAuth: true,
          requiresVerified: true,
        ),
        throwsA(
          isA<Unverified403Exception>()
              .having((e) => e.code, 'code', 'AUTH_403_UNVERIFIED')
              .having((e) => e.statusCode, 'statusCode', 403),
        ),
      );
    });
  });

  group('ComponentsShowcasePage Motion Lab toggles', () {
    final configs = <({String themeName, bool isDark, Size viewport})>[
      (themeName: 'Light', isDark: false, viewport: const Size(390, 844)),
      (themeName: 'Light', isDark: false, viewport: const Size(360, 780)),
      (themeName: 'Dark', isDark: true, viewport: const Size(390, 844)),
      (themeName: 'Dark', isDark: true, viewport: const Size(360, 780)),
    ];

    for (final cfg in configs) {
      testWidgets(
        'renders reduce_motion_toggle & glass_blur_toggle cleanly (${cfg.themeName}, ${cfg.viewport.width.toInt()}x${cfg.viewport.height.toInt()})',
        (WidgetTester tester) async {
          await setViewport(tester, cfg.viewport);

          await tester.pumpWidget(
            const ProviderScope(
              child: UniBookApp(initialLocation: AppRoutes.devComponents),
            ),
          );
          await tester.pump(const Duration(milliseconds: 250));

          if (cfg.isDark) {
            await tester.tap(
              find.byKey(const ValueKey<String>('theme_toggle_button')),
            );
            await tester.pumpAndSettle();
          }

          final verticalScrollable = find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          );
          final reduceToggleFinder = find.byKey(
            const ValueKey<String>('reduce_motion_toggle'),
          );
          final glassBlurToggleFinder = find.byKey(
            const ValueKey<String>('glass_blur_toggle'),
          );

          await tester.scrollUntilVisible(
            reduceToggleFinder,
            400,
            scrollable: verticalScrollable,
          );
          await tester.ensureVisible(reduceToggleFinder);
          await tester.pumpAndSettle();
          expect(reduceToggleFinder, findsOneWidget);
          expect(tester.widget<Switch>(reduceToggleFinder).value, isFalse);

          // Toggle Reduce Motion ON and verify live state update.
          await tester.tap(reduceToggleFinder);
          await tester.pumpAndSettle();
          expect(tester.widget<Switch>(reduceToggleFinder).value, isTrue);
          expect(find.text('Reduce Motion: ON'), findsOneWidget);

          await tester.scrollUntilVisible(
            glassBlurToggleFinder,
            200,
            scrollable: verticalScrollable,
          );
          await tester.ensureVisible(glassBlurToggleFinder);
          await tester.pumpAndSettle();
          expect(glassBlurToggleFinder, findsOneWidget);
          expect(tester.widget<Switch>(glassBlurToggleFinder).value, isTrue);

          // Toggle Glass Blur OFF and verify live state update & no overflow.
          await tester.tap(glassBlurToggleFinder);
          await tester.pumpAndSettle();
          expect(tester.widget<Switch>(glassBlurToggleFinder).value, isFalse);
          expect(find.text('Glass Blur: OFF'), findsOneWidget);

          expect(tester.takeException(), isNull);

          // Unmount cleanly so stagger timers or routes dispose without leaks.
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        },
      );
    }
  });
}
