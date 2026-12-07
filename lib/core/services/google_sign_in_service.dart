import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleSignInResult {
  final String? idToken;
  final String? accessToken;

  const GoogleSignInResult({this.idToken, this.accessToken});
}

class GoogleSignInService {
  /// Web OAuth 2.0 Client ID matching the backend's `GOOGLE_CLIENT_ID`.
  static const String serverClientId =
      '313191954516-c159likvn4dbsj89v5dsmcb4btb2s03u.apps.googleusercontent.com';

  static const List<String> _scopes = ['email', 'profile'];

  Future<void>? _initFuture;

  Future<void> _ensureInitialized() async {
    try {
      _initFuture ??= GoogleSignIn.instance.initialize(
        serverClientId: serverClientId,
      );
      await _initFuture;
    } catch (e) {
      _initFuture = null;
      rethrow;
    }
  }

  /// Prompts the user to sign in with Google.
  /// Returns `null` if the user cancels the sign-in sheet.
  Future<GoogleSignInResult?> signIn() async {
    try {
      await _ensureInitialized();

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw Exception('Google Sign-In is not supported on this device.');
      }

      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: _scopes,
      );

      final idToken = account.authentication.idToken;
      if (idToken != null && idToken.isNotEmpty) {
        return GoogleSignInResult(idToken: idToken);
      }

      // Fallback to an OAuth access token if idToken was not returned.
      final authz = await account.authorizationClient.authorizationForScopes(_scopes);
      final accessToken = authz?.accessToken;
      if (accessToken != null && accessToken.isNotEmpty) {
        return GoogleSignInResult(accessToken: accessToken);
      }

      throw Exception('Unable to retrieve Google authentication token.');
    } on GoogleSignInException catch (e) {
      debugPrint(
        'GoogleSignInException: code=${e.code}, description=${e.description}, details=${e.details}',
      );
      if (_isUserCancellation(e)) {
        return null;
      }
      throw Exception(_mapGoogleSignInError(e));
    } on PlatformException catch (e) {
      debugPrint('GoogleSignIn PlatformException: ${e.code} - ${e.message}');
      throw Exception('Google Sign-In failed to connect. Please restart or rebuild the app and try again.');
    }
  }

  bool _isUserCancellation(GoogleSignInException e) {
    if (e.code != GoogleSignInExceptionCode.canceled) {
      return false;
    }
    final desc = (e.description ?? '').toLowerCase();
    // Android Credential Manager sometimes wraps developer/SHA-1 errors inside
    // GetCredentialCancellationException (e.g. "[28444] Developer console is not set up correctly").
    const configKeywords = ['28444', 'developer', 'configuration', 'whitelist', 'sha', 'client'];
    if (configKeywords.any(desc.contains)) {
      return false;
    }
    return true;
  }

  /// Signs out of any cached Google account so the account picker reappears next time.
  Future<void> signOut() async {
    try {
      await _ensureInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Best-effort cleanup; never block app logout.
    }
  }

  String _mapGoogleSignInError(GoogleSignInException e) {
    final desc = (e.description ?? '').toLowerCase();
    if (desc.contains('28444') || desc.contains('developer') || desc.contains('configuration')) {
      return 'Google Sign-In is not configured properly (check Android SHA-1 / OAuth client).';
    }
    switch (e.code) {
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        return 'Google Sign-In is not configured properly for this app.';
      case GoogleSignInExceptionCode.uiUnavailable:
        return 'Google Sign-In UI is currently unavailable. Please try again.';
      case GoogleSignInExceptionCode.userMismatch:
        return 'Selected Google account does not match. Please try again.';
      case GoogleSignInExceptionCode.canceled:
        return 'Google Sign-In failed due to configuration or cancellation.';
      case GoogleSignInExceptionCode.interrupted:
        return 'Google Sign-In was interrupted. Please try again.';
      case GoogleSignInExceptionCode.unknownError:
        return 'Google Sign-In failed. Please try again.';
    }
  }
}
