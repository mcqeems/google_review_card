import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/config/app_config.dart';
import '../../core/errors/app_error.dart';
import '../models/auth_user.dart';

class AuthApiClient {
  AuthApiClient({http.Client? client}) : _client = client ?? http.Client();

  static const Duration _timeout = Duration(seconds: 20);

  final http.Client _client;

  Future<AuthSession> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => _client.post(
        AppConfig.backendEndpoint('/api/auth/sign-up/email'),
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'name': name.trim(),
          'email': email.trim().toLowerCase(),
          'password': password,
        }),
      ),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return _parseAuthSession(response);
    }

    throw _mapAuthError(response, isSignUp: true);
  }

  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => _client.post(
        AppConfig.backendEndpoint('/api/auth/sign-in/email'),
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'email': email.trim().toLowerCase(),
          'password': password,
        }),
      ),
    );

    if (response.statusCode == 200) {
      return _parseAuthSession(response);
    }

    throw _mapAuthError(response, isSignUp: false);
  }

  Future<AuthUser?> getSession(String token) async {
    final response = await _send(
      () => _client.get(
        AppConfig.backendEndpoint('/api/auth/get-session'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ),
    );

    if (response.statusCode == 401 || response.statusCode == 403) {
      return null;
    }

    if (response.statusCode == 200) {
      final body = _tryDecodeMap(response.body);
      final userMap = body?['user'];
      if (userMap is Map<String, dynamic>) {
        final user = AuthUser.fromJson(userMap);
        return user.id.isNotEmpty ? user : null;
      }
      return null;
    }

    throw _mapAuthError(response, isSignUp: false);
  }

  Future<void> signOut(String token) async {
    try {
      await _client
          .post(
            AppConfig.backendEndpoint('/api/auth/sign-out'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: '{}',
          )
          .timeout(_timeout);
    } catch (_) {
      // Best-effort server revoke; local token is always cleared.
    }
  }

  AuthSession _parseAuthSession(http.Response response) {
    final body = _tryDecodeMap(response.body);
    final headerToken = response.headers['set-auth-token']?.trim();
    final bodyToken = (body?['token'] as String?)?.trim();
    final token = (headerToken != null && headerToken.isNotEmpty)
        ? headerToken
        : (bodyToken ?? '');

    final userMap = body?['user'];
    if (token.isEmpty || userMap is! Map<String, dynamic>) {
      throw const AppException(
        type: AppErrorType.unknown,
        title: 'Respons autentikasi tidak lengkap',
        message: 'Server tidak mengembalikan sesi pengguna yang valid.',
      );
    }

    return AuthSession(
      user: AuthUser.fromJson(userMap),
      token: token,
    );
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on TimeoutException {
      throw const AppException(
        type: AppErrorType.timeout,
        title: 'Server autentikasi timeout',
        message: 'Server backend terlalu lama merespons.',
        recoveryHint: 'Periksa koneksi dan status server backend Anda.',
        statusCode: 504,
      );
    } catch (_) {
      if (AppConfig.isBackendUsingPlaceholder) {
        throw const AppException(
          type: AppErrorType.backendUnavailable,
          title: 'Konfigurasi server backend belum diisi',
          message: 'BACKEND_BASE_URL masih menggunakan nilai sementara.',
          recoveryHint:
              'Isi BACKEND_BASE_URL di file .env dengan URL server Elysia Anda.',
        );
      }
      throw const AppException(
        type: AppErrorType.backendUnavailable,
        title: 'Tidak dapat terhubung ke server backend',
        message: 'Gagal menghubungi server autentikasi ReviewCard.',
        recoveryHint:
            'Pastikan server ElysiaJS sedang berjalan dan dapat dijangkau.',
      );
    }
  }

  AppException _mapAuthError(
    http.Response response, {
    required bool isSignUp,
  }) {
    final body = _tryDecodeMap(response.body);
    final code = (body?['code'] ?? '').toString().toUpperCase();
    final rawMessage = (body?['message'] ?? body?['error'] ?? '')
        .toString()
        .toLowerCase();

    if (code.contains('USER_ALREADY_EXISTS') ||
        rawMessage.contains('already exists') ||
        (isSignUp && response.statusCode == 422)) {
      return AppException(
        type: AppErrorType.authEmailTaken,
        title: 'Email sudah terdaftar',
        message: 'Akun dengan email tersebut sudah digunakan.',
        recoveryHint: 'Silakan masuk menggunakan email tersebut atau pakai email lain.',
        statusCode: response.statusCode,
      );
    }

    if (code.contains('PASSWORD_TOO_SHORT') || rawMessage.contains('password')) {
      if (isSignUp && rawMessage.contains('short')) {
        return AppException(
          type: AppErrorType.authInvalidCredentials,
          title: 'Password terlalu pendek',
          message: 'Password minimal 8 karakter.',
          statusCode: response.statusCode,
        );
      }
    }

    if (response.statusCode == 401 ||
        code.contains('INVALID_EMAIL_OR_PASSWORD') ||
        code.contains('INVALID_PASSWORD')) {
      return AppException(
        type: AppErrorType.authInvalidCredentials,
        title: 'Email atau password salah',
        message: 'Kredensial yang Anda masukkan tidak cocok.',
        recoveryHint: 'Periksa kembali email dan password Anda.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode == 403) {
      return AppException(
        type: AppErrorType.authUnauthorized,
        title: 'Akses ditolak (403)',
        message: 'Permintaan autentikasi ditolak oleh server.',
        recoveryHint: 'Periksa konfigurasi TRUSTED_ORIGINS di backend.',
        statusCode: 403,
      );
    }

    return AppException(
      type: AppErrorType.unknown,
      title: 'Autentikasi gagal (${response.statusCode})',
      message: 'Terjadi kesalahan saat memproses akun Anda.',
      recoveryHint: 'Silakan coba lagi beberapa saat lagi.',
      statusCode: response.statusCode,
    );
  }

  Map<String, dynamic>? _tryDecodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  void dispose() => _client.close();
}
