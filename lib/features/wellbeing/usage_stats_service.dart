import 'dart:convert';

import 'package:flutter/services.dart';

class AppUsage {
  const AppUsage({
    required this.packageName,
    required this.name,
    required this.usage,
    required this.iconBytes,
    required this.hourly,
    required this.timeline,
  });
  final String packageName;
  final String name;
  final Duration usage;
  final Uint8List? iconBytes;
  final List<Duration> hourly;
  final List<UsageEvent> timeline;
  factory AppUsage.fromMap(Map<Object?, Object?> map) => AppUsage(
    packageName: map['packageName']! as String,
    name: map['name']! as String,
    usage: Duration(milliseconds: map['usageMs']! as int),
    iconBytes: (map['iconBase64'] as String?)?.isNotEmpty == true
        ? base64Decode(map['iconBase64']! as String)
        : null,
    hourly: ((map['hourlyMs'] as List<Object?>?) ?? const [])
        .map((value) => Duration(milliseconds: value as int))
        .toList(growable: false),
    timeline: ((map['timeline'] as List<Object?>?) ?? const [])
        .whereType<Map<Object?, Object?>>()
        .map(
          (event) => UsageEvent(
            at: DateTime.fromMillisecondsSinceEpoch(event['at']! as int),
            label: event['label']! as String,
          ),
        )
        .toList(growable: false),
  );
}

class UsageEvent {
  const UsageEvent({required this.at, required this.label});
  final DateTime at;
  final String label;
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

class UsageStatsService {
  static const _channel = MethodChannel('personal_phone_app/usage_stats');
  Future<bool> hasAccess() async =>
      await _channel.invokeMethod<bool>('hasUsageAccess') ?? false;
  Future<void> openSettings() =>
      _channel.invokeMethod<void>('openUsageAccessSettings');
  Future<List<AppUsage>> fetch({int days = 1}) async {
    final rows = await _channel.invokeListMethod<Object?>('getDailyUsage', {
      'days': days,
    });
    return (rows ?? const [])
        .whereType<Map<Object?, Object?>>()
        .map(AppUsage.fromMap)
        .toList();
  }
}

String formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours == 0) return '${minutes}m';
  return '${hours}h ${minutes}m';
}
