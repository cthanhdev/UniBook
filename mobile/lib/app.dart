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

/// Manages the developer/accessibility Reduce Motion override for [UniBookApp].
class ReduceMotionOverrideNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Explicitly sets whether Reduce Motion is forced on.
  void setEnabled(bool enabled) {
    state = enabled;
  }

  /// Toggles the Reduce Motion override.
  void toggle() {
    state = !state;
  }
}

/// Global Riverpod provider controlling `UniBookMotionPolicy.reduceMotionOverride`
/// (`false` by default).
final reduceMotionOverrideProvider =
    NotifierProvider<ReduceMotionOverrideNotifier, bool>(
  ReduceMotionOverrideNotifier.new,
);

/// Manages the PERF-05 glass blur toggle for sticky surfaces in [UniBookApp].
class GlassBlurEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  /// Explicitly sets whether `BackdropFilter` glass blur is enabled.
  void setEnabled(bool enabled) {
    state = enabled;
  }

  /// Toggles glass blur rendering (`PERF-05`).
  void toggle() {
    state = !state;
  }
}

/// Global Riverpod provider controlling `UniBookMotionPolicy.enableGlassBlur`
/// (`true` by default).
final glassBlurEnabledProvider =
    NotifierProvider<GlassBlurEnabledNotifier, bool>(
  GlassBlurEnabledNotifier.new,
);

/// Route path for the Shared UI Components showcase screen.
const String devComponentsRoutePath = '/dev/components';

/// Sub-route path for testing [UniBookPageTransitions.hierarchical] push/pop.
const String devMotionDetailRoutePath = '/dev/components/motion-detail';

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
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const ComponentsShowcasePage(),
        ),
        routes: <RouteBase>[
          GoRoute(
            path: 'motion-detail',
            name: 'dev-motion-detail',
            pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
              key: state.pageKey,
              name: state.name,
              child: const MotionTransitionDetailPage(),
            ),
          ),
        ],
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
    final reduceMotionOverride = ref.watch(reduceMotionOverrideProvider);
    final glassBlurEnabled = ref.watch(glassBlurEnabledProvider);
    final router = ref.watch(uniBookRouterProvider);

    return MaterialApp.router(
      title: 'UniBook',
      debugShowCheckedModeBanner: false,
      theme: UniBookTheme.light(),
      darkTheme: UniBookTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        return UniBookMotionPolicy(
          reduceMotionOverride: reduceMotionOverride,
          enableGlassBlur: glassBlurEnabled,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
