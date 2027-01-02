import 'package:flutter/foundation.dart';

@immutable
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

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthUser &&
          id == other.id &&
          name == other.name &&
          email == other.email;

  @override
  int get hashCode => Object.hash(id, name, email);

  @override
  String toString() => 'AuthUser(id: $id, name: $name, email: $email)';
}

@immutable
class AuthSession {
  const AuthSession({
    required this.user,
    required this.token,
  });

  final AuthUser user;
  final String token;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthSession && user == other.user && token == other.token;

  @override
  int get hashCode => Object.hash(user, token);

  @override
  String toString() => 'AuthSession(user: $user)';
}
