import 'package:get/get.dart';

import '../controllers/chat_controller.dart';

class ChatListBinding extends Bindings {
  @override
  void dependencies() {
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
