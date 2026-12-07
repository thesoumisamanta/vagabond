import 'package:vagabond/features/support/domain/entities/support_ticket.dart';

abstract class SupportRepository {
  Future<({String message, SupportTicket ticket})> submitTicket({
    required String name,
    required String email,
    required String subject,
    required String message,
    String priority = 'medium',
  });

  Future<List<SupportTicket>> getMyTickets({int page = 1, int limit = 20});

  Future<SupportTicket> getTicketDetails(String ticketId);
}
