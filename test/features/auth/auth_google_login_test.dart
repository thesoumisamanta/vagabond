import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vagabond/core/network/api_client.dart';
import 'package:vagabond/core/services/google_sign_in_service.dart';
import 'package:vagabond/core/services/storage_service.dart';
import 'package:vagabond/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:vagabond/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_event.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_state.dart';

class _InMemoryStorageService extends StorageService {
  _InMemoryStorageService() : super(secureStorage: const FlutterSecureStorage());

  String? accessToken;
  String? refreshToken;

  @override
  Future<void> saveAccessToken(String token) async => accessToken = token;

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<void> saveRefreshToken(String token) async => refreshToken = token;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> saveUserProfile(User user) async {}

  @override
  Future<void> clearAll() async {
    accessToken = null;
    refreshToken = null;
  }
}

class _FakeGoogleSignInService extends GoogleSignInService {
  GoogleSignInResult? result;
  Exception? error;
  bool signedOut = false;

  @override
  Future<GoogleSignInResult?> signIn() async {
    if (error != null) throw error!;
    return result;
  }

  @override
  Future<void> signOut() async {
    signedOut = true;
  }
}

class _FakeAuthRemoteDataSource extends AuthRemoteDataSourceImpl {
  _FakeAuthRemoteDataSource()
      : super(
          apiClient: ApiClient(
            dio: Dio(),
            storageService: _InMemoryStorageService(),
          ),
        );

  bool googleLoginCalled = false;
  String? lastIdToken;
  String? lastAccountType;
  Map<String, dynamic> googleResponse = {
    'success': true,
    'message': 'Google login successful',
    'data': {
      'accessToken': 'jwt-access',
      'refreshToken': 'jwt-refresh',
    },
  };

  @override
  Future<Map<String, dynamic>> googleLogin({
    String? idToken,
    String? accessToken,
    String accountType = 'personal',
    String? fcmToken,
  }) async {
    googleLoginCalled = true;
    lastIdToken = idToken;
    lastAccountType = accountType;
    return googleResponse;
  }
}

class _StubAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString('{}', 200);
  }

  @override
  void close({bool force = false}) {}
}

class _FakeAuthRepoWithProfile extends AuthRepositoryImpl {
  _FakeAuthRepoWithProfile({
    required super.remoteDataSource,
    required super.storageService,
    required super.googleSignInService,
  });

  @override
  Future<User> getProfile() async {
    return const User(
      id: 'u1',
      username: 'traveler',
      email: 'traveler@gmail.com',
      fullName: 'Traveler',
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
      createdAt: '2026-01-01T00:00:00Z',
    );
  }
}

void main() {
  late _InMemoryStorageService storageService;
  late _FakeGoogleSignInService googleService;
  late _FakeAuthRemoteDataSource remoteDataSource;
  late AuthRepositoryImpl repository;

  setUp(() {
    storageService = _InMemoryStorageService();
    googleService = _FakeGoogleSignInService();
    remoteDataSource = _FakeAuthRemoteDataSource();
    remoteDataSource.apiClient.dio.httpClientAdapter = _StubAdapter();
    repository = _FakeAuthRepoWithProfile(
      remoteDataSource: remoteDataSource,
      storageService: storageService,
      googleSignInService: googleService,
    );
  });

  test('loginWithGoogle returns cancelled when user dismisses picker', () async {
    googleService.result = null;

    final result = await repository.loginWithGoogle();

    expect(result.success, isFalse);
    expect(result.cancelled, isTrue);
    expect(remoteDataSource.googleLoginCalled, isFalse);
  });

  test('loginWithGoogle sends idToken and persists tokens', () async {
    googleService.result = const GoogleSignInResult(idToken: 'google-id-token-123');

    final result = await repository.loginWithGoogle(accountType: 'business');

    expect(result.success, isTrue);
    expect(remoteDataSource.googleLoginCalled, isTrue);
    expect(remoteDataSource.lastIdToken, 'google-id-token-123');
    expect(remoteDataSource.lastAccountType, 'business');
    expect(storageService.accessToken, 'jwt-access');
    expect(storageService.refreshToken, 'jwt-refresh');
  });

  test('AuthBloc emits AuthUnauthenticated when Google sign-in is cancelled', () async {
    googleService.result = null;
    final bloc = AuthBloc(authRepository: repository, storageService: storageService);

    final states = <AuthState>[];
    final sub = bloc.stream.listen(states.add);

    bloc.add(const GoogleLoginRequested());
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(states.length, 2);
    expect(states[0], isA<AuthLoading>());
    expect(states[1], isA<AuthUnauthenticated>());

    await sub.cancel();
    await bloc.close();
  });

  test('AuthBloc emits AuthProfileSuccess when Google sign-in succeeds', () async {
    googleService.result = const GoogleSignInResult(idToken: 'token-abc');
    final bloc = AuthBloc(authRepository: repository, storageService: storageService);

    final states = <AuthState>[];
    final sub = bloc.stream.listen(states.add);

    bloc.add(const GoogleLoginRequested());
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(states.length, 2);
    expect(states[0], isA<AuthLoading>());
    expect(states[1], isA<AuthProfileSuccess>());
    expect(bloc.currentUser?.email, 'traveler@gmail.com');

    await sub.cancel();
    await bloc.close();
  });

  test('AuthBloc emits AuthFailure when Google sign-in throws', () async {
    googleService.error = Exception('Google Sign-In failed');
    final bloc = AuthBloc(authRepository: repository, storageService: storageService);

    final states = <AuthState>[];
    final sub = bloc.stream.listen(states.add);

    bloc.add(const GoogleLoginRequested());
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(states.length, 2);
    expect(states[0], isA<AuthLoading>());
    expect(states[1], isA<AuthFailure>());
    expect((states[1] as AuthFailure).error, 'Google Sign-In failed');

    await sub.cancel();
    await bloc.close();
  });
}
