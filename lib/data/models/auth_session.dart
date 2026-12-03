class AuthSession {
  const AuthSession({
    required this.sessionId,
    required this.accountId,
    required this.username,
  });

  final String sessionId;
  final int accountId;
  final String username;

  Map<String, Object> toJson() => {
    'sessionId': sessionId,
    'accountId': accountId,
    'username': username,
  };

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final sessionId = json['sessionId'];
    final accountId = json['accountId'];
    final username = json['username'];
    if (sessionId is! String ||
        sessionId.isEmpty ||
        accountId is! int ||
        username is! String ||
        username.isEmpty) {
      throw const FormatException('Sessão salva inválida.');
    }
    return AuthSession(
      sessionId: sessionId,
      accountId: accountId,
      username: username,
    );
  }
}
