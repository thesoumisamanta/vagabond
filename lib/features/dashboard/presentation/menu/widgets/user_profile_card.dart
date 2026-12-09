import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/core/widgets/glass_card.dart';
import 'package:vagabond/features/story/presentation/widgets/story_ring_avatar.dart';

class UserProfileCard extends StatelessWidget {
  final User user;

  const UserProfileCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final storyStatus = resolveUserStoryStatusSafe(context, userId: user.id);

    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          StoryRingAvatar(
            imageUrl: user.profilePictureUrl,
            fallbackInitial: user.fullName,
            radius: 26,
            hasActiveStory: storyStatus.hasActiveStory,
            hasUnviewedStory: storyStatus.hasUnviewedStory,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.fullName,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text('@${user.username}', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.5))),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right, color: Colors.white54),
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
    );
  }
}
