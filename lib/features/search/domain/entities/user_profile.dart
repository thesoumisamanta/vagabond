import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/post/domain/entities/post.dart';
import 'package:vagabond/features/search/domain/entities/search_user.dart';
import 'package:vagabond/features/search/domain/entities/visited_place.dart';

class UserProfile {
  final User user;
  final bool isFollowing;
  final bool isFollowedBy;
  final bool hasActiveStory;
  final bool hasUnviewedStory;
  final List<String> followingUserIds;
  final List<Post> posts;
  final int areasVisitedCount;
  final List<VisitedPlace> visitedPlaces;
  final int mutualFollowersCount;
  final List<SearchUser> mutualFollowers;

  const UserProfile({
    required this.user,
    required this.isFollowing,
    this.isFollowedBy = false,
    this.hasActiveStory = false,
    this.hasUnviewedStory = false,
    this.followingUserIds = const [],
    required this.posts,
    this.areasVisitedCount = 0,
    this.visitedPlaces = const [],
    this.mutualFollowersCount = 0,
    this.mutualFollowers = const [],
  });
}
