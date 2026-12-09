import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/core/services/notification_service.dart';
import 'package:vagabond/core/widgets/custom_snackbar.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vagabond/features/chat/domain/entities/chat.dart';
import 'package:vagabond/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:vagabond/features/chat/presentation/bloc/chat_event.dart';
import 'package:vagabond/features/chat/presentation/bloc/chat_state.dart';
import 'package:vagabond/features/chat/presentation/widgets/chat_app_bar.dart';
import 'package:vagabond/features/chat/presentation/widgets/chat_input_area.dart';
import 'package:vagabond/features/chat/presentation/widgets/chat_pending_request_banner.dart';
import 'package:vagabond/features/chat/presentation/widgets/message_tile.dart';
import 'package:vagabond/features/chat/presentation/widgets/pinned_message_banner.dart';

class ChatScreen extends StatefulWidget {
  final String? chatId;
  final String? userId; // Used if chat session is not created yet
  final Chat? chat;

  const ChatScreen({super.key, this.chatId, this.userId, this.chat});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();
  Timer? _typingTimer;
  bool _isTyping = false;
  String? _activeChatId;
  Chat? _chat;
  Message? _replyingTo;

  @override
  void initState() {
    super.initState();
    _activeChatId = widget.chatId;
    _chat = widget.chat;
    NotificationService.activeChatId = _activeChatId;
    _initializeChat();
  }

  void _initializeChat() {
    if (_activeChatId != null) {
      context.read<ChatBloc>().add(GetChatMessagesRequested(chatId: _activeChatId!, chat: _chat));
      context.read<ChatBloc>().add(MarkMessagesReadRequested(chatId: _activeChatId!));
    } else if (widget.userId != null) {
      context.read<ChatBloc>().add(GetOrCreateChatRequested(userId: widget.userId!));
    }
  }

  @override
  void dispose() {
    if (NotificationService.activeChatId == _activeChatId) {
      NotificationService.activeChatId = null;
    }
    _messageController.dispose();
    _scrollController.dispose();
    _typingTimer?.cancel();
    super.dispose();
  }

  void _onTextChanged(String text) {
    if (_activeChatId == null) return;

    if (!_isTyping && text.isNotEmpty) {
      _isTyping = true;
      context.read<ChatBloc>().add(TypingStatusChanged(chatId: _activeChatId!, isTyping: true));
    }

    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 2), () {
      if (_isTyping) {
        _isTyping = false;
        context.read<ChatBloc>().add(TypingStatusChanged(chatId: _activeChatId!, isTyping: false));
      }
    });
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty || _activeChatId == null) return;

    final replyToId = _replyingTo?.id;
    context.read<ChatBloc>().add(
          SendTextMessageRequested(
            chatId: _activeChatId!,
            text: text,
            replyToId: replyToId,
          ),
        );
    _messageController.clear();
    if (_replyingTo != null) {
      setState(() => _replyingTo = null);
    }
    if (_isTyping) {
      _isTyping = false;
      context.read<ChatBloc>().add(TypingStatusChanged(chatId: _activeChatId!, isTyping: false));
    }
  }

  Future<void> _pickAndSendMedia() async {
    if (_activeChatId == null) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.white),
              title: const Text(AppStrings.chatGallery, style: TextStyle(color: Colors.white)),
              onTap: () async {
                Navigator.pop(context);
                final file = await _picker.pickImage(source: ImageSource.gallery);
                if (file != null) _sendMedia(File(file.path));
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam, color: Colors.white),
              title: const Text(AppStrings.chatVideo, style: TextStyle(color: Colors.white)),
              onTap: () async {
                Navigator.pop(context);
                final file = await _picker.pickVideo(source: ImageSource.gallery);
                if (file != null) _sendMedia(File(file.path));
              },
            ),
          ],
        ),
      ),
    );
  }

  void _sendMedia(File file) {
    final replyToId = _replyingTo?.id;
    context.read<ChatBloc>().add(
          SendMediaMessageRequested(
            chatId: _activeChatId!,
            media: file,
            replyToId: replyToId,
          ),
        );
    if (_replyingTo != null) {
      setState(() => _replyingTo = null);
    }
  }

  void _sendVoiceNote(File audioFile, int durationSeconds, List<double> waveform) {
    if (_activeChatId == null) return;
    final replyToId = _replyingTo?.id;
    context.read<ChatBloc>().add(
          SendMediaMessageRequested(
            chatId: _activeChatId!,
            media: audioFile,
            replyToId: replyToId,
            duration: durationSeconds,
            waveform: waveform,
          ),
        );
    if (_replyingTo != null) {
      setState(() => _replyingTo = null);
    }
  }

  void _toggleNotificationMode(String currentMode) {
    if (_activeChatId == null) return;
    final nextMode = currentMode == 'muted' ? 'normal' : 'muted';
    context.read<ChatBloc>().add(
          ToggleNotificationModeRequested(chatId: _activeChatId!, mode: nextMode),
        );
  }

  void _showPinnedMessagesSheet(List<Message> pinnedMessages) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pinned Messages (${pinnedMessages.length})',
                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white54),
                    onPressed: () => Navigator.pop(sheetContext),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (pinnedMessages.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'No pinned messages yet. Long-press any message to pin it.',
                      style: TextStyle(color: Colors.white54, fontSize: 13),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.45),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: pinnedMessages.length,
                    separatorBuilder: (_, _) => Divider(color: Colors.white.withOpacity(0.08)),
                    itemBuilder: (_, index) {
                      final msg = pinnedMessages[index];
                      final preview = msg.text.isNotEmpty
                          ? msg.text
                          : (msg.media?.type == 'audio' ? 'Voice message' : 'Media attachment');
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.push_pin_rounded, color: Color(0xFF818CF8), size: 20),
                        title: Text(
                          msg.sender.fullName.isNotEmpty ? msg.sender.fullName : msg.sender.username,
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          preview,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white54, size: 18),
                          tooltip: 'Unpin',
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            if (_activeChatId != null) {
                              context.read<ChatBloc>().add(
                                    TogglePinMessageRequested(chatId: _activeChatId!, messageId: msg.id),
                                  );
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReactions(BuildContext context, Message message) {
    final emojis = ['❤️', '👍', '🔥', '😂', '😮', '😢', '🙏'];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: emojis.map((emoji) {
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(sheetContext);
                      final currentUser = context.read<AuthBloc>().currentUser;
                      if (currentUser != null) {
                        context.read<ChatBloc>().add(
                              ReactMessageRequested(
                                messageId: message.id,
                                emoji: emoji,
                                userId: currentUser.id,
                                username: currentUser.username,
                                fullName: currentUser.fullName,
                              ),
                            );
                      }
                    },
                    child: Text(emoji, style: const TextStyle(fontSize: 30)),
                  );
                }).toList(),
              ),
              if (!message.isDeleted) ...[
                const Divider(color: Colors.white12, height: 24),
                ListTile(
                  leading: const Icon(Icons.reply_rounded, color: Colors.white),
                  title: const Text('Reply', style: TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    setState(() => _replyingTo = message);
                  },
                ),
                if (_activeChatId != null)
                  ListTile(
                    leading: Icon(
                      message.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                      color: const Color(0xFF818CF8),
                    ),
                    title: Text(
                      message.isPinned ? 'Unpin message' : 'Pin message',
                      style: const TextStyle(color: Colors.white),
                    ),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      context.read<ChatBloc>().add(
                            TogglePinMessageRequested(chatId: _activeChatId!, messageId: message.id),
                          );
                    },
                  ),
              ],
              if (message.sender.id == context.read<AuthBloc>().currentUser?.id && !message.isDeleted)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  title: const Text(AppStrings.chatUnsendMessage, style: TextStyle(color: Colors.redAccent)),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    context.read<ChatBloc>().add(DeleteMessageRequested(messageId: message.id));
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AuthBloc>().currentUser;

    return BlocBuilder<ChatBloc, ChatState>(
      builder: (context, state) {
        List<Message> pinnedMessages = _chat?.pinnedMessages ?? const [];
        String notificationMode = _chat?.notificationMode ?? 'normal';
        if (state is ChatMessagesLoaded && state.chatId == _activeChatId) {
          pinnedMessages = state.pinnedMessages;
          notificationMode = state.notificationMode;
        }

        return Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          appBar: ChatAppBar(
            chat: _chat,
            currentUser: currentUser,
            onBackPressed: () => Navigator.pop(context),
            pinnedCount: pinnedMessages.length,
            onPinPressed: _chat == null ? null : () => _showPinnedMessagesSheet(pinnedMessages),
          ),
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
            child: BlocConsumer<ChatBloc, ChatState>(
              listener: (context, state) {
                if (state is ChatSessionCreated) {
                  setState(() {
                    _chat = state.chat;
                    _activeChatId = state.chat.id;
                  });
                  context.read<ChatBloc>().add(GetChatMessagesRequested(chatId: state.chat.id, chat: state.chat));
                } else if (state is ChatMessagesLoaded && state.chat != null) {
                  setState(() {
                    _chat = state.chat;
                  });
                } else if (state is ChatFailure) {
                  CustomSnackBar.showError(context, state.error);
                  if (_chat != null && _chat!.status == 'accepted') {
                    setState(() {
                      _chat = _chat!.copyWith(status: 'pending');
                    });
                  }
                } else if (state is ChatActionSuccess) {
                  CustomSnackBar.showSuccess(context, state.message);
                }
              },
              builder: (context, state) {
                if (state is ChatFailure && _chat == null) {
                  return Center(
                    child: Text(state.error, style: const TextStyle(color: Colors.white70)),
                  );
                }

                if (_chat == null || state is ChatLoading) {
                  return const Center(
                    child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1))),
                  );
                }

                List<Message> messages = [];
                Map<String, bool> typingUsers = {};

                if (state is ChatMessagesLoaded) {
                  messages = state.messages;
                  typingUsers = state.typingUsers;
                }

                final otherParticipant = _chat?.participants.cast<ChatParticipant>().firstWhere(
                      (p) => p.id != currentUser?.id,
                      orElse: () => _chat!.participants.first,
                    );

                final isPending = _chat?.status == 'pending' && _chat?.requestedBy != currentUser?.id;

                return Column(
                  children: [
                    // Pinned Message Banner below AppBar
                    PinnedMessageBanner(
                      pinnedMessages: pinnedMessages,
                      onTap: () => _showPinnedMessagesSheet(pinnedMessages),
                    ),

                    // Messages List
                    Expanded(
                      child: ListView.builder(
                        controller: _scrollController,
                        reverse: true,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        itemCount: messages.length + (typingUsers.isNotEmpty ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (typingUsers.isNotEmpty && index == 0) {
                            return Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${otherParticipant?.fullName ?? AppStrings.chatSomeone} ${AppStrings.chatIsTyping}',
                                  style: const TextStyle(
                                    color: Colors.white54,
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            );
                          }

                          final messageIndex = typingUsers.isNotEmpty ? index - 1 : index;
                          final message = messages[messageIndex];
                          final isOldestInList = messageIndex == messages.length - 1;
                          final showDateHeader = isOldestInList ||
                              !_isSameDay(message.createdAt, messages[messageIndex + 1].createdAt);

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (showDateHeader) _DateSeparatorPill(date: message.createdAt),
                              MessageTile(
                                message: message,
                                currentUser: currentUser,
                                onLongPress: () => _showReactions(context, message),
                                onReplyTap: () => setState(() => _replyingTo = message),
                              ),
                            ],
                          );
                        },
                      ),
                    ),

                    // Bottom Area (Input or Pending Request Banner)
                    if (isPending)
                      ChatPendingRequestBanner(
                        onDecline: () {
                          context.read<ChatBloc>().add(DeclineMessageRequestRequested(chatId: _activeChatId!));
                          Navigator.pop(context);
                        },
                        onAccept: () {
                          setState(() {
                            if (_chat != null) {
                              _chat = _chat!.copyWith(status: 'accepted');
                            }
                          });
                          context.read<ChatBloc>().add(AcceptMessageRequestRequested(chatId: _activeChatId!));
                        },
                      )
                    else
                      ChatInputArea(
                        controller: _messageController,
                        onTextChanged: _onTextChanged,
                        onPickMedia: _pickAndSendMedia,
                        onSendMessage: _sendMessage,
                        onSendVoice: _sendVoiceNote,
                        notificationMode: notificationMode,
                        onToggleNotification: () => _toggleNotificationMode(notificationMode),
                        replyingTo: _replyingTo,
                        currentUserId: currentUser?.id,
                        onCancelReply: () => setState(() => _replyingTo = null),
                      ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    final localA = a.toLocal();
    final localB = b.toLocal();
    return localA.year == localB.year && localA.month == localB.month && localA.day == localB.day;
  }
}

class _DateSeparatorPill extends StatelessWidget {
  final DateTime date;

  const _DateSeparatorPill({required this.date});

  String _formatDateLabel() {
    final local = date.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDay = DateTime(local.year, local.month, local.day);
    final diff = today.difference(msgDay).inDays;

    if (diff == 0) return 'TODAY';
    if (diff == 1) return 'YESTERDAY';

    const months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    final base = '${months[local.month - 1]} ${local.day}';
    return local.year == now.year ? base : '$base, ${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 14),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.10)),
          ),
          child: Text(
            _formatDateLabel(),
            style: TextStyle(
              color: Colors.white.withOpacity(0.65),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.9,
            ),
          ),
        ),
      ),
    );
  }
}
