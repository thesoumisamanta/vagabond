import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:vagabond/core/services/google_sign_in_service.dart';
import 'package:vagabond/core/services/storage_service.dart';
import 'package:vagabond/features/auth/data/models/user_model.dart';
import 'package:vagabond/features/auth/domain/entities/login_result.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/auth/domain/repositories/auth_repository.dart';
import 'package:vagabond/features/auth/data/datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final StorageService storageService;
  final GoogleSignInService googleSignInService;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.storageService,
    required this.googleSignInService,
  });

  Future<LoginResult> _handleTokenResponse(
    Map<String, dynamic> response, {
    required String fallbackError,
  }) async {
    final success = response['success'] as bool? ?? false;
    if (!success) {
      return LoginResult(success: false, message: response['message'] as String? ?? fallbackError);
    }

    final data = response['data'] as Map<String, dynamic>?;
    final accessToken = data?['accessToken'] as String? ?? '';
    final refreshToken = data?['refreshToken'] as String? ?? '';

    await storageService.saveAccessToken(accessToken);
    await storageService.saveRefreshToken(refreshToken);

    return LoginResult(
      success: true,
      accessToken: accessToken,
      refreshToken: refreshToken,
      message: response['message'] as String?,
    );
  }

  Future<String?> _getFcmTokenSafely() async {
    try {
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<LoginResult> login(String emailOrUsername, String password) async {
    try {
      final fcmToken = await _getFcmTokenSafely();
      final response = await remoteDataSource.login(
        emailOrUsername: emailOrUsername,
        password: password,
        fcmToken: fcmToken,
      );
      return await _handleTokenResponse(response, fallbackError: 'Invalid credentials');
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> syncFcmToken({String? token}) async {
    try {
      final resolved = (token != null && token.isNotEmpty) ? token : await _getFcmTokenSafely();
      if (resolved == null || resolved.isEmpty) return;
      await remoteDataSource.updateFcmToken(fcmToken: resolved);
    } catch (_) {
      // Non-critical background token sync; never disrupt user flow
    }
  }

  @override
  Future<LoginResult> loginWithGoogle({String accountType = 'personal'}) async {
    try {
      final googleResult = await googleSignInService.signIn();
      if (googleResult == null) {
        return const LoginResult(success: false, cancelled: true);
      }

      final fcmToken = await _getFcmTokenSafely();
      final response = await remoteDataSource.googleLogin(
        idToken: googleResult.idToken,
        accessToken: googleResult.accessToken,
        accountType: accountType,
        fcmToken: fcmToken,
      );
      return await _handleTokenResponse(response, fallbackError: 'Google login failed');
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<String> register({
    required String email,
    required String username,
    required String password,
    required String fullName,
    required String accountType,
  }) async {
    try {
      final response = await remoteDataSource.register(
        email: email,
        username: username,
        password: password,
        fullName: fullName,
        accountType: accountType,
      );
      return response['message'] as String? ?? 'Registration successful';
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<User> getProfile() async {
    try {
      final user = await remoteDataSource.getProfile();
      await storageService.saveUserProfile(user);
      return user;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> logout() async {
    try {
      await remoteDataSource.logout();
    } catch (_) {
      // Ignore remote logout failure to ensure local session is always cleared
    } finally {
      await googleSignInService.signOut();
      await storageService.clearAll();
    }
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    try {
      await remoteDataSource.deleteAccount(password: password);
      await googleSignInService.signOut();
      await storageService.clearAll();
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<String> changePassword({required String oldPassword, required String newPassword}) async {
    try {
      final response = await remoteDataSource.changePassword(oldPassword: oldPassword, newPassword: newPassword);
      return response['message'] as String? ?? 'Password updated successfully';
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<String> updatePrivacySettings({required bool isPrivate}) async {
    try {
      final response = await remoteDataSource.updatePrivacySettings(isPrivate: isPrivate);
      await getProfile();
      return response['message'] as String? ?? 'Account settings updated successfully';
    } catch (e) {
      rethrow;
    }
  }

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
  }) async {
    try {
      final response = await remoteDataSource.updateProfile(
        fullName: fullName,
        bio: bio,
        location: location,
        website: website,
        businessEmail: businessEmail,
        isPrivate: isPrivate,
        profilePicture: profilePicture,
        coverPhoto: coverPhoto,
      );
      final data = response['data'] as Map<String, dynamic>?;
      final userJson = data?['user'] as Map<String, dynamic>?;
      final user = userJson != null ? UserModel.fromJson(userJson) : await remoteDataSource.getProfile();
      await storageService.saveUserProfile(user);
      final message = response['message'] as String? ?? 'Profile updated successfully';
      return (user: user, message: message);
    } catch (e) {
      rethrow;
    }
  }
}
