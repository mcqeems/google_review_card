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

  List<String> _buildLabels(int count) {
    final now = referenceTime.toLocal();
    return switch (range) {
      StatsRange.week => List.generate(count, (index) {
        final day = now.subtract(Duration(days: count - 1 - index));
        return AppFormatters.formatWeekdayInitial(day);
      }),
      StatsRange.day => List.generate(count, (index) {
        final hour = now.subtract(Duration(hours: count - 1 - index));
        return AppFormatters.formatHour(hour);
      }),
      StatsRange.month => List.generate(count, (index) {
        final day = now.subtract(Duration(days: count - 1 - index));
        return AppFormatters.formatDayOfMonth(day);
      }),
      StatsRange.year => List.generate(count, (index) {
        final monthDate = DateTime(now.year, now.month - (count - 1 - index));
        return AppFormatters.formatShortMonth(monthDate);
      }),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantics = AppSemanticColors.of(context);
    final data = views.isEmpty ? List<int>.filled(7, 0) : views;
    final labels = _buildLabels(data.length);
    final total = data.fold<int>(0, (sum, value) => sum + value);
    final maxVal = data.fold<int>(0, math.max);
    final effectiveMax = maxVal == 0 ? 1 : maxVal;
    final isScrollable = data.length > 12;

    Widget buildBarsRow(double totalWidth) {
      final barSlotWidth = isScrollable
          ? 30.0
          : math.max(24.0, totalWidth / data.length);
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
          final isPeak = maxVal > 0 && value == maxVal;
          final fraction = value / effectiveMax;
          final barHeight = value == 0 ? 4.0 : math.max(10.0, 136.0 * fraction);

          final barColor = value == 0
              ? scheme.outlineVariant.withValues(alpha: 0.45)
              : (isPeak ? semantics.chartPeak : scheme.primary);

          return Semantics(
            label: '${labels[index]}: $value kunjungan',
            excludeSemantics: true,
            child: SizedBox(
              width: barSlotWidth,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SizedBox(
                    height: 18,
                    child: (value > 0 || !isScrollable)
                        ? Text(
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
                          )
                        : null,
                  ),
                  const SizedBox(height: 4),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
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
                  Text(
                    labels[index],
                    maxLines: 1,
                    overflow: TextOverflow.visible,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      color: scheme.onSurfaceVariant,
                      fontWeight: isPeak ? FontWeight.w700 : FontWeight.w500,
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
          final content = SizedBox(
            height: 192,
            child: buildBarsRow(constraints.maxWidth),
          );

          if (!isScrollable) return content;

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
