import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_router.dart';
import 'app/app_scope.dart';
import 'core/errors/app_error.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'core/widgets/app_snackbar.dart';
import 'core/widgets/circular_wavy_progress_indicator.dart';
import 'core/widgets/error_banner.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/cards_repository.dart';
import 'data/services/auth_api_client.dart';
import 'data/services/backend_links_api_client.dart';
import 'data/services/kutt_api_client.dart';
import 'data/services/productmate_api_client.dart';
import 'features/auth/presentation/auth_screen.dart';
import 'features/auth/state/auth_controller.dart';
import 'features/cards/state/cards_controller.dart';
import 'features/home/presentation/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');

  final themeController = ThemeController();
  await themeController.load();

  runApp(ReviewCardApp(themeController: themeController));
}

class ReviewCardApp extends StatefulWidget {
  const ReviewCardApp({
    super.key,
    this.themeController,
    this.authController,
    this.cardsController,
    this.autoRestoreSession = true,
  });

  final ThemeController? themeController;
  final AuthController? authController;
  final CardsController? cardsController;
  final bool autoRestoreSession;

  @override
  State<ReviewCardApp> createState() => _ReviewCardAppState();
}

class _ReviewCardAppState extends State<ReviewCardApp> {
  http.Client? _sharedHttpClient;
  late final ThemeController _themeController;
  late final AuthController _authController;
  late final CardsController _cardsController;

  late final bool _ownsThemeController;
  late final bool _ownsAuthController;
  late final bool _ownsCardsController;

  @override
  void initState() {
    super.initState();
    _ownsThemeController = widget.themeController == null;
    _ownsAuthController = widget.authController == null;
    _ownsCardsController = widget.cardsController == null;

    if (_ownsAuthController || _ownsCardsController) {
      _sharedHttpClient = http.Client();
    }

    _themeController = widget.themeController ?? ThemeController();
    if (_ownsThemeController) {
      unawaited(_themeController.load());
    }

    _authController =
        widget.authController ??
        AuthController(
          repository: RemoteAuthRepository(
            authClient: AuthApiClient(client: _sharedHttpClient),
          ),
        );

    _cardsController =
        widget.cardsController ??
        CardsController(
          tokenProvider: () => _authController.token,
          onUnauthorized: () async {
            _cardsController.clear();
            await _authController.handleUnauthorized();
          },
          repository: RemoteCardsRepository(
            backendLinksClient: BackendLinksApiClient(
              client: _sharedHttpClient,
            ),
            productmateClient: ProductmateApiClient(client: _sharedHttpClient),
            kuttClient: KuttApiClient(client: _sharedHttpClient),
          ),
        );

    if (widget.autoRestoreSession) {
      unawaited(_authController.restoreSession());
    }
  }

  @override
  void dispose() {
    if (_ownsCardsController) _cardsController.dispose();
    if (_ownsAuthController) _authController.dispose();
    if (_ownsThemeController) _themeController.dispose();
    _sharedHttpClient?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      themeController: _themeController,
      authController: _authController,
      cardsController: _cardsController,
      child: ListenableBuilder(
        listenable: _themeController,
        builder: (context, _) {
          return MaterialApp(
            title: 'ReviewCard',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: _themeController.themeMode,
            home: _AuthRootGate(
              themeController: _themeController,
              authController: _authController,
              cardsController: _cardsController,
            ),
          );
        },
      ),
    );
  }
}

class _AuthRootGate extends StatefulWidget {
  const _AuthRootGate({
    required this.themeController,
    required this.authController,
    required this.cardsController,
  });

  final ThemeController themeController;
  final AuthController authController;
  final CardsController cardsController;

  @override
  State<_AuthRootGate> createState() => _AuthRootGateState();
}

class _AuthRootGateState extends State<_AuthRootGate> {
  String? _loadedForUserId;

  @override
  void initState() {
    super.initState();
    widget.authController.addListener(_onAuthChanged);
    _syncSessionState();
  }

  @override
  void dispose() {
    widget.authController.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() => _syncSessionState();

  void _syncSessionState() {
    final auth = widget.authController;
    if (!auth.isAuthenticated) {
      if (_loadedForUserId != null) {
        _loadedForUserId = null;
        widget.cardsController.clear();
      }
      return;
    }

    final userId = auth.currentUser!.id;
    if (_loadedForUserId != userId) {
      _loadedForUserId = userId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_triggerCardsLoad(showSuccessToast: false));
      });
    }
  }

  Future<void> _triggerCardsLoad({required bool showSuccessToast}) async {
    try {
      final skipped = await widget.cardsController.loadCards();
      if (!mounted) return;
      if (skipped > 0) {
        AppSnackbar.info(
          context,
          '$skipped kartu tidak ditemukan di server Kutt dan dilewati.',
        );
      } else if (showSuccessToast) {
        AppSnackbar.success(
          context,
          'Daftar kartu berhasil disegarkan (${widget.cardsController.cards.length} kartu).',
        );
      }
    } on AppException catch (e) {
      if (!mounted) return;
      AppSnackbar.error(context, e.title);
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.error(context, 'Gagal menyegarkan daftar kartu.');
    }
  }

  Future<void> _handleSignOut() async {
    widget.cardsController.clear();
    _loadedForUserId = null;
    await widget.authController.signOut();
    if (!mounted) return;
    AppSnackbar.info(context, 'Berhasil keluar dari akun.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.authController,
      builder: (context, _) {
        switch (widget.authController.status) {
          case AuthStatus.checking:
            final theme = Theme.of(context);
            return Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularWavyProgressIndicator(
                      size: 84,
                      strokeWidth: 5.5,
                      semanticsLabel: 'Memeriksa sesi login',
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Memeriksa sesi akun...',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          case AuthStatus.sessionError:
            return _SessionRestoreErrorView(
              error:
                  widget.authController.restoreError ??
                  const AppException(
                    type: AppErrorType.backendUnavailable,
                    title: 'Gagal memeriksa sesi',
                    message: 'Tidak dapat terhubung ke server autentikasi.',
                    recoveryHint:
                        'Periksa koneksi internet Anda lalu coba lagi.',
                  ),
              onRetry: () =>
                  unawaited(widget.authController.retryRestoreSession()),
              onSignOut: () => unawaited(_handleSignOut()),
            );
          case AuthStatus.unauthenticated:
            return AuthScreen(
              authController: widget.authController,
              themeController: widget.themeController,
            );
          case AuthStatus.authenticated:
            return HomeScreen(
              cardsController: widget.cardsController,
              themeController: widget.themeController,
              currentUser: widget.authController.currentUser!,
              onCreateCard: () => unawaited(
                AppRouter.openAddBusiness(
                  context,
                  cardsController: widget.cardsController,
                ),
              ),
              onOpenCard: (card) => unawaited(
                AppRouter.openCardDetail(
                  context,
                  cardsController: widget.cardsController,
                  card: card,
                ),
              ),
              onRefreshCards: () => _triggerCardsLoad(showSuccessToast: true),
              onSignOut: _handleSignOut,
            );
        }
      },
    );
  }
}

class _SessionRestoreErrorView extends StatelessWidget {
  const _SessionRestoreErrorView({
    required this.error,
    required this.onRetry,
    required this.onSignOut,
  });

  final AppException error;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ErrorBanner(error: error, onRetry: onRetry),
                const SizedBox(height: 16),
                FilledButton.icon(
                  key: const ValueKey('retry_session_button'),
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  key: const ValueKey('session_error_sign_out_button'),
                  onPressed: onSignOut,
                  child: const Text('Keluar / Ganti Akun'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
