import 'package:flutter/foundation.dart';

enum StatsRange {
  day('24 Jam', '24 jam terakhir'),
  week('7 Hari', '7 hari terakhir'),
  month('30 Hari', '30 hari terakhir'),
  year('1 Tahun', '12 bulan terakhir');

  const StatsRange(this.label, this.subtitle);

  final String label;
  final String subtitle;
}

@immutable
class StatCounter {
  const StatCounter({required this.name, required this.value});

  final String name;
  final int value;

  factory StatCounter.fromJson(Map<String, dynamic> json) => StatCounter(
    name: (json['name'] ?? '-').toString(),
    value: (json['value'] as num?)?.toInt() ?? 0,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatCounter && name == other.name && value == other.value;

  @override
  int get hashCode => Object.hash(name, value);

  @override
  String toString() => 'StatCounter(name: $name, value: $value)';
}

@immutable
class StatsPeriod {
  const StatsPeriod({
    required this.views,
    required this.total,
    required this.browsers,
    required this.operatingSystems,
    required this.countries,
  });

  final List<int> views;
  final int total;
  final List<StatCounter> browsers;
  final List<StatCounter> operatingSystems;
  final List<StatCounter> countries;

  factory StatsPeriod.empty(int bucketCount) => StatsPeriod(
    views: List<int>.unmodifiable(List<int>.filled(bucketCount, 0)),
    total: 0,
    browsers: const [],
    operatingSystems: const [],
    countries: const [],
  );

  factory StatsPeriod.fromJson(Map<String, dynamic>? json, int fallbackCount) {
    if (json == null) return StatsPeriod.empty(fallbackCount);

    final rawViews =
        (json['views'] as List<dynamic>?)
            ?.map((e) => (e as num?)?.toInt() ?? 0)
            .toList() ??
        List<int>.filled(fallbackCount, 0);

    final total =
        (json['total'] as num?)?.toInt() ??
        rawViews.fold<int>(0, (sum, value) => sum + value);

    final statsMap = json['stats'] as Map<String, dynamic>?;

    List<StatCounter> parseCounters(String key) {
      final list = statsMap?[key] as List<dynamic>?;
      if (list == null) return const [];
      return List<StatCounter>.unmodifiable(
        list
            .whereType<Map<String, dynamic>>()
            .map(StatCounter.fromJson)
            .where((item) => item.value > 0),
      );
    }

    return StatsPeriod(
      views: List<int>.unmodifiable(rawViews),
      total: total,
      browsers: parseCounters('browser'),
      operatingSystems: parseCounters('os'),
      countries: parseCounters('country'),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatsPeriod &&
          total == other.total &&
          listEquals(views, other.views) &&
          listEquals(browsers, other.browsers) &&
          listEquals(operatingSystems, other.operatingSystems) &&
          listEquals(countries, other.countries);

  @override
  int get hashCode => Object.hash(
    total,
    Object.hashAll(views),
    Object.hashAll(browsers),
    Object.hashAll(operatingSystems),
    Object.hashAll(countries),
  );

  @override
  String toString() => 'StatsPeriod(total: $total, buckets: ${views.length})';
}

@immutable
class CardStats {
  const CardStats({
    required this.kuttId,
    required this.totalVisits,
    required this.updatedAt,
    required this.periods,
  });

  final String kuttId;
  final int totalVisits;
  final DateTime updatedAt;
  final Map<StatsRange, StatsPeriod> periods;

  StatsPeriod periodFor(StatsRange range) =>
      periods[range] ?? StatsPeriod.empty(7);

  factory CardStats.fromKuttJson(Map<String, dynamic> json, String fallbackId) {
    final lastDay = StatsPeriod.fromJson(
      json['lastDay'] as Map<String, dynamic>?,
      24,
    );
    final lastWeek = StatsPeriod.fromJson(
      json['lastWeek'] as Map<String, dynamic>?,
      7,
    );
    final lastMonth = StatsPeriod.fromJson(
      json['lastMonth'] as Map<String, dynamic>?,
      30,
    );
    final lastYear = StatsPeriod.fromJson(
      json['lastYear'] as Map<String, dynamic>?,
      12,
    );

    final visitCount =
        (json['visit_count'] as num?)?.toInt() ??
        (json['total'] as num?)?.toInt() ??
        lastYear.total;

    final updatedAt =
        DateTime.tryParse(
          (json['updatedAt'] ?? json['updated_at'] ?? '').toString(),
        )?.toLocal() ??
        DateTime.now();

    return CardStats(
      kuttId: (json['id'] as String?) ?? fallbackId,
      totalVisits: visitCount,
      updatedAt: updatedAt,
      periods: Map<StatsRange, StatsPeriod>.unmodifiable({
        StatsRange.day: lastDay,
        StatsRange.week: lastWeek,
        StatsRange.month: lastMonth,
        StatsRange.year: lastYear,
      }),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CardStats &&
          kuttId == other.kuttId &&
          totalVisits == other.totalVisits &&
          updatedAt == other.updatedAt &&
          mapEquals(periods, other.periods);

  @override
  int get hashCode => Object.hash(
    kuttId,
    totalVisits,
    updatedAt,
    Object.hashAllUnordered(
      periods.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
  );

  @override
  String toString() =>
      'CardStats(kuttId: $kuttId, totalVisits: $totalVisits, updatedAt: $updatedAt)';
}
