import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/chat/domain/entities/chat.dart';
import 'package:vagabond/features/chat/presentation/widgets/voice_message_player.dart';
import 'package:vagabond/features/dashboard/presentation/home/widgets/video_player_widget.dart';

class MessageTile extends StatelessWidget {
  final Message message;
  final User? currentUser;
  final VoidCallback onLongPress;
  final VoidCallback? onReplyTap;

  const MessageTile({
    super.key,
    required this.message,
    required this.currentUser,
    required this.onLongPress,
    this.onReplyTap,
  });

  String _replyPreview(MessageReply reply) {
    if (reply.isDeleted) return 'This message was unsent';
    if (reply.text.trim().isNotEmpty) return reply.text.trim();
    if (reply.media?.type == 'audio') return 'Voice message';
    if (reply.media?.type == 'video') return 'Video';
    if (reply.media != null) return 'Photo';
    return 'Message';
  }

  @override
  Widget build(BuildContext context) {
    final isMe = message.sender.id == currentUser?.id;
    final senderLabel = isMe
        ? 'YOU'
        : (message.sender.fullName.isNotEmpty
            ? message.sender.fullName.toUpperCase()
            : message.sender.username.toUpperCase());

    final accentColor = isMe ? const Color(0xFF6366F1) : const Color(0xFF06B6D4);
    final cardColor = isMe
        ? const Color(0xFF6366F1).withOpacity(0.11)
        : Colors.white.withOpacity(0.045);
    final borderColor = isMe
        ? const Color(0xFF6366F1).withOpacity(0.28)
        : Colors.white.withOpacity(0.09);

    return GestureDetector(
      onLongPress: onLongPress,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 3.5,
                  color: accentColor,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Card Header: Sender Label + Pin + Timestamp / Read Status + Reply
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      senderLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isMe ? const Color(0xFF818CF8) : const Color(0xFF22D3EE),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.9,
                                      ),
                                    ),
                                  ),
                                  if (message.isPinned) ...[
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.push_pin_rounded,
                                      size: 12,
                                      color: Color(0xFF818CF8),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Text(
                              _formatTime(message.createdAt),
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.50),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                            if (isMe) ...[
                              const SizedBox(width: 5),
                              Icon(
                                Icons.done_all,
                                size: 14,
                                color: message.isRead ? const Color(0xFF818CF8) : Colors.white38,
                              ),
                            ],
                            if (!message.isDeleted) ...[
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: onReplyTap ?? onLongPress,
                                behavior: HitTestBehavior.opaque,
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: Icon(
                                    Icons.reply_rounded,
                                    size: 15,
                                    color: Colors.white.withOpacity(0.5),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),

                        // Quoted reply box (matching reference screenshot)
                        if (message.replyTo != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.white.withOpacity(0.10)),
                            ),
                            child: Text(
                              '${message.replyTo!.sender.id == currentUser?.id ? 'You' : (message.replyTo!.sender.fullName.isNotEmpty ? message.replyTo!.sender.fullName : message.replyTo!.sender.username)}: "${_replyPreview(message.replyTo!)}"',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.65),
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 8),

                        // Message text
                        if (message.text.isNotEmpty)
                          Text(
                            message.text,
                            style: TextStyle(
                              color: message.isDeleted ? Colors.white38 : Colors.white.withOpacity(0.95),
                              fontSize: 14.5,
                              height: 1.45,
                              fontStyle: message.isDeleted ? FontStyle.italic : FontStyle.normal,
                            ),
                          ),

                        // Media attachment (Voice / Video / Image)
                        if (message.media != null && message.media!.url.isNotEmpty) ...[
                          if (message.text.isNotEmpty) const SizedBox(height: 10),
                          if (message.media!.type == 'audio')
                            VoiceMessagePlayer(
                              url: message.media!.url,
                              durationSeconds: message.media!.duration,
                              waveform: message.media!.waveform,
                              accentColor: accentColor,
                            )
                          else
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: message.media!.type == 'video'
                                  ? SizedBox(
                                      height: 200,
                                      width: double.infinity,
                                      child: VideoPlayerWidget(url: message.media!.url),
                                    )
                                  : CachedNetworkImage(
                                      imageUrl: message.media!.url,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => const SizedBox(
                                        height: 160,
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
                                          ),
                                        ),
                                      ),
                                      errorWidget: (context, url, error) => const SizedBox(
                                        height: 100,
                                        child: Center(child: Icon(Icons.error, color: Colors.white54)),
                                      ),
                                    ),
                            ),
                        ],

                        // Reactions pills
                        if (message.reactions.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: message.reactions.map((r) {
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white.withOpacity(0.10)),
                                ),
                                child: Text(r.emoji, style: const TextStyle(fontSize: 12)),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final localTime = time.toLocal();
    final hour24 = localTime.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = (hour24 % 12 == 0 ? 12 : hour24 % 12).toString();
    final minute = localTime.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }
}
