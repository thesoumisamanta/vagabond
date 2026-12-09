import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/dashboard/presentation/home/widgets/stories_row.dart';
import 'package:vagabond/features/post/data/models/post_model.dart';
import 'package:vagabond/features/search/data/models/search_user_model.dart';
import 'package:vagabond/features/search/data/models/user_profile_model.dart';
import 'package:vagabond/features/search/domain/entities/search_user.dart';
import 'package:vagabond/features/search/presentation/widgets/profile_header.dart';
import 'package:vagabond/features/search/presentation/widgets/user_list_item.dart';
import 'package:vagabond/features/story/domain/entities/story.dart';
import 'package:vagabond/features/story/domain/repositories/story_repository.dart';
import 'package:vagabond/features/story/presentation/bloc/story_bloc.dart';
import 'package:vagabond/features/story/presentation/bloc/story_event.dart';
import 'package:vagabond/features/story/presentation/bloc/story_state.dart';
import 'package:vagabond/features/story/presentation/widgets/story_ring_avatar.dart';

class _FakeStoryRepository implements StoryRepository {
  List<UserStories> followingStories = [];
  List<Story> activeStories = [];

  @override
  Future<List<UserStories>> getFollowingStories() async => followingStories;

  @override
  Future<List<Story>> getUserActiveStories({required String userId}) async => activeStories;

  @override
  Future<void> viewStory({required String id}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Active story status model parsing', () {
    test('SearchUserModel, PostUserModel, and UserProfileModel parse hasActiveStory & hasUnviewedStory', () {
      final searchUser = SearchUserModel.fromJson({
        '_id': 'u1',
        'username': 'elena.roams',
        'fullName': 'Elena Vance',
        'profilePicture': {'url': ''},
        'accountType': 'personal',
        'isVerified': false,
        'hasActiveStory': true,
        'hasUnviewedStory': true,
      });
      expect(searchUser.hasActiveStory, isTrue);
      expect(searchUser.hasUnviewedStory, isTrue);

      final postUser = PostUserModel.fromJson({
        '_id': 'u1',
        'username': 'elena.roams',
        'fullName': 'Elena Vance',
        'profilePicture': {'url': ''},
        'accountType': 'personal',
        'isVerified': false,
        'hasActiveStory': true,
        'hasUnviewedStory': false,
      });
      expect(postUser.hasActiveStory, isTrue);
      expect(postUser.hasUnviewedStory, isFalse);

      final profile = UserProfileModel.fromJson({
        'success': true,
        'data': {
          'user': {
            '_id': 'u1',
            'username': 'elena.roams',
            'email': 'e@example.com',
            'fullName': 'Elena Vance',
            'accountType': 'personal',
            'bio': '',
            'profilePicture': {'url': ''},
            'coverPhoto': {'url': ''},
            'location': '',
            'website': '',
            'followersCount': 0,
            'followingCount': 0,
            'postsCount': 0,
            'isVerified': false,
            'isEmailVerified': true,
            'isPrivate': false,
            'createdAt': '2026-12-01T00:00:00Z',
          },
          'isFollowing': false,
          'hasActiveStory': true,
          'hasUnviewedStory': true,
        },
      });
      expect(profile.hasActiveStory, isTrue);
      expect(profile.hasUnviewedStory, isTrue);
    });
  });

  group('StoryBloc status cache & ViewStory transition', () {
    late _FakeStoryRepository storyRepository;
    late StoryBloc storyBloc;

    setUp(() {
      storyRepository = _FakeStoryRepository();
      storyBloc = StoryBloc(storyRepository: storyRepository);
    });

    tearDown(() async {
      await storyBloc.close();
    });

    test('tracks active story status for public users and marks viewed optimistically', () async {
      storyRepository.activeStories = [
        Story(
          id: 'st-1',
          userId: 'pub-1',
          media: const StoryMedia(publicId: 'p', url: '', type: 'image'),
          caption: 'Public cliff view',
          viewsCount: 0,
          hasViewed: false,
          createdAt: DateTime(2026, 12, 9),
          expiresAt: DateTime(2026, 12, 10),
        ),
      ];

      storyBloc.add(const GetUserActiveStoriesRequested(userId: 'pub-1'));
      await expectLater(storyBloc.stream, emitsThrough(isA<UserActiveStoriesLoaded>()));

      var status = storyBloc.resolveUserStoryStatus('pub-1');
      expect(status.hasActiveStory, isTrue);
      expect(status.hasUnviewedStory, isTrue);

      storyBloc.add(const ViewStoryRequested(storyId: 'st-1'));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      status = storyBloc.resolveUserStoryStatus('pub-1');
      expect(status.hasActiveStory, isTrue);
      expect(status.hasUnviewedStory, isFalse);
    });
  });

  group('StoryRingAvatar & integration across widgets', () {
    testWidgets('StoryRingAvatar shows darker orange gradient when unviewed and viewed color when viewed',
        (tester) async {
      var unviewedTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: const Color(0xFF0F172A),
            body: Row(
              children: [
                StoryRingAvatar(
                  imageUrl: '',
                  fallbackInitial: 'E',
                  radius: 20,
                  hasActiveStory: true,
                  hasUnviewedStory: true,
                  onTap: () => unviewedTapped = true,
                ),
                const StoryRingAvatar(
                  imageUrl: '',
                  fallbackInitial: 'V',
                  radius: 20,
                  hasActiveStory: true,
                  hasUnviewedStory: false,
                ),
              ],
            ),
          ),
        ),
      );

      final containers = tester.widgetList<Container>(find.byType(Container));
      final hasUnviewedGradient = containers.any((c) {
        final d = c.decoration;
        return d is BoxDecoration &&
            d.gradient is LinearGradient &&
            (d.gradient as LinearGradient).colors.first == StoriesRow.unviewedRingColors.first;
      });
      final hasViewedBorder = containers.any((c) {
        final d = c.decoration;
        return d is BoxDecoration &&
            d.border is Border &&
            (d.border as Border).top.color == StoriesRow.viewedRingColor;
      });

      expect(hasUnviewedGradient, isTrue);
      expect(hasViewedBorder, isTrue);

      await tester.tap(find.text('E'));
      await tester.pump();
      expect(unviewedTapped, isTrue);
    });

    testWidgets('StoryRingAvatar shows only CircleAvatar with no circular border when no active story', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            backgroundColor: Color(0xFF0F172A),
            body: StoryRingAvatar(
              imageUrl: '',
              fallbackInitial: 'N',
              radius: 20,
              hasActiveStory: false,
              hasUnviewedStory: false,
            ),
          ),
        ),
      );

      expect(find.byType(CircleAvatar), findsOneWidget);
      final ringContainers = tester.widgetList<Container>(
        find.descendant(of: find.byType(StoryRingAvatar), matching: find.byType(Container)),
      );
      final hasBorderedContainer = ringContainers.any(
        (c) => c.decoration is BoxDecoration && ((c.decoration as BoxDecoration).border != null || (c.decoration as BoxDecoration).gradient != null),
      );
      expect(hasBorderedContainer, isFalse);
    });

    testWidgets('UserListItem highlights public user avatar and fires onAvatarTap when active story exists',
        (tester) async {
      var avatarTapped = false;
      var rowTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: const Color(0xFF0F172A),
            body: UserListItem(
              user: const SearchUser(
                id: 'pub-1',
                username: 'elena.roams',
                fullName: 'Elena Vance',
                profilePicture: '',
                accountType: 'personal',
                isVerified: false,
                hasActiveStory: true,
                hasUnviewedStory: true,
              ),
              onAvatarTap: () => avatarTapped = true,
              onTap: () => rowTapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(StoryRingAvatar));
      await tester.pump();
      expect(avatarTapped, isTrue);
      expect(rowTapped, isFalse);
    });

    testWidgets('ProfileHeader avatar invokes onAvatarTap when hasActiveStory is true', (tester) async {
      var avatarTapped = false;

      const user = User(
        id: 'pub-1',
        username: 'elena.roams',
        email: 'e@example.com',
        fullName: 'Elena Vance',
        accountType: 'personal',
        bio: '',
        profilePictureUrl: '',
        coverPhotoUrl: '',
        location: '',
        website: '',
        followersCount: 10,
        followingCount: 5,
        postsCount: 2,
        isVerified: false,
        isEmailVerified: true,
        isPrivate: false,
        createdAt: '2026-12-01T00:00:00Z',
      );

      await tester.pumpWidget(
        BlocProvider<StoryBloc>(
          create: (_) => StoryBloc(storyRepository: _FakeStoryRepository()),
          child: MaterialApp(
            home: Scaffold(
              backgroundColor: const Color(0xFF0F172A),
              body: SingleChildScrollView(
                child: ProfileHeader(
                  user: user,
                  isFollowing: false,
                  isSelf: false,
                  hasActiveStory: true,
                  hasUnviewedStory: true,
                  onAvatarTap: () => avatarTapped = true,
                  onFollowToggle: () {},
                  onMessageTap: () {},
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(StoryRingAvatar));
      await tester.pump();
      expect(avatarTapped, isTrue);
    });
  });
}
