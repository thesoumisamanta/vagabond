import 'package:vagabond/features/auth/data/models/user_model.dart';
import 'package:vagabond/features/search/data/models/search_user_model.dart';
import 'package:vagabond/features/search/domain/entities/user_profile.dart';

class UserProfileModel extends UserProfile {
  const UserProfileModel({
    required UserModel super.user,
    required super.isFollowing,
    super.posts = const [],
    super.areasVisitedCount = 0,
    super.mutualFollowersCount = 0,
    super.mutualFollowers = const [],
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as Map<String, dynamic>?) ?? json;
    final userJson = data['user'] as Map<String, dynamic>? ?? {};
    final mutualList = data['mutualFollowers'] as List? ?? [];

    return UserProfileModel(
      user: UserModel.fromJson(userJson),
      isFollowing: data['isFollowing'] ?? false,
      areasVisitedCount: (data['areasVisitedCount'] as num?)?.toInt() ?? 0,
      mutualFollowersCount: (data['mutualFollowersCount'] as num?)?.toInt() ?? 0,
      mutualFollowers: mutualList
          .whereType<Map<String, dynamic>>()
          .map(SearchUserModel.fromJson)
          .toList(),
    );
  }
}
