import '../repositories/auth_repository.dart';

class LoginUseCase {
  final AuthRepository _repository;
  LoginUseCase(this._repository);

  Future<Map<String, dynamic>> call({
    required String identifier,
    required String password,
    String? fcmToken,
    String? platform,
  }) {
    return _repository.login(
      identifier: identifier,
      password: password,
      fcmToken: fcmToken,
      platform: platform,
    );
  }
}
