import '../../../core/network/mock_environment.dart';
import '../../../core/network/mock_exceptions.dart';
import '../domain/safety_repository.dart';

/// Mock evidence picker (`ADR-0001`) generating deterministic sample images.
class MockSafetyEvidencePickerAdapter implements SafetyEvidencePickerAdapter {
  int _seq = 1;

  @override
  Future<SafetyEvidencePhoto?> pickEvidencePhoto() async {
    final idx = _seq++;
    return SafetyEvidencePhoto(
      id: 'sev-$idx',
      label: idx == 1 ? 'Ảnh trang sai độ mới' : 'Bằng chứng #$idx',
      sizeKb: 310 + idx * 12,
    );
  }
}

/// Deterministic mock implementation of [SafetyRepository] for Cluster 10.
///
/// MOCK-API [M-CHAT-04], [M-SAFE-01..04]:
/// Thay bằng Spring Boot + MinIO safety implementation tại `safetyRepositoryProvider`.
class MockSafetyRepository implements SafetyRepository {
  /// Creates a [MockSafetyRepository].
  MockSafetyRepository({required this.readEnv});

  final MockEnvironmentConfig Function() readEnv;

  int _seq = 100;
  final Set<String> _undoneReportIds = <String>{};
  final List<BlockedAccountEntry> _blocked = <BlockedAccountEntry>[
    const BlockedAccountEntry(
      userId: 'usr-scam-902',
      displayName: 'Nguyễn Văn X • K23',
      initials: 'NX',
      blockedAtLabel: 'Hôm nay 14:05',
      reasonSummary: 'Chặn do đòi cọc STK Techcombank',
    ),
    const BlockedAccountEntry(
      userId: 'usr-noshow-411',
      displayName: 'Trần Minh V • K22',
      initials: 'TV',
      blockedAtLabel: '12/03/2026',
      reasonSummary: 'Bom hẹn CS1 nhiều lần',
    ),
  ];

  /// MOCK-API [M-CHAT-04]: Server/client Anti-Scam Guardrail (`06-03`).
  @override
  Future<AntiScamInspectionResult> evaluateAntiScamGuardrail(
    String messageText,
  ) async {
    return ClientAntiScamGuardrail.inspect(messageText);
  }

  /// MOCK-API [M-SAFE-04]: POST /api/v1/media/safety-evidence/presign (<=3 ảnh, timeout 15s RB-07).
  @override
  Future<List<SafetyEvidencePhoto>> uploadSafetyEvidenceImages(
    List<SafetyEvidencePhoto> localPhotos,
  ) {
    return runMockCall(
      readEnv(),
      () async {
        final env = readEnv();
        if (env.simulateUploadTimeout15s) {
          throw const Timeout15sException(
            'Quá thời gian 15 giây tải ảnh bằng chứng. Bản nháp phản ánh đã được giữ nguyên.',
          );
        }
        return localPhotos
            .take(3)
            .map(
              (p) => SafetyEvidencePhoto(
                id: p.id,
                label: p.label,
                sizeKb: p.sizeKb,
                uploadedObjectKey: 'safety-evidence/${p.id}.webp',
              ),
            )
            .toList(growable: false);
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-SAFE-01]: POST /api/v1/reports/listings (`06-12`, SLA `2h`, Undo `10s`).
  @override
  Future<ReportSubmissionResult> reportInaccurateListing({
    required String listingId,
    required ListingReportReason reason,
    required String description,
    required List<SafetyEvidencePhoto> evidencePhotos,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        if (evidencePhotos.isNotEmpty) {
          await uploadSafetyEvidenceImages(evidencePhotos);
        }
        return ReportSubmissionResult(
          reportId: 'REP-LIST-${_seq++}',
          slaHours: 2,
          blockedUser: false,
          canUndo10s: true,
        );
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-SAFE-01]: DELETE /api/v1/reports/{reportId} (`10s` Undo `06-12`).
  @override
  Future<void> undoListingReport(String reportId) async {
    _undoneReportIds.add(reportId);
  }

  /// MOCK-API [M-SAFE-02]: POST /api/v1/safety/report-and-block (`07-04` -> `07-05`).
  @override
  Future<ReportSubmissionResult> reportAndBlockScammer({
    required String targetUserId,
    required String targetUserName,
    required String threadId,
    required List<String> flaggedMessageIds,
    required UserScamReportReason reason,
    required String note,
    required bool blockImmediately,
    required List<SafetyEvidencePhoto> evidencePhotos,
  }) {
    return runMockCall(
      readEnv(),
      () async {
        if (evidencePhotos.isNotEmpty) {
          await uploadSafetyEvidenceImages(evidencePhotos);
        }
        if (blockImmediately &&
            !_blocked.any((b) => b.userId == targetUserId)) {
          final cleanName = targetUserName.trim().isEmpty
              ? 'Tài khoản vi phạm'
              : targetUserName.trim();
          final parts = cleanName.split(' ');
          final initials = parts.length >= 2
              ? '${parts[parts.length - 2][0]}${parts.last[0]}'.toUpperCase()
              : cleanName.substring(0, cleanName.length >= 2 ? 2 : 1).toUpperCase();
          _blocked.insert(
            0,
            BlockedAccountEntry(
              userId: targetUserId,
              displayName: cleanName,
              initials: initials,
              blockedAtLabel: 'Vừa xong',
              reasonSummary: reason.label,
            ),
          );
        }
        return ReportSubmissionResult(
          reportId: 'UB-${_seq++}',
          slaHours: 2,
          blockedUser: blockImmediately,
          canUndo10s: false,
          targetUserName: targetUserName,
        );
      },
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-SAFE-03]: GET /api/v1/safety/blocked-users (`08-03`).
  @override
  Future<List<BlockedAccountEntry>> fetchBlockedAccounts() {
    return runMockCall(
      readEnv(),
      () async => List<BlockedAccountEntry>.unmodifiable(_blocked),
      requiresAuth: false,
    );
  }

  /// MOCK-API [M-SAFE-03]: DELETE /api/v1/safety/blocked-users/{userId} (`08-03`).
  @override
  Future<List<BlockedAccountEntry>> unblockAccount(String userId) {
    return runMockCall(
      readEnv(),
      () async {
        _blocked.removeWhere((b) => b.userId == userId);
        return List<BlockedAccountEntry>.unmodifiable(_blocked);
      },
      requiresAuth: false,
    );
  }
}
