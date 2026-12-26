import 'package:flutter_test/flutter_test.dart';
import 'package:personal_phone_app/features/wellbeing/usage_stats_service.dart';

void main() {
  test(
    'uses local midnight through the current instant and resets next day',
    () {
      final yesterday = DateTime(2026, 12, 25, 23, 59, 59, 999);
      final afterMidnight = DateTime(2026, 12, 26);
      final afternoon = DateTime(2026, 12, 26, 15, 30);
      final beforeMidnight = DateTime(2026, 12, 26, 23, 59, 59, 999);
      final now = UsageDayWindow.local(afternoon);
      expect(now.start, DateTime(2026, 12, 26));
      expect(now.end, afternoon);
      expect(now.contains(yesterday), isFalse);
      expect(now.contains(afterMidnight), isTrue);
      expect(
        now.contains(afternoon),
        isFalse,
      ); // The current instant is the exclusive end.
      expect(
        now.contains(beforeMidnight),
        isFalse,
      ); // Future relative to afternoon.

      final lateDay = UsageDayWindow.local(beforeMidnight);
      expect(lateDay.contains(DateTime(2026, 12, 26, 23, 59, 59)), isTrue);
      expect(lateDay.contains(beforeMidnight), isFalse);

      final nextDayNow = DateTime(2026, 12, 27);
      final nextDay = UsageDayWindow.local(nextDayNow);
      expect(nextDay.start, nextDayNow);
      expect(nextDay.contains(DateTime(2026, 12, 26, 23, 59)), isFalse);
      expect(nextDay.contains(nextDayNow), isFalse);
    },
  );
}
