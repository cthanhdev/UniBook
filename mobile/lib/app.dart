import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/core.dart';
import 'features/auth/domain/auth_repository.dart';
import 'features/auth/presentation/auth_flow_routes.dart';
import 'features/book_detail/domain/book_detail_repository.dart';
import 'features/book_detail/presentation/book_detail_flow_routes.dart';
import 'features/dev/components_showcase_page.dart';
import 'features/handover/presentation/handover_flow_routes.dart';
import 'features/listing_wizard/presentation/listing_wizard_flow_routes.dart';
import 'features/discovery/presentation/discovery_flow_routes.dart';
import 'features/profile_storefront/presentation/profile_storefront_flow_routes.dart';
import 'features/safe_chat/presentation/safe_chat_flow_routes.dart';
import 'features/safety/presentation/safety_flow_routes.dart';
import 'features/settings_notifications/presentation/settings_notifications_flow_routes.dart';
import 'features/splash/domain/session_bootstrap_repository.dart';
import 'features/splash/presentation/splash_flow_routes.dart';
import 'features/splash/presentation/splash_providers.dart';

export 'features/splash/presentation/splash_flow_routes.dart' show AppRoutes;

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
const String devComponentsRoutePath = AppRoutes.devComponents;

/// Sub-route path for testing [UniBookPageTransitions.hierarchical] push/pop.
const String devMotionDetailRoutePath = AppRoutes.devMotionDetail;

const List<String> _verifiedOnlyRoutePrefixes = <String>[
  AppRoutes.listingCreate,
  AppRoutes.listingSuccess,
  AppRoutes.myDraftsSold,
  AppRoutes.myStorefront,
  '/chats/',
  '/handover/',
  '/safety/report-',
];

const List<String> _authRequiredRoutePrefixes = <String>[
  ..._verifiedOnlyRoutePrefixes,
  AppRoutes.favorites,
  AppRoutes.nextSemesterCourses,
  AppRoutes.notifications,
  AppRoutes.appSettings,
];

bool _matchesPrefix(String location, List<String> prefixes) {
  for (final prefix in prefixes) {
    if (location == prefix || location.startsWith(prefix)) {
      return true;
    }
  }
  return false;
}

String _requiredParam(GoRouterState state, String key) =>
    state.pathParameters[key]?.trim() ?? '';

String? _redirectIfBlankParam(GoRouterState state, String key) =>
    _requiredParam(state, key).isEmpty ? AppRoutes.home : null;

/// Builds the central [GoRouter] configuration for UniBook Mobile starting at
/// [initialLocation] (defaults to [AppRoutes.splash]).
GoRouter uniBookRouter({
  String initialLocation = AppRoutes.splash,
  GoRouterRedirect? redirect,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    redirect: redirect,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        pageBuilder: (context, state) => UniBookPageTransitions.tabCrossFade(
          key: state.pageKey,
          name: state.name,
          child: const SplashScreenHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const OnboardingScreenHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        name: 'welcome',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const WelcomeScreenHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        pageBuilder: (context, state) => UniBookPageTransitions.tabCrossFade(
          key: state.pageKey,
          name: state.name,
          child: const UniBookHomeShell(),
        ),
      ),
      GoRoute(
        path: AppRoutes.authVerify,
        name: 'auth-verify',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const AuthEmailMssvHost(initialMode: AuthFormMode.register),
        ),
      ),
      GoRoute(
        path: AppRoutes.authSignIn,
        name: 'auth-signin',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const AuthEmailMssvHost(initialMode: AuthFormMode.signIn),
        ),
      ),
      GoRoute(
        path: AppRoutes.authOtp,
        name: 'auth-otp',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const OtpVerificationHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.authSelectCourses,
        name: 'auth-select-courses',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const VerifiedSelectCoursesHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.authIdCard,
        name: 'auth-id-card',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const IdCardUploadHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.authIdCardPending,
        name: 'auth-id-card-pending',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const IdCardPendingHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.authIdCardRejected,
        name: 'auth-id-card-rejected',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const IdCardRejectedHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.nextSemesterCourses,
        name: 'next-semester-courses',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const NextSemesterCoursesSettingsHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.bookDetail,
        name: 'book-detail',
        redirect: (context, state) => _redirectIfBlankParam(state, 'id'),
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: BookDetailHost(
            listingId: _requiredParam(state, 'id'),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.bookHighlight,
        name: 'book-highlight',
        redirect: (context, state) => _redirectIfBlankParam(state, 'id'),
        pageBuilder: (context, state) {
          final id = _requiredParam(state, 'id');
          final pageStr = state.uri.queryParameters['page'] ?? '0';
          final pageIdx = int.tryParse(pageStr) ?? 0;
          final extraDetail = state.extra is BookDetailData
              ? state.extra! as BookDetailData
              : null;
          return UniBookPageTransitions.tabCrossFade(
            key: state.pageKey,
            name: state.name,
            child: HighlightInspectorHost(
              listingId: id,
              initialPageIndex: pageIdx,
              preloadedDetail: extraDetail,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.favorites,
        name: 'favorites',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const SavedFavoritesHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.listingCreate,
        name: 'listingCreate',
        pageBuilder: (context, state) => UniBookPageTransitions.modalBottomUp(
          key: state.pageKey,
          name: state.name,
          child: const ListingWizardHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.listingSuccess,
        name: 'listingSuccess',
        pageBuilder: (context, state) => UniBookPageTransitions.tabCrossFade(
          key: state.pageKey,
          name: state.name,
          child: const ListingSuccessHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.myDraftsSold,
        name: 'myDraftsSold',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const MyDraftsAndSoldHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.myStorefront,
        name: 'myStorefront',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const MyStorefrontHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.sellerProfile,
        name: 'sellerProfile',
        redirect: (context, state) => _redirectIfBlankParam(state, 'id'),
        pageBuilder: (context, state) {
          final sellerId = _requiredParam(state, 'id');
          return UniBookPageTransitions.hierarchical(
            key: state.pageKey,
            name: state.name,
            child: PublicSellerProfileHost(sellerId: sellerId),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.sellerReviews,
        name: 'sellerReviews',
        redirect: (context, state) => _redirectIfBlankParam(state, 'id'),
        pageBuilder: (context, state) {
          final sellerId = _requiredParam(state, 'id');
          return UniBookPageTransitions.hierarchical(
            key: state.pageKey,
            name: state.name,
            child: AllStudentReviewsHost(sellerId: sellerId),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.chatThread,
        name: 'chatThread',
        redirect: (context, state) => _redirectIfBlankParam(state, 'threadId'),
        pageBuilder: (context, state) {
          final threadId = _requiredParam(state, 'threadId');
          return UniBookPageTransitions.hierarchical(
            key: state.pageKey,
            name: state.name,
            child: SafeChatThreadHost(threadId: threadId),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.codRejectReturn,
        name: 'codRejectReturn',
        redirect: (context, state) => _redirectIfBlankParam(state, 'orderId'),
        pageBuilder: (context, state) {
          final orderId = _requiredParam(state, 'orderId');
          return UniBookPageTransitions.hierarchical(
            key: state.pageKey,
            name: state.name,
            child: CodRejectReturnHost(orderId: orderId),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.rateTransaction,
        name: 'rateTransaction',
        redirect: (context, state) => _redirectIfBlankParam(state, 'txId'),
        pageBuilder: (context, state) {
          final txId = _requiredParam(state, 'txId');
          return UniBookPageTransitions.hierarchical(
            key: state.pageKey,
            name: state.name,
            child: RateTransactionHost(transactionId: txId),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.reportListing,
        name: 'reportListing',
        redirect: (context, state) => _redirectIfBlankParam(state, 'listingId'),
        pageBuilder: (context, state) {
          final listingId = _requiredParam(state, 'listingId');
          return UniBookPageTransitions.hierarchical(
            key: state.pageKey,
            name: state.name,
            child: ReportInaccurateListingHost(listingId: listingId),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.reportScammer,
        name: 'reportScammer',
        redirect: (context, state) => _redirectIfBlankParam(state, 'userId'),
        pageBuilder: (context, state) {
          final userId = _requiredParam(state, 'userId');
          final name = state.uri.queryParameters['name']?.trim() ?? '';
          final threadId =
              state.uri.queryParameters['threadId']?.trim() ?? '';
          return UniBookPageTransitions.hierarchical(
            key: state.pageKey,
            name: state.name,
            child: ReportAndBlockScammerHost(
              targetUserId: userId,
              targetUserName: name,
              threadId: threadId,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.reportConfirmed,
        name: 'reportConfirmed',
        pageBuilder: (context, state) {
          final reportId =
              state.uri.queryParameters['reportId']?.trim() ?? '';
          final name = state.uri.queryParameters['name']?.trim() ?? '';
          final sla =
              int.tryParse(state.uri.queryParameters['slaHours'] ?? '2') ?? 2;
          return UniBookPageTransitions.hierarchical(
            key: state.pageKey,
            name: state.name,
            child: ReportConfirmedHost(
              reportId: reportId,
              targetUserName: name,
              slaHours: sla,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.safetyCenter,
        name: 'safetyCenter',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const SafetyCenterHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        name: 'notifications',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const NotificationsCenterHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.activityLog,
        name: 'activityLog',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const NotificationsCenterHost(initialShowActivityLog: true),
        ),
      ),
      GoRoute(
        path: AppRoutes.appSettings,
        name: 'appSettings',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const AppSettingsHost(),
        ),
      ),
      GoRoute(
        path: AppRoutes.securitySettings,
        name: 'securitySettings',
        pageBuilder: (context, state) => UniBookPageTransitions.hierarchical(
          key: state.pageKey,
          name: state.name,
          child: const SecurityPrivacyHost(),
        ),
      ),
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.devComponents,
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
              pageBuilder: (context, state) =>
                  UniBookPageTransitions.hierarchical(
                key: state.pageKey,
                name: state.name,
                child: const MotionTransitionDetailPage(),
              ),
            ),
          ],
        ),
    ],
  );
}

/// Family provider constructing a [GoRouter] bound to [initialLocation] and
/// disposing it cleanly with the Riverpod container.
final uniBookRouterFamilyProvider =
    Provider.family<GoRouter, String>((ref, initialLocation) {
  final router = uniBookRouter(
    initialLocation: initialLocation,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final requiresVerified = _matchesPrefix(location, _verifiedOnlyRoutePrefixes);
      final requiresAuth = _matchesPrefix(location, _authRequiredRoutePrefixes);
      if (!requiresVerified && !requiresAuth) {
        return null;
      }

      final mockEnv = ref.read(mockEnvProvider);
      if (mockEnv.simulate403Unverified && requiresVerified) {
        return AppRoutes.authVerify;
      }

      if (mockEnv.useMockApi) {
        if (location == initialLocation) {
          return null;
        }
        final status = ref.read(sessionBootstrapControllerProvider).asData?.value;
        if (status?.startupState == SessionStartupState.guestReadOnly) {
          return AppRoutes.home;
        }
        return null;
      }

      final status = ref.read(sessionBootstrapControllerProvider).asData?.value;
      final isAuthenticated =
          status?.startupState == SessionStartupState.authenticated;
      final isVerified =
          (status?.isVerifiedStudent ?? false) && !mockEnv.simulate403Unverified;

      if (requiresAuth && !isAuthenticated) {
        return status?.startupState == SessionStartupState.guestReadOnly
            ? AppRoutes.home
            : AppRoutes.welcome;
      }
      if (requiresVerified && !isVerified) {
        return (status?.isIdCardPending24h ?? false)
            ? AppRoutes.authIdCardPending
            : AppRoutes.authVerify;
      }

      return null;
    },
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Default [GoRouter] provider rooted at [AppRoutes.splash].
final uniBookRouterProvider = Provider<GoRouter>((ref) {
  return ref.watch(uniBookRouterFamilyProvider(AppRoutes.splash));
});

/// Root application widget for UniBook Mobile.
class UniBookApp extends ConsumerWidget {
  /// Creates [UniBookApp].
  const UniBookApp({
    super.key,
    this.initialLocation = AppRoutes.splash,
  });

  /// Initial route location passed into [uniBookRouter].
  final String initialLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final reduceMotionOverride = ref.watch(reduceMotionOverrideProvider);
    final glassBlurEnabled = ref.watch(glassBlurEnabledProvider);
    final router = ref.watch(uniBookRouterFamilyProvider(initialLocation));

    return MaterialApp.router(
      title: 'UniBook',
      debugShowCheckedModeBanner: false,
      locale: const Locale('vi', 'VN'),
      supportedLocales: const <Locale>[Locale('vi', 'VN')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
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
