import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/state/async_command.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../data/models/review_card.dart';
import '../../cards/state/cards_controller.dart';
import 'widgets/maps_guide_card.dart';

class AddBusinessScreen extends StatefulWidget {
  const AddBusinessScreen({
    super.key,
    required this.cardsController,
    required this.onCardCreated,
  });

  final CardsController cardsController;
  final ValueChanged<ReviewCard> onCardCreated;

  @override
  State<AddBusinessScreen> createState() => _AddBusinessScreenState();
}

class _AddBusinessScreenState extends State<AddBusinessScreen> {
  final TextEditingController _urlController = TextEditingController();
  final AsyncCommand _convertCommand = AsyncCommand();

  @override
  void dispose() {
    _convertCommand.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      if (!mounted) return;
      if (text.isEmpty) {
        AppSnackbar.info(
          context,
          'Clipboard kosong. Salin link Google Maps dulu.',
        );
        return;
      }
      _urlController.text = text;
      _convertCommand.clearError();
      AppSnackbar.info(context, 'Link ditempel dari clipboard.');
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.error(
        context,
        'Gagal membaca clipboard. Tempel secara manual.',
      );
    }
  }

  Future<void> _convertLink() async {
    FocusScope.of(context).unfocus();

    final rawInput = _urlController.text.trim();
    if (rawInput.isEmpty) {
      const emptyError = AppException(
        type: AppErrorType.invalidMapsUrl,
        title: 'Link Google Maps masih kosong',
        message: 'Tempel link Google Maps bisnis kamu terlebih dahulu.',
      );
      _convertCommand.setError(emptyError);
      AppSnackbar.error(context, emptyError.message);
      return;
    }

    final place = await _convertCommand.run(
      () => widget.cardsController.convertMapsLink(rawInput),
      fallbackError: const AppException(
        type: AppErrorType.unknown,
        title: 'Terjadi kesalahan',
        message: 'Tidak dapat memproses link Google Maps saat ini.',
        recoveryHint: 'Silakan coba lagi.',
      ),
    );

    if (!mounted) return;
    if (place != null) {
      AppSnackbar.success(
        context,
        'Link ulasan ditemukan! Silakan konfirmasi detail tempat.',
      );
      await AppRouter.openConfirmPlace(
        context,
        cardsController: widget.cardsController,
        place: place,
        onCardCreated: widget.onCardCreated,
      );
      return;
    }

    final error = _convertCommand.error;
    if (error != null) {
      AppSnackbar.error(context, error.title);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final guard = widget.cardsController.rateLimitGuard;

    return Scaffold(
      appBar: AppBar(title: const Text('Buat Kartu Baru')),
      body: ListenableBuilder(
        listenable: Listenable.merge([guard, _convertCommand]),
        builder: (context, _) {
          final remaining = guard.remainingSeconds;
          final isBlocked = remaining > 0;
          final isLoading = _convertCommand.isRunning;
          final error = _convertCommand.error;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Langkah 1 — Tempel Link Google Maps',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                const MapsGuideCard(),
                const SizedBox(height: 20),
                Text(
                  'Link Google Maps',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const ValueKey('maps_url_input'),
                  controller: _urlController,
                  enabled: !isLoading,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.done,
                  maxLines: 3,
                  onChanged: (_) => _convertCommand.clearError(),
                  onSubmitted: (_) {
                    if (!isLoading && !isBlocked) unawaited(_convertLink());
                  },
                  decoration: InputDecoration(
                    labelText: 'Link Google Maps',
                    hintText: 'https://maps.app.goo.gl/...',
                    prefixIcon: const Icon(Icons.link_rounded),
                    suffixIcon: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _urlController,
                      builder: (context, value, _) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (value.text.isNotEmpty)
                              IconButton(
                                tooltip: 'Hapus teks',
                                onPressed: isLoading
                                    ? null
                                    : () {
                                        _urlController.clear();
                                        _convertCommand.clearError();
                                      },
                                icon: const Icon(Icons.clear_rounded, size: 18),
                              ),
                            TextButton(
                              onPressed: isLoading ? null : _pasteFromClipboard,
                              child: const Text('Tempel'),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Mendukung link pendek maps.app.goo.gl maupun URL Google Maps lengkap.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 16),
                  ErrorBanner(
                    error: error,
                    cooldownSeconds: error.type == AppErrorType.rateLimited
                        ? remaining
                        : 0,
                    onRetry: (isLoading || isBlocked) ? null : _convertLink,
                  ),
                ] else if (isBlocked) ...[
                  const SizedBox(height: 16),
                  ErrorBanner(
                    error: const AppException(
                      type: AppErrorType.rateLimited,
                      title: 'Batas permintaan Productmate aktif (429)',
                      message: 'Tunggu hingga hitung mundur selesai sebelum mencoba lagi.',
                    ),
                    cooldownSeconds: remaining,
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  key: const ValueKey('convert_maps_button'),
                  onPressed: (isLoading || isBlocked) ? null : _convertLink,
                  child: isLoading
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Flexible(child: Text('Mengonversi Link...')),
                          ],
                        )
                      : Text(
                          isBlocked
                              ? 'Tunggu $remaining detik...'
                              : 'Buat Link Ulasan',
                        ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Link akan diubah otomatis menjadi link ulasan Google lewat Productmate, lalu dipendekkan dengan Kutt.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
