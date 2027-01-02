import '../models/auth_user.dart';
import '../services/auth_api_client.dart';
import '../services/auth_token_storage.dart';

abstract interface class AuthRepository {
  Future<String?> readSavedToken();

  Future<AuthUser?> getSessionUser(String token);

  Future<AuthSession> signIn({required String email, required String password});

  Future<AuthSession> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<void> signOut(String? token);

  Future<void> clearSavedToken();

  void dispose();
}

class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository({
    AuthApiClient? authClient,
    AuthTokenStorage? tokenStorage,
  }) : _authClient = authClient ?? AuthApiClient(),
       _tokenStorage = tokenStorage ?? AuthTokenStorage();

  final AuthApiClient _authClient;
  final AuthTokenStorage _tokenStorage;

  @override
  Future<String?> readSavedToken() => _tokenStorage.readToken();

  @override
  Future<AuthUser?> getSessionUser(String token) =>
      _authClient.getSession(token);

  @override
  Future<AuthSession> signIn({
    required String email,
    required String password,
  }) async {
    final session = await _authClient.signIn(email: email, password: password);
    await _tokenStorage.writeToken(session.token);
    return session;
  }

  @override
  Future<AuthSession> signUp({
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
    return session;
  }

  @override
  Future<void> signOut(String? token) async {
    await _tokenStorage.clearToken();
    if (token != null && token.isNotEmpty) {
      await _authClient.signOut(token);
    }
  }

  @override
  Future<void> clearSavedToken() => _tokenStorage.clearToken();

  @override
  void dispose() => _authClient.dispose();
}
