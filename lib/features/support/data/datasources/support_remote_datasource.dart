import 'package:vagabond/core/network/api_client.dart';
import 'package:vagabond/core/network/api_endpoints.dart';
import 'package:vagabond/features/support/data/models/support_ticket_model.dart';

abstract class SupportRemoteDataSource {
  Future<({String message, SupportTicketModel ticket})> submitTicket({
    required String name,
    required String email,
    required String subject,
    required String message,
    String priority = 'medium',
  });

  Future<List<SupportTicketModel>> getMyTickets({int page = 1, int limit = 20});

  Future<SupportTicketModel> getTicketDetails(String ticketId);
}

class SupportRemoteDataSourceImpl implements SupportRemoteDataSource {
  final ApiClient apiClient;

  SupportRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<({String message, SupportTicketModel ticket})> submitTicket({
    required String name,
    required String email,
    required String subject,
    required String message,
    String priority = 'medium',
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.supportContact,
      data: {
        'name': name,
        'email': email,
        'subject': subject,
        'message': message,
        'priority': priority.toLowerCase(),
      },
    );

    final body = response.data as Map<String, dynamic>;
    final data = (body['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return (
      message: (body['message'] as String?) ?? 'Support request submitted successfully.',
      ticket: SupportTicketModel.fromJson(data),
    );
  }

  @override
  Future<List<SupportTicketModel>> getMyTickets({int page = 1, int limit = 20}) async {
    final response = await apiClient.get(
      ApiEndpoints.supportTickets,
      queryParameters: {'page': page, 'limit': limit},
    );

    final body = response.data as Map<String, dynamic>;
    final list = (body['data'] as List<dynamic>?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(SupportTicketModel.fromJson)
        .toList();
  }

  @override
  Future<SupportTicketModel> getTicketDetails(String ticketId) async {
    final response = await apiClient.get('${ApiEndpoints.supportTickets}/$ticketId');
    final body = response.data as Map<String, dynamic>;
    final data = (body['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    return SupportTicketModel.fromJson(data);
  }
}
