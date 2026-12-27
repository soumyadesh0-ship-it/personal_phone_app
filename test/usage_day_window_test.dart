import 'package:flutter_test/flutter_test.dart';
import 'package:personal_phone_app/features/wellbeing/usage_stats_service.dart';

void main() {
  test('excludes yesterday while preserving a session crossing midnight', () {
    final now = DateTime(2026, 12, 26, 1);
    final events = [
      UsageEvent(
        at: DateTime(2026, 12, 25, 23, 30),
        packageName: 'app.a',
        type: 1,
      ),
      UsageEvent(
        at: DateTime(2026, 12, 26, 0, 30),
        packageName: 'app.a',
        type: 2,
      ),
    ];
    final result = aggregateUsageEvents(events, now: now, days: 2)['app.a']!;
    expect(result.daily[DateTime(2026, 12, 25)], const Duration(minutes: 30));
    expect(result.daily[DateTime(2026, 12, 26)], const Duration(minutes: 30));
    expect(result.hourly[0], const Duration(minutes: 30));
    expect(result.hourly[23], const Duration(minutes: 30));
  });

  test(
    'app switches and duplicate foreground/background signals do not overlap',
    () {
      final now = DateTime(2026, 12, 26, 12);
      final events = [
        UsageEvent(
          at: DateTime(2026, 12, 26, 9),
          packageName: 'app.a',
          type: 1,
        ),
        UsageEvent(
          at: DateTime(2026, 12, 26, 9, 10),
          packageName: 'app.a',
          type: 1,
        ),
        UsageEvent(
          at: DateTime(2026, 12, 26, 10),
          packageName: 'app.b',
          type: 1,
        ),
        UsageEvent(
          at: DateTime(2026, 12, 26, 10, 30),
          packageName: 'app.a',
          type: 2,
        ),
        UsageEvent(
          at: DateTime(2026, 12, 26, 11),
          packageName: 'app.b',
          type: 2,
        ),
      ];
      final result = aggregateUsageEvents(events, now: now, days: 1);
      expect(
        result['app.a']!.daily[DateTime(2026, 12, 26)],
        const Duration(hours: 1),
      );
      expect(
        result['app.b']!.daily[DateTime(2026, 12, 26)],
        const Duration(hours: 1),
      );
      expect(result['app.a']!.hourly[9], const Duration(hours: 1));
      expect(result['app.b']!.hourly[10], const Duration(hours: 1));
    },
  );

  test(
    'screen off closes a foreground interval and the day resets at midnight',
    () {
      final events = [
        UsageEvent(
          at: DateTime(2026, 12, 26, 23, 40),
          packageName: 'app.a',
          type: 1,
        ),
        UsageEvent(
          at: DateTime(2026, 12, 26, 23, 55),
          packageName: '',
          type: 16,
        ),
      ];
      final atMidnight = aggregateUsageEvents(
        events,
        now: DateTime(2026, 12, 26, 23, 59),
        days: 1,
      );
      expect(
        atMidnight['app.a']?.daily[DateTime(2026, 12, 26)],
        const Duration(minutes: 15),
      );
      expect(atMidnight['app.a']?.hourly[23], const Duration(minutes: 15));
      final newDay = aggregateUsageEvents(
        const [],
        now: DateTime(2026, 12, 27, 0, 1),
        days: 1,
      );
      expect(newDay, isEmpty);
    },
  );

  test(
    'daily history groups each local calendar day without rolling windows',
    () {
      final events = [
        UsageEvent(
          at: DateTime(2026, 12, 24, 22),
          packageName: 'app.a',
          type: 1,
        ),
        UsageEvent(
          at: DateTime(2026, 12, 24, 23),
          packageName: 'app.a',
          type: 2,
        ),
        UsageEvent(
          at: DateTime(2026, 12, 25, 18),
          packageName: 'app.a',
          type: 1,
        ),
        UsageEvent(
          at: DateTime(2026, 12, 25, 20),
          packageName: 'app.a',
          type: 2,
        ),
        UsageEvent(at: DateTime(2026, 12, 26), packageName: 'app.a', type: 1),
      ];
      final result = aggregateUsageEvents(
        events,
        now: DateTime(2026, 12, 26, 0, 30),
        days: 3,
      )['app.a']!;
      expect(result.daily[DateTime(2026, 12, 24)], const Duration(hours: 1));
      expect(result.daily[DateTime(2026, 12, 25)], const Duration(hours: 2));
      expect(result.daily[DateTime(2026, 12, 26)], const Duration(minutes: 30));
    },
  );
}
