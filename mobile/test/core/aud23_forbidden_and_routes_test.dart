import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unibook_mobile/app.dart';

void main() {
  testWidgets(
    'AUD-23: blank parameterized route redirects to home instead of mock ID',
    (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final router = container.read(
        uniBookRouterFamilyProvider('/books/%20'),
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.home,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    },
  );
}
