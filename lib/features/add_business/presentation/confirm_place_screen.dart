import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_error.dart';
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

  bool _isSubmitting = false;
  AppException? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.place.inferredBusinessName ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _slugController.dispose();
    super.dispose();
  }

  Future<void> _openVerificationLink() async {
    final uri = Uri.tryParse(widget.place.reviewUrl);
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

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final card = await widget.cardsController.createCard(
        place: widget.place,
        businessName: _nameController.text.trim(),
        address: _addressController.text.trim(),
        customSlug: _slugController.text.trim(),
      );
      if (!mounted) return;
      AppSnackbar.success(
        context,
        'Kartu QR "${card.businessName}" berhasil dibuat!',
      );
      widget.onCardCreated(card);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _error = e;
      });
      AppSnackbar.error(context, e.title);
    } catch (_) {
      if (!mounted) return;
      const fallback = AppException(
        type: AppErrorType.unknown,
        title: 'Gagal membuat short link',
        message: 'Terjadi kesalahan saat menyimpan short link ke Kutt.',
        recoveryHint: 'Silakan coba lagi.',
      );
      setState(() {
        _isSubmitting = false;
        _error = fallback;
      });
      AppSnackbar.error(context, fallback.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final suggestedSlug = MapsUrlParser.suggestCustomSlug(_nameController.text);

    return Scaffold(
      appBar: AppBar(title: const Text('Konfirmasi Tempat')),
      body: SingleChildScrollView(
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
                          Text(
                            'Hasil Konversi Productmate',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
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
                            visualDensity: VisualDensity.compact,
                            onPressed: _copyPlaceId,
                            icon: const Icon(Icons.copy_rounded, size: 16),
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
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: const Text('Buka Link Ulasan untuk Verifikasi'),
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
                  color: isDark
                      ? const Color(0xFF3E2D0F)
                      : const Color(0xFFFEF7E0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF8C6214)
                        : const Color(0xFFF6D57E),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 20,
                      color: isDark
                          ? const Color(0xFFFCD34D)
                          : const Color(0xFFB45309),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${widget.place.verification.isNotEmpty ? "Pastikan halaman ulasan yang terbuka sesuai dengan bisnis kamu sebelum lanjut." : ""}. ',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark
                              ? const Color(0xFFFDE68A)
                              : const Color(0xFF78350F),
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
                enabled: !_isSubmitting,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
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
                enabled: !_isSubmitting,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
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
              TextFormField(
                key: const ValueKey('custom_slug_input'),
                controller: _slugController,
                enabled: !_isSubmitting,
                autocorrect: false,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.short_text_rounded),
                  hintText: suggestedSlug,
                  helperMaxLines: 2,
                  helperText:
                      'Pratinjau: ${AppConfig.kuttHostLabel}/${_slugController.text.trim().isEmpty ? suggestedSlug : _slugController.text.trim()} (kosongkan untuk acak)',
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (!MapsUrlParser.isValidCustomSlug(trimmed)) {
                    return 'Gunakan hanya huruf, angka, "-" atau "_" (maks. 64 karakter).';
                  }
                  return null;
                },
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                ErrorBanner(
                  error: _error!,
                  onRetry: _isSubmitting ? null : _submit,
                ),
              ],
              const SizedBox(height: 22),
              FilledButton(
                key: const ValueKey('confirm_place_button'),
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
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
                          const Text('Membuat Short Link di Kutt...'),
                        ],
                      )
                    : const Text('Ya, Ini Tempat Saya'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                key: const ValueKey('reject_place_button'),
                onPressed: _isSubmitting
                    ? null
                    : () => Navigator.of(context).pop(),
                child: const Text('Bukan, Ulangi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
