import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:get/get.dart';

import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/register_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../data/models/user_model.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/services/socket_service.dart';
import '../../../../core/services/notification_service.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthController extends GetxController {
  final LoginUseCase _loginUseCase;
  final RegisterUseCase _registerUseCase;
  final LogoutUseCase _logoutUseCase;
  final AuthRepository _authRepository;

  AuthController({
    required LoginUseCase loginUseCase,
    required RegisterUseCase registerUseCase,
    required LogoutUseCase logoutUseCase,
    required AuthRepository authRepository,
  }) : _loginUseCase = loginUseCase,
       _registerUseCase = registerUseCase,
       _logoutUseCase = logoutUseCase,
       _authRepository = authRepository;

  final status = AuthStatus.initial.obs;
  final currentUser = Rxn<UserModel>();
  final errorMessage = ''.obs;
  final isSavingProfile = false.obs;
  final profileError = ''.obs;

  // ─── UI state ─────────────────────────────────────────────────────────────
  final obscureLogin = true.obs;
  final obscureRegister = true.obs;
  final passwordStrength = 0.obs; // 0–3

  bool get isLoading => status.value == AuthStatus.loading;

  void updatePasswordStrength(String password) {
    int s = 0;
    if (password.length >= 8) s++;
    if (RegExp(r'[A-Z]').hasMatch(password) ||
        RegExp(r'[0-9]').hasMatch(password)) {
      s++;
    }
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(password)) s++;
    passwordStrength.value = s;
  }

  Future<void> checkAuthStatus() async {
    status.value = AuthStatus.loading;
    try {
      final token = await SecureStorageService.getAccessToken();
      if (token != null) {
        await SecureStorageService.getUserId();
        status.value = AuthStatus.authenticated;
        await Get.find<SocketService>().connect();
        // Load current user in background
        loadCurrentUser();
        Get.offAllNamed(AppRoutes.chatList);
      } else {
        status.value = AuthStatus.unauthenticated;
        Get.offAllNamed(AppRoutes.login);
      }
    } catch (_) {
      status.value = AuthStatus.unauthenticated;
      Get.offAllNamed(AppRoutes.login);
    }
  }

  Future<void> loadCurrentUser() async {
    try {
      final user = await _authRepository.getCurrentUser();
      if (user != null) {
        currentUser.value = UserModel.fromJson({
          '_id': user.id,
          'name': user.name,
          'email': user.email,
          'phone': user.phone,
          'avatar': user.avatar,
          'bio': user.bio,
          'isOnline': user.isOnline,
        });
      }
    } catch (_) {}
  }

  Future<void> login({
    required String identifier,
    required String password,
  }) async {
    status.value = AuthStatus.loading;
    errorMessage.value = '';
    try {
      final fcmToken = Get.find<NotificationService>().fcmToken.value;
      final platform = defaultTargetPlatform == TargetPlatform.iOS
          ? 'ios'
          : 'android';
      final data = await _loginUseCase(
        identifier: identifier,
        password: password,
        fcmToken: fcmToken.isNotEmpty ? fcmToken : null,
        platform: fcmToken.isNotEmpty ? platform : null,
      );
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      currentUser.value = user;
      status.value = AuthStatus.authenticated;
      final socketService = Get.find<SocketService>();
      socketService.disconnect();
      socketService.resetForLogin();
      await socketService.connect();
      Get.offAllNamed(AppRoutes.chatList);
    } catch (e) {
      status.value = AuthStatus.error;
      errorMessage.value = _parseError(e);
    }
  }

  Future<void> register({
    required String name,
    required String password,
    String? email,
    String? phone,
  }) async {
    status.value = AuthStatus.loading;
    errorMessage.value = '';
    try {
      final data = await _registerUseCase(
        name: name,
        password: password,
        email: email,
        phone: phone,
      );
      final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      currentUser.value = user;
      status.value = AuthStatus.authenticated;
      final socketSvc = Get.find<SocketService>();
      socketSvc.resetForLogin();
      await socketSvc.connect();
      // Register FCM token after account is created
      final fcmToken = Get.find<NotificationService>().fcmToken.value;
      if (fcmToken.isNotEmpty) {
        final platform = defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android';
        _authRepository
            .registerFcmToken(fcmToken: fcmToken, platform: platform)
            .catchError((_) {});
      }
      Get.offAllNamed(AppRoutes.chatList);
    } catch (e) {
      status.value = AuthStatus.error;
      errorMessage.value = _parseError(e);
    }
  }

  Future<bool> updateProfile({required String name, String? bio}) async {
    isSavingProfile.value = true;
    profileError.value = '';
    try {
      final updated = await _authRepository.updateProfile(name: name, bio: bio);
      currentUser.value = UserModel.fromJson({
        '_id': updated.id,
        'name': updated.name,
        'email': updated.email,
        'phone': updated.phone,
        'avatar': updated.avatar,
        'bio': updated.bio,
        'isOnline': updated.isOnline,
      });
      return true;
    } catch (e) {
      profileError.value = _parseError(e);
      return false;
    } finally {
      isSavingProfile.value = false;
    }
  }

  Future<void> logout() async {
    final refreshToken = await SecureStorageService.getRefreshToken();
    final fcmToken = Get.find<NotificationService>().fcmToken.value;
    // Destroy socket first — disables reconnection so no token-less attempts fire
    Get.find<SocketService>().disconnect();
    // Best-effort logout: ignore API errors (token may be expired already)
    try {
      await _logoutUseCase(
        refreshToken: refreshToken,
        fcmToken: fcmToken.isNotEmpty ? fcmToken : null,
      );
    } catch (_) {
      // Always clear local state even if the server call fails
      await SecureStorageService.clearAll();
    }
    currentUser.value = null;
    status.value = AuthStatus.unauthenticated;
    Get.offAllNamed(AppRoutes.login);
  }

  String _parseError(dynamic e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map) {
        final msg = data['message'];
        if (msg is String && msg.isNotEmpty) return msg;
      }
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Connection timed out. Check your network.';
        case DioExceptionType.connectionError:
          return 'Cannot reach server. Check your network.';
        default:
          return 'Request failed (${e.response?.statusCode ?? 'no response'})';
      }
    }
    if (e is Exception) return e.toString().replaceFirst('Exception: ', '');
    return 'An unexpected error occurred';
  }
}
