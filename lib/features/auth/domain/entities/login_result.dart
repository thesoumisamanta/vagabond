class LoginResult {
  final bool success;
  final String? message;
  final String? accessToken;
  final String? refreshToken;

  const LoginResult({
    required this.success,
    this.message,
    this.accessToken,
    this.refreshToken,
  });
}
