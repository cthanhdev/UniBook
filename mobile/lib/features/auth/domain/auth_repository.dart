/// Flow mode shared by `02-02` (new verification), `02-08` (returning sign-in),
/// and `02-12` (in-place 401 re-authentication).
enum AuthFormMode {
  /// New student identity verification via `.edu.vn` + MSSV (`02-02`).
  register,

  /// Returning student sign-in via `.edu.vn` + MSSV (`02-08`).
  signIn,

  /// In-place `401` session re-authentication (`02-12`).
  reauth,
}

/// University entry supported by UniBook Campus Exchange (`M-AUTH-01`).
class UniversityOption {
  /// Creates a [UniversityOption].
  const UniversityOption({
    required this.id,
    required this.name,
    required this.shortCode,
    required this.allowedEmailDomain,
    this.isSupported = true,
  });

  /// Stable university identifier (e.g. `'hcmut'`).
  final String id;

  /// Display name (e.g. `'ĐH Bách Khoa - ĐHQG TP.HCM'`).
  final String name;

  /// Short tag (e.g. `'HCMUT'`).
  final String shortCode;

  /// Required student email domain (e.g. `'hcmut.edu.vn'`).
  final String allowedEmailDomain;

  /// Whether campus exchange is open at this university.
  final bool isSupported;
}

/// Autosaved local draft for `02-02` / `02-07` / `02-08` (`FLOW-06`, `RB-07`).
class AuthDraft {
  /// Creates an [AuthDraft].
  const AuthDraft({
    required this.mode,
    required this.universityId,
    required this.email,
    required this.mssv,
    required this.savedAt,
  });

  /// Form mode when the draft was saved.
  final AuthFormMode mode;

  /// Selected [UniversityOption.id].
  final String universityId;

  /// Entered student email.
  final String email;

  /// Entered student ID number (`MSSV`).
  final String mssv;

  /// Timestamp used to render `"Đã lưu lúc HH:MM"` (`FLOW-06`).
  final DateTime savedAt;

  /// Returns a copy with updated fields.
  AuthDraft copyWith({
    AuthFormMode? mode,
    String? universityId,
    String? email,
    String? mssv,
    DateTime? savedAt,
  }) {
    return AuthDraft(
      mode: mode ?? this.mode,
      universityId: universityId ?? this.universityId,
      email: email ?? this.email,
      mssv: mssv ?? this.mssv,
      savedAt: savedAt ?? this.savedAt,
    );
  }
}

/// Active OTP verification session returned by `M-AUTH-02` / `M-AUTH-05`.
class OtpChallenge {
  /// Creates an [OtpChallenge].
  const OtpChallenge({
    required this.otpSessionId,
    required this.email,
    required this.expiresInSeconds,
    required this.resendCooldownSeconds,
    required this.attemptsRemaining,
  });

  /// Server/mock OTP session token.
  final String otpSessionId;

  /// Target student email address.
  final String email;

  /// Total OTP validity window (e.g. `300` seconds = `05:00`).
  final int expiresInSeconds;

  /// Cooldown before resend button unlocks (e.g. `119` seconds = `01:59`).
  final int resendCooldownSeconds;

  /// Remaining failed attempts before `15:00` lockout (`SEC-03`).
  final int attemptsRemaining;
}

/// Next-semester course entry shown on `02-04` (`Zero Cold Start`).
class CourseOption {
  /// Creates a [CourseOption].
  const CourseOption({
    required this.code,
    required this.name,
    required this.credits,
    required this.semesterLabel,
    required this.matchedListingsCount,
  });

  /// Official course code (e.g. `'CO2003'`).
  final String code;

  /// Course title (e.g. `'Cấu trúc dữ liệu & Giải thuật'`).
  final String name;

  /// Academic credits.
  final int credits;

  /// Target semester label (e.g. `'Kỳ 2 (2026–2027)'`).
  final String semesterLabel;

  /// Number of currently available textbooks matching this course.
  final int matchedListingsCount;
}

/// Verified student profile returned after OTP verification (`M-AUTH-03`).
class AuthVerifiedStudent {
  /// Creates an [AuthVerifiedStudent].
  const AuthVerifiedStudent({
    required this.studentId,
    required this.fullName,
    required this.cohort,
    required this.universityId,
    required this.universityName,
    required this.email,
    required this.mssv,
    this.isVerified = true,
  });

  /// Student account ID.
  final String studentId;

  /// Student display name.
  final String fullName;

  /// Student cohort label (e.g. `'K22'`).
  final String cohort;

  /// University ID.
  final String universityId;

  /// University display name.
  final String universityName;

  /// Verified `.edu.vn` email.
  final String email;

  /// Verified student ID (`MSSV`).
  final String mssv;

  /// Verified Student badge status (`true`).
  final bool isVerified;
}

/// Review status for backup Student ID Card verification (`02-06`, `02-10`, `02-11`).
enum IdCardReviewStatus {
  /// No backup ID card submission on file.
  none,

  /// Submitted and waiting for manual moderator review within SLA `24h` (`02-10`).
  pending24h,

  /// Rejected due to flash glare or unreadable MSSV (`02-11`).
  rejected,

  /// Approved by moderator (`02-04`).
  approved,
}

/// Captured/picked front Student ID Card photo metadata (`02-06`, `SEC-01`).
class PickedIdCardPhoto {
  /// Creates a [PickedIdCardPhoto].
  const PickedIdCardPhoto({
    required this.id,
    required this.fileName,
    required this.sizeKb,
    required this.capturedAt,
    this.autoMaskApplied = true,
    this.isMockSample = true,
  });

  /// Stable local photo identifier.
  final String id;

  /// Original or compressed display filename.
  final String fileName;

  /// File size in kilobytes.
  final int sizeKb;

  /// Local capture/pick timestamp.
  final DateTime capturedAt;

  /// Whether sensitive CCCD/DOB regions are masked client-side (`SEC-01`).
  final bool autoMaskApplied;

  /// Whether this image came from the mock picker adapter.
  final bool isMockSample;

  /// Returns a copy with updated [autoMaskApplied].
  PickedIdCardPhoto copyWith({
    bool? autoMaskApplied,
  }) {
    return PickedIdCardPhoto(
      id: id,
      fileName: fileName,
      sizeKb: sizeKb,
      capturedAt: capturedAt,
      autoMaskApplied: autoMaskApplied ?? this.autoMaskApplied,
      isMockSample: isMockSample,
    );
  }
}

/// Backup Student ID Card KYC submission (`M-AUTH-06`, `02-10`, `02-11`).
class IdCardSubmission {
  /// Creates an [IdCardSubmission].
  const IdCardSubmission({
    required this.submissionId,
    required this.universityId,
    required this.universityName,
    required this.fullName,
    required this.mssv,
    required this.status,
    required this.submittedAt,
    required this.expectedReviewBy,
    required this.estimatedRemainingText,
    required this.maskedPreviewLabel,
    this.rejectionReason,
    this.rejectionTips = const <String>[],
  });

  /// Server/mock submission identifier.
  final String submissionId;

  /// Selected university ID.
  final String universityId;

  /// Selected university display name.
  final String universityName;

  /// Student full name matching card.
  final String fullName;

  /// Student ID (`MSSV`) matching card.
  final String mssv;

  /// Current verification status (`pending24h`, `rejected`, `approved`).
  final IdCardReviewStatus status;

  /// Submission timestamp (`tabularNums`).
  final DateTime submittedAt;

  /// SLA 24h target completion timestamp.
  final DateTime expectedReviewBy;

  /// Compact estimated remaining time displayed in `02-13` (e.g. `'~04:15'`).
  final String estimatedRemainingText;

  /// Privacy masking summary (`SEC-01`).
  final String maskedPreviewLabel;

  /// Moderator rejection summary (`02-11`).
  final String? rejectionReason;

  /// Actionable recapture checklist (`02-11`).
  final List<String> rejectionTips;
}

/// Outcome returned when cancelling a pending ID card submission (`M-AUTH-07`).
enum CancelIdCardOutcome {
  /// Pending review was cancelled and temporary image cleaned up (`RB-08`).
  cancelled,

  /// Moderator already approved the submission right before cancel (`409` race).
  alreadyApproved,
}

/// Result of cancelling an active pending ID card submission (`M-AUTH-07`).
class CancelIdCardResult {
  /// Creates a [CancelIdCardResult].
  const CancelIdCardResult({
    required this.outcome,
    this.verifiedStudent,
  });

  /// Outcome state.
  final CancelIdCardOutcome outcome;

  /// Present when [outcome] is [CancelIdCardOutcome.alreadyApproved].
  final AuthVerifiedStudent? verifiedStudent;
}

/// Capability snapshot governing `403` action gate (`M-AUTH-08`, `02-13`).
class StudentCapabilities {
  /// Creates a [StudentCapabilities].
  const StudentCapabilities({
    required this.isVerified,
    required this.idCardStatus,
    this.canPostListing = false,
    this.canChatOrMeetup = false,
    this.canBrowseAndSave = true,
    this.pendingSubmission,
  });

  /// Whether student verification (`.edu.vn` or ID Card) is complete.
  final bool isVerified;

  /// Latest backup ID card review status.
  final IdCardReviewStatus idCardStatus;

  /// Permission to publish listings (`05-*`).
  final bool canPostListing;

  /// Permission to chat and arrange campus meetup/COD (`06-*`).
  final bool canChatOrMeetup;

  /// Non-blocking read-only + bookmark + draft capability (`ST-09`).
  final bool canBrowseAndSave;

  /// Active pending submission if currently under 24h review.
  final IdCardSubmission? pendingSubmission;
}

/// OS-agnostic adapter for capturing/picking the front of a Student ID Card
/// (`ADR-0001`). Swap for `image_picker` / camera plugin later without editing UI.
abstract interface class StudentIdCardPickerAdapter {
  /// Picks or captures the front Student ID Card image, or returns `null` if cancelled.
  Future<PickedIdCardPhoto?> pickOrCaptureFrontCard({
    required bool applyPrivacyMask,
  });
}

/// Interface for persisting local auth drafts across navigation/offline exits
/// (`FLOW-06`, `RB-07`). Ready to be backed by Drift/SharedPreferences later.
abstract interface class LocalDraftStorage {
  /// Loads the latest saved [AuthDraft], if any.
  AuthDraft? loadAuthDraft();

  /// Saves [draft] locally.
  void saveAuthDraft(AuthDraft draft);

  /// Clears the saved [AuthDraft] after successful verification.
  void clearAuthDraft();
}

/// Repository contract for Cluster 2 Student `.edu.vn` Verification, OTP,
/// Re-auth/Lockout (`02-12`), and Next-Semester Course selection (`02-04`).
abstract interface class AuthRepository {
  /// Loads supported universities and `.edu.vn` domains (`M-AUTH-01`).
  Future<List<UniversityOption>> getUniversities();

  /// Requests a 6-digit OTP to [email] (`M-AUTH-02`, idempotent).
  Future<OtpChallenge> requestOtp({
    required AuthFormMode mode,
    required String universityId,
    required String email,
    required String mssv,
    required String idempotencyKey,
  });

  /// Verifies 6-digit [otpCode] for [otpSessionId] (`M-AUTH-03`).
  Future<AuthVerifiedStudent> verifyOtp({
    required String otpSessionId,
    required String otpCode,
  });

  /// Requests a fresh OTP or switches email/MSSV, invalidating
  /// [previousOtpSessionId] (`M-AUTH-05`, `RB-08`).
  Future<OtpChallenge> resendOrSwitchEmail({
    required String previousOtpSessionId,
    required AuthFormMode mode,
    required String universityId,
    required String email,
    required String mssv,
    required String idempotencyKey,
  });

  /// In-place `401` session re-authentication preserving form drafts (`M-AUTH-04`).
  Future<void> reauthenticateInPlace({
    required String otpSessionId,
    required String otpCode,
  });

  /// Loads suggested next-semester courses for [universityId] (`02-04`).
  Future<List<CourseOption>> getSuggestedCourses(String universityId);

  /// Saves selected next-semester `Course Code`s (`M-AUTH-05` / `M-AUTH-08`).
  Future<void> saveNextSemesterCourses(List<String> courseCodes);

  /// Reads any autosaved local [AuthDraft] (`RB-07`).
  AuthDraft? loadLocalDraft();

  /// Saves [draft] locally (`FLOW-06`, `RB-07`).
  void saveLocalDraft(AuthDraft draft);

  /// Clears saved [AuthDraft].
  void clearLocalDraft();

  /// Invalidates an active OTP session when going back/switching email (`RB-08`).
  void invalidateOtpSession(String otpSessionId);

  /// Returns `true` if [otpSessionId] is still active (not invalidated).
  bool isOtpSessionActive(String otpSessionId);

  /// Uploads front Student ID Card photo with privacy mask (`M-AUTH-06`, `02-06`).
  Future<IdCardSubmission> submitStudentIdCard({
    required String universityId,
    required String fullName,
    required String mssv,
    required PickedIdCardPhoto photo,
    required String idempotencyKey,
  });

  /// Fetches current Student ID Card verification status (`M-AUTH-06`, `02-10`, `02-11`).
  Future<IdCardSubmission?> getIdCardVerificationStatus();

  /// Cancels pending Student ID Card review (`M-AUTH-07`, `FLOW-07`, `RB-08`).
  Future<CancelIdCardResult> cancelIdCardSubmission(String submissionId);

  /// Fetches current verification capabilities for `403` action gate (`M-AUTH-08`, `02-13`).
  Future<StudentCapabilities> getMyCapabilities();
}
