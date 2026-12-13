import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../data/mock_auth_repository.dart';
import '../data/mock_id_card_picker_adapter.dart';
import '../data/remote_auth_repository.dart';
import '../domain/auth_repository.dart';

/// Immutable state driving Cluster 2 & Cluster 3 Student Verification
/// (`02-02`..`02-13`).
class AuthFlowState {
  /// Creates an [AuthFlowState].
  const AuthFlowState({
    this.mode = AuthFormMode.register,
    this.universities = const <UniversityOption>[],
    this.selectedUniversityId = 'hcmut',
    this.email = '',
    this.mssv = '',
    this.fullName = 'Nguyễn Minh Anh',
    this.emailError,
    this.mssvError,
    this.fullNameError,
    this.draftSavedAt,
    this.isOffline = false,
    this.offlineMessage,
    this.isUploadTimeout15s = false,
    this.isSubmitting = false,
    this.otpChallenge,
    this.otpInput = '',
    this.otpError,
    this.resendRemainingSeconds = 0,
    this.lockoutRemainingSeconds = 0,
    this.sessionExpired401 = false,
    this.reauthBannerMessage,
    this.verifiedStudent,
    this.suggestedCourses = const <CourseOption>[],
    this.selectedCourseCodes = const <String>[
      'CO2003',
      'MT1005',
      'MI1111',
    ],
    this.pickedIdCard,
    this.maskSensitiveRegion = true,
    this.idCardSubmission,
    this.idCardError,
    this.capabilities = const StudentCapabilities(
      isVerified: false,
      idCardStatus: IdCardReviewStatus.none,
    ),
    this.gate403DraftSavedCount = 0,
  });

  /// Active flow mode (`register` `02-02` or `signIn` `02-08`).
  final AuthFormMode mode;

  /// Supported universities (`M-AUTH-01`).
  final List<UniversityOption> universities;

  /// Currently selected university ID.
  final String selectedUniversityId;

  /// Entered `.edu.vn` email (preserved across Back `FLOW-05`).
  final String email;

  /// Entered student ID (`MSSV`, preserved across Back `FLOW-05`).
  final String mssv;

  /// Student display name on Student ID Card (`02-06`).
  final String fullName;

  /// Inline validation error for email (`02-05`).
  final String? emailError;

  /// Inline validation error for MSSV.
  final String? mssvError;

  /// Inline validation error for full name (`02-06`).
  final String? fullNameError;

  /// Timestamp of last autosaved local draft (`"Đã lưu lúc HH:MM"`, `02-07`).
  final DateTime? draftSavedAt;

  /// Whether the last submission hit `OfflineException` (`02-07`).
  final bool isOffline;

  /// Optional offline or 15s timeout reassurance message.
  final String? offlineMessage;

  /// Whether the last ID card upload exceeded the 15s deadline (`Timeout15sException`).
  final bool isUploadTimeout15s;

  /// Single-flight busy lock (`FLOW-12`).
  final bool isSubmitting;

  /// Active OTP session (`02-03`).
  final OtpChallenge? otpChallenge;

  /// Currently entered 6-digit OTP string.
  final String otpInput;

  /// Inline OTP error (`02-09`).
  final String? otpError;

  /// Remaining seconds before resend OTP unlocks (`tabular-nums`).
  final int resendRemainingSeconds;

  /// Remaining seconds of `15:00` OTP lockout (`02-12`, `SEC-03`).
  final int lockoutRemainingSeconds;

  /// Whether `401` session expiry triggered the in-place re-auth sheet (`02-12`).
  final bool sessionExpired401;

  /// Reassurance copy for `401` re-auth sheet.
  final String? reauthBannerMessage;

  /// Verified student returned after OTP or ID Card approval (`02-04`).
  final AuthVerifiedStudent? verifiedStudent;

  /// Suggested next-semester courses (`02-04`).
  final List<CourseOption> suggestedCourses;

  /// Selected course codes for `Zero Cold Start`.
  final List<String> selectedCourseCodes;

  /// Picked front Student ID Card photo (`02-06`, `SEC-01`).
  final PickedIdCardPhoto? pickedIdCard;

  /// Client-side CCCD/DOB privacy masking toggle (`SEC-01`).
  final bool maskSensitiveRegion;

  /// Latest backup Student ID Card KYC submission (`02-10`, `02-11`).
  final IdCardSubmission? idCardSubmission;

  /// Inline error on Student ID Card upload (`02-06`).
  final String? idCardError;

  /// Active verification capabilities governing Gate `403` (`M-AUTH-08`).
  final StudentCapabilities capabilities;

  /// Counter of drafts preserved cleanly from `02-13` Gate `403`.
  final int gate403DraftSavedCount;

  /// Active [UniversityOption] matching [selectedUniversityId].
  UniversityOption? get selectedUniversity {
    for (final uni in universities) {
      if (uni.id == selectedUniversityId) return uni;
    }
    return universities.isNotEmpty ? universities.first : null;
  }

  /// Whether OTP input is currently locked (`SEC-03`).
  bool get isOtpLocked => lockoutRemainingSeconds > 0;

  /// Sentinel copy helper.
  static const Object _unset = Object();

  /// Returns a copy with overridden fields.
  AuthFlowState copyWith({
    AuthFormMode? mode,
    List<UniversityOption>? universities,
    String? selectedUniversityId,
    String? email,
    String? mssv,
    String? fullName,
    Object? emailError = _unset,
    Object? mssvError = _unset,
    Object? fullNameError = _unset,
    Object? draftSavedAt = _unset,
    bool? isOffline,
    Object? offlineMessage = _unset,
    bool? isUploadTimeout15s,
    bool? isSubmitting,
    Object? otpChallenge = _unset,
    String? otpInput,
    Object? otpError = _unset,
    int? resendRemainingSeconds,
    int? lockoutRemainingSeconds,
    bool? sessionExpired401,
    Object? reauthBannerMessage = _unset,
    Object? verifiedStudent = _unset,
    List<CourseOption>? suggestedCourses,
    List<String>? selectedCourseCodes,
    Object? pickedIdCard = _unset,
    bool? maskSensitiveRegion,
    Object? idCardSubmission = _unset,
    Object? idCardError = _unset,
    StudentCapabilities? capabilities,
    int? gate403DraftSavedCount,
  }) {
    return AuthFlowState(
      mode: mode ?? this.mode,
      universities: universities ?? this.universities,
      selectedUniversityId: selectedUniversityId ?? this.selectedUniversityId,
      email: email ?? this.email,
      mssv: mssv ?? this.mssv,
      fullName: fullName ?? this.fullName,
      emailError:
          emailError == _unset ? this.emailError : emailError as String?,
      mssvError: mssvError == _unset ? this.mssvError : mssvError as String?,
      fullNameError:
          fullNameError == _unset ? this.fullNameError : fullNameError as String?,
      draftSavedAt:
          draftSavedAt == _unset ? this.draftSavedAt : draftSavedAt as DateTime?,
      isOffline: isOffline ?? this.isOffline,
      offlineMessage: offlineMessage == _unset
          ? this.offlineMessage
          : offlineMessage as String?,
      isUploadTimeout15s: isUploadTimeout15s ?? this.isUploadTimeout15s,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      otpChallenge: otpChallenge == _unset
          ? this.otpChallenge
          : otpChallenge as OtpChallenge?,
      otpInput: otpInput ?? this.otpInput,
      otpError: otpError == _unset ? this.otpError : otpError as String?,
      resendRemainingSeconds:
          resendRemainingSeconds ?? this.resendRemainingSeconds,
      lockoutRemainingSeconds:
          lockoutRemainingSeconds ?? this.lockoutRemainingSeconds,
      sessionExpired401: sessionExpired401 ?? this.sessionExpired401,
      reauthBannerMessage: reauthBannerMessage == _unset
          ? this.reauthBannerMessage
          : reauthBannerMessage as String?,
      verifiedStudent: verifiedStudent == _unset
          ? this.verifiedStudent
          : verifiedStudent as AuthVerifiedStudent?,
      suggestedCourses: suggestedCourses ?? this.suggestedCourses,
      selectedCourseCodes: selectedCourseCodes ?? this.selectedCourseCodes,
      pickedIdCard: pickedIdCard == _unset
          ? this.pickedIdCard
          : pickedIdCard as PickedIdCardPhoto?,
      maskSensitiveRegion: maskSensitiveRegion ?? this.maskSensitiveRegion,
      idCardSubmission: idCardSubmission == _unset
          ? this.idCardSubmission
          : idCardSubmission as IdCardSubmission?,
      idCardError:
          idCardError == _unset ? this.idCardError : idCardError as String?,
      capabilities: capabilities ?? this.capabilities,
      gate403DraftSavedCount:
          gate403DraftSavedCount ?? this.gate403DraftSavedCount,
    );
  }
}

/// DI boundary for picking/capturing Student ID Card photos (`ADR-0001`).
///
/// MOCK-API [M-AUTH-06]: Trả về [MockStudentIdCardPickerAdapter]. Khi tích hợp
/// camera thật, thay bằng `ImagePickerIdCardAdapter` ở đây mà không sửa UI.
final studentIdCardPickerAdapterProvider =
    Provider<StudentIdCardPickerAdapter>((ref) {
  return MockStudentIdCardPickerAdapter();
});

/// Riverpod provider for [LocalDraftStorage].
final localDraftStorageProvider = Provider<LocalDraftStorage>((ref) {
  return InMemoryLocalDraftStorage();
});

/// Single DI swap point for [AuthRepository].
///
/// MOCK-API [M-AUTH-01..05]: Trả về [MockAuthRepository] khi `useMockApi == true`.
/// Khi có Spring Boot thật, thay nhánh `false` bằng `RemoteAuthRepository(dio)`.
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-auth-01
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final useMockApi = ref.watch(mockEnvProvider.select((env) => env.useMockApi));
  final storage = ref.watch(localDraftStorageProvider);
  if (useMockApi) {
    return MockAuthRepository(
      readEnv: () => ref.read(mockEnvProvider),
      draftStorage: storage,
    );
  }

  return RemoteAuthRepository(
    ref.watch(apiClientProvider),
    draftStorage: storage,
  );
});

/// Riverpod controller orchestrating Cluster 2 Student `.edu.vn` Verification,
/// OTP, Lockout `15:00`, In-Place `401` Re-Auth, and Next-Semester Courses.
class AuthFlowController extends Notifier<AuthFlowState> {
  Timer? _resendTimer;
  Timer? _lockoutTimer;
  int _idempotencySeq = 0;

  @override
  AuthFlowState build() {
    ref.onDispose(() {
      _resendTimer?.cancel();
      _lockoutTimer?.cancel();
    });

    final repo = ref.read(authRepositoryProvider);
    final savedDraft = repo.loadLocalDraft();

    Future<void>.microtask(loadInitialData);

    return AuthFlowState(
      mode: savedDraft?.mode ?? AuthFormMode.register,
      selectedUniversityId: savedDraft?.universityId ?? 'hcmut',
      email: savedDraft?.email ?? '',
      mssv: savedDraft?.mssv ?? '',
      draftSavedAt: savedDraft?.savedAt,
    );
  }

  /// Loads supported universities (`M-AUTH-01`) and suggested courses (`02-04`).
  Future<void> loadInitialData() async {
    if (!ref.mounted) return;
    final repo = ref.read(authRepositoryProvider);
    final useMockApi = ref.read(mockEnvProvider).useMockApi;
    final accessToken =
        useMockApi ? 'mock' : await ref.read(tokenStorageProvider).readAccessToken();
    final hasToken = accessToken != null && accessToken.isNotEmpty;
    if (!ref.mounted) return;

    try {
      final unis = await repo.getUniversities();
      if (!ref.mounted) return;
      final courses =
          await repo.getSuggestedCourses(state.selectedUniversityId);
      if (!ref.mounted) return;
      state = state.copyWith(
        universities: unis,
        suggestedCourses: courses,
        isOffline: false,
        offlineMessage: null,
      );
    } on OfflineException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isOffline: true,
        offlineMessage: e.message,
      );
      return;
    } on AppApiException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        offlineMessage: e.message,
      );
    }

    IdCardSubmission? submission;
    if (hasToken) {
      try {
        submission = await repo.getIdCardVerificationStatus();
      } on AppApiException {
        // Ignore stale/expired token when checking optional ID card status on entry.
      }
      if (!ref.mounted) return;
    }

    StudentCapabilities? caps;
    try {
      caps = await repo.getMyCapabilities();
    } on AppApiException {
      // Guest / transient failure falls back to existing capabilities.
    }
    if (!ref.mounted) return;

    state = state.copyWith(
      idCardSubmission: submission ?? state.idCardSubmission,
      capabilities: caps ?? state.capabilities,
    );
  }

  /// Switches between Register (`02-02`) and Returning Sign-In (`02-08`).
  void setMode(AuthFormMode mode) {
    if (state.mode == mode) return;
    state = state.copyWith(
      mode: mode,
      emailError: null,
      mssvError: null,
      isOffline: false,
      offlineMessage: null,
    );
    _autosaveDraft();
  }

  /// Selects a university and clears stale domain mismatch if valid.
  void selectUniversity(String universityId) {
    state = state.copyWith(
      selectedUniversityId: universityId,
      emailError: null,
    );
    _autosaveDraft();
    if (state.email.trim().isNotEmpty) {
      validateEmailOnBlur();
    }
  }

  /// Updates email input and autosaves draft (`FLOW-06`, `RB-07`).
  void updateEmail(String value) {
    state = state.copyWith(
      email: value,
      emailError: null,
      isOffline: false,
      offlineMessage: null,
    );
    _autosaveDraft();
  }

  /// Updates MSSV input and autosaves draft (`FLOW-06`, `RB-07`).
  void updateMssv(String value) {
    state = state.copyWith(
      mssv: value,
      mssvError: null,
      isOffline: false,
      offlineMessage: null,
    );
    _autosaveDraft();
  }

  /// Clears email input (matches `02-05` quick clear button).
  void clearEmail() {
    updateEmail('');
  }

  /// Validates `.edu.vn` email on blur (`FORM-02`, `02-05`).
  bool validateEmailOnBlur() {
    final trimmed = state.email.trim().toLowerCase();
    if (trimmed.isEmpty) {
      state = state.copyWith(
        emailError: 'Vui lòng nhập email sinh viên (.edu.vn) của bạn.',
      );
      return false;
    }
    if (!trimmed.contains('@') || !trimmed.endsWith('.edu.vn')) {
      state = state.copyWith(
        emailError:
            'Vui lòng dùng email do trường cấp (đuôi .edu.vn) để đảm bảo chỉ sinh viên mới tham gia được.',
      );
      return false;
    }
    final uni = state.selectedUniversity;
    if (uni != null && !trimmed.endsWith('@${uni.allowedEmailDomain}')) {
      state = state.copyWith(
        emailError:
            'Email chưa khớp đuôi @${uni.allowedEmailDomain} của ${uni.shortCode}.',
      );
      return false;
    }
    state = state.copyWith(emailError: null);
    return true;
  }

  /// Validates MSSV on blur (`FORM-02`).
  bool validateMssvOnBlur() {
    final trimmed = state.mssv.trim();
    if (trimmed.length < 5 || !RegExp(r'^[A-Za-z0-9]+$').hasMatch(trimmed)) {
      state = state.copyWith(
        mssvError: 'MSSV cần ít nhất 5 ký tự chữ hoặc số hợp lệ.',
      );
      return false;
    }
    state = state.copyWith(mssvError: null);
    return true;
  }

  /// Requests 6-digit OTP (`M-AUTH-02`) with single-flight guard (`FLOW-12`).
  ///
  /// Returns `true` when challenge succeeds so UI can route to `/auth/otp`.
  Future<bool> submitRequestOtp() async {
    if (state.isSubmitting) return false;
    final emailOk = validateEmailOnBlur();
    final mssvOk = validateMssvOnBlur();
    if (!emailOk || !mssvOk) {
      return false;
    }

    _autosaveDraft();
    state = state.copyWith(
      isSubmitting: true,
      isOffline: false,
      offlineMessage: null,
      otpError: null,
    );

    final repo = ref.read(authRepositoryProvider);
    _idempotencySeq += 1;
    final key = 'otp-req-$_idempotencySeq';

    try {
      final challenge = await repo.requestOtp(
        mode: state.mode,
        universityId: state.selectedUniversityId,
        email: state.email.trim(),
        mssv: state.mssv.trim(),
        idempotencyKey: key,
      );
      if (!ref.mounted) return false;
      _startResendCountdown(challenge.resendCooldownSeconds);
      state = state.copyWith(
        isSubmitting: false,
        otpChallenge: challenge,
        otpInput: '',
        otpError: null,
      );
      return true;
    } on OfflineException catch (e) {
      if (!ref.mounted) return false;
      _autosaveDraft();
      state = state.copyWith(
        isSubmitting: false,
        isOffline: true,
        offlineMessage: e.message,
      );
      return false;
    } on ValidationApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        emailError: e.fieldErrors['email'],
        mssvError: e.fieldErrors['mssv'],
        otpError: (e.fieldErrors['email'] == null &&
                e.fieldErrors['mssv'] == null)
            ? e.message
            : null,
      );
      return false;
    } on RateLimitLockedException catch (e) {
      if (!ref.mounted) return false;
      _startLockoutCountdown(e.retryAfter.inSeconds);
      state = state.copyWith(
        isSubmitting: false,
        otpError: e.message,
      );
      return false;
    } on SessionExpired401Exception catch (e) {
      if (!ref.mounted) return false;
      _autosaveDraft();
      state = state.copyWith(
        isSubmitting: false,
        sessionExpired401: true,
        reauthBannerMessage: e.message,
      );
      return false;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      _autosaveDraft();
      state = state.copyWith(
        isSubmitting: false,
        offlineMessage: e.message,
        otpError: e.message,
      );
      return false;
    } on Exception {
      if (!ref.mounted) return false;
      _autosaveDraft();
      state = state.copyWith(
        isSubmitting: false,
        offlineMessage: 'Không thể gửi mã OTP lúc này. Vui lòng thử lại.',
      );
      return false;
    }
  }

  /// Updates the 6-digit OTP input (`02-03`).
  void updateOtpInput(String code) {
    final digitsOnly = code.replaceAll(RegExp(r'[^0-9]'), '');
    state = state.copyWith(
      otpInput: digitsOnly.length > 6 ? digitsOnly.substring(0, 6) : digitsOnly,
      otpError: null,
      isOffline: false,
      offlineMessage: null,
    );
  }

  /// Verifies the entered 6-digit OTP (`M-AUTH-03`).
  ///
  /// Returns `true` when verified so UI navigates to `02-04`.
  Future<bool> submitVerifyOtp() async {
    if (state.isSubmitting || state.isOtpLocked) return false;
    final challenge = state.otpChallenge;
    if (challenge == null || state.otpInput.length < 6) {
      state = state.copyWith(
        otpError: 'Vui lòng nhập đủ 6 chữ số OTP từ hộp thư trường.',
      );
      return false;
    }

    state = state.copyWith(
      isSubmitting: true,
      otpError: null,
      isOffline: false,
      offlineMessage: null,
    );

    final repo = ref.read(authRepositoryProvider);
    try {
      final student = await repo.verifyOtp(
        otpSessionId: challenge.otpSessionId,
        otpCode: state.otpInput,
      );
      if (!ref.mounted) return false;
      final courses = state.suggestedCourses.isEmpty
          ? await repo.getSuggestedCourses(student.universityId)
          : state.suggestedCourses;
      if (!ref.mounted) return false;

      _resendTimer?.cancel();
      _lockoutTimer?.cancel();
      state = state.copyWith(
        isSubmitting: false,
        verifiedStudent: student,
        suggestedCourses: courses,
        otpError: null,
        lockoutRemainingSeconds: 0,
      );
      return true;
    } on OfflineException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        isOffline: true,
        offlineMessage: e.message,
      );
      return false;
    } on ValidationApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        otpError: e.fieldErrors['otpCode'] ?? e.fieldErrors['otp'] ?? e.message,
      );
      return false;
    } on RateLimitLockedException catch (e) {
      if (!ref.mounted) return false;
      _startLockoutCountdown(e.retryAfter.inSeconds);
      state = state.copyWith(
        isSubmitting: false,
        otpError: e.message,
      );
      return false;
    } on SessionExpired401Exception catch (e) {
      if (!ref.mounted) return false;
      _autosaveDraft();
      state = state.copyWith(
        isSubmitting: false,
        sessionExpired401: true,
        reauthBannerMessage: e.message,
      );
      return false;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        otpError: e.message,
      );
      return false;
    } on Exception {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        otpError: 'Không thể xác thực OTP lúc này. Vui lòng thử lại.',
      );
      return false;
    }
  }

  /// Resends a fresh OTP (`M-AUTH-05`, invalidating old session `RB-08`).
  Future<bool> resendOtp() async {
    if (state.isSubmitting || state.resendRemainingSeconds > 0) return false;
    final repo = ref.read(authRepositoryProvider);
    final prevId = state.otpChallenge?.otpSessionId ?? '';

    state = state.copyWith(
      isSubmitting: true,
      otpError: null,
      isOffline: false,
      offlineMessage: null,
    );

    _idempotencySeq += 1;
    try {
      final challenge = await repo.resendOrSwitchEmail(
        previousOtpSessionId: prevId,
        mode: state.mode,
        universityId: state.selectedUniversityId,
        email: state.email.trim(),
        mssv: state.mssv.trim(),
        idempotencyKey: 'otp-resend-$_idempotencySeq',
      );
      if (!ref.mounted) return false;
      _startResendCountdown(challenge.resendCooldownSeconds);
      state = state.copyWith(
        isSubmitting: false,
        otpChallenge: challenge,
        otpInput: '',
        otpError: null,
      );
      return true;
    } on OfflineException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        isOffline: true,
        offlineMessage: e.message,
      );
      return false;
    } on ValidationApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        otpError: e.fieldErrors['email'] ?? e.fieldErrors['mssv'] ?? e.message,
      );
      return false;
    } on RateLimitLockedException catch (e) {
      if (!ref.mounted) return false;
      _startLockoutCountdown(e.retryAfter.inSeconds);
      state = state.copyWith(
        isSubmitting: false,
        otpError: e.message,
      );
      return false;
    } on SessionExpired401Exception catch (e) {
      if (!ref.mounted) return false;
      _autosaveDraft();
      state = state.copyWith(
        isSubmitting: false,
        sessionExpired401: true,
        reauthBannerMessage: e.message,
      );
      return false;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        otpError: e.message,
      );
      return false;
    } on Exception {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        otpError: 'Không thể gửi lại mã OTP lúc này. Vui lòng thử lại.',
      );
      return false;
    }
  }

  /// Preserves university/email/MSSV draft and invalidates old OTP when going
  /// back from `02-03` (`FLOW-05`, `RB-08`).
  void switchEmailPreservingDraft() {
    final prevId = state.otpChallenge?.otpSessionId;
    if (prevId != null && prevId.isNotEmpty) {
      ref.read(authRepositoryProvider).invalidateOtpSession(prevId);
    }
    _resendTimer?.cancel();
    _autosaveDraft();
    state = state.copyWith(
      otpChallenge: null,
      otpInput: '',
      otpError: null,
      resendRemainingSeconds: 0,
    );
  }

  /// Requests a `REAUTH` OTP challenge before submitting `02-12` (`M-AUTH-04`).
  Future<bool> requestReauthOtp() async {
    if (state.isSubmitting) return false;
    final email = state.email.trim();
    final mssv = state.mssv.trim();
    if (email.isEmpty || mssv.isEmpty) {
      state = state.copyWith(
        otpError: 'Vui lòng nhập đầy đủ email .edu.vn và MSSV trước khi gửi mã.',
      );
      return false;
    }

    state = state.copyWith(isSubmitting: true, otpError: null);
    final repo = ref.read(authRepositoryProvider);
    _idempotencySeq += 1;
    final key = 'otp-reauth-$_idempotencySeq';

    try {
      final challenge = await repo.requestOtp(
        mode: AuthFormMode.reauth,
        universityId: state.selectedUniversityId,
        email: email,
        mssv: mssv,
        idempotencyKey: key,
      );
      if (!ref.mounted) return false;
      _startResendCountdown(challenge.resendCooldownSeconds);
      state = state.copyWith(
        isSubmitting: false,
        otpChallenge: challenge,
        otpError: null,
      );
      return true;
    } on RateLimitLockedException catch (e) {
      if (!ref.mounted) return false;
      _startLockoutCountdown(e.retryAfter.inSeconds);
      state = state.copyWith(
        isSubmitting: false,
        sessionExpired401: false,
        otpError: e.message,
      );
      return false;
    } on ValidationApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        otpError: e.fieldErrors['email'] ?? e.fieldErrors['mssv'] ?? e.message,
      );
      return false;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(isSubmitting: false, otpError: e.message);
      return false;
    } on Exception {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        otpError: 'Không thể gửi mã xác thực lại. Vui lòng thử lại.',
      );
      return false;
    }
  }

  /// Completes `401` in-place re-authentication (`M-AUTH-04`, `FLOW-11`).
  Future<bool> submitInPlaceReauth(String otpCode) async {
    if (state.isSubmitting) return false;
    final useMockApi = ref.read(mockEnvProvider).useMockApi;
    var challengeId = state.otpChallenge?.otpSessionId ?? '';
    if (!useMockApi && challengeId.isEmpty) {
      state = state.copyWith(
        otpError: 'Vui lòng bấm "Gửi mã OTP" để nhận mã xác thực lại trước.',
      );
      return false;
    }
    if (challengeId.isEmpty) {
      challengeId = 'reauth-mock';
    }

    state = state.copyWith(isSubmitting: true, otpError: null);
    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.reauthenticateInPlace(
        otpSessionId: challengeId,
        otpCode: otpCode,
      );
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        sessionExpired401: false,
        reauthBannerMessage: null,
        otpError: null,
      );
      return true;
    } on ValidationApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        otpError: e.fieldErrors['otpCode'] ?? e.fieldErrors['otp'] ?? e.message,
      );
      return false;
    } on RateLimitLockedException catch (e) {
      if (!ref.mounted) return false;
      _startLockoutCountdown(e.retryAfter.inSeconds);
      state = state.copyWith(
        isSubmitting: false,
        sessionExpired401: false,
        otpError: e.message,
      );
      return false;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        otpError: e.message,
      );
      return false;
    } on Exception {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        otpError: 'Không thể xác thực lại lúc này. Vui lòng thử lại.',
      );
      return false;
    }
  }

  /// Dismisses the `401` sheet without clearing the preserved draft.
  void dismissReauthSheet() {
    state = state.copyWith(
      sessionExpired401: false,
      reauthBannerMessage: null,
    );
  }

  /// Toggles a next-semester `Course Code` on `02-04`.
  void toggleCourseCode(String courseCode) {
    final next = List<String>.from(state.selectedCourseCodes);
    if (next.contains(courseCode)) {
      next.remove(courseCode);
    } else {
      next.add(courseCode);
    }
    state = state.copyWith(selectedCourseCodes: next);
  }

  /// Saves selected next-semester courses (`M-AUTH-08` / `02-04`).
  Future<bool> saveSelectedCourses() async {
    if (state.isSubmitting) return false;
    state = state.copyWith(isSubmitting: true, isOffline: false);
    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.saveNextSemesterCourses(state.selectedCourseCodes);
      if (!ref.mounted) return false;
      final caps = await repo.getMyCapabilities();
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        capabilities: caps,
      );
      return true;
    } on OfflineException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        isOffline: true,
        offlineMessage: e.message,
      );
      return false;
    } on SessionExpired401Exception catch (e) {
      if (!ref.mounted) return false;
      _autosaveDraft();
      state = state.copyWith(
        isSubmitting: false,
        sessionExpired401: true,
        reauthBannerMessage: e.message,
      );
      return false;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        offlineMessage: e.message,
      );
      return false;
    } on Exception {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        offlineMessage: 'Không thể lưu môn học kỳ tới lúc này. Vui lòng thử lại.',
      );
      return false;
    }
  }

  /// Updates student full name on Backup ID Card Upload (`02-06`).
  void updateFullName(String value) {
    state = state.copyWith(
      fullName: value,
      fullNameError: null,
      idCardError: null,
    );
  }

  /// Picks or captures the front Student ID Card photo via [StudentIdCardPickerAdapter]
  /// (`02-06`, `ADR-0001`).
  Future<void> pickIdCardPhoto() async {
    final adapter = ref.read(studentIdCardPickerAdapterProvider);
    final photo = await adapter.pickOrCaptureFrontCard(
      applyPrivacyMask: state.maskSensitiveRegion,
    );
    if (!ref.mounted || photo == null) return;
    state = state.copyWith(
      pickedIdCard: photo,
      idCardError: null,
      isOffline: false,
      isUploadTimeout15s: false,
      offlineMessage: null,
    );
  }

  /// Clears the currently selected ID card photo (`02-06`).
  void clearPickedIdCard() {
    state = state.copyWith(
      pickedIdCard: null,
      idCardError: null,
      isUploadTimeout15s: false,
    );
  }

  /// Toggles client-side CCCD/DOB privacy mask (`SEC-01`, `02-06`).
  void togglePrivacyMask() {
    final nextMask = !state.maskSensitiveRegion;
    state = state.copyWith(
      maskSensitiveRegion: nextMask,
      pickedIdCard: state.pickedIdCard?.copyWith(autoMaskApplied: nextMask),
    );
  }

  /// Submits Student ID Card photo for 24h moderator review (`M-AUTH-06`, `02-06`).
  Future<bool> submitIdCardForReview() async {
    if (state.isSubmitting) return false;
    final photo = state.pickedIdCard;
    final name = state.fullName.trim();
    final mssvOk = validateMssvOnBlur();
    if (name.length < 2) {
      state = state.copyWith(
        fullNameError: 'Vui lòng nhập đầy đủ họ và tên in trên thẻ SV.',
      );
    }
    if (photo == null) {
      state = state.copyWith(
        idCardError: 'Vui lòng chụp hoặc chọn ảnh mặt trước Thẻ sinh viên.',
      );
      return false;
    }
    if (!mssvOk || name.length < 2) {
      return false;
    }

    _autosaveDraft();
    state = state.copyWith(
      isSubmitting: true,
      idCardError: null,
      fullNameError: null,
      isOffline: false,
      isUploadTimeout15s: false,
      offlineMessage: null,
    );

    final repo = ref.read(authRepositoryProvider);
    _idempotencySeq += 1;
    try {
      final submission = await repo.submitStudentIdCard(
        universityId: state.selectedUniversityId,
        fullName: name,
        mssv: state.mssv.trim(),
        photo: photo,
        idempotencyKey: 'id-card-req-$_idempotencySeq',
      );
      if (!ref.mounted) return false;
      final caps = await repo.getMyCapabilities();
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        idCardSubmission: submission,
        capabilities: caps,
        idCardError: null,
        isUploadTimeout15s: false,
      );
      return true;
    } on Timeout15sException catch (e) {
      // Preserve picked photo & draft (`RB-07`).
      if (!ref.mounted) return false;
      _autosaveDraft();
      state = state.copyWith(
        isSubmitting: false,
        isUploadTimeout15s: true,
        offlineMessage: e.message,
      );
      return false;
    } on OfflineException catch (e) {
      if (!ref.mounted) return false;
      _autosaveDraft();
      state = state.copyWith(
        isSubmitting: false,
        isOffline: true,
        offlineMessage: e.message,
      );
      return false;
    } on ValidationApiException catch (e) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        isSubmitting: false,
        fullNameError: e.fieldErrors['fullName'],
        mssvError: e.fieldErrors['mssv'],
        idCardError: e.message,
      );
      return false;
    } on SessionExpired401Exception catch (e) {
      if (!ref.mounted) return false;
      _autosaveDraft();
      state = state.copyWith(
        isSubmitting: false,
        sessionExpired401: true,
        reauthBannerMessage: e.message,
      );
      return false;
    } on AppApiException catch (e) {
      if (!ref.mounted) return false;
      _autosaveDraft();
      state = state.copyWith(
        isSubmitting: false,
        idCardError: e.message,
      );
      return false;
    } on Exception {
      if (!ref.mounted) return false;
      _autosaveDraft();
      state = state.copyWith(
        isSubmitting: false,
        idCardError: 'Không thể gửi ảnh thẻ sinh viên lúc này. Vui lòng thử lại.',
      );
      return false;
    }
  }

  /// Cancels an active pending 24h ID card review (`M-AUTH-07`, `FLOW-07`, `RB-08`).
  Future<CancelIdCardResult> cancelPendingIdCard() async {
    final submissionId = state.idCardSubmission?.submissionId ?? 'pending';
    if (state.isSubmitting) {
      return const CancelIdCardResult(outcome: CancelIdCardOutcome.cancelled);
    }
    state = state.copyWith(isSubmitting: true, idCardError: null);
    final repo = ref.read(authRepositoryProvider);
    try {
      final result = await repo.cancelIdCardSubmission(submissionId);
      if (!ref.mounted) {
        return const CancelIdCardResult(outcome: CancelIdCardOutcome.cancelled);
      }
      final caps = await repo.getMyCapabilities();
      if (!ref.mounted) {
        return const CancelIdCardResult(outcome: CancelIdCardOutcome.cancelled);
      }
      if (result.outcome == CancelIdCardOutcome.alreadyApproved &&
          result.verifiedStudent != null) {
        final courses = state.suggestedCourses.isEmpty
            ? await repo.getSuggestedCourses(result.verifiedStudent!.universityId)
            : state.suggestedCourses;
        if (!ref.mounted) return result;
        state = state.copyWith(
          isSubmitting: false,
          verifiedStudent: result.verifiedStudent,
          suggestedCourses: courses,
          capabilities: caps,
        );
        return result;
      }
      state = state.copyWith(
        isSubmitting: false,
        idCardSubmission: null,
        capabilities: caps,
      );
      return result;
    } on OfflineException catch (e) {
      if (!ref.mounted) {
        return const CancelIdCardResult(outcome: CancelIdCardOutcome.cancelled);
      }
      state = state.copyWith(
        isSubmitting: false,
        isOffline: true,
        offlineMessage: e.message,
      );
      return const CancelIdCardResult(outcome: CancelIdCardOutcome.cancelled);
    } on SessionExpired401Exception catch (e) {
      if (!ref.mounted) {
        return const CancelIdCardResult(outcome: CancelIdCardOutcome.cancelled);
      }
      _autosaveDraft();
      state = state.copyWith(
        isSubmitting: false,
        sessionExpired401: true,
        reauthBannerMessage: e.message,
      );
      return const CancelIdCardResult(outcome: CancelIdCardOutcome.cancelled);
    } on AppApiException catch (e) {
      if (!ref.mounted) {
        return const CancelIdCardResult(outcome: CancelIdCardOutcome.cancelled);
      }
      state = state.copyWith(
        isSubmitting: false,
        idCardError: e.message,
      );
      return const CancelIdCardResult(outcome: CancelIdCardOutcome.cancelled);
    } on Exception {
      if (!ref.mounted) {
        return const CancelIdCardResult(outcome: CancelIdCardOutcome.cancelled);
      }
      state = state.copyWith(
        isSubmitting: false,
        idCardError: 'Không thể hủy hồ sơ duyệt thẻ lúc này. Vui lòng thử lại.',
      );
      return const CancelIdCardResult(outcome: CancelIdCardOutcome.cancelled);
    }
  }

  /// QA/Test helper simulating moderator decision on `02-10` (`approved` -> `02-04`,
  /// `rejected` -> `02-11`). Only operates on [MockAuthRepository].
  Future<IdCardSubmission?> simulateIdCardReviewDecision(
    IdCardReviewStatus decision,
  ) async {
    final repo = ref.read(authRepositoryProvider);
    final previousSubmission = state.idCardSubmission;
    if (repo is! MockAuthRepository) return previousSubmission;
    final updated = await repo.simulateIdCardReviewDecision(decision);
    if (!ref.mounted) return previousSubmission;
    final caps = await repo.getMyCapabilities();
    if (!ref.mounted) return previousSubmission;
    if (updated != null && updated.status == IdCardReviewStatus.approved) {
      final student = repo.buildVerifiedStudentFromIdCard(updated);
      final courses = state.suggestedCourses.isEmpty
          ? await repo.getSuggestedCourses(student.universityId)
          : state.suggestedCourses;
      if (!ref.mounted) return previousSubmission;
      state = state.copyWith(
        idCardSubmission: updated,
        verifiedStudent: student,
        suggestedCourses: courses,
        capabilities: caps,
      );
      return updated;
    }
    state = state.copyWith(
      idCardSubmission: updated,
      capabilities: caps,
    );
    return updated;
  }

  /// Evaluates `M-AUTH-08` Gate `403` before protected actions (`02-13`, `ST-09`).
  ///
  /// Returns refreshed [StudentCapabilities] and updates `state.capabilities`.
  Future<StudentCapabilities> refreshCapabilities() async {
    final fallbackCaps = state.capabilities;
    final repo = ref.read(authRepositoryProvider);
    try {
      final caps = await repo.getMyCapabilities();
      if (!ref.mounted) return fallbackCaps;
      state = state.copyWith(capabilities: caps);
      return caps;
    } on AppApiException {
      return fallbackCaps;
    } on Exception {
      return fallbackCaps;
    }
  }

  /// Records a preserved listing/message draft when user taps
  /// `"Lưu bản nháp tin đăng trước (Draft Mode)"` on `02-13` Gate `403`.
  void saveDraftBeforeGate403() {
    _autosaveDraft();
    state = state.copyWith(
      gate403DraftSavedCount: state.gate403DraftSavedCount + 1,
    );
  }

  void _autosaveDraft() {
    final now = DateTime.now();
    final draft = AuthDraft(
      mode: state.mode,
      universityId: state.selectedUniversityId,
      email: state.email,
      mssv: state.mssv,
      savedAt: now,
    );
    ref.read(authRepositoryProvider).saveLocalDraft(draft);
    state = state.copyWith(draftSavedAt: now);
  }

  void _startResendCountdown(int seconds) {
    _resendTimer?.cancel();
    if (!ref.mounted) return;
    state = state.copyWith(resendRemainingSeconds: seconds);
    if (seconds <= 0) return;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!ref.mounted) {
        timer.cancel();
        return;
      }
      if (state.resendRemainingSeconds <= 1) {
        timer.cancel();
        state = state.copyWith(resendRemainingSeconds: 0);
        return;
      }
      state = state.copyWith(
        resendRemainingSeconds: state.resendRemainingSeconds - 1,
      );
    });
  }

  void _startLockoutCountdown(int seconds) {
    _lockoutTimer?.cancel();
    if (!ref.mounted) return;
    state = state.copyWith(lockoutRemainingSeconds: seconds);
    if (seconds <= 0) return;
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!ref.mounted) {
        timer.cancel();
        return;
      }
      if (state.lockoutRemainingSeconds <= 1) {
        timer.cancel();
        state = state.copyWith(lockoutRemainingSeconds: 0);
        return;
      }
      state = state.copyWith(
        lockoutRemainingSeconds: state.lockoutRemainingSeconds - 1,
      );
    });
  }
}

/// Global Riverpod provider driving Cluster 2 Auth flow (`02-02`..`02-12`).
final authFlowControllerProvider =
    NotifierProvider<AuthFlowController, AuthFlowState>(
  AuthFlowController.new,
);
