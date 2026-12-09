import 'package:vagabond/features/auth/data/models/user_model.dart';
import 'package:vagabond/features/search/data/models/search_user_model.dart';
import 'package:vagabond/features/search/data/models/visited_place_model.dart';
import 'package:vagabond/features/search/domain/entities/user_profile.dart';

class UserProfileModel extends UserProfile {
  const UserProfileModel({
    required UserModel super.user,
    required super.isFollowing,
    super.isFollowedBy = false,
    super.hasActiveStory = false,
    super.hasUnviewedStory = false,
    super.followingUserIds = const [],
    super.posts = const [],
    super.areasVisitedCount = 0,
    super.visitedPlaces = const [],
    super.mutualFollowersCount = 0,
    super.mutualFollowers = const [],
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as Map<String, dynamic>?) ?? json;
    final userJson = data['user'] as Map<String, dynamic>? ?? {};
    final mutualList = data['mutualFollowers'] as List? ?? [];
    final rawFollowing = userJson['following'] as List? ?? [];
    final followingUserIds = rawFollowing
        .map((entry) {
          if (entry is Map) {
            return (entry['_id'] ?? entry['id'] ?? '').toString();
          }
          return entry?.toString() ?? '';
        })
        .where((id) => id.isNotEmpty)
        .toList();

    return UserProfileModel(
      user: UserModel.fromJson(userJson),
      isFollowing: data['isFollowing'] ?? false,
      isFollowedBy: data['isFollowedBy'] ?? false,
      hasActiveStory: data['hasActiveStory'] ?? userJson['hasActiveStory'] ?? false,
      hasUnviewedStory: data['hasUnviewedStory'] ?? userJson['hasUnviewedStory'] ?? false,
      followingUserIds: followingUserIds,
      areasVisitedCount: (data['areasVisitedCount'] as num?)?.toInt() ?? 0,
      visitedPlaces: VisitedPlaceModel.parseAndSortList(data['visitedPlaces']),
      mutualFollowersCount: (data['mutualFollowersCount'] as num?)?.toInt() ?? 0,
      mutualFollowers: mutualList
          .whereType<Map<String, dynamic>>()
          .map(SearchUserModel.fromJson)
          .toList(),
    );
  }
}
