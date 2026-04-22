import 'package:dio/dio.dart';

abstract class ChatRemoteDataSource {
  Future<List<Map<String, dynamic>>> getChats({String? before});
  Future<List<Map<String, dynamic>>> getMessages(
    String chatId, {
    String? before,
  });
  Future<Map<String, dynamic>> getOrCreateChat(String userId);
  Future<List<Map<String, dynamic>>> searchUsers(String query);
}

class ChatRemoteDataSourceImpl implements ChatRemoteDataSource {
  final Dio _dio;
  ChatRemoteDataSourceImpl(this._dio);

  @override
  Future<List<Map<String, dynamic>>> getChats({String? before}) async {
    final res = await _dio.get(
      '/chats',
      queryParameters: before != null ? {'before': before} : null,
    );
    final data = res.data['data']['chats'] as List;
    return data.cast<Map<String, dynamic>>();
  }

  @override
  Future<List<Map<String, dynamic>>> getMessages(
    String chatId, {
    String? before,
  }) async {
    final res = await _dio.get(
      '/chats/$chatId/messages',
      queryParameters: before != null ? {'before': before} : null,
    );
    final data = res.data['data']['messages'] as List;
    return data.cast<Map<String, dynamic>>();
  }

  @override
  Future<Map<String, dynamic>> getOrCreateChat(String userId) async {
    final res = await _dio.post('/chats', data: {'userId': userId});
    return res.data['data']['chat'] as Map<String, dynamic>;
  }

  @override
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    final res = await _dio.get('/users/search', queryParameters: {'q': query});
    final data = res.data['data']['users'] as List;
    return data.cast<Map<String, dynamic>>();
  }
}
