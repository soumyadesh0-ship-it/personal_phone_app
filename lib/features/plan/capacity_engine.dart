import '../workout/exercise_plan_service.dart';

enum CapacityStatus { green, amber, red }

enum CapacityMode { full, core, minimum }

class CapacityBudgetItem {
  const CapacityBudgetItem({required this.name, required this.hours});

  final String name;
  final double hours;
}

class CapacityReport {
  const CapacityReport({
    required this.items,
    required this.totalBudgetHours,
    required this.availableHours,
    required this.status,
    required this.suggestedMode,
    required this.workoutBudgetHours,
  });

  final List<CapacityBudgetItem> items;
  final double totalBudgetHours;
  final double availableHours;
  final CapacityStatus status;
  final CapacityMode suggestedMode;
  final double workoutBudgetHours;

  double get ratio =>
      availableHours <= 0 ? 1.0 : totalBudgetHours / availableHours;
}

/// Computes weekly budgets dynamically from actual data (`docs/spec.md` §31.7, §31.8).
/// The workout budget is ALWAYS computed as the sum of minutes from
/// `assets/exercise_week.json` — never hardcoded.
class CapacityEngine {
  CapacityEngine._();

  static CapacityReport compute({
    required ExerciseWeekPlan exercisePlan,
    required double academicHours,
    required double leetCodeHours,
    required double apnaHours,
    required double contentHours,
    required double githubLinkedInHours,
    required double internshipHours,
    required double projectHours,
    required double drawingHours,
    required double availableHours,
    required int upcomingDeadlinesNext7Days,
    bool markedBadWeek = false,
  }) {
    final workoutHours = exercisePlan.weeklyTotalHours;

    final items = <CapacityBudgetItem>[
      CapacityBudgetItem(name: 'Academics (PCCOE + IITM)', hours: academicHours),
      CapacityBudgetItem(name: 'Apna Sigma', hours: apnaHours),
      CapacityBudgetItem(name: 'LeetCode (DSA)', hours: leetCodeHours),
      CapacityBudgetItem(name: 'Workout plan', hours: workoutHours),
      CapacityBudgetItem(name: 'YouTube & Instagram', hours: contentHours),
      CapacityBudgetItem(name: 'GitHub & LinkedIn', hours: githubLinkedInHours),
      CapacityBudgetItem(name: 'Internship applications', hours: internshipHours),
      CapacityBudgetItem(name: 'Projects', hours: projectHours),
      CapacityBudgetItem(name: 'Drawing (redirect)', hours: drawingHours),
    ];

    final total = items.fold<double>(0, (sum, i) => sum + i.hours);

    // §31.7: Green <= available; Amber <= +10%; Red > +10%.
    final CapacityStatus status;
    if (total <= availableHours) {
      status = CapacityStatus.green;
    } else if (total <= availableHours * 1.10) {
      status = CapacityStatus.amber;
    } else {
      status = CapacityStatus.red;
    }

    // §31.8: Minimum if >=2 deadlines in 7 days or bad week; Core if 1; Full else.
    final CapacityMode suggested;
    if (markedBadWeek || upcomingDeadlinesNext7Days >= 2) {
      suggested = CapacityMode.minimum;
    } else if (upcomingDeadlinesNext7Days == 1) {
      suggested = CapacityMode.core;
    } else {
      suggested = CapacityMode.full;
    }

    return CapacityReport(
      items: items,
      totalBudgetHours: total,
      availableHours: availableHours,
      status: status,
      suggestedMode: suggested,
      workoutBudgetHours: workoutHours,
    );
  }
}
