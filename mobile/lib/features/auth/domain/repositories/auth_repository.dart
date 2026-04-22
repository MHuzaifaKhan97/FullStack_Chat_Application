import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
    String? fcmToken,
    String? platform,
  });

  Future<Map<String, dynamic>> register({
    required String name,
    required String password,
    String? email,
    String? phone,
  });

  Future<void> logout({String? refreshToken, String? fcmToken});

  Future<UserEntity?> getCurrentUser();

  Future<bool> isLoggedIn();

  Future<UserEntity> updateProfile({required String name, String? bio});
  Future<void> registerFcmToken({
    required String fcmToken,
    required String platform,
  });
}
