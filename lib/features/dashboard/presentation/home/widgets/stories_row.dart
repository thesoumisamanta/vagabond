import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vagabond/features/dashboard/presentation/home/widgets/story_viewer.dart';
import 'package:vagabond/features/story/domain/entities/story.dart';
import 'package:vagabond/features/story/presentation/bloc/story_bloc.dart';
import 'package:vagabond/features/story/presentation/bloc/story_event.dart';
import 'package:vagabond/features/story/presentation/bloc/story_state.dart';

class StoriesRow extends StatelessWidget {
  final StoryState state;

  /// Darker orange ring for stories not yet viewed by the logged-in user.
  static const List<Color> unviewedRingColors = [
    Color(0xFFC2410C),
    Color(0xFFEA580C),
  ];

  /// Lighter orange ring for stories already viewed by the logged-in user.
  static const Color viewedRingColor = Color.fromARGB(255, 73, 68, 62);

  const StoriesRow({super.key, required this.state});

  Future<void> _openCreateStory(BuildContext context) async {
    final result = await context.push('/create-story');
    if (result == true && context.mounted) {
      context.read<StoryBloc>().add(const GetFollowingStoriesRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AuthBloc>().currentUser;
    final currentUserId = currentUser?.id;

    UserStories? myStories;
    var otherUserStories = <UserStories>[];

    if (state is StoryLoaded) {
      final allStories = (state as StoryLoaded).userStories;
      for (final item in allStories) {
        if (currentUserId != null && currentUserId.isNotEmpty && item.user.id == currentUserId) {
          if (item.stories.isNotEmpty) {
            myStories = item;
          }
        } else if (item.stories.isNotEmpty) {
          otherUserStories.add(item);
        }
      }
    }

    final myHasStories = myStories != null && myStories.stories.isNotEmpty;
    final myHasUnviewed = myStories?.stories.any((s) => !s.hasViewed) ?? false;
    final myAvatarUrl = (myStories?.user.profilePictureUrl.isNotEmpty ?? false)
        ? myStories!.user.profilePictureUrl
        : (currentUser?.profilePictureUrl ?? '');
    final myInitial = (currentUser != null && currentUser.fullName.isNotEmpty)
        ? currentUser.fullName[0].toUpperCase()
        : 'U';

    return Container(
      height: 104,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          // Top-left logged-in user's story / Add Story item
          _StoryAvatarItem(
            label: AppStrings.homeYourStory,
            imageUrl: myAvatarUrl,
            fallbackInitial: myInitial,
            hasStories: myHasStories,
            hasUnviewed: myHasUnviewed,
            showAddBadge: true,
            labelColor: Colors.white70,
            onTap: () {
              if (myStories != null && myStories.stories.isNotEmpty) {
                _showStoryViewer(context, myStories);
              } else {
                _openCreateStory(context);
              }
            },
            onAddTap: () => _openCreateStory(context),
          ),

          // Following users' stories (excluding logged-in user to prevent duplicate)
          if (state is StoryLoading)
            ...List.generate(
              4,
              (index) => Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.05)),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 45,
                      height: 10,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: Colors.white.withOpacity(0.05),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (state is StoryLoaded)
            ...otherUserStories.map((userStory) {
              final hasUnviewed = userStory.stories.any((s) => !s.hasViewed);
              final initial = userStory.user.fullName.isNotEmpty
                  ? userStory.user.fullName[0].toUpperCase()
                  : 'U';
              return _StoryAvatarItem(
                label: userStory.user.username,
                imageUrl: userStory.user.profilePictureUrl,
                fallbackInitial: initial,
                hasStories: true,
                hasUnviewed: hasUnviewed,
                showAddBadge: false,
                labelColor: Colors.white,
                onTap: () => _showStoryViewer(context, userStory),
              );
            }),
        ],
      ),
    );
  }

  void _showStoryViewer(BuildContext context, UserStories userStories) {
    final storyBloc = context.read<StoryBloc>();
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: AppStrings.homeStoryViewerBarrierLabel,
      barrierColor: Colors.black.withOpacity(0.9),
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (dialogContext, anim1, anim2) {
        return BlocProvider.value(
          value: storyBloc,
          child: StoryViewer(userStories: userStories),
        );
      },
    ).then((_) {
      if (context.mounted) {
        storyBloc.add(const GetFollowingStoriesRequested());
      }
    });
  }
}

class _StoryAvatarItem extends StatelessWidget {
  final String label;
  final String imageUrl;
  final String fallbackInitial;
  final bool hasStories;
  final bool hasUnviewed;
  final bool showAddBadge;
  final Color labelColor;
  final VoidCallback onTap;
  final VoidCallback? onAddTap;

  const _StoryAvatarItem({
    required this.label,
    required this.imageUrl,
    required this.fallbackInitial,
    required this.hasStories,
    required this.hasUnviewed,
    required this.showAddBadge,
    required this.labelColor,
    required this.onTap,
    this.onAddTap,
  });

  BoxDecoration _ringDecoration() {
    if (!hasStories) {
      return BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withOpacity(0.15), width: 1.5),
      );
    }
    if (hasUnviewed) {
      return const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: StoriesRow.unviewedRingColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      );
    }
    return BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: StoriesRow.viewedRingColor, width: 1.8),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: Column(
        children: [
          Stack(
            children: [
              GestureDetector(
                onTap: onTap,
                child: Container(
                  padding: EdgeInsets.all(hasStories && hasUnviewed ? 2.5 : 2),
                  decoration: _ringDecoration(),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(color: Color(0xFF0F172A), shape: BoxShape.circle),
                    child: CircleAvatar(
                      radius: 26,
                      backgroundColor: Colors.white.withOpacity(0.05),
                      backgroundImage: imageUrl.isNotEmpty ? CachedNetworkImageProvider(imageUrl) : null,
                      child: imageUrl.isEmpty
                          ? Text(
                              fallbackInitial,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
              if (showAddBadge)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: onAddTap ?? onTap,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(color: Color(0xFF6366F1), shape: BoxShape.circle),
                      child: const Icon(Icons.add, color: Colors.white, size: 14),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: TextStyle(color: labelColor, fontSize: 11),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
