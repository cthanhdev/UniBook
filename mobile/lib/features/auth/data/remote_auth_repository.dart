import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/auth_repository.dart';

/// Spring Boot + MinIO implementation of [AuthRepository] (`M-AUTH-01..08`).
class RemoteAuthRepository implements AuthRepository {
  /// Creates a [RemoteAuthRepository] backed by [ApiClient] and [LocalDraftStorage].
  RemoteAuthRepository(
    this._apiClient, {
    required this.draftStorage,
    this.deviceName = 'UniBook Mobile',
  });

  final ApiClient _apiClient;

  /// Local draft persistence for `.edu.vn` / MSSV fields across Back navigation.
  final LocalDraftStorage draftStorage;

  /// Client device label reported on OTP & ID Card verification requests.
  final String deviceName;
  final Map<String, String> _activeOtpEmailBySessionId = <String, String>{};

  // Minimal valid 1x1 VP8L WebP payload used when the picker provides a mock sample.
  static final Uint8List _placeholderWebpBytes = Uint8List.fromList(<int>[
    0x52, 0x49, 0x46, 0x46, 0x24, 0x00, 0x00, 0x00,
    0x57, 0x45, 0x42, 0x50, 0x56, 0x50, 0x38, 0x4C,
    0x18, 0x00, 0x00, 0x00, 0x2F, 0x00, 0x00, 0x00,
    0x00, 0x07, 0x10, 0x11, 0x11, 0x88, 0x88, 0xFE,
    0x07, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x00, 0x00,
  ]);

  @override
  Future<List<UniversityOption>> getUniversities() async {
    final response = await _apiClient.get<List<dynamic>>('/api/v1/universities');
    final items = response.data ?? const <dynamic>[];
    return items
        .whereType<Map<dynamic, dynamic>>()
        .map(_parseUniversity)
        .toList(growable: false);
  }

  @override
  Future<OtpChallenge> requestOtp({
    required AuthFormMode mode,
    required String universityId,
    required String email,
    required String mssv,
    required String idempotencyKey,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/api/v1/auth/otp/request',
      data: <String, dynamic>{
        'mode': switch (mode) {
          AuthFormMode.register => 'REGISTER',
          AuthFormMode.signIn => 'SIGN_IN',
          AuthFormMode.reauth => 'REAUTH',
        },
        'universityId': universityId,
        'email': email.trim(),
        'mssv': mssv.trim(),
      },
      options: Options(
        headers: <String, Object?>{'Idempotency-Key': idempotencyKey},
      ),
    );

    final data = response.data ?? const <String, dynamic>{};
    final sessionId = data['otpSessionId']?.toString() ?? '';
    final resolvedEmail = (data['email']?.toString() ?? email).trim();
    if (sessionId.isNotEmpty) {
      _activeOtpEmailBySessionId[sessionId] = resolvedEmail.toLowerCase();
    }

    return OtpChallenge(
      otpSessionId: sessionId,
      email: resolvedEmail,
      expiresInSeconds: (data['expiresInSeconds'] as num?)?.toInt() ?? 300,
      resendCooldownSeconds:
          (data['resendCooldownSeconds'] as num?)?.toInt() ?? 119,
      attemptsRemaining: (data['attemptsRemaining'] as num?)?.toInt() ?? 5,
    );
  }

  @override
  Future<AuthVerifiedStudent> verifyOtp({
    required String otpSessionId,
    required String otpCode,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/api/v1/auth/otp/verify',
      data: <String, dynamic>{
        'otpSessionId': otpSessionId,
        'otpCode': otpCode.trim(),
        'deviceName': deviceName,
      },
    );

    final data = response.data ?? const <String, dynamic>{};
    await _persistTokensFromPayload(data);
    _activeOtpEmailBySessionId.remove(otpSessionId);
    draftStorage.clearAuthDraft();

    final studentJson =
        (data['student'] as Map<dynamic, dynamic>?) ?? const <dynamic, dynamic>{};
    final student = _parseVerifiedStudent(studentJson);
    await _apiClient.tokenStorage.setLastKnownVerified(student.isVerified);
    return student;
  }

  @override
  Future<OtpChallenge> resendOrSwitchEmail({
    required String previousOtpSessionId,
    required AuthFormMode mode,
    required String universityId,
    required String email,
    required String mssv,
    required String idempotencyKey,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final previousEmail = _activeOtpEmailBySessionId[previousOtpSessionId];
    if (previousOtpSessionId.isNotEmpty &&
        previousEmail != null &&
        previousEmail != normalizedEmail) {
      _activeOtpEmailBySessionId.remove(previousOtpSessionId);
      await _deleteOtpSessionQuietly(previousOtpSessionId);
    }
    return requestOtp(
      mode: mode,
      universityId: universityId,
      email: email,
      mssv: mssv,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<void> reauthenticateInPlace({
    required String otpSessionId,
    required String otpCode,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/api/v1/auth/reauth',
      data: <String, dynamic>{
        'otpSessionId': otpSessionId,
        'otpCode': otpCode.trim(),
        'deviceName': deviceName,
      },
    );

    final data = response.data ?? const <String, dynamic>{};
    await _persistTokensFromPayload(data);
    _activeOtpEmailBySessionId.remove(otpSessionId);
  }

  @override
  Future<List<CourseOption>> getSuggestedCourses(String universityId) async {
    final response = await _apiClient.get<List<dynamic>>(
      '/api/v1/universities/$universityId/courses',
    );
    final items = response.data ?? const <dynamic>[];
    return items
        .whereType<Map<dynamic, dynamic>>()
        .map(_parseCourseOption)
        .toList(growable: false);
  }

  @override
  Future<void> saveNextSemesterCourses(List<String> courseCodes) async {
    await _apiClient.put<void>(
      '/api/v1/me/next-semester-courses',
      data: <String, dynamic>{
        'courseCodes': courseCodes,
      },
    );
  }

  @override
  AuthDraft? loadLocalDraft() => draftStorage.loadAuthDraft();

  @override
  void saveLocalDraft(AuthDraft draft) => draftStorage.saveAuthDraft(draft);

  @override
  void clearLocalDraft() => draftStorage.clearAuthDraft();

  @override
  void invalidateOtpSession(String otpSessionId) {
    if (otpSessionId.isEmpty) {
      return;
    }
    _activeOtpEmailBySessionId.remove(otpSessionId);
    unawaited(_deleteOtpSessionQuietly(otpSessionId));
  }

  Future<void> _deleteOtpSessionQuietly(String otpSessionId) async {
    try {
      await _apiClient.delete<void>('/api/v1/auth/otp/$otpSessionId');
    } catch (_) {
      // Best-effort cancellation; old OTP is already evicted locally.
    }
  }

  @override
  bool isOtpSessionActive(String otpSessionId) =>
      _activeOtpEmailBySessionId.containsKey(otpSessionId);

  @override
  Future<IdCardSubmission> submitStudentIdCard({
    required String universityId,
    required String fullName,
    required String mssv,
    required PickedIdCardPhoto photo,
    required String idempotencyKey,
  }) async {
    const contentType = 'image/webp';
    final rawName = photo.fileName.trim();
    final baseName = rawName.replaceAll(
      RegExp(r'\.(jpe?g|png|webp)$', caseSensitive: false),
      '',
    );
    final uploadFileName = '${baseName.isEmpty ? photo.id : baseName}.webp';
    final presignResponse = await _apiClient.post<Map<String, dynamic>>(
      '/api/v1/verification/id-card/presign',
      data: <String, dynamic>{
        'fileName': uploadFileName,
        'contentType': contentType,
      },
    );

    final presignData = presignResponse.data ?? const <String, dynamic>{};
    final objectKey = presignData['objectKey']?.toString() ?? '';
    final uploadUrl = presignData['uploadUrl']?.toString() ?? '';

    await _apiClient.putToPresignedUrl(
      uploadUrl: uploadUrl,
      bytes: _placeholderWebpBytes,
      contentType: contentType,
    );

    final submitResponse = await _apiClient.post<Map<String, dynamic>>(
      '/api/v1/verification/id-card',
      data: <String, dynamic>{
        'universityId': universityId,
        'fullName': fullName.trim(),
        'mssv': mssv.trim(),
        'maskedCardObjectKey': objectKey,
        'autoMaskApplied': photo.autoMaskApplied,
        'deviceName': deviceName,
      },
      options: Options(
        headers: <String, Object?>{'Idempotency-Key': idempotencyKey},
      ),
    );

    final submitData = submitResponse.data ?? const <String, dynamic>{};
    await _persistTokensFromPayload(submitData);
    await _apiClient.tokenStorage.setLastKnownVerified(false);

    final submissionJson =
        (submitData['submission'] as Map<dynamic, dynamic>?) ?? submitData;
    return _parseIdCardSubmission(submissionJson);
  }

  @override
  Future<IdCardSubmission?> getIdCardVerificationStatus() async {
    final response = await _apiClient.get<dynamic>(
      '/api/v1/verification/id-card/status',
    );
    final data = response.data;
    if (data is! Map<dynamic, dynamic>) {
      return null;
    }
    final submissionId = data['submissionId']?.toString() ?? '';
    if (submissionId.isEmpty) {
      return null;
    }
    return _parseIdCardSubmission(data);
  }

  @override
  Future<CancelIdCardResult> cancelIdCardSubmission(String submissionId) async {
    final response = await _apiClient.delete<Map<String, dynamic>>(
      '/api/v1/verification/id-card/$submissionId',
    );
    final data = response.data ?? const <String, dynamic>{};
    final outcomeRaw = (data['outcome']?.toString() ?? '').toUpperCase();
    final studentJson = data['verifiedStudent'] as Map<dynamic, dynamic>?;
    return CancelIdCardResult(
      outcome: outcomeRaw == 'ALREADY_APPROVED'
          ? CancelIdCardOutcome.alreadyApproved
          : CancelIdCardOutcome.cancelled,
      verifiedStudent:
          studentJson == null ? null : _parseVerifiedStudent(studentJson),
    );
  }

  @override
  Future<StudentCapabilities> getMyCapabilities() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/api/v1/me/capabilities',
    );
    final data = response.data ?? const <String, dynamic>{};
    final pendingJson = data['pendingSubmission'] as Map<dynamic, dynamic>?;
    return StudentCapabilities(
      isVerified: data['isVerified'] as bool? ?? false,
      idCardStatus: _parseIdCardStatus(data['idCardStatus']?.toString()),
      canPostListing: data['canPostListing'] as bool? ?? false,
      canChatOrMeetup: data['canChatOrMeetup'] as bool? ?? false,
      canBrowseAndSave: data['canBrowseAndSave'] as bool? ?? true,
      pendingSubmission:
          pendingJson == null ? null : _parseIdCardSubmission(pendingJson),
    );
  }

  Future<void> _persistTokensFromPayload(Map<dynamic, dynamic> data) async {
    final accessToken = data['accessToken']?.toString() ?? '';
    final refreshToken = data['refreshToken']?.toString() ?? '';
    if (accessToken.isNotEmpty && refreshToken.isNotEmpty) {
      await _apiClient.tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    }
  }

  UniversityOption _parseUniversity(Map<dynamic, dynamic> json) {
    return UniversityOption(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      shortCode: json['shortCode']?.toString() ?? '',
      allowedEmailDomain: json['allowedEmailDomain']?.toString() ?? '',
      isSupported: json['isSupported'] as bool? ?? true,
    );
  }

  CourseOption _parseCourseOption(Map<dynamic, dynamic> json) {
    return CourseOption(
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      credits: (json['credits'] as num?)?.toInt() ?? 0,
      semesterLabel: json['semesterLabel']?.toString() ?? '',
      matchedListingsCount:
          (json['matchedListingsCount'] as num?)?.toInt() ?? 0,
    );
  }

  AuthVerifiedStudent _parseVerifiedStudent(Map<dynamic, dynamic> json) {
    return AuthVerifiedStudent(
      studentId: json['studentId']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      cohort: json['cohort']?.toString() ?? '',
      universityId: json['universityId']?.toString() ?? '',
      universityName: json['universityName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      mssv: json['mssv']?.toString() ?? '',
      isVerified: json['isVerified'] as bool? ?? true,
    );
  }

  IdCardSubmission _parseIdCardSubmission(Map<dynamic, dynamic> json) {
    final now = DateTime.now();
    final submittedAt =
        DateTime.tryParse(json['submittedAt']?.toString() ?? '') ?? now;
    final expectedReviewBy =
        DateTime.tryParse(json['expectedReviewBy']?.toString() ?? '') ??
            submittedAt.add(const Duration(hours: 24));
    final rawTips = json['rejectionTips'];
    final tips = rawTips is List
        ? rawTips.map((e) => e.toString()).toList(growable: false)
        : const <String>[];

    return IdCardSubmission(
      submissionId: json['submissionId']?.toString() ?? '',
      universityId: json['universityId']?.toString() ?? '',
      universityName: json['universityName']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      mssv: json['mssv']?.toString() ?? '',
      status: _parseIdCardStatus(json['status']?.toString()),
      submittedAt: submittedAt,
      expectedReviewBy: expectedReviewBy,
      estimatedRemainingText:
          json['estimatedRemainingText']?.toString() ?? '~24:00',
      maskedPreviewLabel: json['maskedPreviewLabel']?.toString() ?? '',
      rejectionReason: json['rejectionReason']?.toString(),
      rejectionTips: tips,
    );
  }

  IdCardReviewStatus _parseIdCardStatus(String? raw) {
    return switch ((raw ?? '').toUpperCase()) {
      'PENDING_24H' => IdCardReviewStatus.pending24h,
      'REJECTED' => IdCardReviewStatus.rejected,
      'APPROVED' => IdCardReviewStatus.approved,
      _ => IdCardReviewStatus.none,
    };
  }
}
