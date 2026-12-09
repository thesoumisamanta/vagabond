import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vagabond/features/post/domain/entities/post.dart';
import 'package:vagabond/features/post/presentation/bloc/post_bloc.dart';
import 'package:vagabond/features/post/presentation/bloc/post_event.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/features/dashboard/presentation/home/widgets/video_player_widget.dart';
import 'package:vagabond/features/comment/presentation/widgets/comments_sheet.dart';
import 'package:vagabond/features/story/domain/entities/story.dart';
import 'package:vagabond/features/story/presentation/widgets/story_ring_avatar.dart';

class PostCard extends StatefulWidget {
  final Post post;

  const PostCard({super.key, required this.post});

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  int _currentMediaIndex = 0;

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final formattedDate = _formatDate(post.createdAt);

    return GestureDetector(
      onTap: () => context.push('/post/${post.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.08), width: 1),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              color: Colors.white.withOpacity(0.03),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      children: [
                        // Profile Picture (with active story highlighter)
                        Builder(
                          builder: (context) {
                            final storyStatus = resolveUserStoryStatusSafe(
                              context,
                              userId: post.user.id,
                              fallbackHasActiveStory: post.user.hasActiveStory,
                              fallbackHasUnviewedStory: post.user.hasUnviewedStory,
                            );
                            return StoryRingAvatar(
                              imageUrl: post.user.profilePicture,
                              fallbackInitial: post.user.fullName,
                              radius: 18,
                              hasActiveStory: storyStatus.hasActiveStory,
                              hasUnviewedStory: storyStatus.hasUnviewedStory,
                              defaultBorderColor: const Color(0xFF6366F1),
                              defaultBorderWidth: 1,
                              onTap: () {
                                if (storyStatus.hasActiveStory) {
                                  openUserStoriesViewer(
                                    context,
                                    storyUser: StoryUser(
                                      id: post.user.id,
                                      username: post.user.username,
                                      fullName: post.user.fullName,
                                      profilePictureUrl: post.user.profilePicture,
                                      accountType: post.user.accountType,
                                      isVerified: post.user.isVerified,
                                    ),
                                    onNoStories: () => context.push('/profile/${post.user.id}'),
                                  );
                                } else {
                                  context.push('/profile/${post.user.id}');
                                }
                              },
                            );
                          },
                        ),
                        const SizedBox(width: 10),
                        // Username & Location
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => context.push('/profile/${post.user.id}'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      post.user.username,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    if (post.user.isVerified) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.verified, color: Color(0xFF6366F1), size: 14),
                                    ],
                                  ],
                                ),
                                if (post.location.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on, color: Colors.white54, size: 10),
                                      const SizedBox(width: 2),
                                      Expanded(
                                        child: Text(
                                          post.location,
                                          style: const TextStyle(color: Colors.white54, fontSize: 11),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        // More options button (placeholder)
                        IconButton(
                          icon: const Icon(Icons.more_vert, color: Colors.white70),
                          onPressed: () {},
                        ),
                      ],
                    ),
                  ),

                  // Media Content
                  if (post.media.isNotEmpty) ...[
                    AspectRatio(
                      aspectRatio: 1,
                      child: Stack(
                        children: [
                          PageView.builder(
                            itemCount: post.media.length,
                            onPageChanged: (index) {
                              setState(() {
                                _currentMediaIndex = index;
                              });
                            },
                            itemBuilder: (context, index) {
                              final mediaItem = post.media[index];
                              if (mediaItem.type == 'video') {
                                return VideoPlayerWidget(url: mediaItem.url);
                              }
                              return CachedNetworkImage(
                                imageUrl: mediaItem.url,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(
                                  color: Colors.black12,
                                  child: const Center(
                                    child: CircularProgressIndicator(
                                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
                                    ),
                                  ),
                                ),
                                errorWidget: (context, url, error) => Container(
                                  color: Colors.white.withOpacity(0.05),
                                  child: const Center(
                                    child: Icon(Icons.broken_image_outlined, color: Colors.white38, size: 40),
                                  ),
                                ),
                              );
                            },
                          ),
                          // Media Index Indicator (e.g. 1/3)
                          if (post.media.length > 1)
                            Positioned(
                              top: 12,
                              right: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.6),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${_currentMediaIndex + 1}/${post.media.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],

                  // Action Buttons
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                    child: Row(
                      children: [
                        // Like
                        InkWell(
                          onTap: () {
                            context.read<PostBloc>().add(LikePostRequested(id: post.id));
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${post.likesCount}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  post.hasLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
                                  color: post.hasLiked ? const Color(0xFF6366F1) : Colors.white,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Dislike
                        InkWell(
                          onTap: () {
                            context.read<PostBloc>().add(DislikePostRequested(id: post.id));
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${post.dislikesCount}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  post.hasDisliked ? Icons.thumb_down : Icons.thumb_down_outlined,
                                  color: post.hasDisliked ? const Color(0xFFEF4444) : Colors.white,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Comment
                        InkWell(
                          onTap: () => CommentsSheet.show(context, post.id),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${post.commentsCount}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 18),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),

                        // Share
                        InkWell(
                          onTap: () {
                            // Notify server
                            context.read<PostBloc>().add(SharePostRequested(id: post.id));
                            // Open native share sheet
                            final shareUrl = 'https://traveldiary.clipboux.online/post/${post.id}';
                            final caption = post.caption.isNotEmpty ? '${post.caption}\n\n' : '';
                            Share.share(
                              '$caption${AppStrings.homeSharePrefix}$shareUrl',
                              subject: AppStrings.homeShareSubject,
                            );
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${post.sharesCount}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.share_outlined, color: Colors.white, size: 18),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Likes & Caption
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Caption
                        if (post.caption.isNotEmpty) ...[
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: '${post.user.username} ',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                                TextSpan(
                                  text: post.caption,
                                  style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.3),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        // Tags
                        if (post.tags.isNotEmpty) ...[
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: post.tags.map((tag) {
                              return Text(
                                '#$tag',
                                style: const TextStyle(
                                  color: Color(0xFF818CF8),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 6),
                        ],
                        // Comments count
                        if (post.commentsCount > 0) ...[
                          GestureDetector(
                            onTap: () => CommentsSheet.show(context, post.id),
                            child: Text(
                              '${AppStrings.homeViewAll}${post.commentsCount}${AppStrings.homeComments}',
                              style: const TextStyle(color: Colors.white54, fontSize: 12),
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        // Date
                        Text(formattedDate, style: const TextStyle(color: Colors.white38, fontSize: 10)),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final dateTime = DateTime.parse(dateStr).toLocal();
      final now = DateTime.now();
      final difference = now.difference(dateTime);

      if (difference.inDays > 7) {
        return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
      } else if (difference.inDays >= 1) {
        return '${difference.inDays} ${difference.inDays == 1 ? AppStrings.homeDay : AppStrings.homeDays} ${AppStrings.homeAgo}';
      } else if (difference.inHours >= 1) {
        return '${difference.inHours} ${difference.inHours == 1 ? AppStrings.homeHour : AppStrings.homeHours} ${AppStrings.homeAgo}';
      } else if (difference.inMinutes >= 1) {
        return '${difference.inMinutes} ${difference.inMinutes == 1 ? AppStrings.homeMinute : AppStrings.homeMinutes} ${AppStrings.homeAgo}';
      } else {
        return AppStrings.homeJustNow;
      }
    } catch (e) {
      return '';
    }
  }
}
