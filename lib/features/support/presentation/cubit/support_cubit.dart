import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vagabond/features/support/domain/repositories/support_repository.dart';
import 'package:vagabond/features/support/presentation/cubit/support_state.dart';

class SupportCubit extends Cubit<SupportState> {
  final SupportRepository supportRepository;

  SupportCubit({required this.supportRepository}) : super(const SupportState());

  Future<void> loadMyTickets() async {
    emit(state.copyWith(isLoadingTickets: true, clearTicketsError: true));
    try {
      final tickets = await supportRepository.getMyTickets();
      emit(state.copyWith(isLoadingTickets: false, tickets: tickets));
    } catch (e) {
      emit(
        state.copyWith(
          isLoadingTickets: false,
          ticketsError: e.toString().replaceAll('Exception: ', ''),
        ),
      );
    }
  }

  Future<void> submitTicket({
    required String name,
    required String email,
    required String subject,
    required String message,
    String priority = 'medium',
  }) async {
    emit(
      state.copyWith(
        isSubmitting: true,
        clearSubmitError: true,
        clearSubmitSuccess: true,
      ),
    );
    try {
      final result = await supportRepository.submitTicket(
        name: name,
        email: email,
        subject: subject,
        message: message,
        priority: priority,
      );

      final updatedTickets = [
        result.ticket,
        ...state.tickets.where((t) => t.ticketId != result.ticket.ticketId),
      ];

      emit(
        state.copyWith(
          isSubmitting: false,
          tickets: updatedTickets,
          submitSuccessMessage: result.message,
          lastSubmittedTicket: result.ticket,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isSubmitting: false,
          submitError: e.toString().replaceAll('Exception: ', ''),
        ),
      );
    }
  }

  void clearSubmitFeedback() {
    emit(state.copyWith(clearSubmitError: true, clearSubmitSuccess: true));
  }
}
