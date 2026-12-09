import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/core/di/injection_container.dart';
import 'package:vagabond/features/dashboard/presentation/home/widgets/stories_row.dart';
import 'package:vagabond/features/dashboard/presentation/home/widgets/story_viewer.dart';
import 'package:vagabond/features/story/domain/entities/story.dart';
import 'package:vagabond/features/story/domain/repositories/story_repository.dart';
import 'package:vagabond/features/story/presentation/bloc/story_bloc.dart';
import 'package:vagabond/features/story/presentation/bloc/story_event.dart';

/// Resolves live story ring status from [StoryBloc] when available, falling back
/// to flags returned by search/feed/profile endpoints.
({bool hasActiveStory, bool hasUnviewedStory}) resolveUserStoryStatusSafe(
  BuildContext context, {
  required String userId,
  bool fallbackHasActiveStory = false,
  bool fallbackHasUnviewedStory = false,
}) {
  try {
    final storyBloc = context.watch<StoryBloc>();
    return storyBloc.resolveUserStoryStatus(
      userId,
      fallbackHasActiveStory: fallbackHasActiveStory,
      fallbackHasUnviewedStory: fallbackHasUnviewedStory,
    );
  } catch (_) {
    return (
      hasActiveStory: fallbackHasActiveStory,
      hasUnviewedStory: fallbackHasUnviewedStory,
    );
  }
}

/// Opens [StoryViewer] for [storyUser], fetching active public/followed stories
/// on demand if not already cached in [StoryBloc].
Future<void> openUserStoriesViewer(
  BuildContext context, {
  required StoryUser storyUser,
  VoidCallback? onNoStories,
  VoidCallback? onClosed,
}) async {
  StoryBloc? rootStoryBloc;
  try {
    rootStoryBloc = context.read<StoryBloc>();
  } catch (_) {}

  List<Story> stories = rootStoryBloc?.cachedStoriesForUser(storyUser.id) ?? [];
  if (stories.isEmpty) {
    try {
      stories = await sl<StoryRepository>().getUserActiveStories(userId: storyUser.id);
    } catch (_) {
      stories = const [];
    }
  }

  if (!context.mounted) return;
  if (stories.isEmpty) {
    onNoStories?.call();
    return;
  }

  final ownsLocalBloc = rootStoryBloc == null;
  final viewerStoryBloc = rootStoryBloc ?? sl<StoryBloc>();

  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: AppStrings.homeStoryViewerBarrierLabel,
    barrierColor: Colors.black.withOpacity(0.9),
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (dialogContext, anim1, anim2) {
      return BlocProvider<StoryBloc>.value(
        value: viewerStoryBloc,
        child: StoryViewer(
          userStories: UserStories(user: storyUser, stories: stories),
        ),
      );
    },
  );

  if (ownsLocalBloc) {
    await viewerStoryBloc.close();
  } else if (context.mounted) {
    rootStoryBloc.add(const GetFollowingStoriesRequested());
  }
  onClosed?.call();
}

/// Circular profile avatar that displays the story highlight ring whenever a
/// user has active stories, matching the unviewed/viewed colors used on Home.
class StoryRingAvatar extends StatelessWidget {
  final String imageUrl;
  final String fallbackInitial;
  final double radius;
  final bool hasActiveStory;
  final bool hasUnviewedStory;
  final Color defaultBorderColor;
  final double defaultBorderWidth;
  final VoidCallback? onTap;

  const StoryRingAvatar({
    super.key,
    required this.imageUrl,
    required this.fallbackInitial,
    required this.radius,
    this.hasActiveStory = false,
    this.hasUnviewedStory = false,
    this.defaultBorderColor = const Color(0xFF6366F1),
    this.defaultBorderWidth = 1.5,
    this.onTap,
  });

  BoxDecoration _ringDecoration() {
    if (hasUnviewedStory) {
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
      border: Border.all(color: StoriesRow.viewedRingColor, width: 2.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final circleAvatar = CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFF6366F1).withOpacity(0.2),
      backgroundImage: imageUrl.isNotEmpty ? CachedNetworkImageProvider(imageUrl) : null,
      child: imageUrl.isEmpty
          ? Text(
              fallbackInitial.isNotEmpty ? fallbackInitial[0].toUpperCase() : 'U',
              style: TextStyle(
                fontSize: radius * 0.72,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            )
          : null,
    );

    final Widget avatar = hasActiveStory
        ? Container(
            padding: EdgeInsets.all(hasUnviewedStory ? 2.5 : 2.0),
            decoration: _ringDecoration(),
            child: Container(
              padding: const EdgeInsets.all(1.5),
              decoration: const BoxDecoration(
                color: Color(0xFF0F172A),
                shape: BoxShape.circle,
              ),
              child: circleAvatar,
            ),
          )
        : circleAvatar;

    if (onTap == null) return avatar;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: avatar,
    );
  }
}
