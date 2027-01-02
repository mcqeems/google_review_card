import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/export/image_exporter.dart';
import '../../../core/utils/maps_url_parser.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../data/models/review_card.dart';
import 'widgets/review_card_mockup.dart';

class CardPreviewScreen extends StatefulWidget {
  const CardPreviewScreen({super.key, required this.card});

  final ReviewCard card;

  @override
  State<CardPreviewScreen> createState() => _CardPreviewScreenState();
}

class _CardPreviewScreenState extends State<CardPreviewScreen> {
  final GlobalKey _frontKey = GlobalKey();
  final GlobalKey _backKey = GlobalKey();
  final GlobalKey _combinedKey = GlobalKey();

  CardPrintTheme _printTheme = CardPrintTheme.light;
  CardExportMode _exportMode = CardExportMode.separateFiles;
  bool _isExporting = false;

  String get _fileSlug {
    final base = widget.card.shortAddress.isNotEmpty
        ? widget.card.shortAddress
        : MapsUrlParser.suggestCustomSlug(widget.card.businessName);
    final safe = base.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '-');
    final themeSuffix = _printTheme == CardPrintTheme.dark ? 'dark' : 'light';
    return 'ReviewCard_${safe}_$themeSuffix';
  }

  Future<List<ExportedPng>> _renderSelectedPngs() async {
    if (_exportMode == CardExportMode.separateFiles) {
      final frontBytes = await CardImageExporter.captureBoundaryPng(_frontKey);
      final backBytes = await CardImageExporter.captureBoundaryPng(_backKey);
      return [
        ExportedPng(baseName: '${_fileSlug}_depan', bytes: frontBytes),
        ExportedPng(baseName: '${_fileSlug}_belakang', bytes: backBytes),
      ];
    }

    final combinedBytes = await CardImageExporter.captureBoundaryPng(
      _combinedKey,
    );
    return [
      ExportedPng(baseName: '${_fileSlug}_lembar_cetak', bytes: combinedBytes),
    ];
  }

  Future<void> _savePng() async {
    setState(() => _isExporting = true);
    try {
      final files = await _renderSelectedPngs();
      final resultMessage = await CardImageExporter.savePngs(files);
      if (!mounted) return;
      setState(() => _isExporting = false);
      AppSnackbar.success(context, resultMessage);
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      AppSnackbar.error(context, e.fullMessage);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      AppSnackbar.error(context, 'Gagal mengekspor gambar kartu PNG.');
    }
  }

  Future<void> _sharePng() async {
    setState(() => _isExporting = true);
    try {
      final files = await _renderSelectedPngs();
      await CardImageExporter.sharePngs(
        files,
        shareText: 'Kartu QR Google Review — ${widget.card.businessName}',
      );
      if (!mounted) return;
      setState(() => _isExporting = false);
      AppSnackbar.info(context, 'Kartu PNG siap dibagikan.');
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      AppSnackbar.error(context, e.fullMessage);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isExporting = false);
      AppSnackbar.error(context, 'Gagal membagikan gambar kartu.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Pratinjau Kartu')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Semantics(
                container: true,
                label: 'Tema cetak kartu',
                child: SegmentedButton<CardPrintTheme>(
                  key: const ValueKey('card_theme_toggle'),
                  segments: const [
                    ButtonSegment(
                      value: CardPrintTheme.light,
                      label: Text('Light'),
                      icon: Icon(Icons.light_mode_outlined, size: 18),
                    ),
                    ButtonSegment(
                      value: CardPrintTheme.dark,
                      label: Text('Dark'),
                      icon: Icon(Icons.dark_mode_outlined, size: 18),
                    ),
                  ],
                  selected: {_printTheme},
                  onSelectionChanged: _isExporting
                      ? null
                      : (selection) {
                          final next = selection.first;
                          setState(() => _printTheme = next);
                          AppSnackbar.info(
                            context,
                            next == CardPrintTheme.dark
                                ? 'Pratinjau kartu tema Dark aktif.'
                                : 'Pratinjau kartu tema Light aktif.',
                          );
                        },
                ),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: RepaintBoundary(
                  key: _combinedKey,
                  child: Container(
                    color: theme.scaffoldBackgroundColor,
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Depan',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        RepaintBoundary(
                          key: _frontKey,
                          child: ReviewCardFront(printTheme: _printTheme),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Belakang',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        RepaintBoundary(
                          key: _backKey,
                          child: ReviewCardBack(
                            card: widget.card,
                            printTheme: _printTheme,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Format Ekspor PNG',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<CardExportMode>(
              key: const ValueKey('export_mode_toggle'),
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: CardExportMode.separateFiles,
                  label: Text('2 File Terpisah'),
                ),
                ButtonSegment(
                  value: CardExportMode.combinedSheet,
                  label: Text('1 Lembar Cetak'),
                ),
              ],
              selected: {_exportMode},
              onSelectionChanged: _isExporting
                  ? null
                  : (selection) =>
                        setState(() => _exportMode = selection.first),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                key: const ValueKey('save_png_button'),
                onPressed: _isExporting ? null : _savePng,
                icon: _isExporting
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: scheme.onSurfaceVariant,
                        ),
                      )
                    : const Icon(Icons.download_rounded),
                label: Text(
                  _isExporting ? 'Mengekspor...' : 'Simpan Gambar (PNG)',
                ),
              ),
            ),
            const SizedBox(width: 10),
            IconButton.outlined(
              key: const ValueKey('share_png_button'),
              tooltip: 'Bagikan PNG',
              onPressed: _isExporting ? null : _sharePng,
              icon: const Icon(Icons.share_outlined),
              style: IconButton.styleFrom(
                minimumSize: const Size(50, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
