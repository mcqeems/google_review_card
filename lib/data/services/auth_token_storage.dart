import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/errors/app_error.dart';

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

  Future<void> writeToken(String token) async {
    try {
      await _storage.write(key: _tokenKey, value: token.trim());
    } catch (_) {
      throw const AppException(
        type: AppErrorType.unknown,
        title: 'Gagal menyimpan sesi',
        message: 'Tidak dapat menyimpan token login secara aman di perangkat.',
        recoveryHint: 'Coba masuk kembali beberapa saat lagi.',
      );
    }
  }

  Future<void> clearToken() async {
    try {
      await _storage.delete(key: _tokenKey);
    } catch (_) {
      // Best-effort local token wipe; do not block sign-out flow.
    }
  }
}
