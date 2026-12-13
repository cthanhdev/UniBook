import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_config.dart';
import 'mock_exceptions.dart';
import 'token_storage.dart';

/// Riverpod provider for persistent token storage.
final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return SecureTokenStorage();
});

/// Riverpod provider for the shared HTTP client.
final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(tokenStorage: ref.watch(tokenStorageProvider));
});

/// Shared [Dio] HTTP client with JWT Bearer attachment, single-flight `401`
/// token refresh, domain exception mapping, and unsigned MinIO presigned PUTs.
class ApiClient {
  ApiClient({
    required this.tokenStorage,
    String baseUrl = ApiConfig.baseUrl,
    Duration timeout = ApiConfig.requestTimeout,
    Dio? dio,
    Dio? refreshDio,
    Dio? uploadDio,
  })  : _requestTimeout = timeout,
        _dio = dio ?? _createDefaultDio(baseUrl: baseUrl, timeout: timeout),
        _refreshDio = refreshDio ??
            _createDefaultDio(baseUrl: baseUrl, timeout: timeout),
        _uploadDio = uploadDio ?? _createUploadDio(timeout: timeout) {
    _dio.interceptors.add(_buildAuthAndErrorInterceptor());
  }

  static const String _retried401ExtraKey = '__retried401';

  /// Persistent storage for JWT tokens and local guest mode.
  final TokenStorage tokenStorage;
  final Duration _requestTimeout;
  final Dio _dio;
  final Dio _refreshDio;
  final Dio _uploadDio;

  Future<bool>? _inFlightRefresh;

  /// Exposes the underlying [Dio] instance for tests or advanced integrations.
  Dio get dio => _dio;

  static Dio _createDefaultDio({
    required String baseUrl,
    required Duration timeout,
  }) {
    return Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: timeout,
        sendTimeout: timeout,
        receiveTimeout: timeout,
        headers: const <String, Object?>{
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );
  }

  static Dio _createUploadDio({required Duration timeout}) {
    return Dio(
      BaseOptions(
        connectTimeout: timeout,
        sendTimeout: timeout,
        receiveTimeout: timeout,
      ),
    );
  }

  InterceptorsWrapper _buildAuthAndErrorInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) async {
        if (!_isPublicAuthPath(options.path) &&
            !options.headers.containsKey('Authorization')) {
          final accessToken = await tokenStorage.readAccessToken();
          if (accessToken != null && accessToken.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $accessToken';
          }
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final statusCode = error.response?.statusCode;
        final alreadyRetried =
            error.requestOptions.extra[_retried401ExtraKey] == true;

        if (statusCode == 401 &&
            !alreadyRetried &&
            !_isPublicAuthPath(error.requestOptions.path)) {
          bool refreshed = false;
          try {
            refreshed = await _refreshTokensSingleFlight();
          } on AppApiException catch (refreshErr) {
            handler.reject(
              DioException(
                requestOptions: error.requestOptions,
                response: error.response,
                type: error.type,
                error: refreshErr,
              ),
            );
            return;
          }
          if (refreshed) {
            final newAccessToken = await tokenStorage.readAccessToken();
            final retryHeaders =
                Map<String, dynamic>.from(error.requestOptions.headers);
            if (newAccessToken != null && newAccessToken.isNotEmpty) {
              retryHeaders['Authorization'] = 'Bearer $newAccessToken';
            }
            final retryExtra =
                Map<String, dynamic>.from(error.requestOptions.extra)
                  ..[_retried401ExtraKey] = true;

            final retryOptions = error.requestOptions.copyWith(
              headers: retryHeaders,
              extra: retryExtra,
            );
            try {
              final replayed = await _dio.fetch<dynamic>(retryOptions);
              handler.resolve(replayed);
              return;
            } on DioException catch (replayError) {
              handler.reject(_wrapWithMappedError(replayError));
              return;
            }
          }

          handler.reject(
            DioException(
              requestOptions: error.requestOptions,
              response: error.response,
              type: error.type,
              error: const SessionExpired401Exception(),
            ),
          );
          return;
        }

        handler.reject(_wrapWithMappedError(error));
      },
    );
  }

  bool _isPublicAuthPath(String path) {
    return path.startsWith('/api/v1/auth/otp/') ||
        path == '/api/v1/auth/refresh' ||
        path == '/api/v1/auth/reauth';
  }

  Future<bool> _refreshTokensSingleFlight() {
    final existing = _inFlightRefresh;
    if (existing != null) {
      return existing;
    }

    final future = _performRefresh().whenComplete(() {
      _inFlightRefresh = null;
    });
    _inFlightRefresh = future;
    return future;
  }

  Future<bool> _performRefresh() async {
    final refreshToken = await tokenStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.trim().isEmpty) {
      await tokenStorage.clearTokens();
      return false;
    }

    try {
      final response = await _refreshDio.post<dynamic>(
        '/api/v1/auth/refresh',
        data: <String, dynamic>{'refreshToken': refreshToken},
      );
      final data = response.data;
      if (data is! Map) {
        await tokenStorage.clearTokens();
        return false;
      }
      final access = data['accessToken']?.toString();
      final refresh = data['refreshToken']?.toString();
      if (access == null ||
          access.isEmpty ||
          refresh == null ||
          refresh.isEmpty) {
        await tokenStorage.clearTokens();
        return false;
      }

      await tokenStorage.saveTokens(
        accessToken: access,
        refreshToken: refresh,
      );
      return true;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        await tokenStorage.clearTokens();
        return false;
      }
      final mapped = mapDioException(e);
      if (mapped != null) {
        throw mapped;
      }
      throw ServerApiException(
        'Không thể làm mới phiên đăng nhập. Vui lòng thử lại.',
        status,
      );
    }
  }

  DioException _wrapWithMappedError(DioException error) {
    if (error.error is AppApiException) {
      return error;
    }
    final mapped = mapDioException(error);
    if (mapped == null) {
      return error;
    }
    return DioException(
      requestOptions: error.requestOptions,
      response: error.response,
      type: error.type,
      error: mapped,
      message: mapped.toString(),
    );
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) =>
      _send(
        () => _dio.get<T>(
          path,
          queryParameters: queryParameters,
          options: options,
        ),
      );

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) =>
      _send(
        () => _dio.post<T>(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
        ),
      );

  Future<Response<T>> put<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) =>
      _send(
        () => _dio.put<T>(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
        ),
      );

  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) =>
      _send(
        () => _dio.patch<T>(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
        ),
      );

  Future<Response<T>> delete<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) =>
      _send(
        () => _dio.delete<T>(
          path,
          data: data,
          queryParameters: queryParameters,
          options: options,
        ),
      );

  /// Uploads raw binary bytes directly to a MinIO presigned PUT URL without
  /// attaching UniBook `Authorization` headers, enforcing the 15s timeout and
  /// supporting optional cancellation & byte-level send progress.
  Future<void> putToPresignedUrl({
    required String uploadUrl,
    required Uint8List bytes,
    required String contentType,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
  }) async {
    try {
      await _uploadDio.put<void>(
        uploadUrl,
        data: Stream<Uint8List>.fromIterable(<Uint8List>[bytes]),
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        options: Options(
          headers: <String, Object?>{
            Headers.contentTypeHeader: contentType,
            Headers.contentLengthHeader: bytes.length,
          },
          sendTimeout: _requestTimeout,
          receiveTimeout: _requestTimeout,
        ),
      );
    } on DioException catch (error) {
      throw unwrapDioException(error);
    }
  }

  Future<Response<T>> _send<T>(Future<Response<T>> Function() call) async {
    try {
      return await call();
    } on DioException catch (error) {
      throw unwrapDioException(error);
    }
  }

  /// Extracts a domain [AppApiException] when mapped, falling back to `error`.
  Exception unwrapDioException(DioException error) {
    final inner = error.error;
    if (inner is AppApiException) {
      return inner;
    }
    return mapDioException(error) ?? error;
  }

  /// Maps transport or HTTP status errors into UniBook's sealed
  /// [AppApiException] hierarchy.
  AppApiException? mapDioException(DioException error) {
    if (error.error is AppApiException) {
      return error.error! as AppApiException;
    }

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return Timeout15sException(
          'Quá thời gian kết nối (${_requestTimeout.inSeconds}s).',
          _requestTimeout,
        );
      case DioExceptionType.connectionError:
        return const OfflineException();
      case DioExceptionType.unknown:
        if (error.error is SocketException) {
          return const OfflineException();
        }
        break;
      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
      case DioExceptionType.badResponse:
        break;
    }

    final response = error.response;
    if (response == null) {
      return null;
    }

    final statusCode = response.statusCode;
    final body = response.data is Map ? response.data as Map : const {};
    final message = _extractMessage(body);

    return switch (statusCode) {
      400 || 422 => ValidationApiException(
          fieldErrors: _extractFieldErrors(body),
          message: message ?? 'Dữ liệu đầu vào không hợp lệ.',
        ),
      401 => SessionExpired401Exception(
          message ?? 'Phiên đăng nhập đã hết hạn. Vui lòng xác thực lại.',
        ),
      403 => _map403Exception(body, message),
      404 => NotFound404Exception(
          message ?? 'Nội dung không còn tồn tại hoặc đã bị gỡ.',
          body['resourceId']?.toString(),
        ),
      408 || 504 => Timeout15sException(
          message ?? 'Hết thời gian xử lý yêu cầu.',
          _requestTimeout,
        ),
      409 => Conflict409Exception(
          message ?? 'Dữ liệu đã thay đổi ở phiên khác. Vui lòng tải lại.',
        ),
      429 => RateLimitLockedException(
          retryAfter: _extractRetryAfter(body, response.headers),
          message:
              message ?? 'Bạn thao tác quá nhanh. Vui lòng thử lại sau ít phút.',
        ),
      405 || 415 => ServerApiException(
          message ?? 'Yêu cầu chưa được máy chủ hỗ trợ.',
          statusCode,
        ),
      _ when statusCode != null && statusCode >= 500 => ServerApiException(
          message ?? 'Hệ thống đang bận. Vui lòng thử lại sau.',
          statusCode,
        ),
      _ => null,
    };
  }

  AppApiException _map403Exception(
    Map<dynamic, dynamic> body,
    String? message,
  ) {
    final rawCode = body['code']?.toString().trim().toUpperCase();
    final lowerMsg = (message ?? '').toLowerCase();
    final isOwnershipOrPermissionMessage =
        lowerMsg.contains('không có quyền') ||
        lowerMsg.contains('permission') ||
        lowerMsg.contains('forbidden');
    if (rawCode == 'FORBIDDEN_403' ||
        rawCode == 'ACCESS_DENIED' ||
        (rawCode != null &&
            rawCode.isNotEmpty &&
            rawCode != 'AUTH_403_UNVERIFIED') ||
        isOwnershipOrPermissionMessage) {
      return Forbidden403Exception(
        message ?? 'Bạn không có quyền thực hiện thao tác này.',
      );
    }
    return Unverified403Exception(
      message ??
          'Tài khoản cần được xác thực sinh viên để dùng tính năng này.',
    );
  }

  String? _extractMessage(Map<dynamic, dynamic> body) {
    final msg = body['message']?.toString().trim();
    if (msg != null && msg.isNotEmpty) {
      return msg;
    }
    final err = body['error']?.toString().trim();
    if (err != null && err.isNotEmpty) {
      return err;
    }
    return null;
  }

  Map<String, String> _extractFieldErrors(Map<dynamic, dynamic> body) {
    final raw = body['fieldErrors'] ?? body['errors'];
    if (raw is! Map) {
      return const <String, String>{};
    }
    return <String, String>{
      for (final entry in raw.entries)
        entry.key.toString(): entry.value.toString(),
    };
  }

  Duration _extractRetryAfter(Map<dynamic, dynamic> body, Headers headers) {
    final bodySeconds = body['retryAfterSeconds'] ?? body['retryAfter'];
    if (bodySeconds is num && bodySeconds > 0) {
      return Duration(seconds: bodySeconds.ceil());
    }
    final headerSeconds = int.tryParse(headers.value('retry-after') ?? '');
    if (headerSeconds != null && headerSeconds > 0) {
      return Duration(seconds: headerSeconds);
    }
    return const Duration(seconds: 60);
  }
}
