import 'package:get/get.dart';
import '../controllers/chat_controller.dart';

class ChatBinding extends Bindings {
  @override
  void dependencies() {
    // ChatController already registered by ChatListBinding
    // Only bind if navigating directly to chat without chat list
    if (!Get.isRegistered<ChatController>()) {
      Get.lazyPut<ChatController>(
        () => ChatController(
          getChats: Get.find(),
          getMessages: Get.find(),
          sendMessage: Get.find(),
          chatRepo: Get.find(),
        ),
        fenix: true,
      );
    }
  }
}
