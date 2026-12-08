import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/chat/data/models/chat_model.dart';
import 'package:vagabond/features/chat/domain/entities/chat.dart';
import 'package:vagabond/features/chat/presentation/widgets/chat_app_bar.dart';
import 'package:vagabond/features/chat/presentation/widgets/chat_input_area.dart';
import 'package:vagabond/features/chat/presentation/widgets/message_tile.dart';
import 'package:vagabond/features/chat/presentation/widgets/pinned_message_banner.dart';

void main() {
  const currentUser = User(
    id: 'u1',
    username: 'soumi',
    email: 'soumi@example.com',
    fullName: 'Soumi Samanta',
    accountType: 'personal',
    bio: '',
    profilePictureUrl: '',
    coverPhotoUrl: '',
    location: '',
    website: '',
    followersCount: 0,
    followingCount: 0,
    postsCount: 0,
    isVerified: false,
    isEmailVerified: true,
    isPrivate: false,
    createdAt: '2026-01-01',
  );

  const otherParticipant = ChatParticipant(
    id: 'u2',
    username: 'elena.roams',
    fullName: 'Elena Vance',
    profilePicture: '',
    isOnline: true,
  );

  const meParticipant = ChatParticipant(
    id: 'u1',
    username: 'soumi',
    fullName: 'Soumi Samanta',
    profilePicture: '',
    isOnline: true,
  );

  testWidgets('ChatAppBar shows participant name, status, handle, and pin button', (tester) async {
    var pinTapped = false;
    final chat = Chat(
      id: 'c1',
      participants: const [meParticipant, otherParticipant],
      status: 'accepted',
      unreadCount: const {},
      lastMessageTime: DateTime(2026, 12, 8, 10, 0),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: ChatAppBar(
            chat: chat,
            currentUser: currentUser,
            onBackPressed: () {},
            pinnedCount: 1,
            onPinPressed: () => pinTapped = true,
          ),
        ),
      ),
    );

    expect(find.text('Elena Vance'), findsOneWidget);
    expect(find.text('ONLINE'), findsOneWidget);
    expect(find.text('@elena.roams'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.push_pin_rounded));
    expect(pinTapped, isTrue);
  });

  testWidgets('PinnedMessageBanner displays preview and pin count', (tester) async {
    final pinned = Message(
      id: 'm1',
      chatId: 'c1',
      sender: otherParticipant,
      messageType: 'text',
      text: "Let's catch up on Saturday evening",
      reactions: const [],
      isRead: true,
      isDeleted: false,
      isPinned: true,
      createdAt: DateTime(2026, 12, 8, 10, 25),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PinnedMessageBanner(
            pinnedMessages: [pinned],
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('1 PIN'), findsOneWidget);
    expect(find.byIcon(Icons.push_pin_outlined), findsOneWidget);
  });

  testWidgets('MessageTile renders quoted reply, sender labels, reactions, and reply callback', (tester) async {
    var replyTapped = false;
    final incoming = Message(
      id: 'm1',
      chatId: 'c1',
      sender: otherParticipant,
      messageType: 'text',
      text: 'Hey! Did you finish that book?',
      reactions: const [],
      isRead: true,
      isDeleted: false,
      createdAt: DateTime(2026, 12, 8, 10, 14),
    );

    final outgoing = Message(
      id: 'm2',
      chatId: 'c1',
      sender: meParticipant,
      messageType: 'text',
      text: 'Finished it this morning!',
      replyTo: const MessageReply(
        id: 'm1',
        sender: otherParticipant,
        messageType: 'text',
        text: 'Hey! Did you finish that book?',
      ),
      reactions: const [
        MessageReaction(userId: 'u2', username: 'elena.roams', fullName: 'Elena Vance', emoji: '❤️'),
      ],
      isRead: true,
      isDeleted: false,
      isPinned: true,
      createdAt: DateTime(2026, 12, 8, 10, 18),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              MessageTile(
                message: incoming,
                currentUser: currentUser,
                onLongPress: () {},
                onReplyTap: () => replyTapped = true,
              ),
              MessageTile(message: outgoing, currentUser: currentUser, onLongPress: () {}),
            ],
          ),
        ),
      ),
    );

    expect(find.text('ELENA VANCE'), findsOneWidget);
    expect(find.text('YOU'), findsOneWidget);
    expect(find.text('Elena Vance: "Hey! Did you finish that book?"'), findsOneWidget);
    expect(find.text('Finished it this morning!'), findsOneWidget);
    expect(find.text('❤️'), findsOneWidget);
    expect(find.byIcon(Icons.done_all), findsOneWidget);
    expect(find.byIcon(Icons.push_pin_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.reply_rounded).first);
    expect(replyTapped, isTrue);
  });

  testWidgets('ChatInputArea triggers media, notification toggle, reply cancel, and send', (tester) async {
    final controller = TextEditingController();
    var mediaTapped = false;
    var sendTapped = false;
    var notifyTapped = false;
    var cancelReplyTapped = false;

    final replyTarget = Message(
      id: 'm1',
      chatId: 'c1',
      sender: otherParticipant,
      messageType: 'text',
      text: 'Original message',
      reactions: const [],
      isRead: true,
      isDeleted: false,
      createdAt: DateTime(2026, 12, 8, 10, 14),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: ChatInputArea(
              controller: controller,
              onTextChanged: (_) {},
              onPickMedia: () => mediaTapped = true,
              onSendMessage: () => sendTapped = true,
              onSendVoice: (_, _, _) {},
              notificationMode: 'normal',
              onToggleNotification: () => notifyTapped = true,
              replyingTo: replyTarget,
              currentUserId: currentUser.id,
              onCancelReply: () => cancelReplyTapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Replying to Elena Vance'), findsOneWidget);
    expect(find.text('Voice'), findsOneWidget);
    expect(find.text('Normal'), findsOneWidget);

    await tester.tap(find.text('Photo'));
    expect(mediaTapped, isTrue);

    await tester.tap(find.text('Normal'));
    expect(notifyTapped, isTrue);

    await tester.tap(find.byIcon(Icons.close_rounded));
    expect(cancelReplyTapped, isTrue);

    await tester.tap(find.byIcon(Icons.send_rounded));
    expect(sendTapped, isTrue);
  });

  testWidgets('MessageModel parses replyTo, isPinned, audio duration/waveform, and ignores null media', (tester) async {
    final textMsg = MessageModel.fromJson({
      '_id': 'm-null-media',
      'chat': 'c1',
      'sender': {'_id': 'u2', 'username': 'subrata_das', 'fullName': 'Subrata Das'},
      'messageType': 'text',
      'text': 'bshdi',
      'media': {'public_id': null, 'url': null, 'type': null},
      'reactions': [],
      'isRead': true,
      'isDeleted': false,
      'isPinned': true,
      'replyTo': {
        '_id': 'm-orig',
        'text': 'Hello!',
        'messageType': 'text',
        'sender': {'_id': 'u1', 'username': 'soumi', 'fullName': 'Soumi Samanta'},
      },
      'createdAt': '2026-12-07T17:47:21.729Z',
    });

    expect(textMsg.media, isNull);
    expect(textMsg.isPinned, isTrue);
    expect(textMsg.replyTo?.text, 'Hello!');
    expect(textMsg.replyTo?.sender.fullName, 'Soumi Samanta');

    final audioMsg = MessageModel.fromJson({
      '_id': 'm-audio',
      'chat': 'c1',
      'sender': {'_id': 'u2', 'username': 'elena', 'fullName': 'Elena Vance'},
      'messageType': 'audio',
      'text': '',
      'media': {
        'public_id': 'p1',
        'url': 'https://example.com/voice.m4a',
        'type': 'audio',
        'duration': 24,
        'waveform': [0.2, 0.8, 0.5],
      },
      'reactions': [],
      'isRead': false,
      'isDeleted': false,
      'createdAt': '2026-12-07T17:47:21.729Z',
    });

    expect(audioMsg.media?.type, 'audio');
    expect(audioMsg.media?.duration, 24);
    expect(audioMsg.media?.waveform, [0.2, 0.8, 0.5]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessageTile(message: textMsg, currentUser: currentUser, onLongPress: () {}),
        ),
      ),
    );

    expect(find.text('bshdi'), findsOneWidget);
    expect(find.byIcon(Icons.error), findsNothing);
  });
}
