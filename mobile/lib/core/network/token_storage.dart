import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persistence contract for JWT tokens and local guest-read-only state.
abstract interface class TokenStorage {
  Future<String?> readAccessToken();
  Future<String?> readRefreshToken();
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });
  Future<void> clearTokens();

  Future<bool> isGuestReadOnly();
  Future<void> setGuestReadOnly(bool enabled);

  Future<bool> readLastKnownVerified();
  Future<void> setLastKnownVerified(bool verified);
}

/// Hardware/OS-backed credential storage powered by [FlutterSecureStorage].
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _accessTokenKey = 'unibook.auth.access_token';
  static const String _refreshTokenKey = 'unibook.auth.refresh_token';
  static const String _guestReadOnlyKey = 'unibook.auth.guest_read_only';
  static const String _lastKnownVerifiedKey = 'unibook.auth.last_known_verified';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readAccessToken() => _storage.read(key: _accessTokenKey);

  @override
  Future<String?> readRefreshToken() => _storage.read(key: _refreshTokenKey);

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _storage.write(key: _accessTokenKey, value: accessToken),
      _storage.write(key: _refreshTokenKey, value: refreshToken),
      _storage.delete(key: _guestReadOnlyKey),
    ]);
  }

  @override
  Future<void> clearTokens() async {
    await Future.wait([
      _storage.delete(key: _accessTokenKey),
      _storage.delete(key: _refreshTokenKey),
      _storage.delete(key: _lastKnownVerifiedKey),
    ]);
  }

  @override
  Future<bool> isGuestReadOnly() async {
    final raw = await _storage.read(key: _guestReadOnlyKey);
    return raw == 'true';
  }

  @override
  Future<void> setGuestReadOnly(bool enabled) async {
    if (enabled) {
      await _storage.write(key: _guestReadOnlyKey, value: 'true');
    } else {
      await _storage.delete(key: _guestReadOnlyKey);
    }
  }

  @override
  Future<bool> readLastKnownVerified() async {
    final raw = await _storage.read(key: _lastKnownVerifiedKey);
    return raw == 'true';
  }

  @override
  Future<void> setLastKnownVerified(bool verified) async {
    if (verified) {
      await _storage.write(key: _lastKnownVerifiedKey, value: 'true');
    } else {
      await _storage.delete(key: _lastKnownVerifiedKey);
    }
  }
}

/// Deterministic in-memory [TokenStorage] for unit tests.
class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage({
    String? initialAccessToken,
    String? initialRefreshToken,
    bool initialGuestReadOnly = false,
    bool initialLastKnownVerified = false,
  })  : _accessToken = initialAccessToken,
        _refreshToken = initialRefreshToken,
        _guestReadOnly = initialGuestReadOnly,
        _lastKnownVerified = initialLastKnownVerified;

  String? _accessToken;
  String? _refreshToken;
  bool _guestReadOnly;
  bool _lastKnownVerified;

  @override
  Future<String?> readAccessToken() async => _accessToken;

  @override
  Future<String?> readRefreshToken() async => _refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _guestReadOnly = false;
  }

  @override
  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
    _lastKnownVerified = false;
  }

  @override
  Future<bool> isGuestReadOnly() async => _guestReadOnly;

  @override
  Future<void> setGuestReadOnly(bool enabled) async {
    _guestReadOnly = enabled;
  }

  @override
  Future<bool> readLastKnownVerified() async => _lastKnownVerified;

  @override
  Future<void> setLastKnownVerified(bool verified) async {
    _lastKnownVerified = verified;
  }
}
