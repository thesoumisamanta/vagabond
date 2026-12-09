import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/core/widgets/custom_snackbar.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vagabond/features/search/domain/entities/user_profile.dart';
import 'package:vagabond/features/search/presentation/bloc/search_bloc.dart';
import 'package:vagabond/features/search/presentation/bloc/search_event.dart';
import 'package:vagabond/features/search/presentation/bloc/search_state.dart';
import 'package:vagabond/features/search/presentation/widgets/private_account_placeholder.dart';
import 'package:vagabond/features/search/presentation/widgets/profile_header.dart';
import 'package:vagabond/features/search/presentation/widgets/profile_posts_grid.dart';
import 'package:vagabond/features/search/presentation/widgets/profile_travel_map.dart';
import 'package:vagabond/features/story/domain/entities/story.dart';
import 'package:vagabond/features/story/presentation/widgets/story_highlights_section.dart';
import 'package:vagabond/features/story/presentation/widgets/story_ring_avatar.dart';

class UserProfileScreen extends StatefulWidget {
  final String userId;

  const UserProfileScreen({super.key, required this.userId});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  void _showUnfollowConfirmation(BuildContext context, String username, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: AlertDialog(
            backgroundColor: const Color(0xFF0F172A).withOpacity(0.85),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: Colors.white.withOpacity(0.08)),
            ),
            title: const Text(
              AppStrings.searchUnfollowTitle,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            content: Text(
              '${AppStrings.searchUnfollowConfirmPrefix}$username${AppStrings.searchUnfollowConfirmSuffix}',
              style: const TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(AppStrings.searchCancel, style: TextStyle(color: Colors.white.withOpacity(0.6))),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  onConfirm();
                },
                child: const Text(
                  AppStrings.searchUnfollowButton,
                  style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _shareProfile(User user) {
    final bioSnippet = user.bio.isNotEmpty ? '\n${user.bio}' : '';
    final locationSnippet = user.location.isNotEmpty ? '\nLocation: ${user.location}' : '';
    Share.share('${user.fullName} (@${user.username}) on Vagabond$locationSnippet$bioSnippet');
  }

  void _copyValue(BuildContext context, String value) {
    Clipboard.setData(ClipboardData(text: value));
    CustomSnackBar.showSuccess(context, AppStrings.profileCopiedToClipboard);
  }

  void _showContactSheet(BuildContext context, User user) {
    final contactEmail = user.businessEmail.isNotEmpty ? user.businessEmail : user.email;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.profileContactTitle,
                  style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (contactEmail.isEmpty && user.website.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      AppStrings.profileNoContactInfo,
                      style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14),
                    ),
                  ),
                if (contactEmail.isNotEmpty)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.mail_outline_rounded, color: Color(0xFF818CF8)),
                    title: Text(contactEmail, style: const TextStyle(color: Colors.white, fontSize: 14)),
                    subtitle: Text(
                      user.businessEmail.isNotEmpty
                          ? AppStrings.editProfileBusinessEmailLabel
                          : AppStrings.profileEmailLabel,
                      style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.copy_rounded, color: Colors.white70, size: 18),
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _copyValue(context, contactEmail);
                      },
                    ),
                  ),
                if (user.website.isNotEmpty)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.link_rounded, color: Color(0xFF818CF8)),
                    title: Text(user.website, style: const TextStyle(color: Colors.white, fontSize: 14)),
                    subtitle: Text(
                      AppStrings.editProfileWebsiteLabel,
                      style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.copy_rounded, color: Colors.white70, size: 18),
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        _copyValue(context, user.website);
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMoreOptionsSheet(
    BuildContext context,
    User user,
    bool isSelf,
    bool isFollowing, {
    bool isFollowedBy = false,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSelf) ...[
                  ListTile(
                    leading: const Icon(Icons.edit_outlined, color: Color(0xFF818CF8)),
                    title: const Text(AppStrings.editProfileTitle, style: TextStyle(color: Colors.white)),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _pushAndRefreshProfile(context, user.id, '/edit-profile');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.map_outlined, color: Color(0xFF818CF8)),
                    title: const Text(AppStrings.visitingAreasMenuTitle, style: TextStyle(color: Colors.white)),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _pushAndRefreshProfile(context, user.id, '/visiting-areas');
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.settings_outlined, color: Color(0xFF818CF8)),
                    title: const Text(AppStrings.menuSettings, style: TextStyle(color: Colors.white)),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.push('/settings');
                    },
                  ),
                ] else ...[
                  ListTile(
                    leading: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF818CF8)),
                    title: const Text(AppStrings.profileMessageButton, style: TextStyle(color: Colors.white)),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.push('/chat/user/${user.id}');
                    },
                  ),
                  ListTile(
                    leading: Icon(
                      isFollowing ? Icons.person_remove_outlined : Icons.person_add_alt_1_outlined,
                      color: isFollowing ? const Color(0xFFEF4444) : const Color(0xFF818CF8),
                    ),
                    title: Text(
                      isFollowing
                          ? AppStrings.searchUnfollowButton
                          : (isFollowedBy ? AppStrings.searchFollowBackButton : AppStrings.searchFollowButton),
                      style: TextStyle(color: isFollowing ? const Color(0xFFEF4444) : Colors.white),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      if (isFollowing) {
                        _showUnfollowConfirmation(context, user.username, () {
                          context.read<SearchBloc>().add(ToggleFollowRequested(id: user.id));
                        });
                      } else {
                        context.read<SearchBloc>().add(ToggleFollowRequested(id: user.id));
                      }
                    },
                  ),
                ],
                ListTile(
                  leading: const Icon(Icons.copy_rounded, color: Color(0xFF818CF8)),
                  title: Text('Copy @${user.username}', style: const TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _copyValue(context, '@${user.username}');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pushAndRefreshProfile(BuildContext context, String userId, String route) async {
    final updated = await context.push<bool>(route);
    if (updated == true && context.mounted) {
      context.read<SearchBloc>().add(GetUserProfileRequested(id: userId));
    }
  }

  String _subtitleForUser(User user, bool isSelf) {
    if (isSelf) return AppStrings.profileYourProfile;
    if (user.accountType.toLowerCase() == 'business') return AppStrings.profileBusinessAccount;
    return AppStrings.profileVisitingTraveller;
  }

  bool _resolveIsFollowedBy(UserProfile profile, String? currentUserId) {
    return profile.isFollowedBy ||
        (currentUserId != null && currentUserId.isNotEmpty && profile.followingUserIds.contains(currentUserId));
  }

  @override
  void initState() {
    super.initState();
    context.read<SearchBloc>().add(GetUserProfileRequested(id: widget.userId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF0F172A)],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: BlocBuilder<SearchBloc, SearchState>(
            builder: (context, state) {
              final profile = state is ProfileSuccess ? state.profile : null;
              final user = profile?.user;
              final isSelf = user != null && context.read<AuthBloc>().currentUser?.id == user.id;

              return Column(
                children: [
                  // Top Profile Bar matching screenshot
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
                    child: Row(
                      children: [
                        _TopCircleButton(
                          icon: Icons.arrow_back,
                          onTap: () => context.pop(),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user != null ? '@${user.username}' : AppStrings.searchProfileTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (user != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  _subtitleForUser(user, isSelf),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.55),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 1.3,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (profile != null && user != null) ...[
                          _TopCircleButton(
                            icon: Icons.share_outlined,
                            onTap: () => _shareProfile(user),
                          ),
                          const SizedBox(width: 8),
                          _TopCircleButton(
                            icon: Icons.more_horiz,
                            onTap: () => _showMoreOptionsSheet(
                              context,
                              user,
                              isSelf,
                              profile.isFollowing,
                              isFollowedBy: _resolveIsFollowedBy(profile, context.read<AuthBloc>().currentUser?.id),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Divider(height: 1, thickness: 1, color: Colors.white.withOpacity(0.08)),

                  Expanded(
                    child: Builder(
                      builder: (context) {
                        if (state is ProfileLoading) {
                          return const Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
                            ),
                          );
                        }

                        if (state is ProfileFailure) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Text(
                                state.error,
                                style: const TextStyle(color: Colors.white70, fontSize: 14),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          );
                        }

                        if (profile != null && user != null) {
                          final currentUserId = context.read<AuthBloc>().currentUser?.id;
                          final isFollowedBy = _resolveIsFollowedBy(profile, currentUserId);
                          final isPrivateAndNotFollowing = user.isPrivate && !profile.isFollowing && !isSelf;

                          return SingleChildScrollView(
                            padding: const EdgeInsets.only(top: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ProfileHeader(
                                  user: user,
                                  isFollowing: profile.isFollowing,
                                  isFollowedBy: isFollowedBy,
                                  isSelf: isSelf,
                                  hasActiveStory: profile.hasActiveStory,
                                  hasUnviewedStory: profile.hasUnviewedStory,
                                  areasVisitedCount: profile.areasVisitedCount,
                                  mutualFollowersCount: profile.mutualFollowersCount,
                                  mutualFollowers: profile.mutualFollowers,
                                  isPrivateAndNotFollowing: isPrivateAndNotFollowing,
                                  onAvatarTap: () => openUserStoriesViewer(
                                    context,
                                    storyUser: StoryUser(
                                      id: user.id,
                                      username: user.username,
                                      fullName: user.fullName,
                                      profilePictureUrl: user.profilePictureUrl,
                                      accountType: user.accountType,
                                      isVerified: user.isVerified,
                                    ),
                                  ),
                                  onFollowersTap: () => context.push('/profile/${user.id}/users-list?type=followers'),
                                  onFollowingTap: () => context.push('/profile/${user.id}/users-list?type=following'),
                                  onFollowToggle: () {
                                    if (profile.isFollowing) {
                                      _showUnfollowConfirmation(context, user.username, () {
                                        context.read<SearchBloc>().add(ToggleFollowRequested(id: user.id));
                                      });
                                    } else {
                                      context.read<SearchBloc>().add(ToggleFollowRequested(id: user.id));
                                    }
                                  },
                                  onMessageTap: () => context.push('/chat/user/${user.id}'),
                                  onContactTap: () => _showContactSheet(context, user),
                                  onEditProfileTap: () => _pushAndRefreshProfile(context, user.id, '/edit-profile'),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (!isPrivateAndNotFollowing) ...[
                                        const SizedBox(height: 18),
                                        ProfileTravelMap(
                                          places: profile.visitedPlaces,
                                          isSelf: isSelf,
                                          onManageTap: isSelf
                                              ? () => _pushAndRefreshProfile(context, user.id, '/visiting-areas')
                                              : null,
                                        ),
                                        const SizedBox(height: 20),
                                        StoryHighlightsSection(userId: user.id),
                                        const SizedBox(height: 24),
                                        ProfilePostsGrid(
                                          posts: profile.posts,
                                          onPostTap: (post) => context.push('/post/${post.id}'),
                                        ),
                                      ] else ...[
                                        const SizedBox(height: 24),
                                        const PrivateAccountPlaceholder(),
                                      ],
                                      const SizedBox(height: 100),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TopCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _TopCircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.05),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}
