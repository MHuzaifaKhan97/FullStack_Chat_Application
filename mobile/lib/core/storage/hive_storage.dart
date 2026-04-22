import 'package:hive_flutter/hive_flutter.dart';

abstract class AppBoxes {
  static const messages = 'messages_box';
  static const chats = 'chats_box';
  static const pendingMessages = 'pending_messages_box';
  static const auth = 'auth_box';
}

class HiveStorage {
  static Future<void> init() async {
    await Hive.initFlutter();
    await Future.wait([
      Hive.openBox<dynamic>(AppBoxes.messages),
      Hive.openBox<dynamic>(AppBoxes.chats),
      Hive.openBox<dynamic>(AppBoxes.pendingMessages),
      Hive.openBox<dynamic>(AppBoxes.auth),
    ]);
  }

  static Box<dynamic> get messagesBox => Hive.box<dynamic>(AppBoxes.messages);
  static Box<dynamic> get chatsBox => Hive.box<dynamic>(AppBoxes.chats);
  static Box<dynamic> get pendingMessagesBox =>
      Hive.box<dynamic>(AppBoxes.pendingMessages);
  static Box<dynamic> get authBox => Hive.box<dynamic>(AppBoxes.auth);
}
