import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/core/services/storage_service.dart';
import 'package:vagabond/features/auth/domain/entities/login_result.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/auth/domain/repositories/auth_repository.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vagabond/features/dashboard/presentation/home/widgets/stories_row.dart';
import 'package:vagabond/features/story/domain/entities/story.dart';
import 'package:vagabond/features/story/domain/repositories/story_repository.dart';
import 'package:vagabond/features/story/presentation/bloc/story_bloc.dart';
import 'package:vagabond/features/story/presentation/bloc/story_state.dart';

class _FakeStorageService extends StorageService {
  _FakeStorageService() : super(secureStorage: const FlutterSecureStorage());
}

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<LoginResult> login(String emailOrUsername, String password) async =>
      const LoginResult(success: true);

  @override
  Future<LoginResult> loginWithGoogle({String accountType = 'personal'}) async =>
      const LoginResult(success: true);

  @override
  Future<void> syncFcmToken({String? token}) async {}

  @override
  Future<String> register({
    required String email,
    required String username,
    required String password,
    required String fullName,
    required String accountType,
  }) async =>
      'ok';

  @override
  Future<User> getProfile() async => throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<void> deleteAccount({required String password}) async {}

  @override
  Future<String> changePassword({required String oldPassword, required String newPassword}) async => 'ok';

  @override
  Future<String> updatePrivacySettings({required bool isPrivate}) async => 'ok';

  @override
  Future<({User user, String message})> updateProfile({
    required String fullName,
    String? bio,
    String? location,
    String? website,
    String? businessEmail,
    bool? isPrivate,
    File? profilePicture,
    File? coverPhoto,
  }) async =>
      throw UnimplementedError();
}

class _FakeStoryRepository implements StoryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Story _makeStory({required String id, required String userId, required bool hasViewed}) {
  return Story(
    id: id,
    userId: userId,
    media: const StoryMedia(publicId: '', url: '', type: 'image'),
    caption: '',
    viewsCount: 0,
    hasViewed: hasViewed,
    createdAt: DateTime(2026, 1, 1),
    expiresAt: DateTime(2026, 1, 2),
  );
}

void main() {
  late AuthBloc authBloc;
  late StoryBloc storyBloc;

  const loggedInUser = User(
    id: 'me-1',
    username: 'myuser',
    email: 'me@example.com',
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
    createdAt: '2026-01-01',
  );

  setUp(() {
    authBloc = AuthBloc(
      authRepository: _FakeAuthRepository(),
      storageService: _FakeStorageService(),
    )..currentUser = loggedInUser;
    storyBloc = StoryBloc(storyRepository: _FakeStoryRepository());
  });

  tearDown(() async {
    await authBloc.close();
    await storyBloc.close();
  });

  Widget buildSubject(StoryState state) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: authBloc),
        BlocProvider<StoryBloc>.value(value: storyBloc),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: StoriesRow(state: state),
        ),
      ),
    );
  }

  testWidgets('does not duplicate logged-in user story on the right', (tester) async {
    final state = StoryLoaded(
      userStories: [
        UserStories(
          user: const StoryUser(
            id: 'me-1',
            username: 'myuser',
            fullName: 'Soumi Samanta',
            profilePictureUrl: '',
            accountType: 'personal',
            isVerified: false,
          ),
          stories: [_makeStory(id: 's1', userId: 'me-1', hasViewed: false)],
        ),
        UserStories(
          user: const StoryUser(
            id: 'friend-1',
            username: 'alex',
            fullName: 'Alex Rivera',
            profilePictureUrl: '',
            accountType: 'personal',
            isVerified: false,
          ),
          stories: [_makeStory(id: 's2', userId: 'friend-1', hasViewed: true)],
        ),
      ],
    );

    await tester.pumpWidget(buildSubject(state));

    expect(find.text(AppStrings.homeYourStory), findsOneWidget);
    expect(find.text('myuser'), findsNothing);
    expect(find.text('alex'), findsOneWidget);
  });

  testWidgets('uses darker orange for unviewed story and lighter orange for viewed story', (tester) async {
    final state = StoryLoaded(
      userStories: [
        UserStories(
          user: const StoryUser(
            id: 'me-1',
            username: 'myuser',
            fullName: 'Soumi Samanta',
            profilePictureUrl: '',
            accountType: 'personal',
            isVerified: false,
          ),
          stories: [_makeStory(id: 's1', userId: 'me-1', hasViewed: false)],
        ),
        UserStories(
          user: const StoryUser(
            id: 'friend-viewed',
            username: 'viewed_friend',
            fullName: 'Viewed Friend',
            profilePictureUrl: '',
            accountType: 'personal',
            isVerified: false,
          ),
          stories: [_makeStory(id: 's2', userId: 'friend-viewed', hasViewed: true)],
        ),
      ],
    );

    await tester.pumpWidget(buildSubject(state));

    final containers = tester.widgetList<Container>(find.byType(Container)).toList();

    final hasDarkOrangeGradient = containers.any((c) {
      final dec = c.decoration;
      return dec is BoxDecoration &&
          dec.gradient is LinearGradient &&
          (dec.gradient as LinearGradient).colors.first == StoriesRow.unviewedRingColors.first;
    });

    final hasLightOrangeBorder = containers.any((c) {
      final dec = c.decoration;
      return dec is BoxDecoration &&
          dec.border is Border &&
          (dec.border as Border).top.color == StoriesRow.viewedRingColor;
    });

    expect(hasDarkOrangeGradient, isTrue);
    expect(hasLightOrangeBorder, isTrue);
  });
}
