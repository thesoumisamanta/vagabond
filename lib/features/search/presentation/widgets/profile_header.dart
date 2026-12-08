import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/search/domain/entities/search_user.dart';

class ProfileHeader extends StatelessWidget {
  final User user;
  final bool isFollowing;
  final bool isSelf;
  final int areasVisitedCount;
  final int mutualFollowersCount;
  final List<SearchUser> mutualFollowers;
  final bool isPrivateAndNotFollowing;
  final VoidCallback onFollowToggle;
  final VoidCallback onMessageTap;
  final VoidCallback? onEditProfileTap;
  final VoidCallback? onFollowersTap;
  final VoidCallback? onFollowingTap;
  final VoidCallback? onContactTap;

  const ProfileHeader({
    super.key,
    required this.user,
    required this.isFollowing,
    required this.isSelf,
    this.areasVisitedCount = 0,
    this.mutualFollowersCount = 0,
    this.mutualFollowers = const [],
    this.isPrivateAndNotFollowing = false,
    required this.onFollowToggle,
    required this.onMessageTap,
    this.onEditProfileTap,
    this.onFollowersTap,
    this.onFollowingTap,
    this.onContactTap,
  });

  static String formatCount(int value) {
    final str = value.toString();
    if (str.length <= 3) return str;
    final buffer = StringBuffer();
    var count = 0;
    for (var i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write(',');
      }
    }
    return buffer.toString().split('').reversed.join();
  }

  static String _shortDisplayName(SearchUser follower) {
    final trimmed = follower.fullName.trim();
    if (trimmed.isNotEmpty) {
      return trimmed.split(RegExp(r'\s+')).first;
    }
    return follower.username;
  }

  String _buildMutualFollowersText() {
    if (mutualFollowers.isEmpty) {
      return 'Followed by $mutualFollowersCount fellow ${mutualFollowersCount == 1 ? 'traveller' : 'travellers'} you know';
    }
    final first = _shortDisplayName(mutualFollowers.first);
    if (mutualFollowersCount == 1 || mutualFollowers.length == 1) {
      final remaining = mutualFollowersCount - 1;
      if (remaining > 0) {
        return 'Followed by $first & $remaining fellow ${remaining == 1 ? 'traveller' : 'travellers'} you know';
      }
      return 'Followed by $first';
    }
    final second = _shortDisplayName(mutualFollowers[1]);
    final remaining = mutualFollowersCount - 2;
    if (remaining <= 0) {
      return 'Followed by $first & $second you know';
    }
    return 'Followed by $first, $second & $remaining fellow ${remaining == 1 ? 'traveller' : 'travellers'} you know';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar + Identity + Location Pill
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF6366F1), width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF6366F1).withOpacity(0.25),
                            blurRadius: 12,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: const Color(0xFF6366F1).withOpacity(0.2),
                        backgroundImage: user.profilePictureUrl.isNotEmpty
                            ? CachedNetworkImageProvider(user.profilePictureUrl)
                            : null,
                        child: user.profilePictureUrl.isEmpty
                            ? Text(
                                user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'U',
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  user.fullName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (user.isVerified) ...[
                                const SizedBox(width: 6),
                                const Icon(Icons.verified, color: Color(0xFF6366F1), size: 18),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '@${user.username}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13.5),
                                ),
                              ),
                              if (user.isPrivate) ...[
                                const SizedBox(width: 6),
                                Icon(Icons.lock_outline, color: Colors.white.withOpacity(0.45), size: 14),
                              ],
                            ],
                          ),
                          if (user.location.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.06),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white.withOpacity(0.12)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.near_me_outlined, color: Color(0xFF818CF8), size: 13),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      user.location.toUpperCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.85),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.7,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                // Bio & Website
                if (user.bio.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    user.bio,
                    style: TextStyle(color: Colors.white.withOpacity(0.88), fontSize: 14, height: 1.45),
                  ),
                ],
                if (user.website.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.link, color: Color(0xFF818CF8), size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          user.website,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF818CF8), fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ],

                // Mutual Followers Banner
                if (!isSelf && mutualFollowersCount > 0) ...[
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: isPrivateAndNotFollowing ? null : onFollowersTap,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.people_outline_rounded, color: Color(0xFF818CF8), size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _buildMutualFollowersText(),
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 12.5,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 18),
                Divider(height: 1, thickness: 1, color: Colors.white.withOpacity(0.1)),
                const SizedBox(height: 16),

                // 3-Column Stats Row: Followers | Following | Areas Visited
                Row(
                  children: [
                    Expanded(
                      child: _ProfileStatColumn(
                        count: formatCount(user.followersCount),
                        label: AppStrings.searchFollowersStat,
                        enabled: !isPrivateAndNotFollowing && onFollowersTap != null,
                        onTap: isPrivateAndNotFollowing ? null : onFollowersTap,
                      ),
                    ),
                    Container(height: 36, width: 1, color: Colors.white.withOpacity(0.1)),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 14),
                        child: _ProfileStatColumn(
                          count: formatCount(user.followingCount),
                          label: AppStrings.searchFollowingStat,
                          enabled: !isPrivateAndNotFollowing && onFollowingTap != null,
                          onTap: isPrivateAndNotFollowing ? null : onFollowingTap,
                        ),
                      ),
                    ),
                    Container(height: 36, width: 1, color: Colors.white.withOpacity(0.1)),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 14),
                        child: _ProfileStatColumn(
                          count: formatCount(areasVisitedCount),
                          label: AppStrings.profileAreasVisitedStat,
                          enabled: true,
                        ),
                      ),
                    ),
                  ],
                ),

                // Action Buttons Row
                if (isSelf && onEditProfileTap != null) ...[
                  const SizedBox(height: 20),
                  _ProfileActionPillButton(
                    icon: Icons.edit_outlined,
                    label: AppStrings.editProfileButton,
                    onTap: onEditProfileTap!,
                  ),
                ] else if (!isSelf) ...[
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _ProfileActionPillButton(
                          icon: isFollowing ? Icons.check_rounded : Icons.person_add_alt_1_outlined,
                          label: isFollowing ? AppStrings.searchFollowingButton : AppStrings.searchFollowButton,
                          isPrimary: !isFollowing,
                          onTap: onFollowToggle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ProfileActionPillButton(
                          icon: Icons.chat_bubble_outline_rounded,
                          label: AppStrings.profileMessageButton,
                          onTap: onMessageTap,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ProfileActionPillButton(
                          icon: Icons.mail_outline_rounded,
                          label: AppStrings.profileContactButton,
                          onTap: onContactTap ?? () {},
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileStatColumn extends StatelessWidget {
  final String count;
  final String label;
  final bool enabled;
  final VoidCallback? onTap;

  const _ProfileStatColumn({
    required this.count,
    required this.label,
    this.enabled = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            count,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: enabled ? Colors.white.withOpacity(0.6) : Colors.white.withOpacity(0.3),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileActionPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _ProfileActionPillButton({
    required this.icon,
    required this.label,
    this.isPrimary = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isPrimary ? const Color(0xFF6366F1) : Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isPrimary ? const Color(0xFF6366F1) : Colors.white.withOpacity(0.14),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 16),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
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
}
