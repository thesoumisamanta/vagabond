import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vagabond/core/services/storage_service.dart';
import 'package:vagabond/features/auth/domain/entities/login_result.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/auth/domain/repositories/auth_repository.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vagabond/features/dashboard/presentation/home/widgets/story_viewer.dart';
import 'package:vagabond/features/story/domain/entities/story.dart';
import 'package:vagabond/features/story/domain/repositories/story_repository.dart';
import 'package:vagabond/features/story/presentation/bloc/story_bloc.dart';

class _FakeStorageService extends StorageService {
  _FakeStorageService() : super(secureStorage: const FlutterSecureStorage());
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<LoginResult> login(String emailOrUsername, String password) async => const LoginResult(success: true);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeStoryRepository implements StoryRepository {
  List<StoryViewerInfo> viewersToReturn = [];

  @override
  Future<void> viewStory({required String id}) async {}

  @override
  Future<List<StoryViewerInfo>> getStoryViewers({required String id}) async => viewersToReturn;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('StoryViewer excludes story owner from viewers bottom sheet and displays other viewers', (
    tester,
  ) async {
    final authBloc = AuthBloc(authRepository: _FakeAuthRepository(), storageService: _FakeStorageService());
    authBloc.currentUser = const User(
      id: 'owner-1',
      username: 'soumi',
      email: 'soumi@example.com',
      fullName: 'Soumi Samanta',
      accountType: 'personal',
      bio: '',
      profilePictureUrl: '',
      coverPhotoUrl: '',
      location: '',
      website: '',
      followersCount: 0,
      followingCount: 0,
      postsCount: 0,
      isVerified: false,
      isEmailVerified: true,
      isPrivate: false,
      createdAt: '2026-12-01T00:00:00Z',
    );

    final storyRepo = _FakeStoryRepository()
      ..viewersToReturn = [
        StoryViewerInfo(
          user: const StoryUser(
            id: 'owner-1',
            username: 'soumi',
            fullName: 'Soumi Samanta',
            profilePictureUrl: '',
            accountType: 'personal',
            isVerified: false,
          ),
          viewedAt: DateTime(2026, 12, 8, 12, 0),
        ),
        StoryViewerInfo(
          user: const StoryUser(
            id: 'other-2',
            username: 'elena.roams',
            fullName: 'Elena Vance',
            profilePictureUrl: '',
            accountType: 'personal',
            isVerified: false,
          ),
          viewedAt: DateTime(2026, 12, 8, 12, 5),
        ),
      ];
    final storyBloc = StoryBloc(storyRepository: storyRepo);

    final userStories = UserStories(
      user: const StoryUser(
        id: 'owner-1',
        username: 'soumi',
        fullName: 'Soumi Samanta',
        profilePictureUrl: '',
        accountType: 'personal',
        isVerified: false,
      ),
      stories: [
        Story(
          id: 'story-1',
          userId: 'owner-1',
          media: const StoryMedia(publicId: 'p1', url: '', type: 'image'),
          caption: 'Morning hike',
          viewsCount: 1,
          hasViewed: true,
          createdAt: DateTime(2026, 12, 8, 10, 0),
          expiresAt: DateTime(2026, 12, 9, 10, 0),
        ),
      ],
    );

    addTearDown(() async {
      await storyBloc.close();
      await authBloc.close();
    });

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<StoryBloc>.value(value: storyBloc),
        ],
        child: MaterialApp(home: StoryViewer(userStories: userStories)),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Viewers (1)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // Sheet header shows filtered count (1) and only Elena Vance, never Soumi Samanta's @soumi viewer entry
    expect(find.text('Viewers (1)'), findsNWidgets(2));
    expect(find.text('Elena Vance'), findsOneWidget);
    expect(find.text('@elena.roams'), findsOneWidget);
    expect(find.text('@soumi'), findsNothing);
  });
}
