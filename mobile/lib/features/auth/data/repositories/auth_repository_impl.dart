import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/user_model.dart';
import '../../../../core/storage/secure_storage.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remote;
  AuthRepositoryImpl(this._remote);

  @override
  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
    String? fcmToken,
    String? platform,
  }) async {
    final res = await _remote.login(
      {
        'identifier': identifier,
        'password': password,
        'fcmToken': fcmToken,
        'platform': platform,
      }..removeWhere((_, v) => v == null),
    );
    final data = res['data'] as Map<String, dynamic>;
    await SecureStorageService.saveTokens(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
    );
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    await SecureStorageService.saveUserId(user.id);
    return data;
  }

  @override
  Future<Map<String, dynamic>> register({
    required String name,
    required String password,
    String? email,
    String? phone,
  }) async {
    final res = await _remote.register(
      {'name': name, 'password': password, 'email': email, 'phone': phone}
        ..removeWhere((_, v) => v == null),
    );
    final data = res['data'] as Map<String, dynamic>;
    await SecureStorageService.saveTokens(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
    );
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    await SecureStorageService.saveUserId(user.id);
    return data;
  }

  @override
  Future<void> logout({String? refreshToken, String? fcmToken}) async {
    final userId = await SecureStorageService.getUserId();
    try {
      await _remote.logout(
        {'refreshToken': refreshToken, 'fcmToken': fcmToken, 'userId': userId}
          ..removeWhere((_, v) => v == null),
      );
    } finally {
      await SecureStorageService.clearAll();
    }
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    try {
      final res = await _remote.getMe();
      final data = res['data'] as Map<String, dynamic>;
      return UserModel.fromJson(data['user'] as Map<String, dynamic>)
          as UserEntity;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> isLoggedIn() async {
    final token = await SecureStorageService.getAccessToken();
    return token != null;
  }

  @override
  Future<UserEntity> updateProfile({required String name, String? bio}) async {
    final body = {'name': name};
    if (bio != null) body['bio'] = bio;
    final res = await _remote.updateProfile(body);
    final data = res['data'] as Map<String, dynamic>;
    final userJson = data['user'] as Map<String, dynamic>? ?? data;
    return UserModel.fromJson(userJson);
  }

  @override
  Future<void> registerFcmToken({
    required String fcmToken,
    required String platform,
  }) async {
    await _remote.registerFcmToken({
      'fcmToken': fcmToken,
      'platform': platform,
    });
  }
}
