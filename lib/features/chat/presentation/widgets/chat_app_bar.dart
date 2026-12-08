import 'package:flutter/material.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/chat/domain/entities/chat.dart';

class ChatAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Chat? chat;
  final User? currentUser;
  final VoidCallback onBackPressed;
  final VoidCallback? onPinPressed;
  final int pinnedCount;

  const ChatAppBar({
    super.key,
    required this.chat,
    required this.currentUser,
    required this.onBackPressed,
    this.onPinPressed,
    this.pinnedCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    ChatParticipant? otherParticipant;

    if (chat != null && chat!.participants.isNotEmpty) {
      otherParticipant = chat!.participants.cast<ChatParticipant>().firstWhere(
            (p) => p.id != currentUser?.id,
            orElse: () => chat!.participants.first,
          );
    }

    final displayName = otherParticipant == null
        ? AppStrings.chatLoading
        : (otherParticipant.fullName.isNotEmpty ? otherParticipant.fullName : otherParticipant.username);
    final usernameHandle = otherParticipant != null && otherParticipant.username.isNotEmpty
        ? '@${otherParticipant.username}'
        : '';
    final isOnline = otherParticipant?.isOnline ?? false;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A).withOpacity(0.92),
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.08), width: 1),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: kToolbarHeight + 8,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                // Circular outlined back button
                InkWell(
                  onTap: onBackPressed,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.05),
                      border: Border.all(color: Colors.white.withOpacity(0.14)),
                    ),
                    child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                  ),
                ),
                const SizedBox(width: 12),
                if (otherParticipant == null)
                  const Expanded(
                    child: Text(
                      AppStrings.chatLoading,
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  )
                else ...[
                  Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(1.5),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isOnline ? const Color(0xFF10B981) : Colors.white.withOpacity(0.18),
                            width: 1.5,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 19,
                          backgroundColor: const Color(0xFF6366F1).withOpacity(0.2),
                          backgroundImage: otherParticipant.profilePicture.isNotEmpty
                              ? NetworkImage(otherParticipant.profilePicture)
                              : null,
                          child: otherParticipant.profilePicture.isEmpty
                              ? Text(
                                  displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                      ),
                      if (isOnline)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 11,
                            height: 11,
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981),
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFF0F172A), width: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Text(
                              (isOnline ? AppStrings.chatOnline : AppStrings.chatOffline).toUpperCase(),
                              style: TextStyle(
                                color: isOnline ? const Color(0xFF10B981) : Colors.white.withOpacity(0.45),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                              ),
                            ),
                            if (usernameHandle.isNotEmpty) ...[
                              Text(
                                '  •  ',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.35),
                                  fontSize: 10.5,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  usernameHandle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.55),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (onPinPressed != null) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: onPinPressed,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: pinnedCount > 0
                              ? const Color(0xFF6366F1).withOpacity(0.18)
                              : Colors.white.withOpacity(0.05),
                          border: Border.all(
                            color: pinnedCount > 0
                                ? const Color(0xFF818CF8).withOpacity(0.5)
                                : Colors.white.withOpacity(0.14),
                          ),
                        ),
                        child: Icon(
                          pinnedCount > 0 ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                          color: pinnedCount > 0 ? const Color(0xFF818CF8) : Colors.white70,
                          size: 19,
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 9);
}
