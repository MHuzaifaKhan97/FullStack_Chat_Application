import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _userIdKey = 'user_id';

  /// Synchronous in-memory cache — populated after login/register or first getUserId() call.
  static String? cachedUserId;

  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _storage.write(key: _accessTokenKey, value: accessToken),
      _storage.write(key: _refreshTokenKey, value: refreshToken),
    ]);
  }

  static Future<String?> getAccessToken() =>
      _storage.read(key: _accessTokenKey);

  static Future<String?> getRefreshToken() =>
      _storage.read(key: _refreshTokenKey);

  static Future<void> saveUserId(String userId) async {
    cachedUserId = userId;
    await _storage.write(key: _userIdKey, value: userId);
  }

  static Future<String?> getUserId() async {
    cachedUserId ??= await _storage.read(key: _userIdKey);
    return cachedUserId;
  }

  static Future<void> clearAll() async {
    cachedUserId = null;
    await _storage.deleteAll();
  }
}
