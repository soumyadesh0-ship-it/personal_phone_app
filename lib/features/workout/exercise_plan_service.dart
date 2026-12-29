import 'dart:convert';

import 'package:flutter/services.dart';

/// A single exercise item inside a workout block.
class ExerciseItem {
  const ExerciseItem({
    required this.name,
    required this.prescription,
  });

  final String name;
  final String prescription;

  factory ExerciseItem.fromJson(Map<String, dynamic> json) => ExerciseItem(
        name: json['name'] as String? ?? '',
        prescription: json['prescription'] as String? ?? '',
      );
}

/// A single timed block (warm-up, strength, handstand/mobility, splits, cool-down).
class ExerciseBlock {
  const ExerciseBlock({
    required this.kind,
    required this.title,
    required this.minutes,
    required this.items,
    this.assumptionNote,
    this.painAlternative = const [],
  });

  final String kind;
  final String title;
  final int minutes;
  final List<ExerciseItem> items;
  final String? assumptionNote;
  final List<ExerciseItem> painAlternative;

  /// Returns items adapted when the user toggles pain mode on this session.
  /// Handstand and split blocks switch to gentle mobility-only alternatives.
  List<ExerciseItem> effectiveItems({required bool painMode}) {
    if (painMode &&
        (kind == 'handstand' || kind == 'splits') &&
        painAlternative.isNotEmpty) {
      return painAlternative;
    }
    return items;
  }

  String effectiveTitle({required bool painMode}) {
    if (painMode && (kind == 'handstand' || kind == 'splits')) {
      return '$title (Mobility only)';
    }
    return title;
  }

  factory ExerciseBlock.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ExerciseItem.fromJson)
        .toList(growable: false);
    final rawAlt = (json['pain_alternative'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ExerciseItem.fromJson)
        .toList(growable: false);
    return ExerciseBlock(
      kind: json['kind'] as String? ?? 'other',
      title: json['title'] as String? ?? '',
      minutes: (json['minutes'] as num?)?.toInt() ?? 0,
      items: rawItems,
      assumptionNote: json['assumption_note'] as String?,
      painAlternative: rawAlt,
    );
  }
}

/// One day in the weekly exercise plan loaded from `assets/exercise_week.json`.
class ExerciseDayPlan {
  const ExerciseDayPlan({
    required this.day,
    required this.weekday,
    required this.isRestDay,
    required this.title,
    required this.blocks,
  });

  final String day;

  /// ISO weekday: 1 = Monday ... 7 = Sunday.
  final int weekday;
  final bool isRestDay;
  final String title;
  final List<ExerciseBlock> blocks;

  /// Computed sum of block minutes (never hardcoded).
  int get totalMinutes =>
      blocks.fold<int>(0, (sum, block) => sum + block.minutes);

  factory ExerciseDayPlan.fromJson(Map<String, dynamic> json) {
    final rawBlocks = (json['blocks'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ExerciseBlock.fromJson)
        .toList(growable: false);
    return ExerciseDayPlan(
      day: json['day'] as String? ?? '',
      weekday: (json['weekday'] as num?)?.toInt() ?? 1,
      isRestDay: json['is_rest_day'] as bool? ?? false,
      title: json['title'] as String? ?? '',
      blocks: rawBlocks,
    );
  }
}

/// Complete weekly exercise plan loaded from `assets/exercise_week.json`.
class ExerciseWeekPlan {
  const ExerciseWeekPlan({
    required this.version,
    required this.disclaimer,
    required this.safetyRules,
    required this.days,
  });

  final int version;
  final String disclaimer;
  final List<String> safetyRules;
  final List<ExerciseDayPlan> days;

  /// Weekly workout budget computed directly as the sum of session minutes.
  int get weeklyTotalMinutes =>
      days.fold<int>(0, (sum, day) => sum + day.totalMinutes);

  double get weeklyTotalHours => weeklyTotalMinutes / 60.0;

  ExerciseDayPlan forWeekday(int weekday) {
    return days.firstWhere(
      (d) => d.weekday == weekday,
      orElse: () => days.first,
    );
  }

  ExerciseDayPlan forDate(DateTime date) => forWeekday(date.weekday);

  static ExerciseWeekPlan parse(String rawJson) {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    final rawDays = (map['days'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ExerciseDayPlan.fromJson)
        .toList(growable: false);
    final rawRules = (map['safety_rules'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList(growable: false);
    return ExerciseWeekPlan(
      version: (map['version'] as num?)?.toInt() ?? 1,
      disclaimer: map['disclaimer'] as String? ?? '',
      safetyRules: rawRules,
      days: rawDays,
    );
  }
}

/// Loads and caches `assets/exercise_week.json`.
class ExercisePlanService {
  ExercisePlanService._();

  static const String assetPath = 'assets/exercise_week.json';
  static ExerciseWeekPlan? _cached;

  static Future<ExerciseWeekPlan> load({AssetBundle? bundle}) async {
    if (bundle == null && _cached != null) return _cached!;
    final raw = await (bundle ?? rootBundle).loadString(assetPath);
    final plan = ExerciseWeekPlan.parse(raw);
    if (bundle == null) _cached = plan;
    return plan;
  }

  static void clearCache() => _cached = null;
}
