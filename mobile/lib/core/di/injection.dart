import 'package:get/get.dart';

import '../services/socket_service.dart';
import '../services/notification_service.dart';
import '../controllers/theme_controller.dart';
import '../network/dio_client.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/domain/usecases/register_usecase.dart';
import '../../features/auth/domain/usecases/logout_usecase.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/chat/data/datasources/chat_remote_datasource.dart';
import '../../features/chat/data/datasources/chat_local_datasource.dart';
import '../../features/chat/data/repositories/chat_repository_impl.dart';
import '../../features/chat/domain/repositories/chat_repository.dart';
import '../../features/chat/domain/usecases/get_chats_usecase.dart';
import '../../features/chat/domain/usecases/send_message_usecase.dart';
import '../../features/chat/domain/usecases/get_messages_usecase.dart';

abstract class AppInjection {
  static Future<void> init() async {
    // ─── Core services ─────────────────────────────────────────────────────
    await Get.putAsync<NotificationService>(
      () => NotificationService().init(),
      permanent: true,
    );
    await Get.putAsync<SocketService>(() => SocketService().init());
    Get.put(ThemeController(), permanent: true);

    // ─── Auth feature ──────────────────────────────────────────────────────
    Get.lazyPut<AuthRemoteDataSource>(
      () => AuthRemoteDataSourceImpl(DioClient.instance),
      fenix: true,
    );
    Get.lazyPut<AuthRepository>(
      () => AuthRepositoryImpl(Get.find()),
      fenix: true,
    );
    Get.lazyPut(() => LoginUseCase(Get.find()), fenix: true);
    Get.lazyPut(() => RegisterUseCase(Get.find()), fenix: true);
    Get.lazyPut(() => LogoutUseCase(Get.find()), fenix: true);

    // AuthController is permanent — never disposed when routes change.
    // checkAuthStatus() is called explicitly from SplashPage, not onInit.
    Get.put(
      AuthController(
        loginUseCase: Get.find(),
        registerUseCase: Get.find(),
        logoutUseCase: Get.find(),
        authRepository: Get.find(),
      ),
      permanent: true,
    );

    // ─── Chat feature ──────────────────────────────────────────────────────
    Get.lazyPut<ChatRemoteDataSource>(
      () => ChatRemoteDataSourceImpl(DioClient.instance),
      fenix: true,
    );
    Get.lazyPut<ChatLocalDataSource>(
      () => ChatLocalDataSourceImpl(),
      fenix: true,
    );
    Get.lazyPut<ChatRepository>(
      () => ChatRepositoryImpl(
        remote: Get.find(),
        local: Get.find(),
        socketService: Get.find(),
      ),
      fenix: true,
    );
    Get.lazyPut(() => GetChatsUseCase(Get.find()), fenix: true);
    Get.lazyPut(() => SendMessageUseCase(Get.find()), fenix: true);
    Get.lazyPut(() => GetMessagesUseCase(Get.find()), fenix: true);
  }
}
