import 'package:flutter/material.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/features/search/domain/entities/search_user.dart';
import 'package:vagabond/features/story/domain/entities/story.dart';
import 'package:vagabond/features/story/presentation/widgets/story_ring_avatar.dart';

class UserListItem extends StatelessWidget {
  final SearchUser user;
  final VoidCallback onTap;
  final VoidCallback? onAvatarTap;
  final bool isCurrentUser;

  const UserListItem({
    super.key,
    required this.user,
    required this.onTap,
    this.onAvatarTap,
    this.isCurrentUser = false,
  });

  @override
  Widget build(BuildContext context) {
    final storyStatus = resolveUserStoryStatusSafe(
      context,
      userId: user.id,
      fallbackHasActiveStory: user.hasActiveStory,
      fallbackHasUnviewedStory: user.hasUnviewedStory,
    );

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.02),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.06), width: 1),
        ),
        child: ListTile(
          leading: StoryRingAvatar(
            imageUrl: user.profilePicture,
            fallbackInitial: user.fullName,
            radius: 22,
            hasActiveStory: storyStatus.hasActiveStory,
            hasUnviewedStory: storyStatus.hasUnviewedStory,
            defaultBorderColor: Colors.white.withOpacity(0.15),
            defaultBorderWidth: 1.2,
            onTap: storyStatus.hasActiveStory
                ? (onAvatarTap ??
                    () => openUserStoriesViewer(
                          context,
                          storyUser: StoryUser(
                            id: user.id,
                            username: user.username,
                            fullName: user.fullName,
                            profilePictureUrl: user.profilePicture,
                            accountType: user.accountType,
                            isVerified: user.isVerified,
                          ),
                          onNoStories: onTap,
                        ))
                : onTap,
          ),
          title: Row(
            children: [
              Text(
                user.username,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              if (user.isVerified) ...[
                const SizedBox(width: 4),
                const Icon(Icons.verified, color: Color(0xFF6366F1), size: 14),
              ],
            ],
          ),
          subtitle: Text(
            isCurrentUser ? AppStrings.searchCurrentUserLabel : user.fullName,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          trailing: Icon(Icons.chevron_right, color: Colors.white.withOpacity(0.4)),
        ),
      ),
    );
  }
}
