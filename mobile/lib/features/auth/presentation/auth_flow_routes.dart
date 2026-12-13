import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/core.dart';
import '../../discovery/presentation/discovery_providers.dart';
import '../../splash/presentation/splash_flow_routes.dart';
import '../../splash/presentation/splash_providers.dart';
import '../domain/auth_repository.dart';
import 'auth_email_mssv_page.dart';
import 'auth_providers.dart';
import 'id_card_pending_page.dart';
import 'id_card_rejected_page.dart';
import 'id_card_upload_page.dart';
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
        UniBookUndoSnackbar.showToast(
          context,
          message: 'Đã ghi nhận yêu cầu hỗ trợ BQT (SLA 2 giờ).',
        );
      },
      onSubmitReauth: (otp) => ref
          .read(authFlowControllerProvider.notifier)
          .submitInPlaceReauth(otp),
      onRequestReauthOtp: () => ref
          .read(authFlowControllerProvider.notifier)
          .requestReauthOtp(),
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
        UniBookUndoSnackbar.showToast(
          context,
          message: 'Đã gửi yêu cầu mở khóa tới BQT (SLA 2 giờ).',
        );
      },
      onSubmitReauth: (otp) => ref
          .read(authFlowControllerProvider.notifier)
          .submitInPlaceReauth(otp),
      onRequestReauthOtp: () => ref
          .read(authFlowControllerProvider.notifier)
          .requestReauthOtp(),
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
      final selectedCourses =
          ref.read(authFlowControllerProvider).selectedCourseCodes;
      ref
          .read(discoveryControllerProvider.notifier)
          .syncCoursesFromAuth(selectedCourses);
      ref.read(sessionBootstrapControllerProvider.notifier).markStudentVerified(
            campusName: student.universityName,
          );
      context.go(AppRoutes.home);
    }

    void deferAndGoHome() {
      final selectedCourses =
          ref.read(authFlowControllerProvider).selectedCourseCodes;
      if (selectedCourses.isNotEmpty) {
        ref
            .read(discoveryControllerProvider.notifier)
            .syncCoursesFromAuth(selectedCourses);
      }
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

/// Riverpod-connected host for `02-06` (Student ID Card Upload).
class IdCardUploadHost extends ConsumerStatefulWidget {
  /// Creates an [IdCardUploadHost].
  const IdCardUploadHost({super.key});

  @override
  ConsumerState<IdCardUploadHost> createState() => _IdCardUploadHostState();
}

class _IdCardUploadHostState extends ConsumerState<IdCardUploadHost> {
  String _formatTime(DateTime? time) {
    final t = time ?? DateTime.now();
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _openReauthSheet(AuthFlowState state) async {
    await ReauthLockoutSheet.show(
      context,
      email: state.email.isEmpty ? 'sinh.vien@hcmut.edu.vn' : state.email,
      draftSummary:
          '${state.fullName.isEmpty ? "Thẻ SV" : state.fullName} • ${state.mssv.isEmpty ? "MSSV" : state.mssv}',
      draftTimeLabel: _formatTime(state.draftSavedAt),
      lockoutSeconds: state.lockoutRemainingSeconds,
      errorText: state.otpError,
      onSwitchToIdCard: () {},
      onContactSupport: () {
        if (!mounted) return;
        UniBookUndoSnackbar.showToast(
          context,
          message: 'Đã ghi nhận yêu cầu hỗ trợ BQT (SLA 2 giờ).',
        );
      },
      onSubmitReauth: (otp) => ref
          .read(authFlowControllerProvider.notifier)
          .submitInPlaceReauth(otp),
      onRequestReauthOtp: () => ref
          .read(authFlowControllerProvider.notifier)
          .requestReauthOtp(),
    );
    if (mounted) {
      ref.read(authFlowControllerProvider.notifier).dismissReauthSheet();
    }
  }

  Future<void> _handleSubmit() async {
    final ok =
        await ref.read(authFlowControllerProvider.notifier).submitIdCardForReview();
    if (!mounted) return;
    if (ok) {
      final state = ref.read(authFlowControllerProvider);
      await ref
          .read(sessionBootstrapControllerProvider.notifier)
          .markIdCardPending24h(campusName: state.selectedUniversity?.name);
      if (!mounted) return;
      context.go(AppRoutes.authIdCardPending);
      return;
    }
    final next = ref.read(authFlowControllerProvider);
    if (next.sessionExpired401) {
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

    return IdCardUploadPage(
      universityName:
          state.selectedUniversity?.name ?? 'ĐH Bách Khoa - ĐHQG TP.HCM',
      fullName: state.fullName,
      mssv: state.mssv,
      fullNameError: state.fullNameError,
      mssvError: state.mssvError,
      idCardError: state.idCardError,
      pickedPhoto: state.pickedIdCard,
      maskSensitiveRegion: state.maskSensitiveRegion,
      isOffline: state.isOffline,
      isUploadTimeout15s: state.isUploadTimeout15s,
      offlineMessage: state.offlineMessage,
      isSubmitting: state.isSubmitting,
      onBack: () {
        if (context.canPop()) {
          context.pop();
          return;
        }
        context.go(AppRoutes.authVerify);
      },
      onPickPhoto: controller.pickIdCardPhoto,
      onClearPhoto: controller.clearPickedIdCard,
      onTogglePrivacyMask: controller.togglePrivacyMask,
      onFullNameChanged: controller.updateFullName,
      onMssvChanged: controller.updateMssv,
      onSubmit: _handleSubmit,
      onSwitchToEduEmail: () => context.go(AppRoutes.authVerify),
    );
  }
}

/// Riverpod-connected host for `02-10` (Pending Student ID Card 24h SLA).
class IdCardPendingHost extends ConsumerWidget {
  /// Creates an [IdCardPendingHost].
  const IdCardPendingHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authFlowControllerProvider);
    final controller = ref.read(authFlowControllerProvider.notifier);
    final mockEnv = ref.watch(mockEnvProvider);

    final submission = state.idCardSubmission ??
        IdCardSubmission(
          submissionId: 'id-card-preview',
          universityId: state.selectedUniversityId,
          universityName:
              state.selectedUniversity?.name ?? 'ĐH Bách Khoa - ĐHQG TP.HCM',
          fullName: state.fullName.isEmpty ? 'Nguyễn Minh Anh' : state.fullName,
          mssv: state.mssv.isEmpty ? '2210482' : state.mssv,
          status: IdCardReviewStatus.pending24h,
          submittedAt: DateTime.now(),
          expectedReviewBy: DateTime.now().add(const Duration(hours: 24)),
          estimatedRemainingText: '~04:15',
          maskedPreviewLabel: 'Đã che vùng số CMND/CCCD & ngày sinh',
        );

    Future<void> enterReadOnly() async {
      await ref
          .read(sessionBootstrapControllerProvider.notifier)
          .markIdCardPending24h(campusName: submission.universityName);
      if (!context.mounted) return;
      context.go(AppRoutes.home);
    }

    Future<void> cancelAndSwitchEdu() async {
      final result = await controller.cancelPendingIdCard();
      if (!context.mounted) return;
      if (result.outcome == CancelIdCardOutcome.alreadyApproved) {
        ref.read(sessionBootstrapControllerProvider.notifier).markStudentVerified(
              campusName: submission.universityName,
            );
        context.go(AppRoutes.authSelectCourses);
        return;
      }
      ref.read(sessionBootstrapControllerProvider.notifier).clearIdCardPending();
      context.go(AppRoutes.authVerify);
    }

    Future<void> mockApprove() async {
      await controller.simulateIdCardReviewDecision(
        IdCardReviewStatus.approved,
      );
      if (!context.mounted) return;
      ref.read(sessionBootstrapControllerProvider.notifier).markStudentVerified(
            campusName: submission.universityName,
          );
      context.go(AppRoutes.authSelectCourses);
    }

    Future<void> mockRejectGlare() async {
      await controller.simulateIdCardReviewDecision(
        IdCardReviewStatus.rejected,
      );
      if (!context.mounted) return;
      context.go(AppRoutes.authIdCardRejected);
    }

    return IdCardPendingPage(
      submission: submission,
      isSubmitting: state.isSubmitting,
      showMockReviewControls: mockEnv.useMockApi,
      onBack: () {
        if (context.canPop()) {
          context.pop();
          return;
        }
        context.go(AppRoutes.home);
      },
      onEnterReadOnlyPreview: enterReadOnly,
      onCancelAndUseEduEmail: cancelAndSwitchEdu,
      onMockApprove: mockApprove,
      onMockRejectGlare: mockRejectGlare,
    );
  }
}

/// Riverpod-connected host for `02-11` (Rejected Student ID Card Photo).
class IdCardRejectedHost extends ConsumerWidget {
  /// Creates an [IdCardRejectedHost].
  const IdCardRejectedHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authFlowControllerProvider);
    final mssvValue = state.mssv.isEmpty ? '2210482' : state.mssv;
    final submission = state.idCardSubmission ??
        IdCardSubmission(
          submissionId: 'id-card-rejected-preview',
          universityId: state.selectedUniversityId,
          universityName:
              state.selectedUniversity?.name ?? 'ĐH Bách Khoa - ĐHQG TP.HCM',
          fullName: state.fullName.isEmpty ? 'Nguyễn Minh Anh' : state.fullName,
          mssv: mssvValue,
          status: IdCardReviewStatus.rejected,
          submittedAt: DateTime.now(),
          expectedReviewBy: DateTime.now().add(const Duration(hours: 24)),
          estimatedRemainingText: 'Cần chụp lại',
          maskedPreviewLabel: 'Đã che vùng số CMND/CCCD & ngày sinh',
          rejectionReason:
              'Ảnh thẻ bị lóa sáng che mất dãy số MSSV $mssvValue',
          rejectionTips: <String>[
            'Tắt đèn flash và chụp dưới ánh sáng tự nhiên tránh bóng lóa.',
            'Đặt thẻ phẳng trong khung hình, rõ họ tên & MSSV $mssvValue.',
            'Có thể che nhẹ số CCCD (nếu có) để bảo vệ riêng tư.',
          ],
        );

    return IdCardRejectedPage(
      submission: submission,
      onBack: () {
        ref.read(authFlowControllerProvider.notifier).clearPickedIdCard();
        context.go(AppRoutes.authIdCard);
      },
      onRetakePhoto: () {
        ref.read(authFlowControllerProvider.notifier).clearPickedIdCard();
        context.go(AppRoutes.authIdCard);
      },
      onSwitchToEduEmail: () => context.go(AppRoutes.authVerify),
      onContactSupport: () {
        UniBookUndoSnackbar.showToast(
          context,
          message: 'Đã gửi yêu cầu hỗ trợ duyệt Thẻ SV tới BQT (SLA 2 giờ).',
        );
      },
    );
  }
}
