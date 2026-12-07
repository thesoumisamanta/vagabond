import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/core/di/injection_container.dart';
import 'package:vagabond/core/widgets/custom_button.dart';
import 'package:vagabond/core/widgets/custom_snackbar.dart';
import 'package:vagabond/core/widgets/custom_text_form_field.dart';
import 'package:vagabond/core/widgets/glass_card.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vagabond/features/support/domain/entities/support_ticket.dart';
import 'package:vagabond/features/support/presentation/cubit/support_cubit.dart';
import 'package:vagabond/features/support/presentation/cubit/support_state.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SupportCubit>(
      create: (_) => sl<SupportCubit>()..loadMyTickets(),
      child: const _HelpSupportView(),
    );
  }
}

class _HelpSupportView extends StatefulWidget {
  const _HelpSupportView();

  @override
  State<_HelpSupportView> createState() => _HelpSupportViewState();
}

class _HelpSupportViewState extends State<_HelpSupportView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();

  int _selectedTab = 0; // 0 = Contact Us, 1 = My Tickets
  String _selectedPriority = 'medium';

  static const List<({String value, String label})> _priorities = [
    (value: 'low', label: 'Low'),
    (value: 'medium', label: 'Medium'),
    (value: 'high', label: 'High'),
    (value: 'urgent', label: 'Urgent'),
  ];

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthBloc>().currentUser;
    _nameController = TextEditingController(text: user?.fullName ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _submitForm() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<SupportCubit>().submitTicket(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          subject: _subjectController.text.trim(),
          message: _messageController.text.trim(),
          priority: _selectedPriority,
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SupportCubit, SupportState>(
      listener: (context, state) {
        if (state.submitSuccessMessage != null) {
          final ticketId = state.lastSubmittedTicket?.ticketId;
          final msg = ticketId != null && ticketId.isNotEmpty
              ? '${state.submitSuccessMessage} (Ref: $ticketId)'
              : state.submitSuccessMessage!;
          CustomSnackBar.showSuccess(context, msg);
          _subjectController.clear();
          _messageController.clear();
          setState(() {
            _selectedPriority = 'medium';
            _selectedTab = 1;
          });
          context.read<SupportCubit>().clearSubmitFeedback();
        } else if (state.submitError != null) {
          CustomSnackBar.showError(context, state.submitError!);
          context.read<SupportCubit>().clearSubmitFeedback();
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => context.pop(),
            ),
            title: const Text(
              AppStrings.supportTitle,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          extendBodyBehindAppBar: true,
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0F172A),
                  Color(0xFF1E1B4B),
                  Color(0xFF0F172A),
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: _SupportTabSwitcher(
                      selectedTab: _selectedTab,
                      ticketCount: state.tickets.length,
                      onChanged: (index) => setState(() => _selectedTab = index),
                    ),
                  ),
                  Expanded(
                    child: _selectedTab == 0
                        ? _buildContactTab(state)
                        : _buildTicketsTab(state),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildContactTab(SupportState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.support_agent_rounded,
                    color: Color(0xFF818CF8),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        AppStrings.supportHeaderTitle,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.supportHeaderSubtitle,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.65),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomTextFormField(
                    controller: _nameController,
                    labelText: AppStrings.supportNameLabel,
                    hintText: AppStrings.supportNameHint,
                    enabled: !state.isSubmitting,
                    textInputAction: TextInputAction.next,
                    prefixIcon: Icon(Icons.person_outline, color: Colors.white.withOpacity(0.6)),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.length < 2 || trimmed.length > 100) {
                        return AppStrings.supportNameValidation;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  CustomTextFormField(
                    controller: _emailController,
                    labelText: AppStrings.supportEmailLabel,
                    hintText: AppStrings.supportEmailHint,
                    enabled: !state.isSubmitting,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    prefixIcon: Icon(Icons.email_outlined, color: Colors.white.withOpacity(0.6)),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
                      if (!emailRegex.hasMatch(trimmed)) {
                        return AppStrings.supportEmailValidation;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  CustomTextFormField(
                    controller: _subjectController,
                    labelText: AppStrings.supportSubjectLabel,
                    hintText: AppStrings.supportSubjectHint,
                    enabled: !state.isSubmitting,
                    textInputAction: TextInputAction.next,
                    prefixIcon: Icon(Icons.subject_rounded, color: Colors.white.withOpacity(0.6)),
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.length < 3 || trimmed.length > 200) {
                        return AppStrings.supportSubjectValidation;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppStrings.supportPriorityLabel,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _priorities.map((p) {
                      final isSelected = _selectedPriority == p.value;
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: state.isSubmitting
                              ? null
                              : () => setState(() => _selectedPriority = p.value),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF6366F1) : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF818CF8)
                                    : Colors.white.withOpacity(0.24),
                              ),
                            ),
                            child: Text(
                              p.label,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.white.withOpacity(0.85),
                                fontSize: 13,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  CustomTextFormField(
                    controller: _messageController,
                    labelText: AppStrings.supportMessageLabel,
                    hintText: AppStrings.supportMessageHint,
                    enabled: !state.isSubmitting,
                    minLines: 4,
                    maxLines: 6,
                    keyboardType: TextInputType.multiline,
                    validator: (value) {
                      final trimmed = value?.trim() ?? '';
                      if (trimmed.length < 5 || trimmed.length > 5000) {
                        return AppStrings.supportMessageValidation;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  CustomButton(
                    text: AppStrings.supportSubmitButton,
                    isLoading: state.isSubmitting,
                    onPressed: state.isSubmitting ? null : _submitForm,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketsTab(SupportState state) {
    if (state.isLoadingTickets && state.tickets.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
        ),
      );
    }

    if (state.ticketsError != null && state.tickets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 56, color: Colors.redAccent),
              const SizedBox(height: 12),
              Text(
                state.ticketsError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => context.read<SupportCubit>().loadMyTickets(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text(
                  AppStrings.homeRetry,
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (state.tickets.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => context.read<SupportCubit>().loadMyTickets(),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 60),
            GlassCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 56,
                    color: Colors.white.withOpacity(0.5),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    AppStrings.supportNoTickets,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppStrings.supportNoTicketsSubtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  CustomButton(
                    text: AppStrings.supportContactTab,
                    onPressed: () => setState(() => _selectedTab = 0),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<SupportCubit>().loadMyTickets(),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: state.tickets.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final ticket = state.tickets[index];
          return _SupportTicketCard(
            ticket: ticket,
            onTap: () => _showTicketDetails(ticket),
          );
        },
      ),
    );
  }

  void _showTicketDetails(SupportTicket ticket) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      ticket.ticketId,
                      style: const TextStyle(
                        color: Color(0xFF818CF8),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    _StatusBadge(status: ticket.status),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  ticket.subject,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Priority: ${ticket.priority.toUpperCase()}',
                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: Text(
                    ticket.message,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ),
                if (ticket.response.trim().isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    AppStrings.supportTeamResponseLabel,
                    style: TextStyle(
                      color: Color(0xFF10B981),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF10B981).withOpacity(0.25)),
                    ),
                    child: Text(
                      ticket.response,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SupportTabSwitcher extends StatelessWidget {
  final int selectedTab;
  final int ticketCount;
  final ValueChanged<int> onChanged;

  const _SupportTabSwitcher({
    required this.selectedTab,
    required this.ticketCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          _TabPill(
            label: AppStrings.supportContactTab,
            isSelected: selectedTab == 0,
            onTap: () => onChanged(0),
          ),
          _TabPill(
            label: ticketCount > 0
                ? '${AppStrings.supportTicketsTab} ($ticketCount)'
                : AppStrings.supportTicketsTab,
            isSelected: selectedTab == 1,
            onTap: () => onChanged(1),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF6366F1) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white.withOpacity(0.65),
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}

class _SupportTicketCard extends StatelessWidget {
  final SupportTicket ticket;
  final VoidCallback onTap;

  const _SupportTicketCard({required this.ticket, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  ticket.ticketId,
                  style: const TextStyle(
                    color: Color(0xFF818CF8),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                _StatusBadge(status: ticket.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              ticket.subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              ticket.message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withOpacity(0.65),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Priority: ${ticket.priority.toUpperCase()}',
                  style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11),
                ),
                if (ticket.response.trim().isNotEmpty)
                  const Text(
                    AppStrings.supportHasResponse,
                    style: TextStyle(
                      color: Color(0xFF10B981),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  Color _badgeColor() {
    switch (status.toLowerCase()) {
      case 'resolved':
      case 'closed':
        return const Color(0xFF10B981);
      case 'in_progress':
        return const Color(0xFFF59E0B);
      case 'open':
      default:
        return const Color(0xFF6366F1);
    }
  }

  String _displayLabel() {
    return status.replaceAll('_', ' ').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final color = _badgeColor();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Text(
        _displayLabel(),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
