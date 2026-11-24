import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../splash/presentation/splash_flow_routes.dart';
import '../../splash/presentation/splash_providers.dart';
import '../domain/auth_repository.dart';
import 'auth_email_mssv_page.dart';
import 'auth_providers.dart';
import 'otp_verification_page.dart';
import 'verified_select_courses_page.dart';
import 'widgets/reauth_lockout_sheet.dart';

/// Riverpod-connected host for `02-02`, `02-05`, `02-07`, and `02-08`.
class AuthEmailMssvHost extends ConsumerStatefulWidget {
  /// Creates an [AuthEmailMssvHost].
  const AuthEmailMssvHost({
    super.key,
    required this.initialMode,
  });

  /// Initial mode (`register` for `/auth/verify`, `signIn` for `/auth/signin`).
  final AuthFormMode initialMode;

  @override
  ConsumerState<AuthEmailMssvHost> createState() => _AuthEmailMssvHostState();
}

class _AuthEmailMssvHostState extends ConsumerState<AuthEmailMssvHost> {
  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      ref.read(authFlowControllerProvider.notifier).setMode(widget.initialMode);
    });
  }

  String _formatTime(DateTime? time) {
    final t = time ?? DateTime.now();
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _openReauthSheet(AuthFlowState state) async {
    await ReauthLockoutSheet.show(
      context,
      email: state.email.isEmpty ? 'sinh.vien@hcmut.edu.vn' : state.email,
      draftSummary:
          '${state.email.isEmpty ? "Chưa nhập email" : state.email} • ${state.mssv.isEmpty ? "MSSV" : state.mssv}',
      draftTimeLabel: _formatTime(state.draftSavedAt),
      lockoutSeconds: state.lockoutRemainingSeconds,
      errorText: state.otpError,
      onSwitchToIdCard: () => context.push(AppRoutes.authIdCard),
      onContactSupport: () {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã ghi nhận yêu cầu hỗ trợ BQT (SLA 2 giờ).'),
          ),
        );
      },
      onSubmitReauth: (otp) => ref
          .read(authFlowControllerProvider.notifier)
          .submitInPlaceReauth(otp),
    );
    if (mounted) {
      ref.read(authFlowControllerProvider.notifier).dismissReauthSheet();
    }
  }

  Future<void> _handleSubmit() async {
    final ok =
        await ref.read(authFlowControllerProvider.notifier).submitRequestOtp();
    if (!mounted) return;
    if (ok) {
      context.push(AppRoutes.authOtp);
      return;
    }
    final next = ref.read(authFlowControllerProvider);
    if (next.sessionExpired401 || next.isOtpLocked) {
      Future<void>.microtask(() {
        if (mounted) {
          _openReauthSheet(next);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authFlowControllerProvider);
    final controller = ref.read(authFlowControllerProvider.notifier);

    return AuthEmailMssvPage(
      mode: state.mode,
      universities: state.universities,
      selectedUniversityId: state.selectedUniversityId,
      email: state.email,
      mssv: state.mssv,
      emailError: state.emailError,
      mssvError: state.mssvError,
      draftSavedAt: state.draftSavedAt,
      isOffline: state.isOffline,
      offlineMessage: state.offlineMessage,
      isSubmitting: state.isSubmitting,
      onBack: () {
        if (context.canPop()) {
          context.pop();
          return;
        }
        context.go(AppRoutes.welcome);
      },
      onUniversityChanged: controller.selectUniversity,
      onEmailChanged: controller.updateEmail,
      onMssvChanged: controller.updateMssv,
      onEmailBlur: controller.validateEmailOnBlur,
      onMssvBlur: controller.validateMssvOnBlur,
      onClearEmail: controller.clearEmail,
      onSwitchMode: controller.setMode,
      onSwitchToIdCard: () => context.push(AppRoutes.authIdCard),
      onSubmit: _handleSubmit,
      onRetryOffline: _handleSubmit,
    );
  }
}

/// Riverpod-connected host for `02-03`, `02-09`, and `02-12`.
class OtpVerificationHost extends ConsumerStatefulWidget {
  /// Creates an [OtpVerificationHost].
  const OtpVerificationHost({super.key});

  @override
  ConsumerState<OtpVerificationHost> createState() =>
      _OtpVerificationHostState();
}

class _OtpVerificationHostState extends ConsumerState<OtpVerificationHost> {
  String _formatTime(DateTime? time) {
    final t = time ?? DateTime.now();
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _openReauthOrLockoutSheet(AuthFlowState state) async {
    await ReauthLockoutSheet.show(
      context,
      email: state.otpChallenge?.email ?? state.email,
      draftSummary: '${state.email} • ${state.mssv}',
      draftTimeLabel: _formatTime(state.draftSavedAt),
      lockoutSeconds: state.lockoutRemainingSeconds,
      errorText: state.otpError,
      onSwitchToIdCard: () => context.push(AppRoutes.authIdCard),
      onContactSupport: () {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã gửi yêu cầu mở khóa tới BQT (SLA 2 giờ).'),
          ),
        );
      },
      onSubmitReauth: (otp) => ref
          .read(authFlowControllerProvider.notifier)
          .submitInPlaceReauth(otp),
    );
    if (mounted) {
      ref.read(authFlowControllerProvider.notifier).dismissReauthSheet();
    }
  }

  Future<void> _handleVerify() async {
    final ok =
        await ref.read(authFlowControllerProvider.notifier).submitVerifyOtp();
    if (!mounted) return;
    if (ok) {
      context.go(AppRoutes.authSelectCourses);
      return;
    }
    final next = ref.read(authFlowControllerProvider);
    if (next.isOtpLocked || next.sessionExpired401) {
      Future<void>.microtask(() {
        if (mounted) {
          _openReauthOrLockoutSheet(next);
        }
      });
    }
  }

  void _handleSwitchEmail() {
    ref.read(authFlowControllerProvider.notifier).switchEmailPreservingDraft();
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(AppRoutes.authVerify);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authFlowControllerProvider);
    final controller = ref.read(authFlowControllerProvider.notifier);

    return OtpVerificationPage(
      email: state.otpChallenge?.email ?? state.email,
      otpCode: state.otpInput,
      resendRemainingSeconds: state.resendRemainingSeconds,
      lockoutRemainingSeconds: state.lockoutRemainingSeconds,
      otpError: state.otpError,
      isOffline: state.isOffline,
      isSubmitting: state.isSubmitting,
      onBackSwitchEmail: _handleSwitchEmail,
      onOtpChanged: controller.updateOtpInput,
      onVerify: _handleVerify,
      onResendOtp: () => controller.resendOtp(),
      onOpenLockoutSheet: () => _openReauthOrLockoutSheet(state),
    );
  }
}

/// Riverpod-connected host for `02-04` (Verified Student + Select Courses).
class VerifiedSelectCoursesHost extends ConsumerWidget {
  /// Creates a [VerifiedSelectCoursesHost].
  const VerifiedSelectCoursesHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authFlowControllerProvider);
    final controller = ref.read(authFlowControllerProvider.notifier);

    final student = state.verifiedStudent ??
        AuthVerifiedStudent(
          studentId: 'sv-mock-2210482',
          fullName: 'Nguyễn Minh Anh',
          cohort: 'K22',
          universityId: state.selectedUniversityId,
          universityName:
              state.selectedUniversity?.name ?? 'ĐH Bách Khoa - ĐHQG TP.HCM',
          email: state.email.isEmpty
              ? 'anh.nguyen2210482@hcmut.edu.vn'
              : state.email,
          mssv: state.mssv.isEmpty ? '2210482' : state.mssv,
        );

    Future<void> completeAndGoHome() async {
      final saved = await controller.saveSelectedCourses();
      if (!context.mounted || !saved) return;
      ref.read(sessionBootstrapControllerProvider.notifier).markStudentVerified(
            campusName: student.universityName,
          );
      context.go(AppRoutes.home);
    }

    void deferAndGoHome() {
      ref.read(sessionBootstrapControllerProvider.notifier).markStudentVerified(
            campusName: student.universityName,
          );
      context.go(AppRoutes.home);
    }

    return VerifiedSelectCoursesPage(
      student: student,
      courses: state.suggestedCourses,
      selectedCourseCodes: state.selectedCourseCodes,
      isSubmitting: state.isSubmitting,
      onToggleCourse: controller.toggleCourseCode,
      onComplete: completeAndGoHome,
      onDefer: deferAndGoHome,
    );
  }
}

/// Temporary Cluster 2 -> Cluster 3 boundary page for Student ID Card upload
/// (`02-06`, `02-10`, `02-11`, `02-13`), ensuring Zero Dead-End escape routes.
class AuthIdCardPlaceholderPage extends StatelessWidget {
  /// Creates an [AuthIdCardPlaceholderPage].
  const AuthIdCardPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.uniTokens;
    final textTheme = context.uniText;

    void goBack() {
      if (context.canPop()) {
        context.pop();
        return;
      }
      context.go(AppRoutes.authVerify);
    }

    return UniBookScaffold(
      ambientGlow: true,
      topBar: UniBookTopBar.subpage(
        title: 'Chụp Thẻ sinh viên',
        frosted: true,
        onBack: goBack,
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
                  child: UniBookBadge.courseCode('Lần 4 (Cụm 3) • 02-06 ID Card'),
                ),
                const SizedBox(height: 12),
                Text(
                  'Xác minh dự phòng bằng Thẻ sinh viên',
                  style: textTheme.sectionHeader,
                ),
                const SizedBox(height: 6),
                Text(
                  'Luồng chụp mặt trước Thẻ sinh viên (che ngày sinh/CCCD, duyệt 24h) và cổng quyền 403 thuộc Lần 4 (Cụm 3). Bạn có thể quay lại bước nhập email .edu.vn ngay.',
                  style: textTheme.bodyRegular.copyWith(
                    fontSize: 13.5,
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                UniBookButton(
                  key: const ValueKey<String>('id_card_back_to_edu_button'),
                  label: 'Quay lại xác minh Email .edu.vn',
                  variant: UniBookButtonVariant.outline,
                  leadingIcon: 'arrow_back',
                  onPressed: goBack,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
