import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/app_error.dart';
import '../../../../core/state/async_command.dart';
import '../../../../core/utils/maps_url_parser.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../data/models/place_conversion_result.dart';
import '../../../../data/models/review_card.dart';
import '../../../cards/state/cards_controller.dart';

enum _EditTargetMode { mapsLink, directUrl }

class EditTargetSheet extends StatefulWidget {
  const EditTargetSheet({
    super.key,
    required this.cardsController,
    required this.card,
  });

  final CardsController cardsController;
  final ReviewCard card;

  @override
  State<EditTargetSheet> createState() => _EditTargetSheetState();
}

class _EditTargetSheetState extends State<EditTargetSheet> {
  _EditTargetMode _mode = _EditTargetMode.mapsLink;
  final TextEditingController _mapsController = TextEditingController();
  late final TextEditingController _directUrlController;
  final AsyncCommand _convertCommand = AsyncCommand();
  final AsyncCommand _saveCommand = AsyncCommand();

  PlaceConversionResult? _convertedPlace;

  @override
  void initState() {
    super.initState();
    _directUrlController = TextEditingController(text: widget.card.reviewUrl);
  }

  @override
  void dispose() {
    _convertCommand.dispose();
    _saveCommand.dispose();
    _mapsController.dispose();
    _directUrlController.dispose();
    super.dispose();
  }

  AppException? get _activeError => _saveCommand.error ?? _convertCommand.error;

  void _clearErrors() {
    _convertCommand.clearError();
    _saveCommand.clearError();
  }

  Future<void> _pasteInto(TextEditingController controller) async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      if (!mounted) return;
      if (text.isEmpty) {
        AppSnackbar.info(context, 'Clipboard kosong.');
        return;
      }
      controller.text = text;
      _clearErrors();
      if (controller == _mapsController) {
        setState(() => _convertedPlace = null);
      }
      AppSnackbar.info(context, 'Link ditempel dari clipboard.');
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.error(context, 'Gagal membaca clipboard.');
    }
  }

  Future<void> _convertMapsUrl() async {
    FocusScope.of(context).unfocus();
    _saveCommand.clearError();

    final raw = _mapsController.text.trim();
    if (raw.isEmpty) {
      _convertCommand.setError(
        const AppException(
          type: AppErrorType.invalidMapsUrl,
          title: 'Link Google Maps kosong',
          message: 'Tempel link Google Maps bisnis baru terlebih dahulu.',
        ),
      );
      AppSnackbar.error(context, 'Link Google Maps masih kosong.');
      return;
    }

    setState(() => _convertedPlace = null);

    final place = await _convertCommand.run(
      () => widget.cardsController.convertMapsLink(raw),
      fallbackError: const AppException(
        type: AppErrorType.unknown,
        title: 'Konversi gagal',
        message: 'Tidak dapat mengonversi link Google Maps saat ini.',
      ),
    );

    if (!mounted) return;
    if (place != null) {
      setState(() => _convertedPlace = place);
      AppSnackbar.success(
        context,
        'Link ulasan baru siap. Verifikasi lalu simpan target.',
      );
      return;
    }

    final error = _convertCommand.error;
    if (error != null) {
      AppSnackbar.error(context, error.title);
    }
  }

  Future<void> _openPreviewUrl(String url) async {
    final uri = MapsUrlParser.parseSafeExternalUri(url);
    if (uri == null) {
      AppSnackbar.error(context, 'Link ulasan tidak valid.');
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!mounted) return;
      if (ok) {
        AppSnackbar.info(context, 'Membuka link ulasan untuk verifikasi...');
      } else {
        AppSnackbar.error(context, 'Gagal membuka link di browser.');
      }
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.error(context, 'Gagal membuka link ulasan.');
    }
  }

  Future<void> _saveTarget() async {
    FocusScope.of(context).unfocus();
    _convertCommand.clearError();

    late final String targetUrl;
    String? nextPlaceId;

    if (_mode == _EditTargetMode.mapsLink) {
      if (_convertedPlace == null) {
        _saveCommand.setError(
          const AppException(
            type: AppErrorType.invalidMapsUrl,
            title: 'Konversi link terlebih dahulu',
            message: 'Ketuk "Konversi Link Maps" agar link ulasan baru terbentuk sebelum disimpan.',
          ),
        );
        AppSnackbar.error(context, 'Konversi link Maps terlebih dahulu.');
        return;
      }
      targetUrl = _convertedPlace!.reviewUrl;
      nextPlaceId = _convertedPlace!.placeId;
    } else {
      final raw = MapsUrlParser.extractUrl(_directUrlController.text);
      if (!MapsUrlParser.isValidHttpUrl(raw)) {
        _saveCommand.setError(
          const AppException(
            type: AppErrorType.invalidMapsUrl,
            title: 'URL target tidak valid',
            message: 'Masukkan URL tujuan lengkap yang diawali https://.',
          ),
        );
        AppSnackbar.error(context, 'Masukkan URL target yang valid.');
        return;
      }
      targetUrl = raw;
      nextPlaceId = MapsUrlParser.extractPlaceIdFromReviewUrl(raw);
    }

    final updated = await _saveCommand.run(
      () => widget.cardsController.updateCardTarget(
        card: widget.card,
        newReviewUrl: targetUrl,
        newPlaceId: nextPlaceId,
      ),
      fallbackError: const AppException(
        type: AppErrorType.unknown,
        title: 'Gagal memperbarui target link',
        message: 'Terjadi kesalahan saat menyimpan perubahan ke Kutt.',
      ),
    );

    if (!mounted) return;
    if (updated != null) {
      Navigator.of(context).pop(updated);
      return;
    }

    final error = _saveCommand.error;
    if (error != null) {
      AppSnackbar.error(context, error.title);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final guard = widget.cardsController.rateLimitGuard;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bottomInset),
      child: ListenableBuilder(
        listenable: Listenable.merge([guard, _convertCommand, _saveCommand]),
        builder: (context, _) {
          final remaining = guard.remainingSeconds;
          final isCoolingDown = remaining > 0;
          final isConverting = _convertCommand.isRunning;
          final isSaving = _saveCommand.isRunning;
          final error = _activeError;

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Ubah Target Link',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'QR pada kartu "${widget.card.businessName}" tetap sama dan tidak perlu dicetak ulang.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<_EditTargetMode>(
                    segments: const [
                      ButtonSegment(
                        value: _EditTargetMode.mapsLink,
                        label: Text('Link Maps'),
                        icon: Icon(Icons.map_outlined, size: 18),
                      ),
                      ButtonSegment(
                        value: _EditTargetMode.directUrl,
                        label: Text('URL Ulasan'),
                        icon: Icon(Icons.link_rounded, size: 18),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (isConverting || isSaving)
                        ? null
                        : (selection) {
                            _clearErrors();
                            setState(() => _mode = selection.first);
                          },
                  ),
                ),
                const SizedBox(height: 16),
                if (_mode == _EditTargetMode.mapsLink) ...[
                  TextField(
                    key: const ValueKey('edit_maps_url_input'),
                    controller: _mapsController,
                    enabled: !isConverting && !isSaving,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) {
                      if (!isConverting && !isSaving && !isCoolingDown) {
                        unawaited(_convertMapsUrl());
                      }
                    },
                    onChanged: (_) {
                      _clearErrors();
                      if (_convertedPlace != null) {
                        setState(() => _convertedPlace = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Link Google Maps baru',
                      hintText: 'https://maps.app.goo.gl/...',
                      suffixIcon: TextButton(
                        onPressed: (isConverting || isSaving)
                            ? null
                            : () => _pasteInto(_mapsController),
                        child: const Text('Tempel'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const ValueKey('edit_convert_maps_button'),
                    onPressed: (isConverting || isSaving || isCoolingDown)
                        ? null
                        : _convertMapsUrl,
                    icon: isConverting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_fix_high_rounded, size: 18),
                    label: Text(
                      isCoolingDown
                          ? 'Tunggu $remaining detik...'
                          : (isConverting
                                ? 'Mengonversi...'
                                : 'Konversi Link Maps'),
                    ),
                  ),
                  if (_convertedPlace != null) ...[
                    const SizedBox(height: 12),
                    Card(
                      color: scheme.surfaceContainerLow,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Target baru siap (${_convertedPlace!.verification}):',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Place ID: ${_convertedPlace!.placeId}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontFamily: 'monospace',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _convertedPlace!.reviewUrl,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: () =>
                                  _openPreviewUrl(_convertedPlace!.reviewUrl),
                              icon: const Icon(
                                Icons.open_in_new_rounded,
                                size: 16,
                              ),
                              label: const Text('Verifikasi Link Ulasan'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ] else ...[
                  TextField(
                    key: const ValueKey('edit_direct_url_input'),
                    controller: _directUrlController,
                    enabled: !isSaving,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) {
                      if (!isSaving) unawaited(_saveTarget());
                    },
                    maxLines: 2,
                    onChanged: (_) => _clearErrors(),
                    decoration: InputDecoration(
                      labelText: 'URL ulasan Google langsung',
                      hintText: 'https://search.google.com/local/writereview?placeid=...',
                      suffixIcon: TextButton(
                        onPressed: isSaving
                            ? null
                            : () => _pasteInto(_directUrlController),
                        child: const Text('Tempel'),
                      ),
                    ),
                  ),
                ],
                if (error != null) ...[
                  const SizedBox(height: 14),
                  ErrorBanner(
                    error: error,
                    cooldownSeconds: error.type == AppErrorType.rateLimited
                        ? remaining
                        : 0,
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton(
                  key: const ValueKey('save_target_button'),
                  onPressed:
                      (isSaving ||
                          isConverting ||
                          (_mode == _EditTargetMode.mapsLink &&
                              _convertedPlace == null))
                      ? null
                      : _saveTarget,
                  child: isSaving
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
                            const Flexible(child: Text('Menyimpan ke Kutt...')),
                          ],
                        )
                      : const Text('Simpan Target Baru'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
