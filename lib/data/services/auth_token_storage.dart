import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthTokenStorage {
  AuthTokenStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _tokenKey = 'better_auth_bearer_token_v1';

  final FlutterSecureStorage _storage;

  Future<String?> readToken() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      return (token == null || token.trim().isEmpty) ? null : token.trim();
    } catch (_) {
      return null;
    }
  }

  Future<void> writeToken(String token) =>
      _storage.write(key: _tokenKey, value: token.trim());

  Future<void> clearToken() => _storage.delete(key: _tokenKey);
}
