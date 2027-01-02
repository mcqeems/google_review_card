import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/utils/maps_url_parser.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/confirm_delete_card_dialog.dart';
import '../../../core/widgets/review_qr_view.dart';
import '../../../data/models/review_card.dart';
import '../../cards/state/cards_controller.dart';
import 'widgets/edit_target_sheet.dart';

class CardDetailScreen extends StatefulWidget {
  const CardDetailScreen({
    super.key,
    required this.cardsController,
    required this.kuttId,
    required this.initialCard,
    required this.onOpenPreview,
    required this.onOpenStats,
  });

  final CardsController cardsController;
  final String kuttId;
  final ReviewCard initialCard;
  final ValueChanged<ReviewCard> onOpenPreview;
  final ValueChanged<ReviewCard> onOpenStats;

  @override
  State<CardDetailScreen> createState() => _CardDetailScreenState();
}

class _CardDetailScreenState extends State<CardDetailScreen> {
  bool _isDeleting = false;

  ReviewCard get _currentCard =>
      widget.cardsController.findById(widget.kuttId) ?? widget.initialCard;

  Future<void> _copyShortLink(ReviewCard card) async {
    await Clipboard.setData(ClipboardData(text: card.shortLink));
    if (!mounted) return;
    AppSnackbar.info(context, 'Short link disalin: ${card.displayShortLink}');
  }

  Future<void> _openShortLink(ReviewCard card) async {
    final uri = MapsUrlParser.parseSafeExternalUri(card.shortLink);
    if (uri == null) {
      AppSnackbar.error(context, 'Short link tidak valid.');
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (ok) {
        AppSnackbar.info(context, 'Membuka short link di browser...');
      } else {
        AppSnackbar.error(context, 'Tidak dapat membuka short link.');
      }
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.error(context, 'Gagal membuka short link.');
    }
  }

  Future<void> _shareShortLink(ReviewCard card) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text:
              'Berikan ulasan Google untuk ${card.businessName}: ${card.shortLink}',
          subject: 'Ulasan Google — ${card.businessName}',
        ),
      );
      if (!mounted) return;
      AppSnackbar.info(context, 'Dialog berbagi dibuka.');
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.error(context, 'Gagal membagikan short link.');
    }
  }

  Future<void> _openEditTarget(ReviewCard card) async {
    final updated = await showModalBottomSheet<ReviewCard>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) =>
          EditTargetSheet(cardsController: widget.cardsController, card: card),
    );
    if (updated != null && mounted) {
      AppSnackbar.success(
        context,
        'Target link diperbarui! QR lama tetap aktif tanpa cetak ulang.',
      );
    }
  }

  Future<void> _confirmDelete(ReviewCard card) async {
    final confirmed = await showConfirmDeleteCardDialog(context, card);
    if (!confirmed || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await widget.cardsController.deleteCard(card);
      if (!mounted) return;
      AppSnackbar.success(
        context,
        'Kartu "${card.businessName}" berhasil dihapus.',
      );
      Navigator.of(context).pop();
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      AppSnackbar.error(context, e.fullMessage);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      AppSnackbar.error(context, 'Gagal menghapus kartu. Silakan coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.cardsController,
      builder: (context, _) {
        final card = _currentCard;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Kartu'),
            actions: [
              IconButton(
                tooltip: 'Bagikan short link',
                onPressed: _isDeleting ? null : () => _shareShortLink(card),
                icon: const Icon(Icons.share_outlined),
              ),
              IconButton(
                key: const ValueKey('delete_card_button'),
                tooltip: _isDeleting ? 'Menghapus kartu...' : 'Hapus kartu',
                onPressed: _isDeleting ? null : () => _confirmDelete(card),
                icon: _isDeleting
                    ? const ExcludeSemantics(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : Icon(Icons.delete_outline_rounded, color: scheme.error),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            child: Column(
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    card.businessName,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (card.address.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    card.address,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Semantics(
                  button: true,
                  label:
                      'Buka pratinjau kartu cetak untuk ${card.businessName}',
                  child: Material(
                    color: Colors.white,
                    elevation: 1,
                    shadowColor: Colors.black.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: const ValueKey('qr_preview_tap_target'),
                      onTap: () => widget.onOpenPreview(card),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(alpha: 0.7),
                          ),
                        ),
                        child: ReviewQrView(
                          data: card.shortLink,
                          size: 216,
                          padding: const EdgeInsets.all(8),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.only(left: 14, right: 4),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          card.displayShortLink,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        tooltip: 'Salin short link',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: () => _copyShortLink(card),
                        icon: Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Buka short link',
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        onPressed: () => _openShortLink(card),
                        icon: Icon(
                          Icons.open_in_new_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Ketuk QR untuk melihat pratinjau kartu',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                Semantics(
                  button: true,
                  child: MergeSemantics(
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: const ValueKey('open_stats_card_button'),
                        onTap: () => widget.onOpenStats(card),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: scheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.bar_chart_rounded,
                                  color: scheme.onSecondaryContainer,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Total kunjungan: ${card.visitCount}',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Ketuk untuk melihat grafik statistik Kutt',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  color: scheme.surfaceContainerLow,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.subdirectory_arrow_right_rounded,
                              size: 18,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Target Link Ulasan Aktif',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          card.reviewUrl,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurface,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  key: const ValueKey('open_card_preview_button'),
                  onPressed: () => widget.onOpenPreview(card),
                  icon: const Icon(Icons.credit_card_outlined),
                  label: const Text('Pratinjau Kartu'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  key: const ValueKey('edit_target_link_button'),
                  onPressed: _isDeleting ? null : () => _openEditTarget(card),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Ubah Target Link'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
