class SupportTicket {
  final String ticketId;
  final String name;
  final String email;
  final String subject;
  final String message;
  final String priority;
  final String status;
  final String response;
  final String? respondedAt;
  final String createdAt;

  const SupportTicket({
    required this.ticketId,
    required this.name,
    required this.email,
    required this.subject,
    required this.message,
    required this.priority,
    required this.status,
    this.response = '',
    this.respondedAt,
    required this.createdAt,
  });
}
