/// Typed exception hierarchy used across UniBook mock and production
/// repository implementations.
///
/// Maps directly to the Anti-Stuck & Rollback UX states defined in
/// `docs/design/UX.md` (Sec 2.1, 3.1, 6.1) and `docs/api/FE-MOCK-TO-BE-CONTRACT.md`.
sealed class AppApiException implements Exception {
  /// Creates an [AppApiException] with a user-facing [message], machine [code],
  /// and optional HTTP [statusCode].
  const AppApiException(
    this.message, {
    required this.code,
    this.statusCode,
  });

  /// Human-readable error message (ready for UI display or fallback copy).
  final String message;

  /// Stable application-level error code for logging and contract mapping.
  final String code;

  /// Optional HTTP status code associated with the failure (`null` when offline).
  final int? statusCode;

  @override
  String toString() {
    final statusSuffix = statusCode != null ? ', status=$statusCode' : '';
    return '$runtimeType($code$statusSuffix): $message';
  }
}

/// Thrown when the device is offline or mock offline mode is enabled (`ST-08`).
final class OfflineException extends AppApiException {
  /// Creates an [OfflineException].
  const OfflineException([
    super.message =
        'Không thể kết nối. Thông tin của bạn vẫn được giữ lại.',
  ]) : super(code: 'NETWORK_OFFLINE');
}

/// Thrown on HTTP `401` when the access session has expired (`FLOW-11`, `02-12`).
///
/// Callers must preserve active form drafts locally and open the in-place
/// re-authentication sheet instead of kicking the user out.
final class SessionExpired401Exception extends AppApiException {
  /// Creates a [SessionExpired401Exception].
  const SessionExpired401Exception([
    super.message =
        'Phiên đăng nhập đã hết hạn. Xác minh lại để tiếp tục, bản nháp của bạn đã được lưu tự động.',
  ]) : super(code: 'AUTH_401_EXPIRED', statusCode: 401);
}

/// Thrown on HTTP `403` when an unverified or pending-24h student attempts a
/// Verified-Student-only action (`ST-09`, `02-13`).
final class Unverified403Exception extends AppApiException {
  /// Creates an [Unverified403Exception].
  const Unverified403Exception([
    super.message =
        'Tài khoản chưa xác minh sinh viên. Hãy xác minh hoặc lưu bản nháp trước.',
  ]) : super(code: 'AUTH_403_UNVERIFIED', statusCode: 403);
}

/// Thrown on HTTP `404` when a textbook listing or resource was removed (`ST-10`, `04-07`).
final class NotFound404Exception extends AppApiException {
  /// Creates a [NotFound404Exception].
  const NotFound404Exception([
    super.message = 'Nội dung không còn tồn tại hoặc đã bị gỡ.',
    this.resourceId,
  ]) : super(code: 'RESOURCE_404_NOT_FOUND', statusCode: 404);

  /// Optional identifier of the missing resource (e.g., listing ID or course code).
  final String? resourceId;
}

/// Thrown on HTTP `429` when OTP verification or an action is temporarily locked (`SEC-03`, `02-12`).
final class RateLimitLockedException extends AppApiException {
  /// Creates a [RateLimitLockedException] with the remaining [retryAfter] duration.
  const RateLimitLockedException({
    required this.retryAfter,
    String message =
        'Bạn đã thao tác vượt quá giới hạn. Vui lòng thử lại sau.',
  }) : super(message, code: 'RATE_LIMIT_LOCKED', statusCode: 429);

  /// Remaining cooldown before the user can retry the action.
  final Duration retryAfter;

  @override
  String toString() =>
      'RateLimitLockedException($code, status=$statusCode, retryAfter=${retryAfter.inSeconds}s): $message';
}

/// Thrown when an upload or network request exceeds the hard 15s deadline (`FLOW-03`, `05-06`).
final class Timeout15sException extends AppApiException {
  /// Creates a [Timeout15sException].
  const Timeout15sException([
    super.message =
        'Quá thời gian xử lý 15 giây. Bản nháp của bạn đã được bảo toàn.',
    this.timeout = const Duration(seconds: 15),
  ]) : super(code: 'TIMEOUT_15S', statusCode: 408);

  /// Elapsed timeout threshold (defaults to 15 seconds).
  final Duration timeout;
}

/// Thrown on HTTP `422` / `400` when server or mock validation fails on specific fields (`FORM-02..04`).
final class ValidationApiException extends AppApiException {
  /// Creates a [ValidationApiException] carrying per-field [fieldErrors].
  const ValidationApiException({
    required this.fieldErrors,
    String message = 'Thông tin nhập chưa hợp lệ. Vui lòng kiểm tra lại.',
  }) : super(message, code: 'VALIDATION_ERROR', statusCode: 422);

  /// Map of field key (e.g., `email`, `courseCode`) to inline validation message.
  final Map<String, String> fieldErrors;

  @override
  String toString() =>
      'ValidationApiException($code, status=$statusCode, fields=${fieldErrors.keys.join(",")}): $message';
}

/// Thrown on HTTP `409` when an action conflicts with active state (e.g.,
/// deleting a listing with an active Meetup/COD deal per `RB-05`, swap conflict,
/// or duplicate review).
final class Conflict409Exception extends AppApiException {
  /// Creates a [Conflict409Exception].
  const Conflict409Exception([
    super.message =
        'Thao tác xung đột với giao dịch đang hoạt động. Vui lòng xử lý lịch hẹn trước.',
  ]) : super(code: 'CONFLICT_409', statusCode: 409);
}

/// Thrown on HTTP `403` when the student lacks ownership or permission
/// (distinct from [Unverified403Exception] `AUTH_403_UNVERIFIED`).
final class Forbidden403Exception extends AppApiException {
  /// Creates a [Forbidden403Exception].
  const Forbidden403Exception([
    super.message = 'Bạn không có quyền thực hiện thao tác này.',
  ]) : super(code: 'FORBIDDEN_403', statusCode: 403);
}

/// Thrown on HTTP `5xx` (or unexpected `405`/`415` server/protocol errors).
final class ServerApiException extends AppApiException {
  /// Creates a [ServerApiException].
  const ServerApiException([
    super.message = 'Hệ thống đang bận. Vui lòng thử lại sau.',
    int? statusCode,
  ]) : super(code: 'INTERNAL_ERROR', statusCode: statusCode);
}
