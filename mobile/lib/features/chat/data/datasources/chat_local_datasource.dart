import 'dart:convert';

import '../../../../core/storage/hive_storage.dart';

abstract class ChatLocalDataSource {
  List<Map<String, dynamic>> getCachedMessages(String chatId);
  void cacheMessages(String chatId, List<Map<String, dynamic>> messages);
  void savePendingMessage(Map<String, dynamic> message);
  List<Map<String, dynamic>> getPendingMessages();
  void removePendingMessage(String clientMessageId);
}

class ChatLocalDataSourceImpl implements ChatLocalDataSource {
  // Hive Box<dynamic> — we JSON-encode lists/maps as strings to avoid type issues.

  @override
  List<Map<String, dynamic>> getCachedMessages(String chatId) {
    final raw = HiveStorage.messagesBox.get(chatId);
    if (raw == null) return [];
    final decoded = jsonDecode(raw as String) as List<dynamic>;
    return decoded.cast<Map<String, dynamic>>();
  }

  @override
  void cacheMessages(String chatId, List<Map<String, dynamic>> messages) {
    HiveStorage.messagesBox.put(chatId, jsonEncode(messages));
  }

  @override
  void savePendingMessage(Map<String, dynamic> message) {
    final id = message['clientMessageId'] as String;
    HiveStorage.pendingMessagesBox.put(id, jsonEncode(message));
  }

  @override
  List<Map<String, dynamic>> getPendingMessages() {
    return HiveStorage.pendingMessagesBox.values
        .map((v) => jsonDecode(v as String) as Map<String, dynamic>)
        .toList();
  }

  @override
  void removePendingMessage(String clientMessageId) {
    HiveStorage.pendingMessagesBox.delete(clientMessageId);
  }
}
