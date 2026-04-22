import '../repositories/auth_repository.dart';

class RegisterUseCase {
  final AuthRepository _repository;
  RegisterUseCase(this._repository);

  Future<Map<String, dynamic>> call({
    required String name,
    required String password,
    String? email,
    String? phone,
  }) {
    return _repository.register(
      name: name,
      password: password,
      email: email,
      phone: phone,
    );
  }
}
