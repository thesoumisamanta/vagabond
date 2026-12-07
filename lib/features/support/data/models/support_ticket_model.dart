import 'package:vagabond/features/support/domain/entities/support_ticket.dart';

class SupportTicketModel extends SupportTicket {
  const SupportTicketModel({
    required super.ticketId,
    required super.name,
    required super.email,
    required super.subject,
    required super.message,
    required super.priority,
    required super.status,
    super.response,
    super.respondedAt,
    required super.createdAt,
  });

  factory SupportTicketModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketModel(
      ticketId: (json['ticketId'] ?? json['_id'] ?? '') as String,
      name: (json['name'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      subject: (json['subject'] ?? '') as String,
      message: (json['message'] ?? '') as String,
      priority: (json['priority'] ?? 'medium') as String,
      status: (json['status'] ?? 'open') as String,
      response: (json['response'] ?? '') as String,
      respondedAt: json['respondedAt'] as String?,
      createdAt: (json['createdAt'] ?? '') as String,
    );
  }
}
