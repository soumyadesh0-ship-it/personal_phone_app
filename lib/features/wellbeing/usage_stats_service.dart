import 'dart:convert';

import 'package:flutter/services.dart';

class AppUsage {
  const AppUsage({
    required this.packageName,
    required this.name,
    required this.usage,
    required this.iconBytes,
    required this.hourly,
    required this.daily,
  });

  final String packageName;
  final String name;
  final Duration usage;
  final Uint8List? iconBytes;
  final List<Duration> hourly;
  final List<UsageDay> daily;
}

class UsageDay {
  const UsageDay({required this.date, required this.usage});
  final DateTime date;
  final Duration usage;
}

/// A raw Android UsageEvents record. Only foreground and screen-state events
/// are sent over the method channel; totals are calculated from intervals here.
class UsageEvent {
  const UsageEvent({
    required this.at,
    required this.packageName,
    required this.type,
  });

  final DateTime at;
  final String packageName;
  final int type;
}

class UsageAggregate {
  UsageAggregate(this.hourly, this.daily);
  final List<Duration> hourly;
  final Map<DateTime, Duration> daily;
  Duration get today =>
      daily.values.isEmpty ? Duration.zero : daily.entries.last.value;
}

class UsageDayWindow {
  const UsageDayWindow({required this.start, required this.end});
  final DateTime start;
  final DateTime end;
  factory UsageDayWindow.local(DateTime now) =>
      UsageDayWindow(start: DateTime(now.year, now.month, now.day), end: now);
  bool contains(DateTime value) =>
      !value.isBefore(start) && value.isBefore(end);
}

/// Aggregates non-overlapping foreground intervals, splitting them at local
/// hour and midnight boundaries. Event types match Android UsageEvents.Event:
/// resumed/foreground=1, paused/background=2, screen non-interactive=16.
Map<String, UsageAggregate> aggregateUsageEvents(
  Iterable<UsageEvent> input, {
  required DateTime now,
  int days = 7,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final firstDay = DateTime(today.year, today.month, today.day - days + 1);
  final events = input.toList()..sort((a, b) => a.at.compareTo(b.at));
  final hourly = <String, List<Duration>>{};
  final daily = <String, Map<DateTime, Duration>>{};
  String? activePackage;
  DateTime? activeSince;

  void addInterval(String? packageName, DateTime? from, DateTime until) {
    if (packageName == null || from == null || !until.isAfter(from)) return;
    var cursor = from.isBefore(firstDay) ? firstDay : from;
    final clippedEnd = until.isAfter(now) ? now : until;
    if (!clippedEnd.isAfter(cursor)) return;
    final appHours = hourly.putIfAbsent(
      packageName,
      () => List<Duration>.filled(24, Duration.zero),
    );
    final appDays = daily.putIfAbsent(packageName, () => {});
    while (cursor.isBefore(clippedEnd)) {
      final nextHour = DateTime(
        cursor.year,
        cursor.month,
        cursor.day,
        cursor.hour + 1,
      );
      final nextDay = DateTime(cursor.year, cursor.month, cursor.day + 1);
      final boundary = nextHour.isBefore(nextDay) ? nextHour : nextDay;
      final segmentEnd = boundary.isBefore(clippedEnd) ? boundary : clippedEnd;
      final amount = segmentEnd.difference(cursor);
      final day = DateTime(cursor.year, cursor.month, cursor.day);
      appHours[cursor.hour] += amount;
      appDays[day] = (appDays[day] ?? Duration.zero) + amount;
      cursor = segmentEnd;
    }
  }

  for (final event in events) {
    if (event.type == 1) {
      if (activePackage != null && activeSince != null) {
        addInterval(activePackage, activeSince, event.at);
      }
      activePackage = event.packageName;
      activeSince = event.at;
    } else if (event.type == 2) {
      if (activePackage == event.packageName && activeSince != null) {
        addInterval(activePackage, activeSince, event.at);
        activePackage = null;
        activeSince = null;
      }
    } else if (event.type == 16 &&
        activePackage != null &&
        activeSince != null) {
      addInterval(activePackage, activeSince, event.at);
      activePackage = null;
      activeSince = null;
    }
  }
  if (activePackage != null && activeSince != null) {
    addInterval(activePackage, activeSince, now);
  }

  return {
    for (final packageName in {...hourly.keys, ...daily.keys})
      packageName: UsageAggregate(
        hourly[packageName] ?? List<Duration>.filled(24, Duration.zero),
        daily[packageName] ?? const {},
      ),
  };
}

class UsageStatsService {
  static const _channel = MethodChannel('personal_phone_app/usage_stats');
  Future<bool> hasAccess() async =>
      await _channel.invokeMethod<bool>('hasUsageAccess') ?? false;
  Future<void> openSettings() =>
      _channel.invokeMethod<void>('openUsageAccessSettings');

  Future<List<AppIdentity>> installedApps() async {
    final rows = await _channel.invokeListMethod<Object?>('getInstalledApps');
    return (rows ?? const [])
        .whereType<Map<Object?, Object?>>()
        .map(
          (row) => AppIdentity(
            packageName: row['packageName']! as String,
            name: row['name']! as String,
          ),
        )
        .toList(growable: false);
  }

  Future<List<AppUsage>> fetch({
    int days = 7,
    bool includeZeroUsage = false,
  }) async {
    final payload = await _channel.invokeMapMethod<Object?, Object?>(
      'getDailyUsage',
      {'days': days},
    );
    if (payload == null) return const [];
    final now = DateTime.now();
    final rawEvents = (payload['events'] as List<Object?>? ?? const [])
        .whereType<Map<Object?, Object?>>();
    final events = rawEvents
        .map(
          (event) => UsageEvent(
            at: DateTime.fromMillisecondsSinceEpoch(event['at']! as int),
            packageName: event['packageName']! as String,
            type: event['type']! as int,
          ),
        )
        .toList(growable: false);
    final aggregates = aggregateUsageEvents(events, now: now, days: days);
    final apps = (payload['apps'] as List<Object?>? ?? const [])
        .whereType<Map<Object?, Object?>>();
    return apps
        .map((app) {
          final packageName = app['packageName']! as String;
          final aggregate = aggregates[packageName];
          final today = DateTime(now.year, now.month, now.day);
          final daily =
              [
                    for (var offset = days - 1; offset >= 0; offset--)
                      DateTime(today.year, today.month, today.day - offset),
                  ]
                  .map(
                    (date) => UsageDay(
                      date: date,
                      usage: aggregate?.daily[date] ?? Duration.zero,
                    ),
                  )
                  .toList(growable: false);
          return AppUsage(
            packageName: packageName,
            name: app['name']! as String,
            usage: aggregate?.daily[today] ?? Duration.zero,
            iconBytes: (app['iconBase64'] as String?)?.isNotEmpty == true
                ? base64Decode(app['iconBase64']! as String)
                : null,
            hourly:
                aggregate?.hourly ?? List<Duration>.filled(24, Duration.zero),
            daily: daily,
          );
        })
        .where((app) => includeZeroUsage || app.usage > Duration.zero)
        .toList()
      ..sort((a, b) => b.usage.compareTo(a.usage));
  }
}

class AppIdentity {
  const AppIdentity({required this.packageName, required this.name});
  final String packageName;
  final String name;
}

String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours == 0) return '${minutes}m';
  return '${hours}h ${minutes}m';
}
