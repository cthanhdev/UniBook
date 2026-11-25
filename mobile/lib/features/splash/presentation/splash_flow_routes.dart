import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/widgets/unverified_action_gate_sheet.dart';
import '../../discovery/presentation/discovery_flow_routes.dart';
import '../../discovery/presentation/discovery_providers.dart';
import '../../profile_storefront/presentation/profile_storefront_flow_routes.dart';
import '../../safe_chat/presentation/safe_chat_flow_routes.dart';
import '../../safe_chat/presentation/safe_chat_providers.dart';
import '../../settings_notifications/presentation/settings_notifications_providers.dart';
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

  /// Student ID Card upload fallback (`02-06`).
  static const String authIdCard = '/auth/id-card';

  /// Student ID Card pending 24h SLA (`02-10`).
  static const String authIdCardPending = '/auth/id-card/pending';

  /// Student ID Card rejected recapture guide (`02-11`).
  static const String authIdCardRejected = '/auth/id-card/rejected';

  /// Manage next-semester courses & alerts (`07-07`).
  static const String nextSemesterCourses = '/courses/next-semester';

  /// Book detail screen route (`04-01`, `04-04`..`04-07`).
  static const String bookDetail = '/books/:id';

  /// Highlight page inspector route (`04-02`, Hero transition from `04-01`).
  static const String bookHighlight = '/books/:id/highlight';

  /// Saved favorites list (`04-03`).
  static const String favorites = '/favorites';

  /// Two-step listing creation / edit wizard (`05-01`..`05-07`).
  static const String listingCreate = '/listings/new';

  /// Post-publish auto-match confirmation (`05-03`).
  static const String listingSuccess = '/listings/success';

  /// Seller drafts & sold/swapped manager (`05-10`).
  static const String myDraftsSold = '/listings/mine';

  /// Seller 4-tab storefront & 30d trash (`07-02`, `05-09..11`).
  static const String myStorefront = '/listings/storefront';

  /// Public seller profile pattern (`07-06`).
  static const String sellerProfile = '/sellers/:id';

  /// Public seller all reviews pattern (`08-04`).
  static const String sellerReviews = '/sellers/:id/reviews';

  /// Safe Chat Thread pattern (`06-02`, `06-08`, `06-13`).
  static const String chatThread = '/chats/:threadId';

  /// Zero-fee COD co-inspection reject & return (`06-15`).
  static const String codRejectReturn = '/handover/cod/:orderId/reject';

  /// Two-way 1-5★ transaction rating (`07-03`, `06-11`).
  static const String rateTransaction = '/handover/:txId/rate';

  /// Report inaccurate textbook listing (`06-12`).
  static const String reportListing = '/safety/report-listing/:listingId';

  /// Report & block scammer account (`07-04`).
  static const String reportScammer = '/safety/report-scammer/:userId';

  /// Report confirmed & 2h SLA protected confirmation (`07-05`).
  static const String reportConfirmed = '/safety/report-confirmed';

  /// Campus Safety Center & Blocked Accounts (`08-03`).
  static const String safetyCenter = '/safety/center';

  /// Notifications Center (`08-01`, `08-06`).
  static const String notifications = '/notifications';

  /// Activity Audit Log (`08-06`, `RB-10`).
  static const String activityLog = '/notifications/activity-log';

  /// App Settings & Campus Switcher (`08-02`).
  static const String appSettings = '/settings';

  /// Security Sessions & Account Deletion Privacy (`08-05`).
  static const String securitySettings = '/settings/security';

  /// Concrete public seller profile path for [sellerId].
  static String sellerProfileFor(String sellerId) => '/sellers/$sellerId';

  /// Concrete student reviews path for [sellerId].
  static String sellerReviewsFor(String sellerId) =>
      '/sellers/$sellerId/reviews';

  /// Concrete safe chat thread path for [threadId].
  static String chatThreadFor(String threadId) => '/chats/$threadId';

  /// Concrete COD reject & return path for [orderId].
  static String codRejectReturnFor(String orderId) =>
      '/handover/cod/$orderId/reject';

  /// Concrete two-way transaction rating path for [txId].
  static String rateTransactionFor(String txId) => '/handover/$txId/rate';

  /// Concrete report listing path for [listingId].
  static String reportListingFor(String listingId) =>
      '/safety/report-listing/$listingId';

  /// Concrete report & block scammer path.
  static String reportScammerFor(
    String userId, {
    String? name,
    String? threadId,
  }) {
    final params = <String, String>{};
    if (name != null && name.isNotEmpty) params['name'] = name;
    if (threadId != null && threadId.isNotEmpty) params['threadId'] = threadId;
    return Uri(
      path: '/safety/report-scammer/$userId',
      queryParameters: params.isEmpty ? null : params,
    ).toString();
  }

  /// Concrete confirmed protection path (`07-05`).
  static String reportConfirmedFor({
    required String reportId,
    required String targetUserName,
    int slaHours = 2,
  }) {
    return Uri(
      path: reportConfirmed,
      queryParameters: <String, String>{
        'reportId': reportId,
        'name': targetUserName,
        'slaHours': '$slaHours',
      },
    ).toString();
  }

  /// Concrete book detail path for [listingId].
  static String bookDetailFor(String listingId) => '/books/$listingId';

  /// Concrete highlight page inspector path for [listingId] & [pageIndex].
  static String bookHighlightFor(String listingId, {int pageIndex = 0}) =>
      '/books/$listingId/highlight?page=$pageIndex';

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

  Future<void> _handleProtectedTabOrAction(String actionLabel) async {
    final bootstrapStatus = ref.read(sessionBootstrapControllerProvider).asData?.value;
    final mockEnv = ref.read(mockEnvProvider);
    final authState = ref.read(authFlowControllerProvider);
    final caps = await ref
        .read(authFlowControllerProvider.notifier)
        .refreshCapabilities();
    if (!mounted) return;

    final isVerified = (bootstrapStatus?.isVerifiedStudent ?? false) &&
        !mockEnv.simulate403Unverified &&
        caps.isVerified;
    if (isVerified) {
      if (actionLabel.contains('Đăng bán') || actionLabel.contains('Đăng sách')) {
        context.push(AppRoutes.listingCreate);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã mở quyền $actionLabel cho tài khoản đã xác minh.'),
        ),
      );
      return;
    }

    final effectiveCaps = StudentCapabilities(
      isVerified: false,
      idCardStatus: (bootstrapStatus?.isIdCardPending24h ?? false) ||
              authState.idCardSubmission?.status == IdCardReviewStatus.pending24h
          ? IdCardReviewStatus.pending24h
          : caps.idCardStatus,
      pendingSubmission: caps.pendingSubmission ?? authState.idCardSubmission,
    );

    Future<void> openGateSheet() async {
      final outcome = await UnverifiedActionGateSheet.show(
        context,
        capabilities: effectiveCaps,
        actionLabel: actionLabel,
      );
      if (!mounted || outcome == null) return;
      switch (outcome) {
        case UnverifiedGateAction.verifyEduEmail:
          context.push(AppRoutes.authVerify);
        case UnverifiedGateAction.saveDraftFirst:
          ref
              .read(authFlowControllerProvider.notifier)
              .saveDraftBeforeGate403();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Đã lưu bản nháp tin đăng cục bộ (Draft Mode). Bạn có thể hoàn tất xác minh sau.',
              ),
            ),
          );
        case UnverifiedGateAction.openIdCardFlow:
          if (effectiveCaps.idCardStatus == IdCardReviewStatus.pending24h) {
            context.push(AppRoutes.authIdCardPending);
          } else {
            context.push(AppRoutes.authIdCard);
          }
        case UnverifiedGateAction.dismissed:
          break;
      }
    }

    Future<void>.microtask(() {
      if (mounted) {
        openGateSheet();
      }
    });
  }

  Future<void> _openCampusSelector() async {
    final discoveryState = ref.read(discoveryControllerProvider);
    final controller = ref.read(discoveryControllerProvider.notifier);
    final selected = await CampusSelectorSheet.show(
      context,
      campuses: controller.campuses,
      selectedCampusId: discoveryState.filter.campusId,
    );
    if (selected != null && mounted) {
      await controller.selectCampus(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;
    final status = ref.watch(sessionBootstrapControllerProvider).asData?.value;
    final authState = ref.watch(authFlowControllerProvider);
    final discoveryState = ref.watch(discoveryControllerProvider);
    final discoveryCtrl = ref.read(discoveryControllerProvider.notifier);
    final inboxState = ref.watch(inboxControllerProvider);
    final notificationsState = ref.watch(notificationsControllerProvider);
    final mockEnv = ref.watch(mockEnvProvider);
    final isPendingIdCard = (status?.isIdCardPending24h ?? false) ||
        authState.idCardSubmission?.status == IdCardReviewStatus.pending24h;
    final isVerified = (status?.startupState == SessionStartupState.authenticated ||
            (status?.isVerifiedStudent ?? false)) &&
        !mockEnv.simulate403Unverified;
    final selectedCampus = discoveryCtrl.campuses.firstWhere(
      (c) => c.id == discoveryState.filter.campusId,
      orElse: () => discoveryCtrl.campuses.first,
    );
    final campusLabel = discoveryState.filter.campusId == 'all'
        ? (status?.campusName ?? selectedCampus.shortLabel)
        : selectedCampus.shortLabel;
    final bottomReserve = MediaQuery.paddingOf(context).bottom +
        UniBookSpacing.bottomNavHeight +
        24;

    final Widget tabBody = switch (_currentTab) {
      0 => HomeExploreHost(
          bottomReserve: bottomReserve,
          onOpenNextSemesterTab: () => setState(() => _currentTab = 1),
          onOpenProtectedAction: _handleProtectedTabOrAction,
        ),
      1 => NextSemesterHost(
          bottomReserve: bottomReserve,
          onBrowseAllBooks: () => setState(() => _currentTab = 0),
          onOpenProtectedAction: _handleProtectedTabOrAction,
        ),
      3 => InboxHost(
          embeddedInHomeShell: true,
          bottomReserve: bottomReserve,
          onBrowseExplore: () => setState(() => _currentTab = 0),
          onOpenNextSemester: () => setState(() => _currentTab = 1),
        ),
      4 => StudentProfileHubHost(
          embeddedInHomeShell: true,
          bottomReserve: bottomReserve,
          onProtectedAction: _handleProtectedTabOrAction,
        ),
      _ => ListView(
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
                      else if (isPendingIdCard)
                        UniBookBadge.highlight('Đang duyệt Thẻ SV (24h)')
                      else
                        UniBookBadge.highlight('Guest Read-Only'),
                      UniBookBadge.courseCode(_tabNames[_currentTab]),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Không gian ${_tabNames[_currentTab]}',
                    style: textTheme.sectionHeader,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isVerified
                        ? 'Bạn có thể cài đặt môn học Kỳ 2, mở Showcase/Mock Harness hoặc chuyển về Tab Khám phá giáo trình.'
                        : 'Bạn đang ở chế độ chỉ đọc. Xác minh sinh viên để đăng sách và nhắn tin an toàn.',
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
                      label: isPendingIdCard
                          ? 'Xem tiến trình duyệt thẻ SV (24h)'
                          : 'Xác minh sinh viên (.edu.vn)',
                      variant: UniBookButtonVariant.primary,
                      leadingIcon:
                          isPendingIdCard ? 'hourglass_top' : 'verified_user',
                      onPressed: () => context.push(
                        isPendingIdCard
                            ? AppRoutes.authIdCardPending
                            : AppRoutes.authVerify,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  UniBookButton(
                    key: const ValueKey<String>('home_open_favorites_button'),
                    label: 'Sách đã thả tim (04-03)',
                    variant: UniBookButtonVariant.secondary,
                    leadingIcon: 'favorite',
                    onPressed: () => context.push(AppRoutes.favorites),
                  ),
                  const SizedBox(height: 10),
                  UniBookButton(
                    key: const ValueKey<String>('home_open_my_drafts_button'),
                    label: 'Bản nháp & Đã bán (05-10)',
                    variant: UniBookButtonVariant.secondary,
                    leadingIcon: 'inventory_2',
                    onPressed: () => context.push(AppRoutes.myDraftsSold),
                  ),
                  const SizedBox(height: 10),
                  UniBookButton(
                    key: const ValueKey<String>('home_open_course_settings_button'),
                    label: 'Cài đặt môn học Kỳ 2 (07-07)',
                    variant: UniBookButtonVariant.secondary,
                    leadingIcon: 'bookmark_add',
                    onPressed: () =>
                        context.push(AppRoutes.nextSemesterCourses),
                  ),
                  const SizedBox(height: 10),
                  UniBookButton(
                    key: const ValueKey<String>(
                      'home_open_dev_components_button',
                    ),
                    label: 'Mở UI Components Showcase',
                    variant: UniBookButtonVariant.outline,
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
    };

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.home(
        campusLabel: campusLabel,
        isCampusVerified: isVerified,
        hasUnreadNotifications:
            discoveryState.subscribedAlerts.isNotEmpty ||
                notificationsState.unreadCount > 0,
        frosted: true,
        onNotificationTap: () => context.push(AppRoutes.notifications),
        onCampusTap: () {
          Future<void>.microtask(() {
            if (mounted) {
              _openCampusSelector();
            }
          });
        },
        onLogoTap: () => context.go(AppRoutes.devComponents),
      ),
      bottomNavigationBar: UniBookBottomNav5Tab(
        currentIndex: _currentTab,
        unreadCount: inboxState.totalUnreadCount,
        hasNextSemesterDot: discoveryState.settings.courseCodes.isNotEmpty,
        onTabSelected: (index) {
          setState(() {
            _currentTab = index;
          });
          if (index == 2 || index == 3) {
            _handleProtectedTabOrAction(
              index == 2 ? 'Đăng bán giáo trình' : 'Nhắn tin chốt hẹn',
            );
          }
        },
        onPostPressed: () {
          setState(() {
            _currentTab = 2;
          });
          _handleProtectedTabOrAction('Đăng bán giáo trình');
        },
      ),
      body: tabBody,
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
