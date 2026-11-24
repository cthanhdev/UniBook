import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';
import 'package:unibook_mobile/core/core.dart';
import 'package:unibook_mobile/features/splash/presentation/onboarding_page.dart';
import 'package:unibook_mobile/features/splash/presentation/splash_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<void> setViewport(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  testWidgets(
    'UniBookApp() boots to /splash without overflow at 390x844 and 360x780',
    (WidgetTester tester) async {
      for (final size in const <Size>[Size(390, 844), Size(360, 780)]) {
        await setViewport(tester, size);

        await tester.pumpWidget(
          const ProviderScope(
            child: UniBookApp(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(SplashPage), findsOneWidget);
        expect(find.text('UniBook'), findsOneWidget);
        expect(find.text('Campus Exchange'), findsOneWidget);

        // Complete the <= 900ms splash sequence + 250ms mock session check.
        await tester.pump(const Duration(milliseconds: 950));
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingPage), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    },
  );

  testWidgets(
    'UniBookApp(initialLocation: AppRoutes.devComponents) boots to /dev/components without overflow at 390x844 and 360x780',
    (WidgetTester tester) async {
      for (final size in const <Size>[Size(390, 844), Size(360, 780)]) {
        await setViewport(tester, size);

        await tester.pumpWidget(
          const ProviderScope(
            child: UniBookApp(initialLocation: AppRoutes.devComponents),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('UniBook UI Kit'), findsOneWidget);
        expect(find.text('Shared UI Component System'), findsOneWidget);
        expect(find.text('Light Mode'), findsOneWidget);
        expect(find.byType(UniBookBottomNav5Tab), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }
    },
  );

  testWidgets(
    'ComponentsShowcasePage theme toggle switches Light <-> Dark cleanly on /dev/components',
    (WidgetTester tester) async {
      await setViewport(tester, const Size(390, 844));

      await tester.pumpWidget(
        const ProviderScope(
          child: UniBookApp(initialLocation: AppRoutes.devComponents),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Light Mode'), findsOneWidget);
      expect(find.text('Dark Mode'), findsNothing);

      final lightScaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(lightScaffold.backgroundColor, UniBookColors.bgCanvas);

      final toggleFinder = find.byKey(const ValueKey<String>('theme_toggle_button'));
      expect(toggleFinder, findsOneWidget);

      await tester.tap(toggleFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Dark Mode'), findsOneWidget);
      expect(find.text('Light Mode'), findsNothing);

      final darkScaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(darkScaffold.backgroundColor, UniBookColors.darkBgCanvas);

      // Toggle back to Light Mode.
      await tester.tap(toggleFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Light Mode'), findsOneWidget);
      expect(find.text('Dark Mode'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
