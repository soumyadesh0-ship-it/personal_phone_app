import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_phone_app/core/ai/crisis_checker.dart';
import 'package:personal_phone_app/core/database/planner_repository.dart';
import 'package:personal_phone_app/core/voice/voice_command_parser.dart';
import 'package:personal_phone_app/features/plan/capacity_engine.dart';
import 'package:personal_phone_app/features/workout/exercise_plan_service.dart';

void main() {
  group('ClashChecker', () {
    test('flags overlapping blocks across two tracks and ignores adjacent ones',
        () {
      final base = DateTime(2026, 12, 29, 18, 0);
      final overlapping = [
        PlannerBlock(
          id: '1',
          title: 'IITM Quiz Prep',
          track: 'IITM BS',
          startAt: base,
          endAt: base.add(const Duration(minutes: 60)),
          status: 'planned',
          note: '',
        ),
        PlannerBlock(
          id: '2',
          title: 'PCCOE Lab',
          track: 'PCCOE B.E.',
          startAt: base.add(const Duration(minutes: 30)),
          endAt: base.add(const Duration(minutes: 90)),
          status: 'planned',
          note: '',
        ),
      ];
      expect(ClashChecker.checkBlocks(overlapping).length, 1);

      final adjacent = [
        PlannerBlock(
          id: '1',
          title: 'IITM Quiz Prep',
          track: 'IITM BS',
          startAt: base,
          endAt: base.add(const Duration(minutes: 60)),
          status: 'planned',
          note: '',
        ),
        PlannerBlock(
          id: '2',
          title: 'Apna DSA',
          track: 'Apna DSA (Java)',
          startAt: base.add(const Duration(minutes: 60)),
          endAt: base.add(const Duration(minutes: 105)),
          status: 'planned',
          note: '',
        ),
      ];
      expect(ClashChecker.checkBlocks(adjacent), isEmpty);
    });
  });

  group('Budget totals & exercise plan JSON', () {
    test('workout budget total equals sum of assets/exercise_week.json minutes',
        () async {
      final raw = await File('assets/exercise_week.json').readAsString();
      final plan = ExerciseWeekPlan.parse(raw);

      // 6 training days (Mon–Sat) x 60 min each + Sunday rest (0 min) = 360 min (6.0 h).
      expect(plan.days.length, 7);
      expect(plan.forWeekday(DateTime.sunday).isRestDay, isTrue);
      expect(plan.weeklyTotalMinutes, 360);

      final report = CapacityEngine.compute(
        exercisePlan: plan,
        academicHours: 7.5,
        leetCodeHours: 2.5,
        apnaHours: 3.75,
        contentHours: 2.0,
        githubLinkedInHours: 1.5,
        internshipHours: 1.0,
        projectHours: 3.0,
        drawingHours: 1.75,
        availableHours: 26.5,
        upcomingDeadlinesNext7Days: 0,
      );

      expect(report.workoutBudgetHours, closeTo(360 / 60.0, 0.0001));
      expect(
        report.totalBudgetHours,
        closeTo(
          report.items.fold<double>(0, (s, item) => s + item.hours),
          0.0001,
        ),
      );
      expect(report.suggestedMode, CapacityMode.full);
      // 29.0h vs 26.5h is +9.4% (<= 10%), so status is amber.
      expect(report.status, CapacityStatus.amber);

      final redReport = CapacityEngine.compute(
        exercisePlan: plan,
        academicHours: 7.5,
        leetCodeHours: 2.5,
        apnaHours: 3.75,
        contentHours: 2.0,
        githubLinkedInHours: 1.5,
        internshipHours: 1.0,
        projectHours: 3.0,
        drawingHours: 1.75,
        availableHours: 25.0,
        upcomingDeadlinesNext7Days: 0,
      );
      expect(redReport.status, CapacityStatus.red);
    });
  });

  group('LeetCodeStats', () {
    test('computes consecutive streak, weekly count, languages, and topics', () {
      final now = DateTime(2026, 12, 29, 20, 0);
      final entries = [
        LeetCodeEntry(
          id: '1',
          problemName: 'Two Sum',
          topic: 'Arrays & Hashing',
          language: 'Java',
          minutesTaken: 20,
          solvedWithoutHelp: true,
          approachNote: 'HashMap',
          solvedAt: DateTime(2026, 12, 29, 19, 0),
        ),
        LeetCodeEntry(
          id: '2',
          problemName: 'Valid Parentheses',
          topic: 'Stack',
          language: 'C++',
          minutesTaken: 15,
          solvedWithoutHelp: true,
          approachNote: 'Stack',
          solvedAt: DateTime(2026, 12, 28, 19, 0),
        ),
        LeetCodeEntry(
          id: '3',
          problemName: 'Binary Search',
          topic: 'Binary Search',
          language: 'Java',
          minutesTaken: 12,
          solvedWithoutHelp: true,
          approachNote: 'mid',
          solvedAt: DateTime(2026, 12, 27, 19, 0),
        ),
        LeetCodeEntry(
          id: '4',
          problemName: 'Old Problem',
          topic: 'Trees',
          language: 'C++',
          minutesTaken: 35,
          solvedWithoutHelp: false,
          approachNote: '',
          solvedAt: DateTime(2026, 12, 20, 19, 0),
        ),
      ];

      final stats = LeetCodeStats.compute(entries, now: now);
      expect(stats.currentStreak, 3);
      expect(stats.problemsThisWeek, 3);
      expect(stats.javaCount, 2);
      expect(stats.cppCount, 2);
      expect(stats.topicCounts.length, 4);
    });
  });

  group('VoiceCommandParser', () {
    test('parses all four valid commands and rejects malformed input', () {
      final lc = VoiceCommandParser.parse(
        'Log LeetCode: two sum, Java, 20 minutes, solved without help',
      );
      expect(lc, isA<LogLeetCodeCommand>());
      final lcCmd = lc! as LogLeetCodeCommand;
      expect(lcCmd.problem, 'two sum');
      expect(lcCmd.language, 'Java');
      expect(lcCmd.minutes, 20);
      expect(lcCmd.solvedWithoutHelp, isTrue);

      final task = VoiceCommandParser.parse(
        'Add task: Submit IITM assignment, due Friday',
        now: DateTime(2026, 12, 29),
      );
      expect(task, isA<AddTaskCommand>());
      final taskCmd = task! as AddTaskCommand;
      expect(taskCmd.title, 'Submit IITM assignment');
      expect(taskCmd.dueLabel, 'Friday');
      expect(taskCmd.resolvedDueDate, isNotNull);

      final done = VoiceCommandParser.parse('Done: Submit IITM assignment');
      expect(done, isA<MarkTaskDoneCommand>());
      expect((done! as MarkTaskDoneCommand).taskTitle, 'Submit IITM assignment');

      final note = VoiceCommandParser.parse('Note: Finish drawing sketch tonight');
      expect(note, isA<NoteCommand>());
      expect((note! as NoteCommand).text, 'Finish drawing sketch tonight');

      // Malformed inputs MUST be rejected (return null).
      expect(
        VoiceCommandParser.parse('Log LeetCode: two sum, Python, 20 minutes, solved'),
        isNull,
      );
      expect(VoiceCommandParser.parse('Random sentence with no command'), isNull);
    });
  });

  group('CrisisChecker', () {
    test('detects crisis keywords locally and ignores benign notes', () {
      expect(CrisisChecker.containsCrisisSignal('I feel like I want to die'), isTrue);
      expect(CrisisChecker.containsCrisisSignal('Finished two sum in Java today'), isFalse);
    });
  });
}
