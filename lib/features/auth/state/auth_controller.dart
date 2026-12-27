import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_error.dart';
import '../../../data/models/auth_user.dart';
import '../../../data/services/auth_api_client.dart';
import '../../../data/services/auth_token_storage.dart';

enum AuthStatus { checking, authenticated, unauthenticated }

class AuthController extends ChangeNotifier {
  AuthController({
    AuthApiClient? authClient,
    AuthTokenStorage? tokenStorage,
  })  : _authClient = authClient ?? AuthApiClient(),
        _tokenStorage = tokenStorage ?? AuthTokenStorage();

  final AuthApiClient _authClient;
  final AuthTokenStorage _tokenStorage;

  AuthStatus _status = AuthStatus.checking;
  AuthUser? _currentUser;
  String? _token;

  AuthStatus get status => _status;
  AuthUser? get currentUser => _currentUser;
  String? get token => _token;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticated &&
      _currentUser != null &&
      _token != null;

  Future<void> restoreSession() async {
    _status = AuthStatus.checking;
    notifyListeners();

    final savedToken = await _tokenStorage.readToken();
    if (savedToken == null) {
      _currentUser = null;
      _token = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    try {
      final user = await _authClient.getSession(savedToken);
      if (user == null) {
        await _tokenStorage.clearToken();
        _currentUser = null;
        _token = null;
        _status = AuthStatus.unauthenticated;
      } else {
        _currentUser = user;
        _token = savedToken;
        _status = AuthStatus.authenticated;
      }
    } on AppException {
      // Backend unreachable or session check failed: require clean sign-in.
      _currentUser = null;
      _token = null;
      _status = AuthStatus.unauthenticated;
    } catch (_) {
      _currentUser = null;
      _token = null;
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final session = await _authClient.signIn(email: email, password: password);
    await _tokenStorage.writeToken(session.token);
    _token = session.token;
    _currentUser = session.user;
    _status = AuthStatus.authenticated;
    notifyListeners();
    return session.user;
  }

  Future<AuthUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final session = await _authClient.signUp(
      name: name,
      email: email,
      password: password,
    );
    await _tokenStorage.writeToken(session.token);
    _token = session.token;
    _currentUser = session.user;
    _status = AuthStatus.authenticated;
    notifyListeners();
    return session.user;
  }

  Future<void> signOut() async {
    final existingToken = _token;
    _currentUser = null;
    _token = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();

    await _tokenStorage.clearToken();
    if (existingToken != null) {
      await _authClient.signOut(existingToken);
    }
  }

  Future<void> handleUnauthorized() async {
    await _tokenStorage.clearToken();
    _currentUser = null;
    _token = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  @override
  void dispose() {
    _authClient.dispose();
    super.dispose();
  }
}
