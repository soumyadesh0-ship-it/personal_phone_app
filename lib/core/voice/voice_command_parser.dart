/// Discriminated union of the four supported voice commands.
/// Nothing saves silently; callers always display parsed fields for confirmation.
sealed class ParsedVoiceCommand {
  const ParsedVoiceCommand();
}

class LogLeetCodeCommand extends ParsedVoiceCommand {
  const LogLeetCodeCommand({
    required this.problem,
    required this.language,
    required this.minutes,
    required this.solvedWithoutHelp,
  });

  final String problem;

  /// Always `'C++'` or `'Java'`.
  final String language;
  final int minutes;
  final bool solvedWithoutHelp;
}

class AddTaskCommand extends ParsedVoiceCommand {
  const AddTaskCommand({
    required this.title,
    required this.dueLabel,
    this.resolvedDueDate,
  });

  final String title;
  final String dueLabel;
  final DateTime? resolvedDueDate;
}

class MarkTaskDoneCommand extends ParsedVoiceCommand {
  const MarkTaskDoneCommand({required this.taskTitle});

  final String taskTitle;
}

class NoteCommand extends ParsedVoiceCommand {
  const NoteCommand({required this.text});

  final String text;
}

/// Rule-based on-device voice command parser supporting ONLY these four formats:
/// - "Log LeetCode: [problem], [C++ or Java], [minutes] minutes, [solved or not]"
/// - "Add task: [title], due [day]"
/// - "Done: [task]"
/// - "Note: [text]"
///
/// Returns `null` for malformed or unrecognised inputs.
class VoiceCommandParser {
  VoiceCommandParser._();

  static final RegExp _leetCodePrefix =
      RegExp(r'^log\s+leetcode\s*:\s*(.+)$', caseSensitive: false);
  static final RegExp _addTaskPrefix =
      RegExp(r'^add\s+task\s*:\s*(.+)$', caseSensitive: false);
  static final RegExp _donePrefix =
      RegExp(r'^done\s*:\s*(.+)$', caseSensitive: false);
  static final RegExp _notePrefix =
      RegExp(r'^note\s*:\s*(.+)$', caseSensitive: false);
  static final RegExp _minutesPattern =
      RegExp(r'^(\d+)\s*(?:minutes?|mins?)$', caseSensitive: false);

  static ParsedVoiceCommand? parse(String raw, {DateTime? now}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final lcMatch = _leetCodePrefix.firstMatch(trimmed);
    if (lcMatch != null) {
      return _parseLeetCode(lcMatch.group(1)!.trim());
    }

    final taskMatch = _addTaskPrefix.firstMatch(trimmed);
    if (taskMatch != null) {
      return _parseAddTask(taskMatch.group(1)!.trim(), now: now);
    }

    final doneMatch = _donePrefix.firstMatch(trimmed);
    if (doneMatch != null) {
      final title = doneMatch.group(1)!.trim();
      if (title.isEmpty) return null;
      return MarkTaskDoneCommand(taskTitle: title);
    }

    final noteMatch = _notePrefix.firstMatch(trimmed);
    if (noteMatch != null) {
      final text = noteMatch.group(1)!.trim();
      if (text.isEmpty) return null;
      return NoteCommand(text: text);
    }

    return null;
  }

  static LogLeetCodeCommand? _parseLeetCode(String body) {
    final parts = body
        .split(',')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length != 4) return null;

    final problem = parts[0];
    final langRaw = parts[1].toLowerCase().replaceAll(' ', '');
    final String? language = switch (langRaw) {
      'c++' || 'cpp' || 'cplus' || 'cplusplus' => 'C++',
      'java' => 'Java',
      _ => null,
    };
    if (language == null) return null;

    final minMatch = _minutesPattern.firstMatch(parts[2]);
    if (minMatch == null) return null;
    final minutes = int.tryParse(minMatch.group(1)!);
    if (minutes == null || minutes <= 0) return null;

    final solvedRaw = parts[3].toLowerCase();
    final bool? solved;
    if (solvedRaw.contains('not solved') ||
        solvedRaw.contains('with help') ||
        solvedRaw == 'no' ||
        solvedRaw == 'not' ||
        solvedRaw == 'unsolved') {
      solved = false;
    } else if (solvedRaw.contains('without help') ||
        solvedRaw == 'solved' ||
        solvedRaw == 'yes') {
      solved = true;
    } else {
      solved = null;
    }
    if (solved == null) return null;

    return LogLeetCodeCommand(
      problem: problem,
      language: language,
      minutes: minutes,
      solvedWithoutHelp: solved,
    );
  }

  static AddTaskCommand? _parseAddTask(String body, {DateTime? now}) {
    final match =
        RegExp(r'^(.+?)\s*,\s*due\s+(.+)$', caseSensitive: false)
            .firstMatch(body);
    if (match == null) return null;

    final title = match.group(1)!.trim();
    final dueLabel = match.group(2)!.trim();
    if (title.isEmpty || dueLabel.isEmpty) return null;

    return AddTaskCommand(
      title: title,
      dueLabel: dueLabel,
      resolvedDueDate: _resolveDay(dueLabel, now ?? DateTime.now()),
    );
  }

  static DateTime? _resolveDay(String label, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final lower = label.toLowerCase();
    if (lower == 'today') return today;
    if (lower == 'tomorrow') return today.add(const Duration(days: 1));

    const weekdays = {
      'monday': DateTime.monday,
      'mon': DateTime.monday,
      'tuesday': DateTime.tuesday,
      'tue': DateTime.tuesday,
      'wednesday': DateTime.wednesday,
      'wed': DateTime.wednesday,
      'thursday': DateTime.thursday,
      'thu': DateTime.thursday,
      'friday': DateTime.friday,
      'fri': DateTime.friday,
      'saturday': DateTime.saturday,
      'sat': DateTime.saturday,
      'sunday': DateTime.sunday,
      'sun': DateTime.sunday,
    };

    final targetWeekday = weekdays[lower];
    if (targetWeekday != null) {
      var delta = (targetWeekday - today.weekday) % 7;
      if (delta == 0) delta = 7;
      return today.add(Duration(days: delta));
    }

    return DateTime.tryParse(label);
  }
}
