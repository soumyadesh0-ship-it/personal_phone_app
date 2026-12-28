import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_phone_app/core/database/app_database.dart';
import 'package:personal_phone_app/features/wellbeing/screen_time_limits.dart';

void main() {
  test('per-app limits persist, update and delete without exceeding three selections', () async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);
    final repository = ScreenTimeLimitsRepository(database);
    final value = ScreenTimeLimit(
      packageName: 'example.app',
      appName: 'Example',
      dailyLimitMinutes: 75,
      reminderBeforeMinutes: 10,
      remindBefore: true,
      remindAtLimit: true,
      enabled: true,
    );
    await repository.save(value);
    expect((await repository.getAll()).single.dailyLimitMinutes, 75);
    await repository.save(
      ScreenTimeLimit(
        packageName: value.packageName,
        appName: value.appName,
        dailyLimitMinutes: 90,
        reminderBeforeMinutes: 15,
        remindBefore: false,
        remindAtLimit: true,
        enabled: false,
      ),
    );
    final updated = (await repository.getAll()).single;
    expect(updated.dailyLimitMinutes, 90);
    expect(updated.remindBefore, isFalse);
    expect(updated.enabled, isFalse);
    await repository.save(
      ScreenTimeLimit(
        packageName: 'second',
        appName: 'Second',
        dailyLimitMinutes: 30,
        reminderBeforeMinutes: 5,
        remindBefore: true,
        remindAtLimit: true,
        enabled: true,
      ),
    );
    await repository.save(
      ScreenTimeLimit(
        packageName: 'third',
        appName: 'Third',
        dailyLimitMinutes: 30,
        reminderBeforeMinutes: 5,
        remindBefore: true,
        remindAtLimit: true,
        enabled: true,
      ),
    );
    await expectLater(
      repository.save(
        ScreenTimeLimit(
          packageName: 'fourth',
          appName: 'Fourth',
          dailyLimitMinutes: 30,
          reminderBeforeMinutes: 5,
          remindBefore: true,
          remindAtLimit: true,
          enabled: true,
        ),
      ),
      throwsStateError,
    );
    await repository.delete('second');
    await repository.delete('third');
    await repository.delete(value.packageName);
    expect(await repository.getAll(), isEmpty);
  });

  test(
    'next reminder moves through thresholds and resets from local day usage',
    () {
      final first = nextReminderPlan(
        used: const Duration(minutes: 20),
        limitMinutes: 60,
        beforeMinutes: 15,
        remindBefore: true,
        remindAtLimit: true,
      );
      expect(first!.thresholdMinutes, 45);
      expect(first.remaining, const Duration(minutes: 25));
      final next = nextReminderPlan(
        used: const Duration(minutes: 45),
        limitMinutes: 60,
        beforeMinutes: 15,
        remindBefore: true,
        remindAtLimit: true,
      );
      expect(next!.thresholdMinutes, 60);
      expect(next.remaining, const Duration(minutes: 15));
      expect(
        nextReminderPlan(
          used: Duration.zero,
          limitMinutes: 60,
          beforeMinutes: 15,
          remindBefore: true,
          remindAtLimit: true,
        )!.remaining,
        const Duration(minutes: 45),
      );
    },
  );

  test('disables threshold notifications that have already passed', () {
    expect(
      nextReminderPlan(
        used: const Duration(minutes: 61),
        limitMinutes: 60,
        beforeMinutes: 15,
        remindBefore: true,
        remindAtLimit: true,
      ),
      isNull,
    );
  });
}
