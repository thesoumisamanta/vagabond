import 'package:vagabond/features/support/domain/entities/support_ticket.dart';

class SupportState {
  final List<SupportTicket> tickets;
  final bool isLoadingTickets;
  final bool isSubmitting;
  final String? ticketsError;
  final String? submitError;
  final String? submitSuccessMessage;
  final SupportTicket? lastSubmittedTicket;

  const SupportState({
    this.tickets = const [],
    this.isLoadingTickets = false,
    this.isSubmitting = false,
    this.ticketsError,
    this.submitError,
    this.submitSuccessMessage,
    this.lastSubmittedTicket,
  });

  SupportState copyWith({
    List<SupportTicket>? tickets,
    bool? isLoadingTickets,
    bool? isSubmitting,
    String? ticketsError,
    bool clearTicketsError = false,
    String? submitError,
    bool clearSubmitError = false,
    String? submitSuccessMessage,
    bool clearSubmitSuccess = false,
    SupportTicket? lastSubmittedTicket,
  }) {
    return SupportState(
      tickets: tickets ?? this.tickets,
      isLoadingTickets: isLoadingTickets ?? this.isLoadingTickets,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      ticketsError: clearTicketsError ? null : (ticketsError ?? this.ticketsError),
      submitError: clearSubmitError ? null : (submitError ?? this.submitError),
      submitSuccessMessage: clearSubmitSuccess ? null : (submitSuccessMessage ?? this.submitSuccessMessage),
      lastSubmittedTicket: lastSubmittedTicket ?? this.lastSubmittedTicket,
    );
  }
}
