import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/search/data/models/user_profile_model.dart';
import 'package:vagabond/features/search/domain/entities/search_user.dart';
import 'package:vagabond/features/search/presentation/widgets/profile_header.dart';

User _makeUser({
  String id = 'u2',
  String username = 'elena.roams',
  String fullName = 'Elena Vance',
  String location = 'Oaxaca, MX',
  int followersCount = 1940,
  int followingCount = 215,
}) {
  return User(
    id: id,
    username: username,
    email: 'elena@roams.travel',
    fullName: fullName,
    accountType: 'personal',
    bio: 'Coastal archivist & market chronicler.',
    profilePictureUrl: '',
    coverPhotoUrl: '',
    location: location,
    website: 'https://elenaroams.com',
    businessEmail: 'contact@elenaroams.com',
    followersCount: followersCount,
    followingCount: followingCount,
    postsCount: 12,
    isVerified: false,
    isEmailVerified: true,
    isPrivate: false,
    createdAt: '2026-12-01T00:00:00Z',
  );
}

void main() {
  test('UserProfileModel parses areasVisitedCount, mutualFollowersCount, and mutualFollowers', () {
    final model = UserProfileModel.fromJson({
      'success': true,
      'data': {
        'user': {
          '_id': 'u2',
          'username': 'elena.roams',
          'email': 'elena@roams.travel',
          'fullName': 'Elena Vance',
          'accountType': 'personal',
          'bio': 'Coastal archivist',
          'profilePicture': {'url': ''},
          'coverPhoto': {'url': ''},
          'location': 'Oaxaca, MX',
          'website': '',
          'businessEmail': '',
          'followersCount': 1940,
          'followingCount': 215,
          'postsCount': 12,
          'isVerified': false,
          'isEmailVerified': true,
          'isPrivate': false,
          'createdAt': '2026-12-01T00:00:00Z',
        },
        'isFollowing': false,
        'areasVisitedCount': 19,
        'mutualFollowersCount': 4,
        'mutualFollowers': [
          {
            '_id': 'm1',
            'username': 'maya_travels',
            'fullName': 'Maya Lin',
            'profilePicture': {'url': ''},
            'accountType': 'personal',
            'isVerified': false,
          },
          {
            '_id': 'm2',
            'username': 'liam_k',
            'fullName': 'Liam Patel',
            'profilePicture': {'url': ''},
            'accountType': 'personal',
            'isVerified': false,
          },
        ],
      },
    });

    expect(model.isFollowing, isFalse);
    expect(model.areasVisitedCount, 19);
    expect(model.mutualFollowersCount, 4);
    expect(model.mutualFollowers.length, 2);
    expect(model.mutualFollowers.first.fullName, 'Maya Lin');
  });

  testWidgets('ProfileHeader displays location pill, mutual followers banner, 3 stats, and 3 action buttons',
      (tester) async {
    var followTapped = false;
    var messageTapped = false;
    var contactTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          body: SingleChildScrollView(
            child: ProfileHeader(
              user: _makeUser(),
              isFollowing: false,
              isSelf: false,
              areasVisitedCount: 19,
              mutualFollowersCount: 4,
              mutualFollowers: const [
                SearchUser(
                  id: 'm1',
                  username: 'maya_travels',
                  fullName: 'Maya Lin',
                  profilePicture: '',
                  accountType: 'personal',
                  isVerified: false,
                ),
                SearchUser(
                  id: 'm2',
                  username: 'liam_k',
                  fullName: 'Liam Patel',
                  profilePicture: '',
                  accountType: 'personal',
                  isVerified: false,
                ),
              ],
              onFollowToggle: () => followTapped = true,
              onMessageTap: () => messageTapped = true,
              onContactTap: () => contactTapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Elena Vance'), findsOneWidget);
    expect(find.text('@elena.roams'), findsOneWidget);
    expect(find.text('OAXACA, MX'), findsOneWidget);
    expect(find.text('Followed by Maya, Liam & 2 fellow travellers you know'), findsOneWidget);
    expect(find.text('1,940'), findsOneWidget);
    expect(find.text('215'), findsOneWidget);
    expect(find.text('19'), findsOneWidget);
    expect(find.text(AppStrings.profileAreasVisitedStat), findsOneWidget);

    await tester.tap(find.text(AppStrings.searchFollowButton));
    await tester.tap(find.text(AppStrings.profileMessageButton));
    await tester.tap(find.text(AppStrings.profileContactButton));
    await tester.pump();

    expect(followTapped, isTrue);
    expect(messageTapped, isTrue);
    expect(contactTapped, isTrue);
  });
}
