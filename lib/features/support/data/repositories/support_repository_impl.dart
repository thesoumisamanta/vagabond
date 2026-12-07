import 'package:vagabond/features/support/data/datasources/support_remote_datasource.dart';
import 'package:vagabond/features/support/domain/entities/support_ticket.dart';
import 'package:vagabond/features/support/domain/repositories/support_repository.dart';

class SupportRepositoryImpl implements SupportRepository {
  final SupportRemoteDataSource remoteDataSource;

  SupportRepositoryImpl({required this.remoteDataSource});

  @override
  Future<({String message, SupportTicket ticket})> submitTicket({
    required String name,
    required String email,
    required String subject,
    required String message,
    String priority = 'medium',
  }) {
    return remoteDataSource.submitTicket(
      name: name,
      email: email,
      subject: subject,
      message: message,
      priority: priority,
    );
  }

  @override
  Future<List<SupportTicket>> getMyTickets({int page = 1, int limit = 20}) {
    return remoteDataSource.getMyTickets(page: page, limit: limit);
  }

  @override
  Future<SupportTicket> getTicketDetails(String ticketId) {
    return remoteDataSource.getTicketDetails(ticketId);
  }
}
