import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/utils/app_formatters.dart';
import '../../../../data/models/card_stats.dart';

class VisitsBarChart extends StatelessWidget {
  const VisitsBarChart({
    super.key,
    required this.range,
    required this.views,
    required this.referenceTime,
  });

  final StatsRange range;
  final List<int> views;
  final DateTime referenceTime;

  List<({String visual, String semantic})> _buildLabels(int count) {
    final now = referenceTime.toLocal();
    return switch (range) {
      StatsRange.week => List.generate(count, (index) {
        final day = now.subtract(Duration(days: count - 1 - index));
        return (
          visual: AppFormatters.formatWeekdayInitial(day),
          semantic: AppFormatters.formatWeekdayFull(day),
        );
      }),
      StatsRange.day => List.generate(count, (index) {
        final hour = now.subtract(Duration(hours: count - 1 - index));
        final hh = AppFormatters.formatHour(hour);
        return (visual: hh, semantic: 'Pukul $hh:00');
      }),
      StatsRange.month => List.generate(count, (index) {
        final day = now.subtract(Duration(days: count - 1 - index));
        return (
          visual: AppFormatters.formatDayOfMonth(day),
          semantic: AppFormatters.formatDayMonthFull(day),
        );
      }),
      StatsRange.year => List.generate(count, (index) {
        final monthDate = DateTime(now.year, now.month - (count - 1 - index));
        return (
          visual: AppFormatters.formatShortMonth(monthDate),
          semantic: AppFormatters.formatMonthYearFull(monthDate),
        );
      }),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantics = AppSemanticColors.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final data = views.isEmpty ? List<int>.filled(7, 0) : views;
    final labels = _buildLabels(data.length);
    final total = data.fold<int>(0, (sum, value) => sum + value);
    final maxVal = data.fold<int>(0, math.max);
    final effectiveMax = maxVal == 0 ? 1 : maxVal;
    final isScrollable = data.length > 12;

    final scaledLabelHeight = math.max(18.0, textScaler.scale(14));
    final chartHeight = 136.0 + (scaledLabelHeight * 2) + 20.0;
    final minSlotWidth = math.max(30.0, textScaler.scale(26));

    Widget buildBarsRow(double totalWidth) {
      final barSlotWidth = isScrollable
          ? minSlotWidth
          : math.max(minSlotWidth, totalWidth / data.length);
      final barWidth = isScrollable
          ? 14.0
          : math.min(26.0, barSlotWidth * 0.56);

      return Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: isScrollable
            ? MainAxisAlignment.start
            : MainAxisAlignment.spaceAround,
        children: List.generate(data.length, (index) {
          final value = data[index];
          final label = labels[index];
          final isPeak = maxVal > 0 && value == maxVal;
          final fraction = value / effectiveMax;
          final barHeight = value == 0 ? 4.0 : math.max(10.0, 136.0 * fraction);

          final barColor = value == 0
              ? scheme.outlineVariant.withValues(alpha: 0.45)
              : (isPeak ? semantics.chartPeak : scheme.primary);

          final peakSuffix = isPeak ? ' (puncak)' : '';

          return Semantics(
            label: '${label.semantic}: $value kunjungan$peakSuffix',
            excludeSemantics: true,
            child: SizedBox(
              width: barSlotWidth,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SizedBox(
                    height: scaledLabelHeight,
                    child: (value > 0 || !isScrollable)
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '$value',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10,
                                fontWeight: isPeak
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isPeak
                                    ? semantics.chartPeak
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 4),
                  AnimatedContainer(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    width: barWidth,
                    height: barHeight,
                    decoration: BoxDecoration(
                      color: barColor,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6),
                        bottom: Radius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: scaledLabelHeight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label.visual,
                        maxLines: 1,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: scheme.onSurfaceVariant,
                          fontWeight: isPeak
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      );
    }

    return Semantics(
      container: true,
      label:
          'Grafik kunjungan ${range.subtitle}, total $total kunjungan, puncak $maxVal kunjungan',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final needsScroll =
              isScrollable ||
              (minSlotWidth * data.length > constraints.maxWidth);
          final content = SizedBox(
            height: chartHeight,
            child: buildBarsRow(constraints.maxWidth),
          );

          if (!needsScroll) return content;

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: content,
          );
        },
      ),
    );
  }
}
