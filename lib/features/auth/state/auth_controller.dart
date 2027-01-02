import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_error.dart';
import '../../../data/models/auth_user.dart';
import '../../../data/repositories/auth_repository.dart';

enum AuthStatus { checking, authenticated, unauthenticated, sessionError }

class AuthController extends ChangeNotifier {
  AuthController({AuthRepository? repository})
    : _repository = repository ?? RemoteAuthRepository();

  final AuthRepository _repository;

  AuthStatus _status = AuthStatus.checking;
  AuthUser? _currentUser;
  String? _token;
  AppException? _restoreError;

  AuthStatus get status => _status;
  AuthUser? get currentUser => _currentUser;
  String? get token => _token;
  AppException? get restoreError => _restoreError;

  bool get isAuthenticated =>
      _status == AuthStatus.authenticated &&
      _currentUser != null &&
      _token != null;

  Future<void> restoreSession() async {
    _status = AuthStatus.checking;
    _restoreError = null;
    notifyListeners();

    final savedToken = await _repository.readSavedToken();
    if (savedToken == null) {
      _currentUser = null;
      _token = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    try {
      final user = await _repository.getSessionUser(savedToken);
      if (user == null) {
        await _repository.clearSavedToken();
        _currentUser = null;
        _token = null;
        _status = AuthStatus.unauthenticated;
      } else {
        _currentUser = user;
        _token = savedToken;
        _status = AuthStatus.authenticated;
      }
    } on AppException catch (e) {
      if (e.type == AppErrorType.authUnauthorized) {
        await _repository.clearSavedToken();
        _currentUser = null;
        _token = null;
        _status = AuthStatus.unauthenticated;
      } else {
        _currentUser = null;
        _token = null;
        _restoreError = e;
        _status = AuthStatus.sessionError;
      }
    } catch (_) {
      _currentUser = null;
      _token = null;
      _restoreError = const AppException(
        type: AppErrorType.backendUnavailable,
        title: 'Gagal memeriksa sesi',
        message:
            'Tidak dapat menghubungi server untuk memverifikasi akun Anda.',
        recoveryHint: 'Periksa koneksi internet Anda lalu coba lagi.',
      );
      _status = AuthStatus.sessionError;
    }
    notifyListeners();
  }

  Future<void> retryRestoreSession() => restoreSession();

  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final session = await _repository.signIn(email: email, password: password);
    _token = session.token;
    _currentUser = session.user;
    _restoreError = null;
    _status = AuthStatus.authenticated;
    notifyListeners();
    return session.user;
  }

  Future<AuthUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final session = await _repository.signUp(
      name: name,
      email: email,
      password: password,
    );
    _token = session.token;
    _currentUser = session.user;
    _restoreError = null;
    _status = AuthStatus.authenticated;
    notifyListeners();
    return session.user;
  }

  Future<void> signOut() async {
    final existingToken = _token;
    _currentUser = null;
    _token = null;
    _restoreError = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();

    await _repository.signOut(existingToken);
  }

  Future<void> handleUnauthorized() async {
    await _repository.clearSavedToken();
    _currentUser = null;
    _token = null;
    _restoreError = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  @override
  void dispose() {
    _repository.dispose();
    super.dispose();
  }
}
