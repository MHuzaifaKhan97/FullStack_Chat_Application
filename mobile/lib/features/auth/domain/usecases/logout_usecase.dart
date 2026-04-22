import '../repositories/auth_repository.dart';

class LogoutUseCase {
  final AuthRepository _repository;
  LogoutUseCase(this._repository);

  Future<void> call({String? refreshToken, String? fcmToken}) {
    return _repository.logout(refreshToken: refreshToken, fcmToken: fcmToken);
  }
}
