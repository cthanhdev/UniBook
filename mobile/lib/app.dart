import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/core.dart';
import 'features/dev/components_showcase_page.dart';

/// Manages the active Light/Dark [ThemeMode] for [UniBookApp].
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;

  /// Explicitly sets the active [ThemeMode].
  void setThemeMode(ThemeMode mode) {
    state = mode;
  }

  /// Toggles between [ThemeMode.light] and [ThemeMode.dark] using
  /// [currentBrightness] when the mode is [ThemeMode.system].
  void toggle(Brightness currentBrightness) {
    state = currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
  }
}

/// Global Riverpod provider holding the active [ThemeMode].
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Route path for the Shared UI Components showcase screen.
const String devComponentsRoutePath = '/dev/components';

/// Central [GoRouter] configuration for UniBook Mobile.
///
/// Uses [devComponentsRoutePath] as the initial showcase route until Cluster 1
/// Splash and feature routes are wired in.
final uniBookRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: devComponentsRoutePath,
    routes: <RouteBase>[
      GoRoute(
        path: devComponentsRoutePath,
        name: 'dev-components',
        builder: (context, state) => const ComponentsShowcasePage(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Root application widget for UniBook Mobile.
class UniBookApp extends ConsumerWidget {
  /// Creates [UniBookApp].
  const UniBookApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(uniBookRouterProvider);

    return MaterialApp.router(
      title: 'UniBook',
      debugShowCheckedModeBanner: false,
      theme: UniBookTheme.light(),
      darkTheme: UniBookTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
