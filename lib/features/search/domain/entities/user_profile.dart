import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/post/domain/entities/post.dart';
import 'package:vagabond/features/search/domain/entities/search_user.dart';

class UserProfile {
  final User user;
  final bool isFollowing;
  final List<Post> posts;
  final int areasVisitedCount;
  final int mutualFollowersCount;
  final List<SearchUser> mutualFollowers;

  const UserProfile({
    required this.user,
    required this.isFollowing,
    required this.posts,
    this.areasVisitedCount = 0,
    this.mutualFollowersCount = 0,
    this.mutualFollowers = const [],
  });
}
