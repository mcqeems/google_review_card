import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/state/async_command.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/utils/maps_url_parser.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../data/models/place_conversion_result.dart';
import '../../../data/models/review_card.dart';
import '../../cards/state/cards_controller.dart';

class ConfirmPlaceScreen extends StatefulWidget {
  const ConfirmPlaceScreen({
    super.key,
    required this.cardsController,
    required this.place,
    required this.onCardCreated,
  });

  final CardsController cardsController;
  final PlaceConversionResult place;
  final ValueChanged<ReviewCard> onCardCreated;

  @override
  State<ConfirmPlaceScreen> createState() => _ConfirmPlaceScreenState();
}

class _ConfirmPlaceScreenState extends State<ConfirmPlaceScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _slugController = TextEditingController();
  final AsyncCommand _submitCommand = AsyncCommand();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.place.inferredBusinessName ?? '',
    );
  }

  @override
  void dispose() {
    _submitCommand.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _slugController.dispose();
    super.dispose();
  }

  Future<void> _openVerificationLink() async {
    final uri = MapsUrlParser.parseSafeExternalUri(widget.place.reviewUrl);
    if (uri == null) {
      AppSnackbar.error(context, 'URL ulasan tidak valid.');
      return;
    }
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      if (launched) {
        AppSnackbar.info(
          context,
          'Membuka halaman ulasan Google untuk verifikasi...',
        );
      } else {
        AppSnackbar.error(
          context,
          'Tidak dapat membuka browser untuk memverifikasi link.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      AppSnackbar.error(context, 'Gagal membuka link ulasan Google.');
    }
  }

  Future<void> _copyPlaceId() async {
    await Clipboard.setData(ClipboardData(text: widget.place.placeId));
    if (!mounted) return;
    AppSnackbar.info(context, 'Place ID disalin ke clipboard.');
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      AppSnackbar.error(context, 'Periksa kembali data bisnis yang diisi.');
      return;
    }

    final card = await _submitCommand.run(
      () => widget.cardsController.createCard(
        place: widget.place,
        businessName: _nameController.text.trim(),
        address: _addressController.text.trim(),
        customSlug: _slugController.text.trim(),
      ),
      fallbackError: const AppException(
        type: AppErrorType.unknown,
        title: 'Gagal membuat short link',
        message: 'Terjadi kesalahan saat menyimpan short link ke Kutt.',
        recoveryHint: 'Silakan coba lagi.',
      ),
    );

    if (!mounted) return;
    if (card != null) {
      AppSnackbar.success(
        context,
        'Kartu QR "${card.businessName}" berhasil dibuat!',
      );
      widget.onCardCreated(card);
      return;
    }

    final error = _submitCommand.error;
    if (error != null) {
      AppSnackbar.error(context, error.title);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantics = AppSemanticColors.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Konfirmasi Tempat')),
      body: ListenableBuilder(
        listenable: _submitCommand,
        builder: (context, _) {
          final isSubmitting = _submitCommand.isRunning;
          final error = _submitCommand.error;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Langkah 2 — Pastikan link ulasan sesuai dengan bisnis kamu:',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                size: 18,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Hasil Konversi Productmate',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Place ID: ${widget.place.placeId}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Salin Place ID',
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                onPressed: _copyPlaceId,
                                icon: const Icon(Icons.copy_rounded, size: 18),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.place.reviewUrl,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            key: const ValueKey('open_review_url_button'),
                            onPressed: _openVerificationLink,
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Buka Link Ulasan untuk Verifikasi',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: semantics.warningContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: semantics.warningBorder),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 20,
                          color: semantics.warningIcon,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Pastikan halaman ulasan yang terbuka sesuai dengan bisnis kamu sebelum lanjut.',
                            key: const ValueKey('verification_warning_text'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: semantics.onWarningContainer,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Nama Bisnis',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: const ValueKey('business_name_input'),
                    controller: _nameController,
                    enabled: !isSubmitting,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nama Bisnis',
                      hintText: 'Contoh: Kopi Senja',
                      prefixIcon: Icon(Icons.storefront_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama bisnis wajib diisi agar tampil di kartu QR.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Alamat Bisnis (opsional)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: const ValueKey('business_address_input'),
                    controller: _addressController,
                    enabled: !isSubmitting,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Alamat Bisnis (opsional)',
                      hintText: 'Contoh: Jl. Ponorogo-Pacitan No. 12, Ponorogo',
                      prefixIcon: Icon(Icons.place_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Nama pendek short link (opsional)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListenableBuilder(
                    listenable: Listenable.merge([
                      _nameController,
                      _slugController,
                    ]),
                    builder: (context, _) {
                      final suggestedSlug = MapsUrlParser.suggestCustomSlug(
                        _nameController.text,
                      );
                      final customSlug = _slugController.text.trim();
                      final previewSlug = customSlug.isEmpty
                          ? suggestedSlug
                          : customSlug;

                      return TextFormField(
                        key: const ValueKey('custom_slug_input'),
                        controller: _slugController,
                        enabled: !isSubmitting,
                        autocorrect: false,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (!isSubmitting) unawaited(_submit());
                        },
                        decoration: InputDecoration(
                          labelText: 'Nama pendek short link (opsional)',
                          prefixIcon: const Icon(Icons.short_text_rounded),
                          hintText: suggestedSlug,
                          helperMaxLines: 2,
                          helperText:
                              'Pratinjau: ${AppConfig.kuttHostLabel}/$previewSlug (kosongkan untuk acak)',
                        ),
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (!MapsUrlParser.isValidCustomSlug(trimmed)) {
                            return 'Gunakan hanya huruf, angka, "-" atau "_" (maks. 64 karakter).';
                          }
                          return null;
                        },
                      );
                    },
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 16),
                    ErrorBanner(
                      error: error,
                      onRetry: isSubmitting ? null : _submit,
                    ),
                  ],
                  const SizedBox(height: 22),
                  FilledButton(
                    key: const ValueKey('confirm_place_button'),
                    onPressed: isSubmitting ? null : _submit,
                    child: isSubmitting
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
                              const Flexible(
                                child: Text('Membuat Short Link di Kutt...'),
                              ),
                            ],
                          )
                        : const Text('Ya, Ini Tempat Saya'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    key: const ValueKey('reject_place_button'),
                    onPressed: isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Bukan, Ulangi'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
