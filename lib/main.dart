import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'core/errors/app_error.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'core/widgets/app_snackbar.dart';
import 'core/widgets/circular_wavy_progress_indicator.dart';
import 'core/widgets/error_banner.dart';
import 'data/models/review_card.dart';
import 'features/add_business/presentation/add_business_screen.dart';
import 'features/auth/presentation/auth_screen.dart';
import 'features/auth/state/auth_controller.dart';
import 'features/card_detail/presentation/card_detail_screen.dart';
import 'features/card_preview/presentation/card_preview_screen.dart';
import 'features/cards/state/cards_controller.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/stats/presentation/stats_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);

  final themeController = ThemeController();
  final authController = AuthController();
  late final CardsController cardsController;
  cardsController = CardsController(
    tokenProvider: () => authController.token,
    onUnauthorized: () async {
      cardsController.clear();
      await authController.handleUnauthorized();
    },
  );

  await themeController.load();
  // Kick off session check immediately; UI shows M3 wavy splash while checking.
  authController.restoreSession();

  runApp(
    ReviewCardApp(
      themeController: themeController,
      authController: authController,
      cardsController: cardsController,
    ),
  );
}

class ReviewCardApp extends StatelessWidget {
  const ReviewCardApp({
    super.key,
    required this.themeController,
    required this.authController,
    required this.cardsController,
  });

  final ThemeController themeController;
  final AuthController authController;
  final CardsController cardsController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'ReviewCard',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeController.themeMode,
          home: _AuthRootGate(
            themeController: themeController,
            authController: authController,
            cardsController: cardsController,
          ),
        );
      },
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

  void _onAuthChanged() {
    _syncSessionState();
  }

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
        _triggerCardsLoad(showSuccessToast: false);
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

  void _openAddBusiness(BuildContext context) {
    final navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => AddBusinessScreen(
          cardsController: widget.cardsController,
          onCardCreated: (ReviewCard card) {
            navigator.pushAndRemoveUntil(
              MaterialPageRoute<void>(
                builder: (detailContext) => _buildDetailScreen(
                  detailContext,
                  card,
                ),
              ),
              (route) => route.isFirst,
            );
          },
        ),
      ),
    );
  }

  void _openCardDetail(BuildContext context, ReviewCard card) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (detailContext) => _buildDetailScreen(detailContext, card),
      ),
    );
  }

  Widget _buildDetailScreen(BuildContext context, ReviewCard card) {
    return CardDetailScreen(
      cardsController: widget.cardsController,
      kuttId: card.kuttId,
      initialCard: card,
      onOpenPreview: (selected) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => CardPreviewScreen(card: selected),
          ),
        );
      },
      onOpenStats: (selected) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => StatsScreen(
              cardsController: widget.cardsController,
              card: selected,
            ),
          ),
        );
      },
    );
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
                        ErrorBanner(
                          error:
                              widget.authController.restoreError ??
                              const AppException(
                                type: AppErrorType.backendUnavailable,
                                title: 'Gagal memeriksa sesi',
                                message:
                                    'Tidak dapat terhubung ke server autentikasi.',
                                recoveryHint:
                                    'Periksa koneksi internet Anda lalu coba lagi.',
                              ),
                          onRetry: widget.authController.retryRestoreSession,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          key: const ValueKey('retry_session_button'),
                          onPressed: widget.authController.retryRestoreSession,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Coba Lagi'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          key: const ValueKey('session_error_sign_out_button'),
                          onPressed: _handleSignOut,
                          child: const Text('Keluar / Ganti Akun'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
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
              onCreateCard: () => _openAddBusiness(context),
              onOpenCard: (card) => _openCardDetail(context, card),
              onRefreshCards: () => _triggerCardsLoad(showSuccessToast: true),
              onSignOut: _handleSignOut,
            );
        }
      },
    );
  }
}
