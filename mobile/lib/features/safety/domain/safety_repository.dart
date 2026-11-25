/// Server/client Anti-Scam Guardrail evaluation result (`06-03`, `M-CHAT-04`).
class AntiScamInspectionResult {
  /// Creates an [AntiScamInspectionResult].
  const AntiScamInspectionResult({
    required this.flagged,
    this.severityLevel = 3,
    this.reasonCode,
    this.matchedPatternLabel,
    this.maskedPreview,
  });

  final bool flagged;
  final int severityLevel;
  final String? reasonCode;
  final String? matchedPatternLabel;
  final String? maskedPreview;
}

/// Pure Dart (<10ms) pre-check matching bank accounts, QR, or upfront deposit prompts (`06-03`).
class ClientAntiScamGuardrail {
  static final RegExp _bankAccountRegex = RegExp(r'\b\d{8,16}\b');
  static final RegExp _scamKeywordRegex = RegExp(
    r'(chuyển\s*khoản|cọc\s*trước|đặt\s*cọc|ck\s*trước|số\s*tài\s*khoản|\bstk\b|momo|zalopay|quét\s*qr|vietcombank|techcombank|mbbank|\bbidv\b)',
    caseSensitive: false,
  );

  /// Inspects [rawText] in <10ms and masks any upfront-transfer/QR pattern.
  static AntiScamInspectionResult inspect(String rawText) {
    final text = rawText.trim();
    if (text.isEmpty) {
      return const AntiScamInspectionResult(flagged: false);
    }
    final hasDigits = _bankAccountRegex.hasMatch(text);
    final hasKeyword = _scamKeywordRegex.hasMatch(text);
    if (hasDigits || hasKeyword) {
      return const AntiScamInspectionResult(
        flagged: true,
        severityLevel: 3,
        reasonCode: 'BANK_ACCOUNT_OR_QR_DEPOSIT',
        matchedPatternLabel: 'Yêu cầu chuyển khoản / cọc trước hoặc STK/QR',
        maskedPreview:
            '[Nội dung chứa yêu cầu chuyển khoản / STK / mã QR đòi cọc đã bị che để bảo vệ bạn]',
      );
    }
    return const AntiScamInspectionResult(flagged: false);
  }
}

/// Reasons for reporting an inaccurate textbook listing (`06-12`, `M-SAFE-01`).
enum ListingReportReason {
  wrongCondition(
    'Độ mới / trang highlight thực tế sai khác nhiều so với ảnh chụp',
  ),
  piratedPhotocopy(
    'Sách photo / in lậu nhưng gắn nhãn sách gốc NXB',
  ),
  missingFreebie(
    'Không có đồ tặng kèm như cam kết trong tin',
  ),
  extraFeeRequested(
    'Người bán yêu cầu thu thêm phí ngoài giá niêm yết',
  );

  const ListingReportReason(this.label);

  final String label;
}

/// Reasons for reporting & blocking a user (`07-04`, `M-SAFE-02`).
enum UserScamReportReason {
  depositOrQrTransfer(
    'Yêu cầu chuyển khoản / cọc trước qua ngân hàng, QR',
  ),
  fakeIdentityOrInfo(
    'Đăng thông tin sai sự thật / giả mạo sinh viên',
  ),
  repeatedNoShow(
    'Hẹn gặp tại trường nhưng bom hẹn nhiều lần',
  ),
  spamOrHarassment(
    'Spam hoặc hành vi phi học đường khác',
  );

  const UserScamReportReason(this.label);

  final String label;
}

/// Uploaded safety evidence image (`06-12`, `07-04`, `M-SAFE-04`).
class SafetyEvidencePhoto {
  /// Creates a [SafetyEvidencePhoto].
  const SafetyEvidencePhoto({
    required this.id,
    required this.label,
    required this.sizeKb,
    this.uploadedObjectKey,
  });

  final String id;
  final String label;
  final int sizeKb;
  final String? uploadedObjectKey;
}

/// Server confirmation after submitting a listing or user report (`06-12`, `07-04`, `07-05`).
class ReportSubmissionResult {
  /// Creates a [ReportSubmissionResult].
  const ReportSubmissionResult({
    required this.reportId,
    required this.slaHours,
    required this.blockedUser,
    required this.canUndo10s,
    this.targetUserName,
  });

  final String reportId;
  final int slaHours;
  final bool blockedUser;
  final bool canUndo10s;
  final String? targetUserName;
}

/// Blocked student entry rendered in `08-03` Safety Center (`M-SAFE-03`).
class BlockedAccountEntry {
  /// Creates a [BlockedAccountEntry].
  const BlockedAccountEntry({
    required this.userId,
    required this.displayName,
    required this.initials,
    required this.blockedAtLabel,
    required this.reasonSummary,
  });

  final String userId;
  final String displayName;
  final String initials;
  final String blockedAtLabel;
  final String reasonSummary;
}

/// OS Adapter seam for picking up to 3 safety evidence images (`ADR-0001`).
abstract interface class SafetyEvidencePickerAdapter {
  /// Picks 1 evidence photo.
  Future<SafetyEvidencePhoto?> pickEvidencePhoto();
}

/// Clean repository contract covering `M-CHAT-04` and `M-SAFE-01..04`.
abstract interface class SafetyRepository {
  /// Evaluates message text via Anti-Scam Guardrail (`06-03`, `M-CHAT-04`).
  Future<AntiScamInspectionResult> evaluateAntiScamGuardrail(String messageText);

  /// Uploads up to 3 private moderation evidence photos (`M-SAFE-04`).
  Future<List<SafetyEvidencePhoto>> uploadSafetyEvidenceImages(
    List<SafetyEvidencePhoto> localPhotos,
  );

  /// Submits an inaccurate textbook report (`06-12`, `M-SAFE-01`).
  Future<ReportSubmissionResult> reportInaccurateListing({
    required String listingId,
    required ListingReportReason reason,
    required String description,
    required List<SafetyEvidencePhoto> evidencePhotos,
  });

  /// Cancels a listing report within the 10s Undo window (`06-12`, `M-SAFE-01`).
  Future<void> undoListingReport(String reportId);

  /// Submits a scammer report & immediately blocks 2-way communication (`07-04` -> `07-05`, `M-SAFE-02`).
  Future<ReportSubmissionResult> reportAndBlockScammer({
    required String targetUserId,
    required String targetUserName,
    required String threadId,
    required List<String> flaggedMessageIds,
    required UserScamReportReason reason,
    required String note,
    required bool blockImmediately,
    required List<SafetyEvidencePhoto> evidencePhotos,
  });

  /// Loads blocked accounts list (`08-03`, `M-SAFE-03`).
  Future<List<BlockedAccountEntry>> fetchBlockedAccounts();

  /// Unblocks a user (`08-03` Tier 2, `M-SAFE-03`).
  Future<List<BlockedAccountEntry>> unblockAccount(String userId);
}
