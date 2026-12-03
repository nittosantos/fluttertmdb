class AccountDetails {
  const AccountDetails({required this.id, required this.username});

  final int id;
  final String username;

  factory AccountDetails.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final username = json['username'];
    if (id is! int || username is! String || username.isEmpty) {
      throw const FormatException('Conta em formato inesperado.');
    }
    return AccountDetails(id: id, username: username);
  }
}
