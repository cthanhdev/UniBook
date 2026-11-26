import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../domain/auth_repository.dart';

/// In-memory implementation of [LocalDraftStorage] keeping FE tests fast and
/// deterministic while preserving a clean swap seam for Drift/SharedPreferences.
class InMemoryLocalDraftStorage implements LocalDraftStorage {
  AuthDraft? _draft;

  @override
  AuthDraft? loadAuthDraft() => _draft;

  @override
  void saveAuthDraft(AuthDraft draft) {
    _draft = draft;
  }

  @override
  void clearAuthDraft() {
    _draft = null;
  }
}

/// Mock implementation of [AuthRepository] covering `M-AUTH-01`..`M-AUTH-05`
/// and `02-04` of `M-AUTH-08` for Batch 3 (Cluster 2).
///
/// MOCK-API [M-AUTH-01..05]: Giả lập danh sách trường `.edu.vn`, gửi/xác thực
/// OTP 6 số (mã đúng: `123456`, hết hạn: `000000`, sai 5 lần -> khóa `15:00`),
/// tái xác thực `401` tại chỗ, hủy OTP cũ khi đổi email (`RB-08`), và lưu môn
/// học kỳ tới (`02-04`).
/// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-auth-01
class MockAuthRepository implements AuthRepository {
  /// Creates a [MockAuthRepository].
  MockAuthRepository({
    required MockEnvironmentConfig Function() readEnv,
    LocalDraftStorage? draftStorage,
    DateTime Function()? clock,
    bool initialVerified = false,
  }) : this._internal(
          readEnv,
          draftStorage ?? InMemoryLocalDraftStorage(),
          clock ?? DateTime.now,
          initialVerified,
        );

  MockAuthRepository._internal(
    this._readEnv,
    this._draftStorage,
    this._clock,
    this._isVerifiedSession,
  );

  final MockEnvironmentConfig Function() _readEnv;
  final LocalDraftStorage _draftStorage;
  final DateTime Function() _clock;

  /// Canonical valid OTP code in mock mode.
  static const String validMockOtp = '123456';

  /// Sample expired OTP code in mock mode (`02-09`).
  static const String expiredMockOtp = '000000';

  /// Maximum wrong OTP attempts before `15:00` lockout (`SEC-03`).
  static const int maxOtpAttempts = 5;

  final Set<String> _activeOtpSessions = <String>{};
  final Set<String> _processedIdempotencyKeys = <String>{};
  final Map<String, OtpChallenge> _sessions = <String, OtpChallenge>{};
  final Map<String, IdCardSubmission> _idCardByIdempotencyKey =
      <String, IdCardSubmission>{};
  int _sessionSeq = 0;
  int _idCardSeq = 0;
  int _failedAttempts = 0;
  DateTime? _lockedUntil;
  bool _isVerifiedSession;
  IdCardSubmission? _idCardSubmission;
  List<String> _savedCourseCodes = const <String>[];

  static const List<UniversityOption> _universities = <UniversityOption>[
    UniversityOption(
      id: 'hcmut',
      name: 'ĐH Bách Khoa - ĐHQG TP.HCM',
      shortCode: 'HCMUT',
      allowedEmailDomain: 'hcmut.edu.vn',
    ),
    UniversityOption(
      id: 'hcmus',
      name: 'ĐH Khoa học Tự nhiên - ĐHQG TP.HCM',
      shortCode: 'HCMUS',
      allowedEmailDomain: 'hcmus.edu.vn',
    ),
    UniversityOption(
      id: 'uit',
      name: 'ĐH Công nghệ Thông tin - ĐHQG TP.HCM',
      shortCode: 'UIT',
      allowedEmailDomain: 'uit.edu.vn',
    ),
    UniversityOption(
      id: 'hust',
      name: 'ĐH Bách khoa Hà Nội',
      shortCode: 'HUST',
      allowedEmailDomain: 'sis.hust.edu.vn',
    ),
  ];

  static const List<CourseOption> _courses = <CourseOption>[
    CourseOption(
      code: 'CO2003',
      name: 'Cấu trúc dữ liệu & Giải thuật',
      credits: 4,
      semesterLabel: 'Kỳ 2 (2026–2027)',
      matchedListingsCount: 12,
    ),
    CourseOption(
      code: 'MT1005',
      name: 'Giải tích 2',
      credits: 4,
      semesterLabel: 'Kỳ 2 (2026–2027)',
      matchedListingsCount: 9,
    ),
    CourseOption(
      code: 'MI1111',
      name: 'Xác suất & Thống kê',
      credits: 3,
      semesterLabel: 'Kỳ 2 (2026–2027)',
      matchedListingsCount: 7,
    ),
    CourseOption(
      code: 'PH1003',
      name: 'Vật lý Đại cương 1',
      credits: 4,
      semesterLabel: 'Kỳ 2 (2026–2027)',
      matchedListingsCount: 6,
    ),
  ];

  /// Latest saved next-semester course codes (`02-04`).
  List<String> get savedCourseCodes => List<String>.unmodifiable(_savedCourseCodes);

  /// Current remaining lockout duration, if locked (`SEC-03`).
  Duration? get remainingLockout {
    final until = _lockedUntil;
    if (until == null) return null;
    final diff = until.difference(_clock());
    if (diff <= Duration.zero) {
      _lockedUntil = null;
      _failedAttempts = 0;
      return null;
    }
    return diff;
  }

  /// MOCK-API [M-AUTH-01]: Giả lập GET /api/v1/universities.
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-auth-01
  @override
  Future<List<UniversityOption>> getUniversities() {
    return runMockCall(
      _readEnv(),
      () async => _universities,
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-AUTH-02]: Giả lập POST /api/v1/auth/otp/request với
  /// Idempotency-Key và kiểm tra email `.edu.vn`.
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-auth-02
  @override
  Future<OtpChallenge> requestOtp({
    required AuthFormMode mode,
    required String universityId,
    required String email,
    required String mssv,
    required String idempotencyKey,
  }) {
    return runMockCall(
      _readEnv(),
      () async {
        final env = _readEnv();
        if (env.simulateOtpLockout) {
          throw const RateLimitLockedException(
            retryAfter: Duration(minutes: 15),
            message:
                'Tài khoản đang tạm khóa xác thực OTP trong 15 phút để bảo vệ an toàn.',
          );
        }

        final activeLock = remainingLockout;
        if (activeLock != null) {
          throw RateLimitLockedException(
            retryAfter: activeLock,
            message:
                'Bạn đã nhập sai OTP quá nhiều lần. Vui lòng thử lại sau hoặc dùng Thẻ sinh viên.',
          );
        }

        final uni = _universities.firstWhere(
          (u) => u.id == universityId,
          orElse: () => _universities.first,
        );
        final trimmedEmail = email.trim().toLowerCase();
        final trimmedMssv = mssv.trim();
        final errors = <String, String>{};

        if (!trimmedEmail.contains('@') || !trimmedEmail.endsWith('.edu.vn')) {
          errors['email'] =
              'Vui lòng dùng email do trường cấp (đuôi .edu.vn) để đảm bảo chỉ sinh viên mới tham gia được.';
        } else if (!trimmedEmail.endsWith('@${uni.allowedEmailDomain}')) {
          errors['email'] =
              'Email chưa khớp đuôi @${uni.allowedEmailDomain} của ${uni.shortCode}.';
        }

        if (trimmedMssv.length < 5 ||
            !RegExp(r'^[A-Za-z0-9]+$').hasMatch(trimmedMssv)) {
          errors['mssv'] = 'MSSV cần ít nhất 5 ký tự chữ hoặc số hợp lệ.';
        }

        if (errors.isNotEmpty) {
          throw ValidationApiException(fieldErrors: errors);
        }

        if (_processedIdempotencyKeys.contains(idempotencyKey) &&
            _sessions.isNotEmpty) {
          return _sessions.values.last;
        }
        _processedIdempotencyKeys.add(idempotencyKey);

        _sessionSeq += 1;
        final sessionId = 'otp-mock-$_sessionSeq';
        final challenge = OtpChallenge(
          otpSessionId: sessionId,
          email: trimmedEmail,
          expiresInSeconds: 300,
          resendCooldownSeconds: 119,
          attemptsRemaining: (maxOtpAttempts - _failedAttempts).clamp(0, maxOtpAttempts),
        );
        _activeOtpSessions.add(sessionId);
        _sessions[sessionId] = challenge;
        return challenge;
      },
      requiresAuth: true,
    );
  }

  /// MOCK-API [M-AUTH-03]: Giả lập POST /api/v1/auth/otp/verify (đúng: 123456,
  /// hết hạn: 000000, sai 5 lần -> 429 khóa 15:00).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-auth-03
  @override
  Future<AuthVerifiedStudent> verifyOtp({
    required String otpSessionId,
    required String otpCode,
  }) {
    return runMockCall(
      _readEnv(),
      () async {
        final env = _readEnv();
        if (env.simulateOtpLockout) {
          throw const RateLimitLockedException(
            retryAfter: Duration(minutes: 15),
            message:
                'Nhập sai OTP quá 5 lần. Tài khoản tạm khóa 15:00 — bạn có thể chuyển sang Chụp Thẻ sinh viên.',
          );
        }

        final activeLock = remainingLockout;
        if (activeLock != null) {
          throw RateLimitLockedException(
            retryAfter: activeLock,
            message:
                'Tạm khóa nhập OTP. Hãy chờ hết đếm ngược hoặc chuyển sang xác minh Thẻ sinh viên.',
          );
        }

        if (!_activeOtpSessions.contains(otpSessionId)) {
          throw const ValidationApiException(
            fieldErrors: <String, String>{
              'otp': 'Mã OTP cũ đã bị hủy hiệu lực. Vui lòng yêu cầu mã mới.',
            },
            message: 'Mã OTP cũ đã bị hủy hiệu lực. Vui lòng yêu cầu mã mới.',
          );
        }

        final trimmedCode = otpCode.trim();
        if (trimmedCode == expiredMockOtp) {
          _failedAttempts += 1;
          final remaining = maxOtpAttempts - _failedAttempts;
          if (remaining <= 0) {
            _lockedUntil = _clock().add(const Duration(minutes: 15));
            throw const RateLimitLockedException(
              retryAfter: Duration(minutes: 15),
              message:
                  'Nhập sai OTP 5 lần liên tiếp. Tạm khóa 15:00 để bảo vệ tài khoản.',
            );
          }
          throw ValidationApiException(
            fieldErrors: <String, String>{
              'otp':
                  'Mã OTP đã hết hạn sau 5 phút (còn $remaining lần thử trước khi tạm khóa 15 phút).',
            },
            message:
                'Mã OTP đã hết hạn sau 5 phút (còn $remaining lần thử trước khi tạm khóa 15 phút).',
          );
        }

        if (trimmedCode != validMockOtp) {
          _failedAttempts += 1;
          final remaining = maxOtpAttempts - _failedAttempts;
          if (remaining <= 0) {
            _lockedUntil = _clock().add(const Duration(minutes: 15));
            throw const RateLimitLockedException(
              retryAfter: Duration(minutes: 15),
              message:
                  'Nhập sai OTP 5 lần liên tiếp. Tạm khóa 15:00 — chuyển sang Chụp Thẻ sinh viên hoặc liên hệ BQT.',
            );
          }
          throw ValidationApiException(
            fieldErrors: <String, String>{
              'otp':
                  'Mã OTP chưa chính xác (còn $remaining lần thử trước khi tạm khóa 15 phút).',
            },
            message:
                'Mã OTP không chính xác hoặc đã hết hạn sau 5 phút (còn $remaining lần thử).',
          );
        }

        // Success -> clear failure counters & local draft.
        _failedAttempts = 0;
        _lockedUntil = null;
        _isVerifiedSession = true;
        _activeOtpSessions.remove(otpSessionId);
        final session = _sessions[otpSessionId];
        final draft = _draftStorage.loadAuthDraft();
        final uni = _universities.firstWhere(
          (u) => u.id == (draft?.universityId ?? 'hcmut'),
          orElse: () => _universities.first,
        );
        _draftStorage.clearAuthDraft();

        return AuthVerifiedStudent(
          studentId: 'sv-mock-2210482',
          fullName: 'Nguyễn Minh Anh',
          cohort: 'K22',
          universityId: uni.id,
          universityName: uni.name,
          email: session?.email ?? draft?.email ?? 'anh.nguyen2210482@hcmut.edu.vn',
          mssv: draft?.mssv ?? '2210482',
        );
      },
      requiresAuth: true,
    );
  }

  /// MOCK-API [M-AUTH-05]: Hủy hiệu lực OTP cũ (`RB-08`) & cấp mã mới.
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-auth-05
  @override
  Future<OtpChallenge> resendOrSwitchEmail({
    required String previousOtpSessionId,
    required AuthFormMode mode,
    required String universityId,
    required String email,
    required String mssv,
    required String idempotencyKey,
  }) async {
    invalidateOtpSession(previousOtpSessionId);
    return requestOtp(
      mode: mode,
      universityId: universityId,
      email: email,
      mssv: mssv,
      idempotencyKey: idempotencyKey,
    );
  }

  /// MOCK-API [M-AUTH-04]: Giả lập POST /api/v1/auth/reauth khi gặp `401`
  /// giúp giữ nguyên bản nháp form (`FLOW-11`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-auth-04
  @override
  Future<void> reauthenticateInPlace({
    required String otpSessionId,
    required String otpCode,
  }) {
    return runMockCall(
      _readEnv(),
      () async {
        if (otpCode.trim() != validMockOtp) {
          _failedAttempts += 1;
          if (_failedAttempts >= maxOtpAttempts) {
            _lockedUntil = _clock().add(const Duration(minutes: 15));
            throw const RateLimitLockedException(
              retryAfter: Duration(minutes: 15),
              message:
                  'Tạm khóa xác thực 15:00 do nhập sai OTP 5 lần. Dùng Thẻ SV hoặc chờ hết khóa.',
            );
          }
          throw const ValidationApiException(
            fieldErrors: <String, String>{
              'otp': 'Mã OTP tái xác thực chưa đúng (gợi ý mock: 123456).',
            },
            message: 'Mã OTP tái xác thực chưa đúng.',
          );
        }
        _failedAttempts = 0;
        _lockedUntil = null;
      },
      requiresAuth: false,
    );
  }

  @override
  Future<List<CourseOption>> getSuggestedCourses(String universityId) {
    return runMockCall(
      _readEnv(),
      () async => _courses,
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-AUTH-08]: Giả lập PUT /api/v1/me/next-semester-courses (`02-04`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-auth-08
  @override
  Future<void> saveNextSemesterCourses(List<String> courseCodes) {
    return runMockCall(
      _readEnv(),
      () async {
        _savedCourseCodes = List<String>.unmodifiable(courseCodes);
      },
      requiresAuth: true,
    );
  }

  @override
  AuthDraft? loadLocalDraft() => _draftStorage.loadAuthDraft();

  @override
  void saveLocalDraft(AuthDraft draft) => _draftStorage.saveAuthDraft(draft);

  @override
  void clearLocalDraft() => _draftStorage.clearAuthDraft();

  @override
  void invalidateOtpSession(String otpSessionId) {
    if (otpSessionId.isNotEmpty) {
      _activeOtpSessions.remove(otpSessionId);
    }
  }

  @override
  bool isOtpSessionActive(String otpSessionId) =>
      _activeOtpSessions.contains(otpSessionId);

  /// MOCK-API [M-AUTH-06]: Giả lập upload mặt trước Thẻ SV qua MinIO Presign
  /// (`sendTimeout: 15s`) + che vùng nhạy cảm (`SEC-01`) -> `PENDING_24H`.
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-auth-06
  @override
  Future<IdCardSubmission> submitStudentIdCard({
    required String universityId,
    required String fullName,
    required String mssv,
    required PickedIdCardPhoto photo,
    required String idempotencyKey,
  }) {
    return runMockCall(
      _readEnv(),
      () async {
        final env = _readEnv();
        if (env.simulateUploadTimeout15s) {
          throw const Timeout15sException(
            'Quá thời gian tải ảnh 15 giây. Ảnh và thông tin thẻ SV vẫn được giữ nguyên.',
          );
        }

        final trimmedName = fullName.trim();
        final trimmedMssv = mssv.trim();
        final errors = <String, String>{};
        if (trimmedName.length < 2) {
          errors['fullName'] = 'Vui lòng nhập đầy đủ họ và tên in trên thẻ SV.';
        }
        if (trimmedMssv.length < 5 ||
            !RegExp(r'^[A-Za-z0-9]+$').hasMatch(trimmedMssv)) {
          errors['mssv'] = 'MSSV cần ít nhất 5 ký tự chữ hoặc số hợp lệ.';
        }
        if (errors.isNotEmpty) {
          throw ValidationApiException(fieldErrors: errors);
        }

        final cached = _idCardByIdempotencyKey[idempotencyKey];
        if (cached != null) {
          _idCardSubmission = cached;
          return cached;
        }

        final uni = _universities.firstWhere(
          (u) => u.id == universityId,
          orElse: () => _universities.first,
        );
        _idCardSeq += 1;
        final now = _clock();
        final submission = IdCardSubmission(
          submissionId: 'id-card-mock-$_idCardSeq',
          universityId: uni.id,
          universityName: uni.name,
          fullName: trimmedName,
          mssv: trimmedMssv,
          status: IdCardReviewStatus.pending24h,
          submittedAt: now,
          expectedReviewBy: now.add(const Duration(hours: 24)),
          estimatedRemainingText: '~04:15',
          maskedPreviewLabel: photo.autoMaskApplied
              ? 'Đã che vùng số CMND/CCCD & ngày sinh (SEC-01)'
              : 'Chưa bật che vùng nhạy cảm',
        );
        _idCardSubmission = submission;
        _idCardByIdempotencyKey[idempotencyKey] = submission;
        return submission;
      },
      requiresAuth: true,
    );
  }

  /// MOCK-API [M-AUTH-06]: Giả lập GET /api/v1/verification/id-card/status.
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-auth-06
  @override
  Future<IdCardSubmission?> getIdCardVerificationStatus() {
    return runMockCall(
      _readEnv(),
      () async => _idCardSubmission,
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-AUTH-07]: Hủy chờ duyệt Thẻ SV (`DELETE /api/v1/verification/id-card/{id}`)
  /// để quay lại xác minh tức thì bằng `.edu.vn` (`FLOW-07`, `RB-08`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-auth-07
  @override
  Future<CancelIdCardResult> cancelIdCardSubmission(String submissionId) {
    return runMockCall(
      _readEnv(),
      () async {
        final current = _idCardSubmission;
        if (current != null && current.status == IdCardReviewStatus.approved) {
          return CancelIdCardResult(
            outcome: CancelIdCardOutcome.alreadyApproved,
            verifiedStudent: _verifiedStudentFromSubmission(current),
          );
        }
        _idCardSubmission = null;
        _idCardByIdempotencyKey.removeWhere(
          (_, value) => value.submissionId == submissionId,
        );
        return const CancelIdCardResult(
          outcome: CancelIdCardOutcome.cancelled,
        );
      },
      requiresAuth: true,
    );
  }

  /// MOCK-API [M-AUTH-08]: Giả lập GET /api/v1/me/capabilities cho Gate `403` (`02-13`).
  /// Xem hợp đồng nối BE thật tại: docs/api/FE-MOCK-TO-BE-CONTRACT.md#m-auth-08
  @override
  Future<StudentCapabilities> getMyCapabilities() {
    return runMockCall(
      _readEnv(),
      () async {
        final env = _readEnv();
        final verified = _isVerifiedSession && !env.simulate403Unverified;
        return StudentCapabilities(
          isVerified: verified,
          idCardStatus: _idCardSubmission?.status ?? IdCardReviewStatus.none,
          canPostListing: verified,
          canChatOrMeetup: verified,
          canBrowseAndSave: true,
          pendingSubmission:
              _idCardSubmission?.status == IdCardReviewStatus.pending24h
                  ? _idCardSubmission
                  : null,
        );
      },
      requiresAuth: false,
    );
  }

  /// QA/Test-only mock trigger simulating a moderator decision (`approved` -> `02-04`
  /// or `rejected` -> `02-11`) while in `02-10` Pending `24h`.
  Future<IdCardSubmission?> simulateIdCardReviewDecision(
    IdCardReviewStatus decision,
  ) async {
    final current = _idCardSubmission;
    if (current == null) return null;
    if (decision == IdCardReviewStatus.approved) {
      _isVerifiedSession = true;
      _idCardSubmission = IdCardSubmission(
        submissionId: current.submissionId,
        universityId: current.universityId,
        universityName: current.universityName,
        fullName: current.fullName,
        mssv: current.mssv,
        status: IdCardReviewStatus.approved,
        submittedAt: current.submittedAt,
        expectedReviewBy: current.expectedReviewBy,
        estimatedRemainingText: 'Đã duyệt',
        maskedPreviewLabel: current.maskedPreviewLabel,
      );
      return _idCardSubmission;
    }
    if (decision == IdCardReviewStatus.rejected) {
      _isVerifiedSession = false;
      _idCardSubmission = IdCardSubmission(
        submissionId: current.submissionId,
        universityId: current.universityId,
        universityName: current.universityName,
        fullName: current.fullName,
        mssv: current.mssv,
        status: IdCardReviewStatus.rejected,
        submittedAt: current.submittedAt,
        expectedReviewBy: current.expectedReviewBy,
        estimatedRemainingText: 'Cần chụp lại',
        maskedPreviewLabel: current.maskedPreviewLabel,
        rejectionReason:
            'Ảnh thẻ bị lóa sáng che mất dãy số MSSV ${current.mssv}',
        rejectionTips: const <String>[
          'Tắt đèn flash và chụp dưới ánh sáng tự nhiên tránh bóng lóa.',
          'Đặt thẻ phẳng trong khung hình, rõ họ tên & MSSV.',
          'Có thể che nhẹ số CCCD (nếu có) để bảo vệ riêng tư.',
        ],
      );
      return _idCardSubmission;
    }
    return current;
  }

  /// Builds a [AuthVerifiedStudent] snapshot from an approved ID card [submission].
  AuthVerifiedStudent buildVerifiedStudentFromIdCard(
    IdCardSubmission submission,
  ) {
    return _verifiedStudentFromSubmission(submission);
  }

  AuthVerifiedStudent _verifiedStudentFromSubmission(
    IdCardSubmission submission,
  ) {
    final uni = _universities.firstWhere(
      (u) => u.id == submission.universityId,
      orElse: () => _universities.first,
    );
    return AuthVerifiedStudent(
      studentId: 'sv-mock-${submission.mssv}',
      fullName: submission.fullName,
      cohort: 'K22',
      universityId: uni.id,
      universityName: uni.name,
      email: '${submission.mssv}@${uni.allowedEmailDomain}',
      mssv: submission.mssv,
    );
  }
}
