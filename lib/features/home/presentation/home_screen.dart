import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/circular_wavy_progress_indicator.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../data/models/auth_user.dart';
import '../../../data/models/review_card.dart';
import '../../cards/state/cards_controller.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.cardsController,
    required this.themeController,
    required this.currentUser,
    required this.onCreateCard,
    required this.onOpenCard,
    required this.onRefreshCards,
    required this.onSignOut,
  });

  final CardsController cardsController;
  final ThemeController themeController;
  final AuthUser currentUser;
  final VoidCallback onCreateCard;
  final ValueChanged<ReviewCard> onOpenCard;
  final Future<void> Function() onRefreshCards;
  final Future<void> Function() onSignOut;

  Future<void> _copyShortLink(BuildContext context, ReviewCard card) async {
    await Clipboard.setData(ClipboardData(text: card.shortLink));
    if (!context.mounted) return;
    AppSnackbar.info(context, 'Short link disalin: ${card.displayShortLink}');
  }

  Future<void> _confirmDelete(BuildContext context, ReviewCard card) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Hapus Kartu?'),
          content: Text(
            'Kartu "${card.businessName}" dan short link ${card.displayShortLink} akan dihapus dari server Kutt dan akun Anda.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 42),
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await cardsController.deleteCard(card);
      if (!context.mounted) return;
      AppSnackbar.success(
        context,
        'Kartu "${card.businessName}" berhasil dihapus.',
      );
    } on AppException catch (e) {
      if (!context.mounted) return;
      AppSnackbar.error(context, e.fullMessage);
    } catch (_) {
      if (!context.mounted) return;
      AppSnackbar.error(context, 'Gagal menghapus kartu. Silakan coba lagi.');
    }
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: const Text('Keluar dari Akun?'),
          content: Text(
            'Anda akan keluar dari akun ${currentUser.email}. Data kartu tetap tersimpan aman di server.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              key: const ValueKey('confirm_sign_out_button'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 42),
                backgroundColor: scheme.error,
                foregroundColor: scheme.onError,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;
    await onSignOut();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = themeController.isCurrentlyDark(context);

    return ListenableBuilder(
      listenable: cardsController,
      builder: (context, _) {
        final hydration = cardsController.hydration;
        final isHydrating = hydration.isLoading;

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 72,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('ReviewCard'),
                const SizedBox(height: 2),
                Text(
                  currentUser.name.isNotEmpty
                      ? 'Halo, ${currentUser.name}'
                      : 'Kartu QR Google Review kamu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                key: const ValueKey('refresh_cards_button'),
                tooltip: 'Segarkan daftar kartu',
                onPressed: isHydrating ? null : onRefreshCards,
                icon: const Icon(Icons.refresh_rounded),
              ),
              IconButton(
                tooltip:
                    isDark ? 'Ganti ke tema terang' : 'Ganti ke tema gelap',
                onPressed: () async {
                  final nextMode = await themeController.toggle(context);
                  if (!context.mounted) return;
                  AppSnackbar.info(
                    context,
                    nextMode == ThemeMode.dark
                        ? 'Tema gelap diaktifkan'
                        : 'Tema terang diaktifkan',
                  );
                },
                icon: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                ),
              ),
              PopupMenuButton<String>(
                key: const ValueKey('account_menu_button'),
                tooltip: 'Akun',
                icon: const Icon(Icons.account_circle_outlined),
                onSelected: (value) {
                  if (value == 'logout') _confirmSignOut(context);
                },
                itemBuilder: (_) => [
                  PopupMenuItem<String>(
                    enabled: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentUser.name.isNotEmpty
                              ? currentUser.name
                              : 'Pengguna',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        Text(
                          currentUser.email,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem<String>(
                    key: const ValueKey('logout_menu_item'),
                    value: 'logout',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.logout_rounded, color: scheme.error),
                      title: Text(
                        'Keluar',
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: _buildBody(context, hydration),
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: FilledButton.icon(
              key: const ValueKey('create_card_button'),
              onPressed: isHydrating ? null : onCreateCard,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Buat Kartu Baru'),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, HydrationProgress hydration) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (hydration.isLoading || !cardsController.isLoaded) {
      return _SequentialHydrationView(hydration: hydration);
    }

    final cards = cardsController.cards;
    if (hydration.error != null && cards.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: ErrorBanner(
              error: hydration.error!,
              onRetry: onRefreshCards,
            ),
          ),
        ),
      );
    }

    if (cards.isEmpty) {
      return _EmptyCardsView(onCreateCard: onCreateCard);
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: cards.length + 1,
      separatorBuilder: (_, index) => SizedBox(height: index == 0 ? 12 : 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Row(
            children: [
              Text(
                'Kartu Saya',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${cards.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );
        }

        final card = cards[index - 1];
        return _ReviewCardTile(
          card: card,
          onTap: () => onOpenCard(card),
          onCopy: () => _copyShortLink(context, card),
          onDelete: () => _confirmDelete(context, card),
        );
      },
    );
  }
}

class _SequentialHydrationView extends StatelessWidget {
  const _SequentialHydrationView({required this.hydration});

  final HydrationProgress hydration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final progress = hydration.progress;
    final percentText =
        progress != null ? '${(progress * 100).round()}%' : null;

    final title = hydration.phase == HydrationPhase.hydratingKutt &&
            hydration.totalSteps > 0
        ? 'Memuat kartu ${hydration.currentStep} dari ${hydration.totalSteps}'
        : 'Mengambil daftar kartu...';

    final subtitle = hydration.phase == HydrationPhase.hydratingKutt
        ? 'Mengambil detail & statistik terbaru dari Kutt secara berurutan...'
        : 'Menghubungkan ke database akun Anda...';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularWavyProgressIndicator(
                key: const ValueKey('wavy_hydration_progress'),
                value: progress,
                size: 112,
                strokeWidth: 6.5,
                waveCount: 10,
                waveAmplitude: 3.6,
                semanticsLabel: title,
                center: percentText != null
                    ? Text(
                        percentText,
                        key: const ValueKey('wavy_hydration_percent'),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.primary,
                        ),
                      )
                    : Icon(
                        Icons.sync_rounded,
                        size: 28,
                        color: scheme.primary,
                      ),
              ),
              const SizedBox(height: 22),
              Text(
                title,
                key: const ValueKey('wavy_hydration_step_text'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (hydration.currentBusinessName != null &&
                  hydration.currentBusinessName!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    hydration.currentBusinessName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewCardTile extends StatelessWidget {
  const _ReviewCardTile({
    required this.card,
    required this.onTap,
    required this.onCopy,
    required this.onDelete,
  });

  final ReviewCard card;
  final VoidCallback onTap;
  final VoidCallback onCopy;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final createdLabel =
        DateFormat('d MMM yyyy', 'id_ID').format(card.createdAt.toLocal());

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.qr_code_2_rounded,
                  color: scheme.onPrimaryContainer,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.businessName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      card.displayShortLink,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${card.visitCount} kunjungan • Dibuat $createdLabel',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Menu kartu',
                onSelected: (value) {
                  if (value == 'open') onTap();
                  if (value == 'copy') onCopy();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'open',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.qr_code_rounded),
                      title: Text('Detail & QR'),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'copy',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.copy_rounded),
                      title: Text('Salin Short Link'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: scheme.error,
                      ),
                      title: Text(
                        'Hapus Kartu',
                        style: TextStyle(color: scheme.error),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyCardsView extends StatelessWidget {
  const _EmptyCardsView({required this.onCreateCard});

  final VoidCallback onCreateCard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.qr_code_2_rounded,
                      size: 62,
                      color: scheme.primary,
                    ),
                    Positioned(
                      right: 14,
                      bottom: 14,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: scheme.surface,
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.star_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Belum ada kartu QR',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tempel link Google Maps bisnis Anda untuk membuat kartu QR ulasan Google yang tersinkron di akun Anda.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: scheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'QR dinamis via Kutt + akun cloud: akses kartu dari perangkat mana saja tanpa cetak ulang.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
