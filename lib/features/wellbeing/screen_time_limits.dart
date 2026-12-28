import 'package:flutter/services.dart';
import 'package:drift/drift.dart' show Variable;

import '../../core/database/app_database.dart';
import 'usage_stats_service.dart';

class ScreenTimeLimit {
  const ScreenTimeLimit({
    required this.packageName,
    required this.appName,
    required this.dailyLimitMinutes,
    required this.reminderBeforeMinutes,
    required this.remindBefore,
    required this.remindAtLimit,
    required this.enabled,
  });

  final String packageName;
  final String appName;
  final int dailyLimitMinutes;
  final int reminderBeforeMinutes;
  final bool remindBefore;
  final bool remindAtLimit;
  final bool enabled;

  factory ScreenTimeLimit.fromRow(Map<String, Object?> row) => ScreenTimeLimit(
    packageName: row['package_name']! as String,
    appName: row['app_name']! as String,
    dailyLimitMinutes: row['daily_limit_minutes']! as int,
    reminderBeforeMinutes: row['reminder_before_minutes']! as int,
    remindBefore: row['remind_before'] == 1,
    remindAtLimit: row['remind_at_limit'] == 1,
    enabled: row['enabled'] == 1,
  );
}

class ReminderPlan {
  const ReminderPlan({required this.thresholdMinutes, required this.remaining});
  final int thresholdMinutes;
  final Duration remaining;
}

/// Computes one future usage threshold. Returns null once it has been crossed.
ReminderPlan? nextReminderPlan({
  required Duration used,
  required int limitMinutes,
  required int beforeMinutes,
  required bool remindBefore,
  required bool remindAtLimit,
}) {
  final targets = <int>[
    if (remindBefore && beforeMinutes > 0) limitMinutes - beforeMinutes,
    if (remindAtLimit) limitMinutes,
  ]..sort();
  for (final target in targets) {
    final remaining = Duration(minutes: target) - used;
    if (target > 0 && remaining > Duration.zero) {
      return ReminderPlan(thresholdMinutes: target, remaining: remaining);
    }
  }
  return null;
}

class ScreenTimeLimitsRepository {
  ScreenTimeLimitsRepository(this.database);
  final AppDatabase database;

  Future<List<ScreenTimeLimit>> getAll() async {
    final rows = await database
        .customSelect(
          'SELECT * FROM screen_time_limits ORDER BY created_at, app_name',
        )
        .get();
    return rows.map((row) => ScreenTimeLimit.fromRow(row.data)).toList();
  }

  Future<void> save(ScreenTimeLimit limit) => database.transaction(() async {
    final count = await database
        .customSelect('SELECT COUNT(*) AS n FROM screen_time_limits')
        .getSingle();
    final existing = await database
        .customSelect(
          'SELECT package_name FROM screen_time_limits WHERE package_name=?',
          variables: [Variable<String>(limit.packageName)],
        )
        .getSingleOrNull();
    if (existing == null && count.read<int>('n') >= 3) {
      throw StateError('You can monitor up to three apps.');
    }
    await database.customStatement(
      '''INSERT INTO screen_time_limits(package_name,app_name,daily_limit_minutes,
       reminder_before_minutes,remind_before,remind_at_limit,enabled,created_at)
       VALUES(?,?,?,?,?,?,?,?) ON CONFLICT(package_name) DO UPDATE SET
       app_name=excluded.app_name,daily_limit_minutes=excluded.daily_limit_minutes,
       reminder_before_minutes=excluded.reminder_before_minutes,
       remind_before=excluded.remind_before,remind_at_limit=excluded.remind_at_limit,
       enabled=excluded.enabled''',
      [
        limit.packageName,
        limit.appName,
        limit.dailyLimitMinutes,
        limit.reminderBeforeMinutes,
        limit.remindBefore ? 1 : 0,
        limit.remindAtLimit ? 1 : 0,
        limit.enabled ? 1 : 0,
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
  });

  Future<void> delete(String packageName) async {
    await database.customStatement(
      'DELETE FROM screen_time_limits WHERE package_name=?',
      [packageName],
    );
  }
}

class ScreenTimeReminderService {
  static const _channel = MethodChannel('personal_phone_app/usage_stats');

  static Future<bool> notificationsAllowed() async =>
      await _channel.invokeMethod<bool>('notificationsAllowed') ?? false;

  static Future<bool> requestNotifications() async =>
      await _channel.invokeMethod<bool>('requestNotifications') ?? false;

  static Future<void> openNotificationSettings() =>
      _channel.invokeMethod<void>('openNotificationSettings');

  static Future<void> schedule({
    required ScreenTimeLimit limit,
    required Duration usedToday,
  }) async {
    await _channel.invokeMethod<void>('scheduleUsageReminder', {
      'packageName': limit.packageName,
      'appName': limit.appName,
      'usedMillis': usedToday.inMilliseconds,
      'limitMinutes': limit.dailyLimitMinutes,
      'beforeMinutes': limit.reminderBeforeMinutes,
      'remindBefore': limit.remindBefore,
      'remindAtLimit': limit.remindAtLimit,
    });
  }

  static Future<void> cancel(String packageName) => _channel.invokeMethod<void>(
    'cancelUsageReminder',
    {'packageName': packageName},
  );
}

Duration usageForPackage(List<AppUsage> apps, String packageName) {
  for (final app in apps) {
    if (app.packageName == packageName) return app.usage;
  }
  return Duration.zero;
}
