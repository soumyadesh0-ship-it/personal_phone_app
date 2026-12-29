import 'package:drift/drift.dart' show Variable;
import 'package:uuid/uuid.dart';

import 'app_database.dart';

const List<String> kAcademicTracks = [
  'PCCOE B.E.',
  'IITM BS',
  'Apna Web Dev',
  'Apna DSA (C++)',
  'Apna DSA (Java)',
];

const List<String> kLeetCodeTopics = [
  'Arrays & Hashing',
  'Two Pointers',
  'Sliding Window',
  'Stack',
  'Binary Search',
  'Linked List',
  'Trees',
  'Graphs',
  'Dynamic Programming',
  'Greedy',
  'Backtracking',
  'Recursion',
  'Strings',
  'Math & Bit',
  'Other',
];

class PlannerTask {
  const PlannerTask({
    required this.id,
    required this.title,
    required this.track,
    required this.category,
    required this.estimateMin,
    this.dueDate,
    required this.isExam,
    required this.status,
    this.priorityOrder,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String track;
  final String category;
  final int estimateMin;
  final DateTime? dueDate;
  final bool isExam;
  final String status;
  final int? priorityOrder;
  final DateTime createdAt;

  /// Exam tasks appear three days before the exam.
  DateTime? get effectiveReminderDate =>
      isExam && dueDate != null
          ? dueDate!.subtract(const Duration(days: 3))
          : dueDate;

  factory PlannerTask.fromRow(Map<String, Object?> row) => PlannerTask(
        id: row['id']! as String,
        title: row['title']! as String,
        track: row['track']! as String,
        category: row['category'] as String? ?? 'Study',
        estimateMin: (row['estimate_min'] as num?)?.toInt() ?? 30,
        dueDate: row['due_date'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                (row['due_date']! as num).toInt(),
              ),
        isExam: ((row['is_exam'] as num?)?.toInt() ?? 0) == 1,
        status: row['status'] as String? ?? 'planned',
        priorityOrder: (row['priority_order'] as num?)?.toInt(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          ((row['created_at'] as num?) ?? 0).toInt(),
        ),
      );
}

class PlannerBlock {
  const PlannerBlock({
    required this.id,
    this.taskId,
    required this.title,
    required this.track,
    required this.startAt,
    required this.endAt,
    required this.status,
    required this.note,
    this.calendarEventId,
  });

  final String id;
  final String? taskId;
  final String title;
  final String track;
  final DateTime startAt;
  final DateTime endAt;
  final String status;
  final String note;
  final String? calendarEventId;

  factory PlannerBlock.fromRow(Map<String, Object?> row) => PlannerBlock(
        id: row['id']! as String,
        taskId: row['task_id'] as String?,
        title: row['title']! as String,
        track: row['track']! as String,
        startAt: DateTime.fromMillisecondsSinceEpoch(
          (row['start_at']! as num).toInt(),
        ),
        endAt: DateTime.fromMillisecondsSinceEpoch(
          (row['end_at']! as num).toInt(),
        ),
        status: row['status'] as String? ?? 'planned',
        note: row['note'] as String? ?? '',
        calendarEventId: row['calendar_event_id'] as String?,
      );
}

class ClashConflict {
  const ClashConflict({
    required this.label,
    required this.trackA,
    required this.trackB,
    required this.reason,
  });

  final String label;
  final String trackA;
  final String trackB;
  final String reason;
}

class ApnaModule {
  const ApnaModule({
    required this.id,
    required this.track,
    required this.title,
    required this.status,
    this.lastStudiedAt,
    required this.isMiniProject,
    required this.projectLink,
    required this.sortOrder,
  });

  final String id;
  final String track;
  final String title;
  final String status;
  final DateTime? lastStudiedAt;
  final bool isMiniProject;
  final String projectLink;
  final int sortOrder;

  factory ApnaModule.fromRow(Map<String, Object?> row) => ApnaModule(
        id: row['id']! as String,
        track: row['track']! as String,
        title: row['title']! as String,
        status: row['status'] as String? ?? 'not_started',
        lastStudiedAt: row['last_studied_at'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                (row['last_studied_at']! as num).toInt(),
              ),
        isMiniProject: ((row['is_mini_project'] as num?)?.toInt() ?? 0) == 1,
        projectLink: row['project_link'] as String? ?? '',
        sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
      );
}

class LeetCodeEntry {
  const LeetCodeEntry({
    required this.id,
    this.problemNumber,
    required this.problemName,
    required this.topic,
    required this.language,
    required this.minutesTaken,
    required this.solvedWithoutHelp,
    required this.approachNote,
    this.apnaModuleId,
    required this.solvedAt,
  });

  final String id;
  final int? problemNumber;
  final String problemName;
  final String topic;
  final String language;
  final int minutesTaken;
  final bool solvedWithoutHelp;
  final String approachNote;
  final String? apnaModuleId;
  final DateTime solvedAt;

  factory LeetCodeEntry.fromRow(Map<String, Object?> row) => LeetCodeEntry(
        id: row['id']! as String,
        problemNumber: (row['problem_number'] as num?)?.toInt(),
        problemName: row['problem_name']! as String,
        topic: row['topic']! as String,
        language: row['language']! as String,
        minutesTaken: (row['minutes_taken'] as num?)?.toInt() ?? 0,
        solvedWithoutHelp:
            ((row['solved_without_help'] as num?)?.toInt() ?? 0) == 1,
        approachNote: row['approach_note'] as String? ?? '',
        apnaModuleId: row['apna_module_id'] as String?,
        solvedAt: DateTime.fromMillisecondsSinceEpoch(
          (row['solved_at']! as num).toInt(),
        ),
      );
}

class CgpaSemester {
  const CgpaSemester({
    required this.id,
    required this.label,
    required this.credits,
    required this.sgpa,
    required this.isCompleted,
    required this.sortOrder,
  });

  final String id;
  final String label;
  final double credits;
  final double sgpa;
  final bool isCompleted;
  final int sortOrder;
}

/// Pure clash-check logic across tracks (flags conflicts; never moves tasks).
class ClashChecker {
  ClashChecker._();

  /// Overlapping blocks across TWO DIFFERENT tracks are flagged.
  /// Adjacent blocks (where `a.endAt == b.startAt`) are NOT flagged.
  static List<ClashConflict> checkBlocks(List<PlannerBlock> blocks) {
    final conflicts = <ClashConflict>[];
    for (var i = 0; i < blocks.length; i++) {
      for (var j = i + 1; j < blocks.length; j++) {
        final a = blocks[i];
        final b = blocks[j];
        if (a.track == b.track) continue;
        final overlaps =
            a.startAt.isBefore(b.endAt) && b.startAt.isBefore(a.endAt);
        if (overlaps) {
          conflicts.add(
            ClashConflict(
              label: '${a.title} ↔ ${b.title}',
              trackA: a.track,
              trackB: b.track,
              reason: 'Overlapping time blocks across ${a.track} and ${b.track}',
            ),
          );
        }
      }
    }
    return conflicts;
  }

  /// Flags open tasks due on the same local calendar day in different tracks.
  static List<ClashConflict> checkTaskDeadlines(List<PlannerTask> tasks) {
    final open = tasks
        .where((t) => t.status != 'done' && t.dueDate != null)
        .toList();
    final conflicts = <ClashConflict>[];
    for (var i = 0; i < open.length; i++) {
      for (var j = i + 1; j < open.length; j++) {
        final a = open[i];
        final b = open[j];
        if (a.track == b.track) continue;
        final da = a.dueDate!.toLocal();
        final db = b.dueDate!.toLocal();
        if (da.year == db.year && da.month == db.month && da.day == db.day) {
          conflicts.add(
            ClashConflict(
              label: '${a.title} ↔ ${b.title}',
              trackA: a.track,
              trackB: b.track,
              reason:
                  'Both due on ${da.day}/${da.month}/${da.year} across different tracks',
            ),
          );
        }
      }
    }
    return conflicts;
  }
}

/// Pure LeetCode streak & summary calculator.
class LeetCodeStats {
  const LeetCodeStats({
    required this.currentStreak,
    required this.problemsThisWeek,
    required this.cppCount,
    required this.javaCount,
    required this.topicCounts,
  });

  final int currentStreak;
  final int problemsThisWeek;
  final int cppCount;
  final int javaCount;
  final Map<String, int> topicCounts;

  static LeetCodeStats compute(List<LeetCodeEntry> entries, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final weekStart = today.subtract(const Duration(days: 6));

    final daysWithProblem = <DateTime>{};
    var weekCount = 0;
    var cpp = 0;
    var java = 0;
    final topics = <String, int>{};

    for (final e in entries) {
      final d = e.solvedAt.toLocal();
      final day = DateTime(d.year, d.month, d.day);
      daysWithProblem.add(day);
      if (!day.isBefore(weekStart) && !day.isAfter(today)) weekCount++;
      if (e.language == 'C++') cpp++;
      if (e.language == 'Java') java++;
      topics[e.topic] = (topics[e.topic] ?? 0) + 1;
    }

    // Count consecutive days ending today (or yesterday if today not logged yet).
    var cursor = daysWithProblem.contains(today)
        ? today
        : today.subtract(const Duration(days: 1));
    var streak = 0;
    while (daysWithProblem.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return LeetCodeStats(
      currentStreak: streak,
      problemsThisWeek: weekCount,
      cppCount: cpp,
      javaCount: java,
      topicCounts: topics,
    );
  }
}

/// Credit-weighted CGPA calculator.
class CgpaCalculator {
  CgpaCalculator._();

  static ({double currentCgpa, double? neededAvgSgpa}) compute({
    required List<CgpaSemester> completed,
    required double remainingCredits,
    required double targetCgpa,
  }) {
    final completedCredits =
        completed.fold<double>(0, (s, e) => s + e.credits);
    final weightedPoints =
        completed.fold<double>(0, (s, e) => s + (e.credits * e.sgpa));
    final currentCgpa =
        completedCredits <= 0 ? 0.0 : weightedPoints / completedCredits;

    if (remainingCredits <= 0) {
      return (currentCgpa: currentCgpa, neededAvgSgpa: null);
    }
    final totalCredits = completedCredits + remainingCredits;
    final neededTotalPoints = targetCgpa * totalCredits;
    final needed = (neededTotalPoints - weightedPoints) / remainingCredits;
    return (currentCgpa: currentCgpa, neededAvgSgpa: needed);
  }
}

/// Single clean repository for all v11 planning, academics, LeetCode,
/// career/creative/projects, exercise logs, monthly tests, and photos.
class PlannerRepository {
  PlannerRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final Uuid _uuid;

  // --- Key/Value non-sensitive settings ---
  Future<String?> getSetting(String key) async {
    final rows = await _db
        .customSelect(
          'SELECT value FROM app_settings_kv WHERE key = ?',
          variables: [Variable<String>(key)],
        )
        .get();
    if (rows.isEmpty) return null;
    return rows.first.read<String>('value');
  }

  Future<void> setSetting(String key, String value) async {
    await _db.customStatement(
      'INSERT OR REPLACE INTO app_settings_kv (key, value) VALUES (?, ?)',
      [key, value],
    );
  }

  // --- Tasks ---
  Future<List<PlannerTask>> getTasks() async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM planner_tasks ORDER BY due_date IS NULL, due_date ASC, created_at DESC',
        )
        .get();
    return rows.map((r) => PlannerTask.fromRow(r.data)).toList(growable: false);
  }

  Future<PlannerTask> addTask({
    required String title,
    required String track,
    String category = 'Study',
    int estimateMin = 30,
    DateTime? dueDate,
    bool isExam = false,
    int? priorityOrder,
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now();
    await _db.customStatement(
      'INSERT INTO planner_tasks (id,title,track,category,estimate_min,due_date,is_exam,status,priority_order,created_at) VALUES (?,?,?,?,?,?,?,?,?,?)',
      [
        id,
        title.trim(),
        track,
        category,
        estimateMin,
        dueDate?.millisecondsSinceEpoch,
        isExam ? 1 : 0,
        'planned',
        priorityOrder,
        now.millisecondsSinceEpoch,
      ],
    );
    return PlannerTask(
      id: id,
      title: title.trim(),
      track: track,
      category: category,
      estimateMin: estimateMin,
      dueDate: dueDate,
      isExam: isExam,
      status: 'planned',
      priorityOrder: priorityOrder,
      createdAt: now,
    );
  }

  Future<void> updateTaskStatus(String id, String status) async {
    await _db.customStatement(
      'UPDATE planner_tasks SET status = ? WHERE id = ?',
      [status, id],
    );
  }

  Future<bool> markTaskDoneByTitle(String titleQuery) async {
    final tasks = await getTasks();
    final lower = titleQuery.trim().toLowerCase();
    for (final task in tasks) {
      if (task.title.toLowerCase().contains(lower) && task.status != 'done') {
        await updateTaskStatus(task.id, 'done');
        return true;
      }
    }
    return false;
  }

  Future<void> deleteTask(String id) async {
    await _db.customStatement('DELETE FROM planner_tasks WHERE id = ?', [id]);
  }

  /// Suggests which academic track gets the weekday 6:00–7:30 pm block based
  /// on the nearest open deadline.
  Future<String?> suggestEveningAcademicTrack() async {
    final tasks = (await getTasks())
        .where((t) =>
            t.status != 'done' &&
            t.dueDate != null &&
            kAcademicTracks.contains(t.track))
        .toList()
      ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    if (tasks.isEmpty) return null;
    return tasks.first.track;
  }

  // --- Time Blocks ---
  Future<List<PlannerBlock>> getBlocks() async {
    final rows = await _db
        .customSelect('SELECT * FROM planner_blocks ORDER BY start_at ASC')
        .get();
    return rows.map((r) => PlannerBlock.fromRow(r.data)).toList(growable: false);
  }

  Future<PlannerBlock> addBlock({
    String? taskId,
    required String title,
    required String track,
    required DateTime startAt,
    required DateTime endAt,
    String note = '',
    String? calendarEventId,
  }) async {
    final id = _uuid.v4();
    await _db.customStatement(
      'INSERT INTO planner_blocks (id,task_id,title,track,start_at,end_at,status,note,calendar_event_id,created_at) VALUES (?,?,?,?,?,?,?,?,?,?)',
      [
        id,
        taskId,
        title.trim(),
        track,
        startAt.millisecondsSinceEpoch,
        endAt.millisecondsSinceEpoch,
        'planned',
        note.trim(),
        calendarEventId,
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
    return PlannerBlock(
      id: id,
      taskId: taskId,
      title: title.trim(),
      track: track,
      startAt: startAt,
      endAt: endAt,
      status: 'planned',
      note: note.trim(),
      calendarEventId: calendarEventId,
    );
  }

  Future<void> updateBlockStatus(String id, String status) async {
    await _db.customStatement(
      'UPDATE planner_blocks SET status = ? WHERE id = ?',
      [status, id],
    );
  }

  Future<void> setBlockCalendarEventId(String id, String eventId) async {
    await _db.customStatement(
      'UPDATE planner_blocks SET calendar_event_id = ? WHERE id = ?',
      [eventId, id],
    );
  }

  // --- Apna Modules (3 separate tracks: Web Dev, DSA C++, DSA Java) ---
  Future<List<ApnaModule>> getApnaModules({String? track}) async {
    final rows = track == null
        ? await _db
            .customSelect(
              'SELECT * FROM apna_modules ORDER BY track ASC, sort_order ASC, created_at ASC',
            )
            .get()
        : await _db
            .customSelect(
              'SELECT * FROM apna_modules WHERE track = ? ORDER BY sort_order ASC, created_at ASC',
              variables: [Variable<String>(track)],
            )
            .get();
    return rows.map((r) => ApnaModule.fromRow(r.data)).toList(growable: false);
  }

  Future<void> addApnaModule({
    required String track,
    required String title,
    bool isMiniProject = false,
    String projectLink = '',
  }) async {
    await _db.customStatement(
      'INSERT INTO apna_modules (id,track,title,status,is_mini_project,project_link,sort_order,created_at) VALUES (?,?,?,?,?,?,?,?)',
      [
        _uuid.v4(),
        track,
        title.trim(),
        'not_started',
        isMiniProject ? 1 : 0,
        projectLink.trim(),
        0,
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
  }

  Future<void> updateApnaModuleStatus(String id, String status) async {
    await _db.customStatement(
      'UPDATE apna_modules SET status = ?, last_studied_at = ? WHERE id = ?',
      [status, DateTime.now().millisecondsSinceEpoch, id],
    );
  }

  // --- CGPA ---
  Future<List<CgpaSemester>> getSemesters() async {
    final rows = await _db
        .customSelect('SELECT * FROM cgpa_semesters ORDER BY sort_order ASC')
        .get();
    return rows
        .map(
          (r) => CgpaSemester(
            id: r.data['id']! as String,
            label: r.data['semester_label']! as String,
            credits: (r.data['credits']! as num).toDouble(),
            sgpa: (r.data['sgpa']! as num).toDouble(),
            isCompleted: ((r.data['is_completed'] as num?)?.toInt() ?? 1) == 1,
            sortOrder: (r.data['sort_order'] as num?)?.toInt() ?? 0,
          ),
        )
        .toList(growable: false);
  }

  Future<void> addSemester({
    required String label,
    required double credits,
    required double sgpa,
  }) async {
    await _db.customStatement(
      'INSERT INTO cgpa_semesters (id,semester_label,credits,sgpa,is_completed,sort_order) VALUES (?,?,?,?,1,?)',
      [
        _uuid.v4(),
        label.trim(),
        credits,
        sgpa,
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
  }

  Future<void> deleteSemester(String id) async {
    await _db.customStatement('DELETE FROM cgpa_semesters WHERE id = ?', [id]);
  }

  // --- LeetCode ---
  Future<List<LeetCodeEntry>> getLeetCodeEntries() async {
    final rows = await _db
        .customSelect('SELECT * FROM leetcode_entries ORDER BY solved_at DESC')
        .get();
    return rows
        .map((r) => LeetCodeEntry.fromRow(r.data))
        .toList(growable: false);
  }

  Future<LeetCodeEntry> addLeetCodeEntry({
    int? problemNumber,
    required String problemName,
    required String topic,
    required String language,
    required int minutesTaken,
    required bool solvedWithoutHelp,
    String approachNote = '',
    String? apnaModuleId,
    DateTime? solvedAt,
  }) async {
    if (language != 'C++' && language != 'Java') {
      throw ArgumentError('Language must be C++ or Java.');
    }
    final id = _uuid.v4();
    final when = solvedAt ?? DateTime.now();
    await _db.customStatement(
      'INSERT INTO leetcode_entries (id,problem_number,problem_name,topic,language,minutes_taken,solved_without_help,approach_note,apna_module_id,solved_at,created_at) VALUES (?,?,?,?,?,?,?,?,?,?,?)',
      [
        id,
        problemNumber,
        problemName.trim(),
        topic,
        language,
        minutesTaken,
        solvedWithoutHelp ? 1 : 0,
        approachNote.trim(),
        apnaModuleId,
        when.millisecondsSinceEpoch,
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
    return LeetCodeEntry(
      id: id,
      problemNumber: problemNumber,
      problemName: problemName.trim(),
      topic: topic,
      language: language,
      minutesTaken: minutesTaken,
      solvedWithoutHelp: solvedWithoutHelp,
      approachNote: approachNote.trim(),
      apnaModuleId: apnaModuleId,
      solvedAt: when,
    );
  }

  Future<void> deleteLeetCodeEntry(String id) async {
    await _db.customStatement(
      'DELETE FROM leetcode_entries WHERE id = ?',
      [id],
    );
  }

  // --- Exercise Block Logs & Monthly Tests ---
  Future<Map<String, String>> getExerciseBlockStatuses(
    String sessionDateKey,
  ) async {
    final rows = await _db
        .customSelect(
          'SELECT block_kind, status FROM exercise_block_logs WHERE session_date = ?',
          variables: [Variable<String>(sessionDateKey)],
        )
        .get();
    return {
      for (final r in rows)
        r.read<String>('block_kind'): r.read<String>('status'),
    };
  }

  Future<void> setExerciseBlockStatus({
    required String sessionDateKey,
    required String blockKind,
    required String status,
    required bool painMode,
  }) async {
    final id = '$sessionDateKey::$blockKind';
    await _db.customStatement(
      'INSERT OR REPLACE INTO exercise_block_logs (id,session_date,block_kind,status,pain_mode,updated_at) VALUES (?,?,?,?,?,?)',
      [
        id,
        sessionDateKey,
        blockKind,
        status,
        painMode ? 1 : 0,
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
  }

  Future<List<Map<String, Object?>>> getMonthlyTests() async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM monthly_fitness_tests ORDER BY test_date DESC',
        )
        .get();
    return rows.map((r) => Map<String, Object?>.from(r.data)).toList();
  }

  Future<void> addMonthlyTest({
    required int pushups,
    required double splitLeftCm,
    required double splitRightCm,
    required int handstandWallSec,
    required int handstandFreeSec,
    required int pikePushups,
    String notes = '',
  }) async {
    await _db.customStatement(
      'INSERT INTO monthly_fitness_tests (id,test_date,pushups,front_split_left_cm,front_split_right_cm,handstand_wall_sec,handstand_free_sec,pike_pushups,notes) VALUES (?,?,?,?,?,?,?,?,?)',
      [
        _uuid.v4(),
        DateTime.now().millisecondsSinceEpoch,
        pushups,
        splitLeftCm,
        splitRightCm,
        handstandWallSec,
        handstandFreeSec,
        pikePushups,
        notes.trim(),
      ],
    );
  }

  // --- Journal Entry Photos (OCR text searchable!) ---
  Future<void> addEntryPhoto({
    required String entryId,
    required String photoPath,
    required String extractedText,
  }) async {
    await _db.customStatement(
      'INSERT INTO entry_photos (id,entry_id,photo_path,extracted_text,created_at) VALUES (?,?,?,?,?)',
      [
        _uuid.v4(),
        entryId,
        photoPath,
        extractedText.trim(),
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
  }

  Future<List<Map<String, Object?>>> getPhotosForEntry(String entryId) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM entry_photos WHERE entry_id = ? ORDER BY created_at ASC',
          variables: [Variable<String>(entryId)],
        )
        .get();
    return rows.map((r) => Map<String, Object?>.from(r.data)).toList();
  }

  Future<List<Map<String, Object?>>> getAllEntryPhotos() async {
    final rows = await _db
        .customSelect('SELECT * FROM entry_photos ORDER BY created_at ASC')
        .get();
    return rows.map((r) => Map<String, Object?>.from(r.data)).toList();
  }

  // --- Career / Ideas / Projects / Creative ---
  Future<List<Map<String, Object?>>> getCareerItems() async => (await _db
          .customSelect('SELECT * FROM career_items ORDER BY created_at DESC')
          .get())
      .map((r) => Map<String, Object?>.from(r.data))
      .toList();

  Future<void> addCareerItem({
    required String kind,
    required String organiser,
    required String title,
    bool paid = false,
    String stipend = '',
    double? cgpaReq,
    DateTime? deadline,
    String status = 'saved',
    String nextAction = '',
    bool hackathonOfficial = false,
    bool hackathonMultiNight = false,
    bool hackathonOutcomes = false,
    bool hackathonContinuable = false,
  }) async {
    // Enforce the 4-rule hackathon filter from docs/spec.md §27.4.
    final passesHackathonFilter = kind != 'hackathon' ||
        (hackathonOfficial &&
            hackathonMultiNight &&
            hackathonOutcomes &&
            hackathonContinuable);
    final finalStatus = passesHackathonFilter ? status : 'ideas_only';

    await _db.customStatement(
      'INSERT INTO career_items (id,kind,organiser,title,paid,stipend,cgpa_requirement,deadline,status,next_action,hackathon_official,hackathon_multi_night,hackathon_outcomes,hackathon_continuable,created_at) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
      [
        _uuid.v4(),
        kind,
        organiser.trim(),
        title.trim(),
        paid ? 1 : 0,
        stipend.trim(),
        cgpaReq,
        deadline?.millisecondsSinceEpoch,
        finalStatus,
        nextAction.trim(),
        hackathonOfficial ? 1 : 0,
        hackathonMultiNight ? 1 : 0,
        hackathonOutcomes ? 1 : 0,
        hackathonContinuable ? 1 : 0,
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
  }

  Future<List<Map<String, Object?>>> getIdeas() async => (await _db
          .customSelect('SELECT * FROM ideas_log ORDER BY created_at DESC')
          .get())
      .map((r) => Map<String, Object?>.from(r.data))
      .toList();

  Future<void> addIdea({
    required String problem,
    required String audience,
    required String track,
    required int scoreReal,
    required int scoreBuildable,
    required int scoreReach,
  }) async {
    await _db.customStatement(
      'INSERT INTO ideas_log (id,problem,audience,track,score_real,score_buildable,score_reach,status,created_at) VALUES (?,?,?,?,?,?,?,\'parked\',?)',
      [
        _uuid.v4(),
        problem.trim(),
        audience.trim(),
        track,
        scoreReal,
        scoreBuildable,
        scoreReach,
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
  }

  Future<List<Map<String, Object?>>> getProjects() async => (await _db
          .customSelect('SELECT * FROM projects_log ORDER BY created_at DESC')
          .get())
      .map((r) => Map<String, Object?>.from(r.data))
      .toList();

  Future<void> addProject({
    required String name,
    required String track,
    String status = 'active',
    DateTime? endDate,
    double hoursLogged = 0,
    String notes = '',
  }) async {
    await _db.customStatement(
      'INSERT INTO projects_log (id,name,track,status,end_date,hours_logged,parts_or_notes,created_at) VALUES (?,?,?,?,?,?,?,?)',
      [
        _uuid.v4(),
        name.trim(),
        track,
        status,
        endDate?.millisecondsSinceEpoch,
        hoursLogged,
        notes.trim(),
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
  }

  Future<List<Map<String, Object?>>> getCreativeLogs() async => (await _db
          .customSelect('SELECT * FROM creative_logs ORDER BY post_date DESC')
          .get())
      .map((r) => Map<String, Object?>.from(r.data))
      .toList();

  Future<void> addCreativeLog({
    required String platform,
    required String topic,
    int outputsCount = 1,
    int minutesSpent = 0,
    String notes = '',
  }) async {
    await _db.customStatement(
      'INSERT INTO creative_logs (id,platform,topic,post_date,outputs_count,minutes_spent,notes,created_at) VALUES (?,?,?,?,?,?,?,?)',
      [
        _uuid.v4(),
        platform,
        topic.trim(),
        DateTime.now().millisecondsSinceEpoch,
        outputsCount,
        minutesSpent,
        notes.trim(),
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
  }

  Future<void> addAcademicSubject({
    required String track,
    required String name,
    required double credits,
    required double weightage,
    DateTime? examDate,
  }) async {
    await _db.customStatement(
      'INSERT INTO academic_subjects (id,track,name,credits,weightage,exam_date,created_at) VALUES (?,?,?,?,?,?,?)',
      [
        _uuid.v4(),
        track,
        name.trim(),
        credits,
        weightage,
        examDate?.millisecondsSinceEpoch,
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
  }

  Future<List<Map<String, Object?>>> getAcademicSubjects() async => (await _db
          .customSelect(
            'SELECT * FROM academic_subjects ORDER BY track ASC, name ASC',
          )
          .get())
      .map((r) => Map<String, Object?>.from(r.data))
      .toList();
}
