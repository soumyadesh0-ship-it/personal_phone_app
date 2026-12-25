import '../../core/database/entries_repository.dart';
import '../../core/database/workouts_repository.dart';

/// Supported period windows for on-device analysis.
enum AnalysisPeriod {
  day,
  week,
  month,
  custom,
}

/// Activity category filter for the Analysis tab.
enum AnalysisCategory {
  all,
  journal,
  workouts,
}

/// Single labeled bucket used to render bar/trend charts.
class TimeBucket {
  const TimeBucket({
    required this.label,
    required this.value,
    required this.date,
  });

  final String label;
  final int value;
  final DateTime date;
}

/// Computed on-device insight summary derived solely from actual DB records.
class AnalysisSummary {
  const AnalysisSummary({
    required this.periodStart,
    required this.periodEnd,
    required this.entryCount,
    required this.captureCountInPeriod,
    required this.workoutCount,
    required this.totalWorkoutMinutes,
    required this.averageWorkoutMinutes,
    required this.activeDays,
    required this.tagCounts,
    required this.topWords,
    required this.entryBuckets,
    required this.workoutBuckets,
    required this.workoutMinutesByType,
    required this.filteredEntries,
    required this.filteredWorkouts,
  });

  final DateTime periodStart;
  final DateTime periodEnd;
  final int entryCount;
  final int captureCountInPeriod;
  final int workoutCount;
  final int totalWorkoutMinutes;
  final int averageWorkoutMinutes;
  final int activeDays;
  final List<MapEntry<String, int>> tagCounts;
  final List<MapEntry<String, int>> topWords;
  final List<TimeBucket> entryBuckets;
  final List<TimeBucket> workoutBuckets;
  final List<MapEntry<String, int>> workoutMinutesByType;
  final List<EntryItem> filteredEntries;
  final List<WorkoutItem> filteredWorkouts;

  bool get isEmpty => entryCount == 0 && workoutCount == 0;
  String? get topTag => tagCounts.isEmpty ? null : tagCounts.first.key;
}

/// Pure-Dart service computing journal, capture, and workout insights on-device.
class AnalysisService {
  AnalysisService._();

  static const Set<String> _stopWords = {
    'the',
    'and',
    'for',
    'with',
    'that',
    'this',
    'from',
    'have',
    'just',
    'about',
    'into',
    'your',
    'were',
    'been',
    'they',
    'them',
    'then',
    'than',
    'when',
    'what',
    'where',
    'will',
    'would',
    'could',
    'should',
    'there',
    'their',
    'some',
    'more',
    'very',
    'also',
    'only',
    'over',
    'after',
    'before',
    'today',
    'made',
    'like',
    'feel',
    'felt',
    'really',
    'still',
    'going',
    'time',
  };

  /// Returns inclusive start/end calendar dates for [period] relative to [anchor].
  static (DateTime start, DateTime end) dateRangeFor(
    AnalysisPeriod period, {
    DateTime? anchor,
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    final now = anchor ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return switch (period) {
      AnalysisPeriod.day => (today, today),
      AnalysisPeriod.week => (today.subtract(const Duration(days: 6)), today),
      AnalysisPeriod.month => (today.subtract(const Duration(days: 29)), today),
      AnalysisPeriod.custom => (
          _dateOnly(customStart ?? today.subtract(const Duration(days: 6))),
          _dateOnly(customEnd ?? today),
        ),
    };
  }

  /// Computes a complete [AnalysisSummary] from real stored records.
  static AnalysisSummary compute({
    required List<EntryItem> entries,
    required List<WorkoutItem> workouts,
    required AnalysisPeriod period,
    DateTime? anchor,
    DateTime? customStart,
    DateTime? customEnd,
    String? tagFilter,
    AnalysisCategory categoryFilter = AnalysisCategory.all,
  }) {
    var (start, end) = dateRangeFor(
      period,
      anchor: anchor,
      customStart: customStart,
      customEnd: customEnd,
    );
    if (end.isBefore(start)) {
      final tmp = start;
      start = end;
      end = tmp;
    }

    bool inRange(DateTime raw) {
      final d = _dateOnly(raw.toLocal());
      return !d.isBefore(start) && !d.isAfter(end);
    }

    final includeJournal = categoryFilter != AnalysisCategory.workouts;
    final includeWorkouts = categoryFilter != AnalysisCategory.journal;

    final filteredEntries = includeJournal
        ? entries.where((e) {
            if (!inRange(e.createdAt)) return false;
            if (tagFilter != null && tagFilter.isNotEmpty) {
              return e.tags.contains(tagFilter);
            }
            return true;
          }).toList(growable: false)
        : const <EntryItem>[];

    final filteredWorkouts = includeWorkouts
        ? workouts.where((w) => inRange(w.workoutDate)).toList(growable: false)
        : const <WorkoutItem>[];

    // Tag frequencies sorted descending.
    final tagMap = <String, int>{};
    for (final entry in filteredEntries) {
      for (final tag in entry.tags) {
        tagMap[tag] = (tagMap[tag] ?? 0) + 1;
      }
    }
    final tagCounts = tagMap.entries.toList()
      ..sort((a, b) {
        final diff = b.value.compareTo(a.value);
        return diff != 0 ? diff : a.key.compareTo(b.key);
      });

    // Top 10 repeated content words from entries (stop words removed).
    final wordMap = <String, int>{};
    final wordRegex = RegExp(r'[a-zA-Z]{3,}');
    for (final entry in filteredEntries) {
      for (final match in wordRegex.allMatches(entry.transcript.toLowerCase())) {
        final word = match.group(0)!;
        if (_stopWords.contains(word)) continue;
        wordMap[word] = (wordMap[word] ?? 0) + 1;
      }
    }
    final topWords = (wordMap.entries.toList()
          ..sort((a, b) {
            final diff = b.value.compareTo(a.value);
            return diff != 0 ? diff : a.key.compareTo(b.key);
          }))
        .take(10)
        .toList(growable: false);

    // Workout minutes & activity breakdown.
    final totalWorkoutMinutes = filteredWorkouts.fold<int>(
      0,
      (sum, w) => sum + w.durationMinutes,
    );
    final avgMinutes = filteredWorkouts.isEmpty
        ? 0
        : (totalWorkoutMinutes / filteredWorkouts.length).round();

    final workoutTypeMap = <String, int>{};
    for (final workout in filteredWorkouts) {
      workoutTypeMap[workout.activityType] =
          (workoutTypeMap[workout.activityType] ?? 0) + workout.durationMinutes;
    }
    final workoutMinutesByType = workoutTypeMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Unique active days with either an entry or a workout.
    final activeDayKeys = <String>{};
    for (final entry in filteredEntries) {
      activeDayKeys.add(_dayKey(entry.createdAt.toLocal()));
    }
    for (final workout in filteredWorkouts) {
      activeDayKeys.add(_dayKey(workout.workoutDate.toLocal()));
    }

    // Build chart buckets (daily for <= 10 days, weekly/grouped for longer).
    final entryBuckets = _buildBuckets(
      start: start,
      end: end,
      valuesByDay: _groupEntryCounts(filteredEntries),
    );
    final workoutBuckets = _buildBuckets(
      start: start,
      end: end,
      valuesByDay: _groupWorkoutMinutes(filteredWorkouts),
    );

    return AnalysisSummary(
      periodStart: start,
      periodEnd: end,
      entryCount: filteredEntries.length,
      captureCountInPeriod: filteredEntries.length,
      workoutCount: filteredWorkouts.length,
      totalWorkoutMinutes: totalWorkoutMinutes,
      averageWorkoutMinutes: avgMinutes,
      activeDays: activeDayKeys.length,
      tagCounts: tagCounts,
      topWords: topWords,
      entryBuckets: entryBuckets,
      workoutBuckets: workoutBuckets,
      workoutMinutesByType: workoutMinutesByType,
      filteredEntries: filteredEntries,
      filteredWorkouts: filteredWorkouts,
    );
  }

  static Map<String, int> _groupEntryCounts(List<EntryItem> entries) {
    final map = <String, int>{};
    for (final e in entries) {
      final key = _dayKey(e.createdAt.toLocal());
      map[key] = (map[key] ?? 0) + 1;
    }
    return map;
  }

  static Map<String, int> _groupWorkoutMinutes(List<WorkoutItem> workouts) {
    final map = <String, int>{};
    for (final w in workouts) {
      final key = _dayKey(w.workoutDate.toLocal());
      map[key] = (map[key] ?? 0) + w.durationMinutes;
    }
    return map;
  }

  static List<TimeBucket> _buildBuckets({
    required DateTime start,
    required DateTime end,
    required Map<String, int> valuesByDay,
  }) {
    final totalDays = end.difference(start).inDays + 1;
    if (totalDays <= 1) {
      final value = valuesByDay[_dayKey(start)] ?? 0;
      return [
        TimeBucket(
          label: '${start.day}/${start.month}',
          value: value,
          date: start,
        ),
      ];
    }

    if (totalDays <= 10) {
      final weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
      return List<TimeBucket>.generate(totalDays, (i) {
        final day = start.add(Duration(days: i));
        final label = totalDays <= 7
            ? weekdayLetters[day.weekday - 1]
            : '${day.day}';
        return TimeBucket(
          label: label,
          value: valuesByDay[_dayKey(day)] ?? 0,
          date: day,
        );
      });
    }

    // Group longer spans into up to 6 even buckets for readable bar charts.
    final bucketCount = totalDays <= 31 ? 5 : 6;
    final chunkSize = (totalDays / bucketCount).ceil();
    final result = <TimeBucket>[];
    for (var offset = 0; offset < totalDays; offset += chunkSize) {
      final bucketStart = start.add(Duration(days: offset));
      final bucketEndDay = (offset + chunkSize - 1).clamp(0, totalDays - 1);
      final bucketEnd = start.add(Duration(days: bucketEndDay));
      var sum = 0;
      for (var d = bucketStart;
          !d.isAfter(bucketEnd);
          d = d.add(const Duration(days: 1))) {
        sum += valuesByDay[_dayKey(d)] ?? 0;
      }
      result.add(
        TimeBucket(
          label: '${bucketStart.day}/${bucketStart.month}',
          value: sum,
          date: bucketStart,
        ),
      );
    }
    return result;
  }

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static String _dayKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
}
