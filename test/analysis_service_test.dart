import 'package:flutter_test/flutter_test.dart';
import 'package:personal_phone_app/core/database/entries_repository.dart';
import 'package:personal_phone_app/core/database/workouts_repository.dart';
import 'package:personal_phone_app/features/analysis/analysis_service.dart';

void main() {
  final anchor = DateTime(2026, 12, 25, 18, 0);

  final sampleEntries = [
    EntryItem(
      id: 'e1',
      createdAt: DateTime(2026, 12, 25, 10, 0),
      type: 'text',
      mediaPath: null,
      transcript: 'Focused Flutter practice and architecture notes',
      tags: const ['Study', 'Career'],
      people: const [],
      aiAllowed: false,
    ),
    EntryItem(
      id: 'e2',
      createdAt: DateTime(2026, 12, 23, 9, 0),
      type: 'text',
      mediaPath: null,
      transcript: 'Flutter builds felt smooth after morning stretch',
      tags: const ['Study'],
      people: const [],
      aiAllowed: false,
    ),
    EntryItem(
      id: 'e3',
      createdAt: DateTime(2026, 12, 10, 9, 0),
      type: 'text',
      mediaPath: null,
      transcript: 'Older December journal entry for monthly trend',
      tags: const ['Personal'],
      people: const [],
      aiAllowed: false,
    ),
  ];

  final sampleWorkouts = [
    WorkoutItem(
      id: 'w1',
      createdAt: DateTime(2026, 12, 25, 7, 0),
      workoutDate: DateTime(2026, 12, 25),
      name: 'Morning push-ups',
      activityType: 'Strength',
      durationMinutes: 30,
      notes: '',
    ),
    WorkoutItem(
      id: 'w2',
      createdAt: DateTime(2026, 12, 22, 7, 0),
      workoutDate: DateTime(2026, 12, 22),
      name: 'Evening walk',
      activityType: 'Walk',
      durationMinutes: 20,
      notes: '',
    ),
  ];

  test('computes weekly counts, tags, top words, and buckets accurately', () {
    final summary = AnalysisService.compute(
      entries: sampleEntries,
      workouts: sampleWorkouts,
      period: AnalysisPeriod.week,
      anchor: anchor,
    );

    expect(summary.entryCount, 2);
    expect(summary.workoutCount, 2);
    expect(summary.totalWorkoutMinutes, 50);
    expect(summary.averageWorkoutMinutes, 25);
    expect(summary.activeDays, 3); // Dec 22, 23, 25
    expect(summary.topTag, 'Study');
    expect(summary.topWords.first.key, 'flutter');
    expect(summary.topWords.first.value, 2);
    expect(summary.entryBuckets.fold<int>(0, (s, b) => s + b.value), 2);
    expect(summary.workoutBuckets.fold<int>(0, (s, b) => s + b.value), 50);
  });

  test('respects month period, tag filter, and category filter', () {
    final monthSummary = AnalysisService.compute(
      entries: sampleEntries,
      workouts: sampleWorkouts,
      period: AnalysisPeriod.month,
      anchor: anchor,
    );
    expect(monthSummary.entryCount, 3);

    final tagSummary = AnalysisService.compute(
      entries: sampleEntries,
      workouts: sampleWorkouts,
      period: AnalysisPeriod.month,
      anchor: anchor,
      tagFilter: 'Career',
    );
    expect(tagSummary.entryCount, 1);

    final workoutsOnly = AnalysisService.compute(
      entries: sampleEntries,
      workouts: sampleWorkouts,
      period: AnalysisPeriod.week,
      anchor: anchor,
      categoryFilter: AnalysisCategory.workouts,
    );
    expect(workoutsOnly.entryCount, 0);
    expect(workoutsOnly.workoutCount, 2);
  });

  test('handles empty datasets gracefully', () {
    final empty = AnalysisService.compute(
      entries: const [],
      workouts: const [],
      period: AnalysisPeriod.week,
      anchor: anchor,
    );

    expect(empty.isEmpty, isTrue);
    expect(empty.entryCount, 0);
    expect(empty.workoutCount, 0);
    expect(empty.topTag, isNull);
    expect(empty.averageWorkoutMinutes, 0);
  });
}
