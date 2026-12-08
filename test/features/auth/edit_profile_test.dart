import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/core/network/api_client.dart';
import 'package:vagabond/core/services/google_sign_in_service.dart';
import 'package:vagabond/core/services/storage_service.dart';
import 'package:vagabond/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:vagabond/features/auth/data/models/user_model.dart';
import 'package:vagabond/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_event.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_state.dart';
import 'package:vagabond/features/auth/presentation/screens/edit_profile_screen.dart';
import 'package:vagabond/features/search/presentation/widgets/profile_header.dart';

class _InMemoryStorageService extends StorageService {
  _InMemoryStorageService() : super(secureStorage: const FlutterSecureStorage());

  User? savedProfile;

  @override
  Future<String?> getAccessToken() async => 'jwt-token';

  @override
  Future<void> saveUserProfile(User user) async {
    savedProfile = user;
  }
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      _handler(options);

  @override
  void close({bool force = false}) {}
}

class _FakeGoogleSignInService extends GoogleSignInService {
  @override
  Future<GoogleSignInResult?> signIn() async => null;

  @override
  Future<void> signOut() async {}
}

User _sampleUser({String accountType = 'personal', String businessEmail = ''}) {
  return User(
    id: 'user-1',
    username: 'soumi_travel',
    email: 'soumi@example.com',
    fullName: 'Soumi Samanta',
    accountType: accountType,
    bio: 'Chasing sunsets',
    profilePictureUrl: '',
    coverPhotoUrl: '',
    location: 'Kolkata, India',
    website: 'https://vagabond.app',
    businessEmail: businessEmail,
    followersCount: 12,
    followingCount: 18,
    postsCount: 5,
    isVerified: false,
    isEmailVerified: true,
    isPrivate: false,
    createdAt: '2026-12-01T00:00:00Z',
  );
}

void main() {
  group('UserModel & User entity', () {
    test('parses and serializes businessEmail cleanly', () {
      final json = {
        '_id': 'u1',
        'username': 'studio_wander',
        'email': 'owner@wander.com',
        'fullName': 'Wander Studio',
        'accountType': 'business',
        'bio': 'Curated trips',
        'profilePicture': {'url': 'https://cdn.example.com/a.jpg'},
        'coverPhoto': {'url': 'https://cdn.example.com/c.jpg'},
        'location': 'Goa',
        'website': 'https://wander.com',
        'businessEmail': 'hello@wander.com',
        'followersCount': 100,
        'followingCount': 5,
        'postsCount': 20,
        'isVerified': true,
        'isEmailVerified': true,
        'isPrivate': false,
        'createdAt': '2026-12-01T00:00:00Z',
      };

      final model = UserModel.fromJson(json);
      expect(model.businessEmail, 'hello@wander.com');
      expect(model.toJson()['businessEmail'], 'hello@wander.com');

      final copied = model.copyWith(fullName: 'New Name', businessEmail: 'press@wander.com');
      expect(copied.fullName, 'New Name');
      expect(copied.businessEmail, 'press@wander.com');
    });
  });

  group('Edit profile data + repository + BLoC', () {
    late Dio dio;
    late _InMemoryStorageService storageService;
    late AuthRemoteDataSourceImpl remoteDataSource;
    late AuthRepositoryImpl authRepository;
    late AuthBloc authBloc;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: 'https://example.com/api/v1/'));
      storageService = _InMemoryStorageService();
      final apiClient = ApiClient(dio: dio, storageService: storageService);
      remoteDataSource = AuthRemoteDataSourceImpl(apiClient: apiClient);
      authRepository = AuthRepositoryImpl(
        remoteDataSource: remoteDataSource,
        storageService: storageService,
        googleSignInService: _FakeGoogleSignInService(),
      );
      authBloc = AuthBloc(authRepository: authRepository, storageService: storageService);
      authBloc.currentUser = _sampleUser();
    });

    tearDown(() async {
      await authBloc.close();
    });

    test('AuthRemoteDataSourceImpl.updateProfile sends multipart FormData with images and fields', () async {
      final tempDir = await Directory.systemTemp.createTemp('edit_profile_test');
      final avatarFile = File('${tempDir.path}/avatar.jpg')..writeAsBytesSync([1, 2, 3]);
      final coverFile = File('${tempDir.path}/cover.jpg')..writeAsBytesSync([4, 5, 6]);

      addTearDown(() => tempDir.deleteSync(recursive: true));

      FormData? capturedFormData;
      dio.httpClientAdapter = _StubAdapter((options) async {
        expect(options.method, 'PUT');
        expect(options.path, 'users/profile');
        expect(options.data, isA<FormData>());
        capturedFormData = options.data as FormData;

        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'Profile updated successfully',
            'data': {
              'user': {
                '_id': 'user-1',
                'username': 'soumi_travel',
                'email': 'soumi@example.com',
                'fullName': 'Soumi Updated',
                'accountType': 'personal',
                'bio': 'Updated bio',
                'profilePicture': {'url': 'https://cdn.example.com/new-avatar.jpg'},
                'coverPhoto': {'url': 'https://cdn.example.com/new-cover.jpg'},
                'location': 'Manali, India',
                'website': 'https://soumi.dev',
                'businessEmail': '',
                'followersCount': 12,
                'followingCount': 18,
                'postsCount': 5,
                'isVerified': false,
                'isEmailVerified': true,
                'isPrivate': true,
                'createdAt': '2026-12-01T00:00:00Z',
              },
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final statesFuture = expectLater(
        authBloc.stream,
        emitsInOrder([
          isA<AuthLoading>(),
          isA<AuthUpdateProfileSuccess>()
              .having((s) => s.message, 'message', 'Profile updated successfully')
              .having((s) => s.user.fullName, 'fullName', 'Soumi Updated')
              .having((s) => s.user.isPrivate, 'isPrivate', isTrue),
        ]),
      );

      authBloc.add(
        UpdateProfileRequested(
          fullName: 'Soumi Updated',
          bio: 'Updated bio',
          location: 'Manali, India',
          website: 'https://soumi.dev',
          isPrivate: true,
          profilePicture: avatarFile,
          coverPhoto: coverFile,
        ),
      );

      await statesFuture;

      expect(capturedFormData, isNotNull);
      final fieldMap = {for (final entry in capturedFormData!.fields) entry.key: entry.value};
      expect(fieldMap['fullName'], 'Soumi Updated');
      expect(fieldMap['bio'], 'Updated bio');
      expect(fieldMap['location'], 'Manali, India');
      expect(fieldMap['website'], 'https://soumi.dev');
      expect(fieldMap['isPrivate'], 'true');
      expect(capturedFormData!.files.map((e) => e.key), containsAll(['profilePicture', 'coverPhoto']));

      expect(authBloc.currentUser?.fullName, 'Soumi Updated');
      expect(authBloc.currentUser?.profilePictureUrl, 'https://cdn.example.com/new-avatar.jpg');
      expect(storageService.savedProfile?.fullName, 'Soumi Updated');
    });
  });

  group('EditProfileScreen & ProfileHeader widgets', () {
    late Dio dio;
    late _InMemoryStorageService storageService;
    late AuthBloc authBloc;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: 'https://example.com/api/v1/'));
      storageService = _InMemoryStorageService();
      final apiClient = ApiClient(dio: dio, storageService: storageService);
      final repo = AuthRepositoryImpl(
        remoteDataSource: AuthRemoteDataSourceImpl(apiClient: apiClient),
        storageService: storageService,
        googleSignInService: _FakeGoogleSignInService(),
      );
      authBloc = AuthBloc(authRepository: repo, storageService: storageService);
    });

    tearDown(() async {
      await authBloc.close();
    });

    testWidgets('EditProfileScreen pre-populates fields, validates fullName, and saves updates', (tester) async {
      authBloc.currentUser = _sampleUser(accountType: 'business', businessEmail: 'team@vagabond.app');

      dio.httpClientAdapter = _StubAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'Profile updated successfully',
            'data': {
              'user': {
                '_id': 'user-1',
                'username': 'soumi_travel',
                'email': 'soumi@example.com',
                'fullName': 'Soumi Traveler',
                'accountType': 'business',
                'bio': 'Chasing sunsets',
                'profilePicture': {'url': ''},
                'coverPhoto': {'url': ''},
                'location': 'Kolkata, India',
                'website': 'https://vagabond.app',
                'businessEmail': 'team@vagabond.app',
                'followersCount': 12,
                'followingCount': 18,
                'postsCount': 5,
                'isVerified': false,
                'isEmailVerified': true,
                'isPrivate': false,
                'createdAt': '2026-12-01T00:00:00Z',
              },
            },
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      await tester.pumpWidget(
        BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: const MaterialApp(home: EditProfileScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('Soumi Samanta'), findsOneWidget);
      expect(find.text('@soumi_travel'), findsOneWidget);
      expect(find.text('team@vagabond.app'), findsOneWidget);

      // Clear Full Name -> validation prevents submit
      final fullNameField = find.widgetWithText(TextFormField, AppStrings.editProfileFullNameLabel);
      await tester.enterText(fullNameField, '   ');
      await tester.ensureVisible(find.text(AppStrings.editProfileSaveButton));
      await tester.tap(find.text(AppStrings.editProfileSaveButton));
      await tester.pump();

      expect(find.text(AppStrings.editProfileFullNameRequired), findsOneWidget);

      // Enter valid name and save
      await tester.enterText(fullNameField, 'Soumi Traveler');
      await tester.ensureVisible(find.text(AppStrings.editProfileSaveButton));
      await tester.tap(find.text(AppStrings.editProfileSaveButton));
      await tester.pump();
      await tester.runAsync(() async {
        await authBloc.stream.firstWhere((s) => s is! AuthLoading);
      });
      await tester.pump();

      expect(authBloc.state, isA<AuthUpdateProfileSuccess>(), reason: 'Actual state: ${authBloc.state}');
      expect(authBloc.currentUser?.fullName, 'Soumi Traveler');
    });

    testWidgets('ProfileHeader renders Edit Profile button only for self', (tester) async {
      var tapped = false;
      final user = _sampleUser();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            backgroundColor: const Color(0xFF0F172A),
            body: SingleChildScrollView(
              child: ProfileHeader(
                user: user,
                isFollowing: false,
                isSelf: true,
                onFollowToggle: () {},
                onMessageTap: () {},
                onEditProfileTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text(AppStrings.editProfileButton), findsOneWidget);
      expect(find.text(AppStrings.searchFollowButton), findsNothing);

      await tester.tap(find.text(AppStrings.editProfileButton));
      await tester.pump();
      expect(tapped, isTrue);
    });
  });
}
