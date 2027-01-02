import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/state/async_command.dart';
import '../../../core/utils/app_formatters.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../data/models/card_stats.dart';
import '../../../data/models/review_card.dart';
import '../../cards/state/cards_controller.dart';
import 'widgets/visits_bar_chart.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({
    super.key,
    required this.cardsController,
    required this.card,
  });

  final CardsController cardsController;
  final ReviewCard card;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final AsyncCommand _loadCommand = AsyncCommand();
  StatsRange _selectedRange = StatsRange.week;
  CardStats? _stats;

  @override
  void initState() {
    super.initState();
    unawaited(_loadStats(showSuccessToast: false));
  }

  @override
  void dispose() {
    _loadCommand.dispose();
    super.dispose();
  }

  Future<void> _loadStats({required bool showSuccessToast}) async {
    final fetched = await _loadCommand.run(
      () {
        final latestCard =
            widget.cardsController.findById(widget.card.kuttId) ?? widget.card;
        return widget.cardsController.refreshCardStats(latestCard);
      },
      fallbackError: const AppException(
        type: AppErrorType.unknown,
        title: 'Gagal memuat statistik',
        message: 'Tidak dapat mengambil data kunjungan dari server Kutt.',
        recoveryHint: 'Periksa koneksi internet lalu tekan Segarkan Data.',
      ),
    );

    if (!mounted) return;
    if (fetched != null) {
      setState(() => _stats = fetched);
      if (showSuccessToast) {
        AppSnackbar.success(context, 'Data statistik berhasil disegarkan.');
      }
      return;
    }

    final error = _loadCommand.error;
    if (error != null) {
      AppSnackbar.error(context, error.title);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final activePeriod = _stats?.periodFor(_selectedRange);
    final displayTotal = _stats?.totalVisits ?? widget.card.visitCount;

    return Scaffold(
      appBar: AppBar(title: const Text('Statistik')),
      body: ListenableBuilder(
        listenable: _loadCommand,
        builder: (context, _) {
          final isLoading = _loadCommand.isRunning;
          final error = _loadCommand.error;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${widget.card.businessName} — ${_selectedRange.subtitle}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    Text(
                      AppFormatters.formatDecimal(displayTotal),
                      key: const ValueKey('stats_total_visits'),
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                    if (activePeriod != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${activePeriod.total} pada ${_selectedRange.label.toLowerCase()}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'total kunjungan short link',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<StatsRange>(
                    showSelectedIcon: false,
                    segments: StatsRange.values
                        .map(
                          (range) => ButtonSegment<StatsRange>(
                            value: range,
                            label: Text(
                              range.label,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        )
                        .toList(),
                    selected: {_selectedRange},
                    onSelectionChanged: (selection) {
                      setState(() => _selectedRange = selection.first);
                    },
                  ),
                ),
                const SizedBox(height: 16),
                if (error != null) ...[
                  ErrorBanner(
                    error: error,
                    onRetry: isLoading
                        ? null
                        : () => _loadStats(showSuccessToast: true),
                  ),
                  const SizedBox(height: 16),
                ],
                Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
                    child: isLoading && _stats == null
                        ? const SizedBox(
                            height: 192,
                            child: Center(
                              child: CircularProgressIndicator(
                                semanticsLabel: 'Memuat grafik statistik',
                              ),
                            ),
                          )
                        : VisitsBarChart(
                            range: _selectedRange,
                            views: activePeriod?.views ?? const [],
                            referenceTime: _stats?.updatedAt ?? DateTime.now(),
                          ),
                  ),
                ),
                if (activePeriod != null &&
                    (activePeriod.browsers.isNotEmpty ||
                        activePeriod.operatingSystems.isNotEmpty)) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: Card(
                      color: scheme.surfaceContainerLow,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                'Ringkasan Perangkat (${_selectedRange.label})',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ...activePeriod.operatingSystems
                                    .take(3)
                                    .map(
                                      (item) => Chip(
                                        visualDensity: VisualDensity.compact,
                                        avatar: const Icon(
                                          Icons.devices_outlined,
                                          size: 16,
                                        ),
                                        label: Text(
                                          '${item.name}: ${item.value}',
                                        ),
                                      ),
                                    ),
                                ...activePeriod.browsers
                                    .take(3)
                                    .map(
                                      (item) => Chip(
                                        visualDensity: VisualDensity.compact,
                                        avatar: const Icon(
                                          Icons.public_rounded,
                                          size: 16,
                                        ),
                                        label: Text(
                                          '${item.name}: ${item.value}',
                                        ),
                                      ),
                                    ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton.icon(
                  key: const ValueKey('refresh_stats_button'),
                  onPressed: isLoading
                      ? null
                      : () => _loadStats(showSuccessToast: true),
                  icon: isLoading
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: scheme.onSurfaceVariant,
                          ),
                        )
                      : const Icon(Icons.refresh_rounded),
                  label: Text(isLoading ? 'Menyegarkan...' : 'Segarkan Data'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
