class LoginResult {
  final bool success;
  final bool cancelled;
  final String? message;
  final String? accessToken;
  final String? refreshToken;

  const LoginResult({
    required this.success,
    this.cancelled = false,
    this.message,
    this.accessToken,
    this.refreshToken,
  });
}
