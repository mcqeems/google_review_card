import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/errors/app_error.dart';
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

  PlaceConversionResult? _convertedPlace;
  bool _isConverting = false;
  bool _isSaving = false;
  AppException? _error;

  @override
  void initState() {
    super.initState();
    _directUrlController = TextEditingController(text: widget.card.reviewUrl);
  }

  @override
  void dispose() {
    _mapsController.dispose();
    _directUrlController.dispose();
    super.dispose();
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
      setState(() {
        _error = null;
        if (controller == _mapsController) _convertedPlace = null;
      });
      AppSnackbar.info(context, 'Link ditempel dari clipboard.');
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.error(context, 'Gagal membaca clipboard.');
    }
  }

  Future<void> _convertMapsUrl() async {
    FocusScope.of(context).unfocus();
    final raw = _mapsController.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _error = const AppException(
          type: AppErrorType.invalidMapsUrl,
          title: 'Link Google Maps kosong',
          message: 'Tempel link Google Maps bisnis baru terlebih dahulu.',
        );
      });
      AppSnackbar.error(context, 'Link Google Maps masih kosong.');
      return;
    }

    setState(() {
      _isConverting = true;
      _error = null;
      _convertedPlace = null;
    });

    try {
      final place = await widget.cardsController.convertMapsLink(raw);
      if (!mounted) return;
      setState(() {
        _isConverting = false;
        _convertedPlace = place;
      });
      AppSnackbar.success(
        context,
        'Link ulasan baru siap. Verifikasi lalu simpan target.',
      );
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _isConverting = false;
        _error = e;
      });
      AppSnackbar.error(context, e.title);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isConverting = false;
        _error = const AppException(
          type: AppErrorType.unknown,
          title: 'Konversi gagal',
          message: 'Tidak dapat mengonversi link Google Maps saat ini.',
        );
      });
      AppSnackbar.error(context, 'Konversi link Google Maps gagal.');
    }
  }

  Future<void> _openPreviewUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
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

    late final String targetUrl;
    String? nextPlaceId;

    if (_mode == _EditTargetMode.mapsLink) {
      if (_convertedPlace == null) {
        setState(() {
          _error = const AppException(
            type: AppErrorType.invalidMapsUrl,
            title: 'Konversi link terlebih dahulu',
            message:
                'Ketuk "Konversi Link Maps" agar link ulasan baru terbentuk sebelum disimpan.',
          );
        });
        AppSnackbar.error(context, 'Konversi link Maps terlebih dahulu.');
        return;
      }
      targetUrl = _convertedPlace!.reviewUrl;
      nextPlaceId = _convertedPlace!.placeId;
    } else {
      final raw = MapsUrlParser.extractUrl(_directUrlController.text);
      if (!MapsUrlParser.isValidHttpUrl(raw)) {
        setState(() {
          _error = const AppException(
            type: AppErrorType.invalidMapsUrl,
            title: 'URL target tidak valid',
            message: 'Masukkan URL tujuan lengkap yang diawali https://.',
          );
        });
        AppSnackbar.error(context, 'Masukkan URL target yang valid.');
        return;
      }
      targetUrl = raw;
      nextPlaceId = MapsUrlParser.extractPlaceIdFromReviewUrl(raw);
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final updated = await widget.cardsController.updateCardTarget(
        card: widget.card,
        newReviewUrl: targetUrl,
        newPlaceId: nextPlaceId,
      );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = e;
      });
      AppSnackbar.error(context, e.title);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = const AppException(
          type: AppErrorType.unknown,
          title: 'Gagal memperbarui target link',
          message: 'Terjadi kesalahan saat menyimpan perubahan ke Kutt.',
        );
      });
      AppSnackbar.error(context, 'Gagal memperbarui target link.');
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
        listenable: guard,
        builder: (context, _) {
          final remaining = guard.remainingSeconds;
          final isCoolingDown = remaining > 0;

          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ubah Target Link',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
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
                    onSelectionChanged: (_isConverting || _isSaving)
                        ? null
                        : (selection) {
                            setState(() {
                              _mode = selection.first;
                              _error = null;
                            });
                          },
                  ),
                ),
                const SizedBox(height: 16),
                if (_mode == _EditTargetMode.mapsLink) ...[
                  TextField(
                    key: const ValueKey('edit_maps_url_input'),
                    controller: _mapsController,
                    enabled: !_isConverting && !_isSaving,
                    keyboardType: TextInputType.url,
                    onChanged: (_) => setState(() {
                      _error = null;
                      _convertedPlace = null;
                    }),
                    decoration: InputDecoration(
                      labelText: 'Link Google Maps baru',
                      hintText: 'https://maps.app.goo.gl/...',
                      suffixIcon: TextButton(
                        onPressed: (_isConverting || _isSaving)
                            ? null
                            : () => _pasteInto(_mapsController),
                        child: const Text('Tempel'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const ValueKey('edit_convert_maps_button'),
                    onPressed: (_isConverting || _isSaving || isCoolingDown)
                        ? null
                        : _convertMapsUrl,
                    icon: _isConverting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_fix_high_rounded, size: 18),
                    label: Text(
                      isCoolingDown
                          ? 'Tunggu $remaining detik...'
                          : (_isConverting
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
                              icon: const Icon(Icons.open_in_new_rounded, size: 16),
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
                    enabled: !_isSaving,
                    keyboardType: TextInputType.url,
                    maxLines: 2,
                    onChanged: (_) => setState(() => _error = null),
                    decoration: InputDecoration(
                      labelText: 'URL ulasan Google langsung',
                      hintText:
                          'https://search.google.com/local/writereview?placeid=...',
                      suffixIcon: TextButton(
                        onPressed: _isSaving
                            ? null
                            : () => _pasteInto(_directUrlController),
                        child: const Text('Tempel'),
                      ),
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  ErrorBanner(
                    error: _error!,
                    cooldownSeconds:
                        _error!.type == AppErrorType.rateLimited ? remaining : 0,
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton(
                  key: const ValueKey('save_target_button'),
                  onPressed: (_isSaving ||
                          _isConverting ||
                          (_mode == _EditTargetMode.mapsLink &&
                              _convertedPlace == null))
                      ? null
                      : _saveTarget,
                  child: _isSaving
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: scheme.onPrimary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text('Menyimpan ke Kutt...'),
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
