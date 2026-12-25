import '../../core/database/workouts_repository.dart';

/// Breakdown row for one workout activity type.
class ActivityBreakdown {
  const ActivityBreakdown({
    required this.activityType,
    required this.sessions,
    required this.totalMinutes,
  });

  final String activityType;
  final int sessions;
  final int totalMinutes;
}

/// Monthly workout activity roll-up for trend display.
class MonthlyWorkoutTrend {
  const MonthlyWorkoutTrend({
    required this.monthStart,
    required this.label,
    required this.sessions,
    required this.totalMinutes,
  });

  final DateTime monthStart;
  final String label;
  final int sessions;
  final int totalMinutes;
}

/// Pure-Dart summary statistics computed strictly from saved workouts.
class WorkoutStats {
  const WorkoutStats({
    required this.totalSessions,
    required this.totalMinutes,
    required this.todaySessions,
    required this.todayMinutes,
    required this.weeklySessions,
    required this.weeklyMinutes,
    required this.breakdown,
    required this.monthlyTrends,
  });

  final int totalSessions;
  final int totalMinutes;
  final int todaySessions;
  final int todayMinutes;
  final int weeklySessions;
  final int weeklyMinutes;
  final List<ActivityBreakdown> breakdown;
  final List<MonthlyWorkoutTrend> monthlyTrends;

  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static WorkoutStats compute(
    List<WorkoutItem> workouts, {
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final weekStart = today.subtract(const Duration(days: 6));

    var totalMinutes = 0;
    var todaySessions = 0;
    var todayMinutes = 0;
    var weeklySessions = 0;
    var weeklyMinutes = 0;

    final byTypeSessions = <String, int>{};
    final byTypeMinutes = <String, int>{};

    for (final w in workouts) {
      final d = w.workoutDate.toLocal();
      final day = DateTime(d.year, d.month, d.day);

      totalMinutes += w.durationMinutes;

      if (day == today) {
        todaySessions++;
        todayMinutes += w.durationMinutes;
      }
      if (!day.isBefore(weekStart) && !day.isAfter(today)) {
        weeklySessions++;
        weeklyMinutes += w.durationMinutes;
      }

      byTypeSessions[w.activityType] =
          (byTypeSessions[w.activityType] ?? 0) + 1;
      byTypeMinutes[w.activityType] =
          (byTypeMinutes[w.activityType] ?? 0) + w.durationMinutes;
    }

    final breakdown = byTypeSessions.keys
        .map(
          (type) => ActivityBreakdown(
            activityType: type,
            sessions: byTypeSessions[type] ?? 0,
            totalMinutes: byTypeMinutes[type] ?? 0,
          ),
        )
        .toList()
      ..sort((a, b) => b.totalMinutes.compareTo(a.totalMinutes));

    // Last 4 calendar months including current month.
    final monthlyTrends = <MonthlyWorkoutTrend>[];
    for (var i = 3; i >= 0; i--) {
      final monthStart = DateTime(today.year, today.month - i, 1);
      final nextMonth = DateTime(monthStart.year, monthStart.month + 1, 1);
      var sessions = 0;
      var minutes = 0;
      for (final w in workouts) {
        final d = w.workoutDate.toLocal();
        if (!d.isBefore(monthStart) && d.isBefore(nextMonth)) {
          sessions++;
          minutes += w.durationMinutes;
        }
      }
      monthlyTrends.add(
        MonthlyWorkoutTrend(
          monthStart: monthStart,
          label: _monthNames[monthStart.month - 1],
          sessions: sessions,
          totalMinutes: minutes,
        ),
      );
    }

    return WorkoutStats(
      totalSessions: workouts.length,
      totalMinutes: totalMinutes,
      todaySessions: todaySessions,
      todayMinutes: todayMinutes,
      weeklySessions: weeklySessions,
      weeklyMinutes: weeklyMinutes,
      breakdown: breakdown,
      monthlyTrends: monthlyTrends,
    );
  }
}
