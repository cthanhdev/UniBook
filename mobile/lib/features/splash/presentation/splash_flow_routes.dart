import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../domain/session_bootstrap_repository.dart';
import 'onboarding_page.dart';
import 'splash_page.dart';
import 'splash_providers.dart';
import 'welcome_pitch_page.dart';

/// Canonical GoRouter path constants for Cluster 1 (Splash, Onboarding, Welcome),
/// temporary Cluster 1 -> Cluster 2 boundary placeholders, and dev showcase routes.
abstract final class AppRoutes {
  /// Animated brand splash & session bootstrap gate (`01-01` / `01-02`).
  static const String splash = '/splash';

  /// 3-step onboarding carousel (`01-03` .. `01-05`).
  static const String onboarding = '/onboarding';

  /// Welcome & Campus Pitch verification gate (`02-01`).
  static const String welcome = '/welcome';

  /// Temporary Cluster 1 home shell for Guest Read-Only / Verified Student (`03-01`).
  static const String home = '/home';

  /// Student `.edu.vn` verification (`02-02`, `02-05`, `02-07`).
  static const String authVerify = '/auth/verify';

  /// Returning student sign-in (`02-08`).
  static const String authSignIn = '/auth/signin';

  /// 6-digit OTP verification (`02-03`, `02-09`, `02-12`).
  static const String authOtp = '/auth/otp';

  /// Verified Student + Next-Semester Course selection (`02-04`).
  static const String authSelectCourses = '/auth/select-courses';

  /// Student ID Card fallback placeholder for Cluster 3 (`02-06`).
  static const String authIdCard = '/auth/id-card';

  /// Shared UI Component System developer showcase (`Batch 0` / `Batch 1`).
  static const String devComponents = '/dev/components';

  /// Hierarchical motion transition detail route under [devComponents].
  static const String devMotionDetail = '/dev/components/motion-detail';
}

/// Riverpod-connected host for [SplashPage] (`01-01`, `01-02`).
///
/// Runs the `<= 900ms` brand splash presentation alongside `M-APP-01`
/// `checkSession()`, routing `authenticated` / `guestReadOnly` -> [AppRoutes.home]
/// and `firstLaunch` -> [AppRoutes.onboarding] (or [AppRoutes.welcome] if
/// onboarding is already completed). Surfaces `UniBookAlertBanner.offline` with
/// `[Thử lại]` and `"Tiếp tục vào Welcome"` when offline so launch never dead-ends.
class SplashScreenHost extends ConsumerStatefulWidget {
  /// Creates a [SplashScreenHost].
  const SplashScreenHost({super.key});

  @override
  ConsumerState<SplashScreenHost> createState() => _SplashScreenHostState();
}

class _SplashScreenHostState extends ConsumerState<SplashScreenHost> {
  bool _splashSequenceDone = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final sessionState = ref.read(sessionBootstrapControllerProvider);
      if (!sessionState.isLoading) {
        ref.read(sessionBootstrapControllerProvider.notifier).refreshSession();
      }
    });
  }

  void _handleSplashSequenceComplete() {
    if (!mounted) return;
    if (!_splashSequenceDone) {
      setState(() {
        _splashSequenceDone = true;
      });
    }
    _tryNavigate(ref.read(sessionBootstrapControllerProvider));
  }

  void _tryNavigate(AsyncValue<SessionBootstrapStatus> sessionState) {
    if (!mounted || _hasNavigated || !_splashSequenceDone) {
      return;
    }

    final status = sessionState.asData?.value;
    if (status == null) {
      return;
    }

    _hasNavigated = true;
    switch (status.startupState) {
      case SessionStartupState.authenticated:
      case SessionStartupState.guestReadOnly:
        context.go(AppRoutes.home);
      case SessionStartupState.firstLaunch:
        if (status.hasCompletedOnboarding) {
          context.go(AppRoutes.welcome);
        } else {
          context.go(AppRoutes.onboarding);
        }
    }
  }

  void _handleRetry() {
    if (!mounted) return;
    setState(() {
      _hasNavigated = false;
    });
    ref.read(sessionBootstrapControllerProvider.notifier).refreshSession();
  }

  void _continueToWelcome() {
    if (!mounted || _hasNavigated) return;
    _hasNavigated = true;
    context.go(AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<SessionBootstrapStatus>>(
      sessionBootstrapControllerProvider,
      (previous, next) {
        if (next.hasValue) {
          _tryNavigate(next);
        }
      },
    );

    final sessionState = ref.watch(sessionBootstrapControllerProvider);
    final isCheckingSession =
        _splashSequenceDone && sessionState.isLoading && !sessionState.hasError;

    final Widget splashView = SplashPage(
      isCheckingSession: isCheckingSession,
      onAnimationComplete: _handleSplashSequenceComplete,
      onSkipPressed: () {
        if (sessionState.hasError) {
          _continueToWelcome();
        }
      },
    );

    if (!sessionState.hasError) {
      return splashView;
    }

    final error = sessionState.error;
    final offlineMessage = error is AppApiException
        ? error.message
        : const OfflineException().message;

    return Stack(
      children: <Widget>[
        splashView,
        Positioned(
          left: UniBookSpacing.gutter,
          right: UniBookSpacing.gutter,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  UniBookAlertBanner.offline(
                    key: const ValueKey<String>('splash_offline_banner'),
                    message: offlineMessage,
                    retryLabel: 'Thử lại',
                    onRetry: _handleRetry,
                  ),
                  const SizedBox(height: 10),
                  UniBookButton(
                    key: const ValueKey<String>('splash_offline_welcome_button'),
                    label: 'Tiếp tục vào Welcome',
                    variant: UniBookButtonVariant.outline,
                    leadingIcon: 'arrow_forward',
                    onPressed: _continueToWelcome,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Riverpod-connected host for [OnboardingPage] (`01-03` .. `01-05`).
class OnboardingScreenHost extends ConsumerStatefulWidget {
  /// Creates an [OnboardingScreenHost].
  const OnboardingScreenHost({super.key});

  @override
  ConsumerState<OnboardingScreenHost> createState() =>
      _OnboardingScreenHostState();
}

class _OnboardingScreenHostState extends ConsumerState<OnboardingScreenHost> {
  bool _isCompleting = false;

  Future<void> _completeAndGoWelcome() async {
    if (_isCompleting) return;
    _isCompleting = true;
    await ref
        .read(sessionBootstrapControllerProvider.notifier)
        .completeOnboarding();
    if (!mounted) return;
    context.go(AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      onRequestNotifications: () => ref
          .read(sessionBootstrapControllerProvider.notifier)
          .requestNotificationPermission(),
      onFinishToWelcome: _completeAndGoWelcome,
      onSkip: _completeAndGoWelcome,
    );
  }
}

/// Riverpod-connected host for [WelcomePitchPage] (`02-01`).
class WelcomeScreenHost extends ConsumerStatefulWidget {
  /// Creates a [WelcomeScreenHost].
  const WelcomeScreenHost({super.key});

  @override
  ConsumerState<WelcomeScreenHost> createState() => _WelcomeScreenHostState();
}

class _WelcomeScreenHostState extends ConsumerState<WelcomeScreenHost> {
  bool _isEnteringGuest = false;

  Future<void> _enterGuestReadOnly() async {
    if (_isEnteringGuest) return;
    _isEnteringGuest = true;
    await ref
        .read(sessionBootstrapControllerProvider.notifier)
        .enterGuestReadOnly();
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return WelcomePitchPage(
      onVerifyStudent: () => context.push(AppRoutes.authVerify),
      onSignIn: () => context.push(AppRoutes.authSignIn),
      onGuestPreview: _enterGuestReadOnly,
    );
  }
}

/// Temporary Cluster 1 Home Shell (`/home`) representing the Guest Read-Only
/// and Verified Student landing boundary until Cluster 3 Market Feed lands.
class HomePlaceholderPage extends ConsumerStatefulWidget {
  /// Creates a [HomePlaceholderPage].
  const HomePlaceholderPage({super.key});

  @override
  ConsumerState<HomePlaceholderPage> createState() =>
      _HomePlaceholderPageState();
}

class _HomePlaceholderPageState extends ConsumerState<HomePlaceholderPage> {
  int _currentTab = 0;

  static const List<String> _tabNames = <String>[
    'Khám phá giáo trình',
    'Gợi ý kỳ tới',
    'Đăng sách (+)',
    'Tin nhắn campus',
    'Cá nhân',
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;
    final status = ref.watch(sessionBootstrapControllerProvider).asData?.value;
    final isVerified = status?.startupState == SessionStartupState.authenticated ||
        (status?.isVerifiedStudent ?? false);
    final campusLabel = status?.campusName ?? 'Cơ sở 1 — Lý Thường Kiệt';
    final bottomReserve = MediaQuery.paddingOf(context).bottom +
        UniBookSpacing.bottomNavHeight +
        24;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.home(
        campusLabel: campusLabel,
        isCampusVerified: isVerified,
        hasUnreadNotifications: false,
        frosted: true,
        onCampusTap: () => context.go(AppRoutes.welcome),
        onLogoTap: () => context.go(AppRoutes.splash),
      ),
      bottomNavigationBar: UniBookBottomNav5Tab(
        currentIndex: _currentTab,
        onTabSelected: (index) {
          setState(() {
            _currentTab = index;
          });
        },
        onPostPressed: () {
          setState(() {
            _currentTab = 2;
          });
        },
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          UniBookSpacing.gutter,
          16,
          UniBookSpacing.gutter,
          bottomReserve,
        ),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    if (isVerified)
                      UniBookBadge.verifiedStudent('Verified Student')
                    else
                      UniBookBadge.highlight('Guest Read-Only'),
                    UniBookBadge.courseCode(_tabNames[_currentTab]),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  isVerified
                      ? 'UniBook Campus Home (Verified)'
                      : 'UniBook Campus Home (Chỉ đọc)',
                  style: textTheme.sectionHeader,
                ),
                const SizedBox(height: 6),
                Text(
                  isVerified
                      ? 'Phiên sinh viên đã xác minh. Feed giáo trình Cụm 3 sẽ gắn trực tiếp vào shell 5-tab này.'
                      : 'Bạn đang xem ở chế độ chỉ đọc. Xác minh email .edu.vn để nhắn tin, đặt lịch hẹn và đăng sách.',
                  style: textTheme.bodyRegular.copyWith(
                    fontSize: 13.5,
                    height: 19 / 13.5,
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                if (!isVerified) ...<Widget>[
                  UniBookButton(
                    key: const ValueKey<String>('home_verify_student_button'),
                    label: 'Xác minh sinh viên (.edu.vn)',
                    variant: UniBookButtonVariant.primary,
                    leadingIcon: 'verified_user',
                    onPressed: () => context.push(AppRoutes.authVerify),
                  ),
                  const SizedBox(height: 10),
                ],
                UniBookButton(
                  key: const ValueKey<String>('home_open_dev_components_button'),
                  label: 'Mở UI Components Showcase',
                  variant: UniBookButtonVariant.secondary,
                  leadingIcon: 'explore',
                  onPressed: () => context.push(AppRoutes.devComponents),
                ),
                const SizedBox(height: 10),
                UniBookButton(
                  key: const ValueKey<String>('home_open_splash_button'),
                  label: 'Mở lại luồng Splash',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'refresh',
                  onPressed: () => context.go(AppRoutes.splash),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Temporary Cluster 1 -> Cluster 2 placeholder for Student `.edu.vn` verification
/// (`02-02`), providing a zero-dead-end [UniBookBackButton] back to [AppRoutes.welcome].
class AuthVerifyPlaceholderPage extends StatelessWidget {
  /// Creates an [AuthVerifyPlaceholderPage].
  const AuthVerifyPlaceholderPage({super.key});

  void _backToWelcome(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    return _AuthBoundaryPlaceholderScaffold(
      title: 'Xác minh sinh viên',
      badgeLabel: 'Cụm 2 • 02-02 Verify',
      heading: 'Xác minh email .edu.vn & Thẻ sinh viên',
      description:
          'Màn hình xác minh danh tính sinh viên thuộc Cụm 2 sẽ được tích hợp tại route /auth/verify.',
      backButtonKey: const ValueKey<String>('auth_verify_back_welcome_button'),
      onBack: () => _backToWelcome(context),
    );
  }
}

/// Temporary Cluster 1 -> Cluster 2 placeholder for Student Sign-In (`02-07`),
/// providing a zero-dead-end [UniBookBackButton] back to [AppRoutes.welcome].
class AuthSignInPlaceholderPage extends StatelessWidget {
  /// Creates an [AuthSignInPlaceholderPage].
  const AuthSignInPlaceholderPage({super.key});

  void _backToWelcome(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    return _AuthBoundaryPlaceholderScaffold(
      title: 'Đăng nhập UniBook',
      badgeLabel: 'Cụm 2 • 02-07 Sign-In',
      heading: 'Đăng nhập tài khoản sinh viên',
      description:
          'Luồng đăng nhập sinh viên thuộc Cụm 2 sẽ được tích hợp tại route /auth/signin.',
      backButtonKey: const ValueKey<String>('auth_signin_back_welcome_button'),
      onBack: () => _backToWelcome(context),
    );
  }
}

class _AuthBoundaryPlaceholderScaffold extends StatelessWidget {
  const _AuthBoundaryPlaceholderScaffold({
    required this.title,
    required this.badgeLabel,
    required this.heading,
    required this.description,
    required this.backButtonKey,
    required this.onBack,
  });

  final String title;
  final String badgeLabel;
  final String heading;
  final String description;
  final Key backButtonKey;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: title,
        frosted: true,
        onBack: onBack,
      ),
      body: ListView(
        padding: const EdgeInsets.all(UniBookSpacing.gutter),
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: UniBookRadius.cardBorderRadius,
              border: Border.all(color: tokens.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Align(
                  alignment: Alignment.centerLeft,
                  child: UniBookBadge.courseCode(badgeLabel),
                ),
                const SizedBox(height: 12),
                Text(heading, style: textTheme.sectionHeader),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: textTheme.bodyRegular.copyWith(
                    fontSize: 13.5,
                    height: 19 / 13.5,
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: <Widget>[
                    UniBookBackButton(
                      onPressed: onBack,
                      semanticsLabel: 'Quay lại Welcome',
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: UniBookButton(
                        key: backButtonKey,
                        label: 'Quay lại Welcome',
                        variant: UniBookButtonVariant.outline,
                        leadingIcon: 'arrow_back',
                        onPressed: onBack,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
