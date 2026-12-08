class ChatParticipant {
  final String id;
  final String username;
  final String fullName;
  final String profilePicture;
  final bool isOnline;
  final DateTime? lastSeen;

  const ChatParticipant({
    required this.id,
    required this.username,
    required this.fullName,
    required this.profilePicture,
    required this.isOnline,
    this.lastSeen,
  });
}

class MessageMedia {
  final String publicId;
  final String url;
  final String type;
  final int? duration;
  final List<double> waveform;

  const MessageMedia({
    required this.publicId,
    required this.url,
    required this.type,
    this.duration,
    this.waveform = const [],
  });
}

class MessageReaction {
  final String userId;
  final String username;
  final String fullName;
  final String emoji;

  const MessageReaction({
    required this.userId,
    required this.username,
    required this.fullName,
    required this.emoji,
  });
}

class MessageReply {
  final String id;
  final ChatParticipant sender;
  final String messageType;
  final String text;
  final MessageMedia? media;
  final bool isDeleted;

  const MessageReply({
    required this.id,
    required this.sender,
    required this.messageType,
    required this.text,
    this.media,
    this.isDeleted = false,
  });
}

class Message {
  final String id;
  final String chatId;
  final ChatParticipant sender;
  final String messageType;
  final String text;
  final MessageMedia? media;
  final MessageReply? replyTo;
  final String? sharedPostId;
  final String? sharedStoryId;
  final List<MessageReaction> reactions;
  final bool isRead;
  final bool isDeleted;
  final bool isPinned;
  final DateTime createdAt;

  const Message({
    required this.id,
    required this.chatId,
    required this.sender,
    required this.messageType,
    required this.text,
    this.media,
    this.replyTo,
    this.sharedPostId,
    this.sharedStoryId,
    required this.reactions,
    required this.isRead,
    required this.isDeleted,
    this.isPinned = false,
    required this.createdAt,
  });

  Message copyWith({
    ChatParticipant? sender,
    String? text,
    MessageMedia? media,
    bool clearMedia = false,
    MessageReply? replyTo,
    String? sharedPostId,
    bool clearSharedPostId = false,
    String? sharedStoryId,
    bool clearSharedStoryId = false,
    List<MessageReaction>? reactions,
    bool? isRead,
    bool? isDeleted,
    bool? isPinned,
  }) {
    return Message(
      id: id,
      chatId: chatId,
      sender: sender ?? this.sender,
      messageType: messageType,
      text: text ?? this.text,
      media: clearMedia ? null : (media ?? this.media),
      replyTo: replyTo ?? this.replyTo,
      sharedPostId: clearSharedPostId ? null : (sharedPostId ?? this.sharedPostId),
      sharedStoryId: clearSharedStoryId ? null : (sharedStoryId ?? this.sharedStoryId),
      reactions: reactions ?? this.reactions,
      isRead: isRead ?? this.isRead,
      isDeleted: isDeleted ?? this.isDeleted,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt,
    );
  }
}

class Chat {
  final String id;
  final List<ChatParticipant> participants;
  final String status;
  final String? requestedBy;
  final Map<String, int> unreadCount;
  final DateTime lastMessageTime;
  final Message? lastMessage;
  final String notificationMode;
  final List<Message> pinnedMessages;

  const Chat({
    required this.id,
    required this.participants,
    required this.status,
    this.requestedBy,
    required this.unreadCount,
    required this.lastMessageTime,
    this.lastMessage,
    this.notificationMode = 'normal',
    this.pinnedMessages = const [],
  });

  bool get isMuted => notificationMode == 'muted';

  Chat copyWith({
    String? status,
    Map<String, int>? unreadCount,
    DateTime? lastMessageTime,
    Message? lastMessage,
    String? notificationMode,
    List<Message>? pinnedMessages,
  }) {
    return Chat(
      id: id,
      participants: participants,
      status: status ?? this.status,
      requestedBy: requestedBy,
      unreadCount: unreadCount ?? this.unreadCount,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      lastMessage: lastMessage ?? this.lastMessage,
      notificationMode: notificationMode ?? this.notificationMode,
      pinnedMessages: pinnedMessages ?? this.pinnedMessages,
    );
  }
}

class ChatMessagesBundle {
  final List<Message> messages;
  final List<Message> pinnedMessages;
  final String notificationMode;
  final bool hasMore;

  const ChatMessagesBundle({
    required this.messages,
    this.pinnedMessages = const [],
    this.notificationMode = 'normal',
    this.hasMore = false,
  });
}
