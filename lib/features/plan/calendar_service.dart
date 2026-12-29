import 'package:flutter/services.dart';

class SyncedCalendarInfo {
  const SyncedCalendarInfo({
    required this.id,
    required this.name,
    required this.account,
    required this.writable,
  });

  final String id;
  final String name;
  final String account;
  final bool writable;

  factory SyncedCalendarInfo.fromMap(Map<Object?, Object?> map) =>
      SyncedCalendarInfo(
        id: map['id']?.toString() ?? '',
        name: map['name']?.toString() ?? 'Calendar',
        account: map['account']?.toString() ?? '',
        writable: map['writable'] == true,
      );
}

class CalendarEventItem {
  const CalendarEventItem({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    required this.calendarId,
  });

  final String id;
  final String title;
  final DateTime start;
  final DateTime end;
  final String calendarId;

  factory CalendarEventItem.fromMap(Map<Object?, Object?> map) =>
      CalendarEventItem(
        id: map['id']?.toString() ?? '',
        title: map['title']?.toString() ?? '(Untitled)',
        start: DateTime.fromMillisecondsSinceEpoch(
          (map['startMs'] as num?)?.toInt() ?? 0,
        ),
        end: DateTime.fromMillisecondsSinceEpoch(
          (map['endMs'] as num?)?.toInt() ?? 0,
        ),
        calendarId: map['calendarId']?.toString() ?? '',
      );
}

/// Dart interface to Android's native `CalendarContract` provider (no OAuth).
class CalendarService {
  CalendarService();

  static const MethodChannel _channel =
      MethodChannel('personal_phone_app/calendar');

  Future<bool> hasPermissions() async {
    try {
      return await _channel.invokeMethod<bool>('hasPermissions') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> requestPermissions() async {
    try {
      return await _channel.invokeMethod<bool>('requestPermissions') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<List<SyncedCalendarInfo>> listCalendars() async {
    try {
      final raw = await _channel.invokeListMethod<Map<Object?, Object?>>(
            'listCalendars',
          ) ??
          const [];
      return raw.map(SyncedCalendarInfo.fromMap).toList(growable: false);
    } on MissingPluginException {
      return const [];
    }
  }

  Future<List<CalendarEventItem>> readEvents({
    required DateTime start,
    required DateTime end,
  }) async {
    try {
      final raw = await _channel.invokeListMethod<Map<Object?, Object?>>(
            'readEvents',
            {
              'startMs': start.millisecondsSinceEpoch,
              'endMs': end.millisecondsSinceEpoch,
            },
          ) ??
          const [];
      return raw.map(CalendarEventItem.fromMap).toList(growable: false);
    } on MissingPluginException {
      return const [];
    }
  }

  /// Writes a confirmed time block titled `[Block] <task>` into [calendarId].
  Future<String?> writeConfirmedBlock({
    required String calendarId,
    required String taskTitle,
    required DateTime start,
    required DateTime end,
    String note = '',
  }) async {
    final safeTitle =
        taskTitle.startsWith('[Block] ') ? taskTitle : '[Block] $taskTitle';
    return _channel.invokeMethod<String>('insertBlock', {
      'calendarId': calendarId,
      'title': safeTitle,
      'startMs': start.millisecondsSinceEpoch,
      'endMs': end.millisecondsSinceEpoch,
      'note': note,
    });
  }
}
