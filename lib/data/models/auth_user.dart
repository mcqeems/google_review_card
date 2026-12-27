class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
  });

  final String id;
  final String name;
  final String email;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
        id: (json['id'] as String?)?.trim() ?? '',
        name: (json['name'] as String?)?.trim() ?? '',
        email: (json['email'] as String?)?.trim() ?? '',
      );
}

class AuthSession {
  const AuthSession({
    required this.user,
    required this.token,
  });

  final AuthUser user;
  final String token;
}
