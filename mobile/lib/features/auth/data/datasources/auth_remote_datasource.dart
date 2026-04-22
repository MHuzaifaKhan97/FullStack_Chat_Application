import 'package:dio/dio.dart';

abstract class AuthRemoteDataSource {
  Future<Map<String, dynamic>> login(Map<String, dynamic> body);
  Future<Map<String, dynamic>> register(Map<String, dynamic> body);
  Future<void> logout(Map<String, dynamic> body);
  Future<Map<String, dynamic>> getMe();
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> body);
  Future<void> registerFcmToken(Map<String, dynamic> body);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final Dio _dio;
  AuthRemoteDataSourceImpl(this._dio);

  @override
  Future<Map<String, dynamic>> login(Map<String, dynamic> body) async {
    final res = await _dio.post('/auth/login', data: body);
    return res.data as Map<String, dynamic>;
  }

  @override
  Future<Map<String, dynamic>> register(Map<String, dynamic> body) async {
    final res = await _dio.post('/auth/register', data: body);
    return res.data as Map<String, dynamic>;
  }

  @override
  Future<void> logout(Map<String, dynamic> body) async {
    // Fire-and-forget: ignore errors (token may already be expired at logout time)
    try {
      await _dio.post('/auth/logout', data: body);
    } catch (_) {}
  }

  @override
  Future<Map<String, dynamic>> getMe() async {
    final res = await _dio.get('/auth/me');
    return res.data as Map<String, dynamic>;
  }

  @override
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> body) async {
    final res = await _dio.put('/users/me', data: body);
    return res.data as Map<String, dynamic>;
  }

  @override
  Future<void> registerFcmToken(Map<String, dynamic> body) async {
    await _dio.post('/devices/register', data: body);
  }
}
