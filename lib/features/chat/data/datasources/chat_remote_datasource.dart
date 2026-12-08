import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:vagabond/core/network/api_client.dart';
import 'package:vagabond/core/network/api_endpoints.dart';
import 'package:vagabond/features/chat/data/models/chat_model.dart';
import 'package:vagabond/features/chat/domain/entities/chat.dart';

abstract class ChatRemoteDataSource {
  Future<ChatModel> getOrCreateChat({required String userId});
  Future<List<ChatModel>> getInboxChats();
  Future<ChatMessagesBundle> getChatMessages({required String chatId, int page = 1, int limit = 50});
  Future<MessageModel> sendMediaMessage({
    required String chatId,
    required File media,
    String? text,
    String? replyToId,
    int? duration,
    List<double>? waveform,
  });
  Future<({MessageModel message, List<MessageModel> pinnedMessages})> togglePinMessage({
    required String chatId,
    required String messageId,
  });
  Future<String> updateNotificationMode({required String chatId, required String mode});
  Future<ChatModel> acceptMessageRequest({required String chatId});
  Future<void> declineMessageRequest({required String chatId});
}

class ChatRemoteDataSourceImpl implements ChatRemoteDataSource {
  final ApiClient apiClient;

  ChatRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<ChatModel> getOrCreateChat({required String userId}) async {
    final response = await apiClient.get('${ApiEndpoints.chats}/user/$userId');
    final responseData = response.data as Map<String, dynamic>;
    final data = responseData['data'] as Map<String, dynamic>;
    return ChatModel.fromJson(data['chat'] as Map<String, dynamic>);
  }

  @override
  Future<List<ChatModel>> getInboxChats() async {
    final response = await apiClient.get(ApiEndpoints.chats);
    final responseData = response.data as Map<String, dynamic>;
    final data = responseData['data'] as Map<String, dynamic>;
    final chatsJson = data['chats'] as List<dynamic>? ?? [];
    return chatsJson.map((c) => ChatModel.fromJson(c as Map<String, dynamic>)).toList();
  }

  @override
  Future<ChatMessagesBundle> getChatMessages({required String chatId, int page = 1, int limit = 50}) async {
    final response = await apiClient.get(
      '${ApiEndpoints.chats}/$chatId/messages',
      queryParameters: {'page': page, 'limit': limit},
    );
    final responseData = response.data as Map<String, dynamic>;
    final data = responseData['data'] as Map<String, dynamic>;
    final messagesJson = data['messages'] as List<dynamic>? ?? [];
    final pinnedJson = data['pinnedMessages'] as List<dynamic>? ?? [];
    return ChatMessagesBundle(
      messages: messagesJson.map((m) => MessageModel.fromJson(m as Map<String, dynamic>)).toList(),
      pinnedMessages: pinnedJson.whereType<Map<String, dynamic>>().map(MessageModel.fromJson).toList(),
      notificationMode: data['notificationMode'] as String? ?? 'normal',
      hasMore: data['hasMore'] as bool? ?? false,
    );
  }

  @override
  Future<MessageModel> sendMediaMessage({
    required String chatId,
    required File media,
    String? text,
    String? replyToId,
    int? duration,
    List<double>? waveform,
  }) async {
    final fileName = media.path.split('/').last;
    final formData = FormData.fromMap({
      'media': await MultipartFile.fromFile(media.path, filename: fileName),
      'text': ?text,
      'replyToId': ?replyToId,
      'duration': ?duration,
      if (waveform != null && waveform.isNotEmpty) 'waveform': jsonEncode(waveform),
    });

    final response = await apiClient.post('${ApiEndpoints.chats}/$chatId/message', data: formData);
    final responseData = response.data as Map<String, dynamic>;
    final data = responseData['data'] as Map<String, dynamic>;
    return MessageModel.fromJson(data['message'] as Map<String, dynamic>);
  }

  @override
  Future<({MessageModel message, List<MessageModel> pinnedMessages})> togglePinMessage({
    required String chatId,
    required String messageId,
  }) async {
    final response = await apiClient.post('${ApiEndpoints.chats}/$chatId/messages/$messageId/pin');
    final responseData = response.data as Map<String, dynamic>;
    final data = responseData['data'] as Map<String, dynamic>;
    final pinnedJson = data['pinnedMessages'] as List<dynamic>? ?? [];
    return (
      message: MessageModel.fromJson(data['message'] as Map<String, dynamic>),
      pinnedMessages: pinnedJson.whereType<Map<String, dynamic>>().map(MessageModel.fromJson).toList(),
    );
  }

  @override
  Future<String> updateNotificationMode({required String chatId, required String mode}) async {
    final response = await apiClient.put(
      '${ApiEndpoints.chats}/$chatId/notification',
      data: {'mode': mode},
    );
    final responseData = response.data as Map<String, dynamic>;
    final data = responseData['data'] as Map<String, dynamic>? ?? {};
    return data['notificationMode'] as String? ?? mode;
  }

  @override
  Future<ChatModel> acceptMessageRequest({required String chatId}) async {
    final response = await apiClient.post('${ApiEndpoints.chats}/$chatId/accept');
    final responseData = response.data as Map<String, dynamic>;
    final data = responseData['data'] as Map<String, dynamic>;
    return ChatModel.fromJson(data['chat'] as Map<String, dynamic>);
  }

  @override
  Future<void> declineMessageRequest({required String chatId}) async {
    await apiClient.post('${ApiEndpoints.chats}/$chatId/decline');
  }
}
