import 'package:flutter/material.dart';
import 'package:vagabond/features/chat/domain/entities/chat.dart';

class PinnedMessageBanner extends StatelessWidget {
  final List<Message> pinnedMessages;
  final VoidCallback onTap;

  const PinnedMessageBanner({
    super.key,
    required this.pinnedMessages,
    required this.onTap,
  });

  String _previewText(Message msg) {
    if (msg.text.trim().isNotEmpty) return msg.text.trim();
    if (msg.media?.type == 'audio') return 'Voice message';
    if (msg.media?.type == 'video') return 'Video';
    if (msg.media != null) return 'Photo';
    return 'Pinned message';
  }

  @override
  Widget build(BuildContext context) {
    if (pinnedMessages.isEmpty) return const SizedBox.shrink();

    final latestPin = pinnedMessages.first;
    final count = pinnedMessages.length;
    final countLabel = count == 1 ? '1 PIN' : '$count PINS';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A).withOpacity(0.82),
            border: Border(
              bottom: BorderSide(color: Colors.white.withOpacity(0.08), width: 1),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.push_pin_outlined, size: 16, color: Color(0xFF818CF8)),
              const SizedBox(width: 8),
              Expanded(
                child: RichText(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: 'Pinned: ',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextSpan(
                        text: '"${_previewText(latestPin)}"',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.65),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                countLabel,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.55),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
