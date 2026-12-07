/// Central API and runtime toggle configuration for UniBook mobile.
///
/// Configured via `--dart-define`:
/// - `USE_MOCK_API`: defaults to `true` so offline mock flows and widget tests work out of the box.
/// - `API_BASE_URL`: defaults to `http://10.0.2.2:8080` for Android Emulator -> host Spring Boot.
class ApiConfig {
  const ApiConfig._();

  /// Whether repositories should use mock data instead of live Spring Boot HTTP APIs.
  static const bool defaultUseMockApi = bool.fromEnvironment(
    'USE_MOCK_API',
    defaultValue: true,
  );

  /// Base URL of the Spring Boot backend (without trailing slash).
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  /// Default connect, receive, and send timeout across REST APIs and MinIO presigned PUTs.
  static const Duration requestTimeout = Duration(seconds: 15);
}
