import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/planner_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';

/// Manual LeetCode practice log (C++ or Java only; NO API or scraping).
class LeetCodeScreen extends StatefulWidget {
  const LeetCodeScreen({super.key, required this.database});

  final AppDatabase database;

  @override
  State<LeetCodeScreen> createState() => _LeetCodeScreenState();
}

class _LeetCodeScreenState extends State<LeetCodeScreen> {
  late final PlannerRepository _repo;
  List<LeetCodeEntry> _entries = const [];
  List<ApnaModule> _dsaModules = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _repo = PlannerRepository(widget.database);
    _reload();
  }

  Future<void> _reload() async {
    final entries = await _repo.getLeetCodeEntries();
    final modules = (await _repo.getApnaModules())
        .where((m) => m.track.contains('DSA'))
        .toList();
    if (mounted) {
      setState(() {
        _entries = entries;
        _dsaModules = modules;
        _loading = false;
      });
    }
  }

  Future<void> _addEntry() async {
    final numCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final minCtrl = TextEditingController(text: '25');
    final noteCtrl = TextEditingController();
    var topic = kLeetCodeTopics.first;
    var language = 'Java';
    var solved = true;
    String? moduleId;

    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Log LeetCode problem'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: numCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Problem # (optional)')),
                const SizedBox(height: 8),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Problem name')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: topic,
                  decoration: const InputDecoration(labelText: 'Topic'),
                  items: [for (final t in kLeetCodeTopics) DropdownMenuItem(value: t, child: Text(t))],
                  onChanged: (v) { if (v != null) setModal(() => topic = v); },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: language,
                  decoration: const InputDecoration(labelText: 'Language (C++ or Java)'),
                  items: const [
                    DropdownMenuItem(value: 'C++', child: Text('C++')),
                    DropdownMenuItem(value: 'Java', child: Text('Java')),
                  ],
                  onChanged: (v) { if (v != null) setModal(() { language = v; moduleId = null; }); },
                ),
                const SizedBox(height: 8),
                TextField(controller: minCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Minutes taken')),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Solved without help'),
                  value: solved,
                  onChanged: (v) => setModal(() => solved = v),
                ),
                TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'One-line approach note')),
                if (_dsaModules.any((m) => m.track.contains(language))) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String?>(
                    initialValue: moduleId,
                    decoration: const InputDecoration(labelText: 'Link Apna DSA module'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('None')),
                      for (final m in _dsaModules.where((m) => m.track.contains(language)))
                        DropdownMenuItem(value: m.id, child: Text(m.title)),
                    ],
                    onChanged: (v) => setModal(() => moduleId = v),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );

    if (save == true && nameCtrl.text.trim().isNotEmpty) {
      await _repo.addLeetCodeEntry(
        problemNumber: int.tryParse(numCtrl.text.trim()),
        problemName: nameCtrl.text.trim(),
        topic: topic,
        language: language,
        minutesTaken: int.tryParse(minCtrl.text.trim()) ?? 20,
        solvedWithoutHelp: solved,
        approachNote: noteCtrl.text.trim(),
        apnaModuleId: moduleId,
      );
      await _reload();
    }
    numCtrl.dispose();
    nameCtrl.dispose();
    minCtrl.dispose();
    noteCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stats = LeetCodeStats.compute(_entries);

    return Scaffold(
      appBar: AppBar(
        title: const Text('LeetCode'),
        actions: [
          IconButton(onPressed: _addEntry, icon: const Icon(Icons.add_rounded)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: PlayfulCard(
                        color: AppPalette.softTint(AppPalette.lime, theme.brightness),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Streak', style: theme.textTheme.labelMedium),
                            Text('${stats.currentStreak}d', style: theme.textTheme.displaySmall),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PlayfulCard(
                        color: AppPalette.softTint(AppPalette.skyBlue, theme.brightness),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('This week', style: theme.textTheme.labelMedium),
                            Text('${stats.problemsThisWeek}', style: theme.textTheme.displaySmall),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PlayfulCard(
                  padding: const EdgeInsets.all(14),
                  child: Text('C++: ${stats.cppCount}  ·  Java: ${stats.javaCount}  ·  Topics: ${stats.topicCounts.length}'),
                ),
                const SizedBox(height: 14),
                PillActionButton(
                  label: 'Log a problem',
                  icon: Icons.add_rounded,
                  onPressed: _addEntry,
                ),
                const SizedBox(height: 16),
                if (_entries.isEmpty)
                  const PlayfulCard(child: Text('No LeetCode entries yet. Daily minimum: 1 problem.'))
                else
                  for (final e in _entries) ...[
                    PlayfulCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${e.problemNumber == null ? '' : '#${e.problemNumber} '}${e.problemName}',
                                  style: theme.textTheme.titleSmall,
                                ),
                                Text(
                                  '${e.language} · ${e.topic} · ${e.minutesTaken}m · ${e.solvedWithoutHelp ? 'No help' : 'With help'}',
                                  style: theme.textTheme.bodySmall,
                                ),
                                if (e.approachNote.isNotEmpty) Text(e.approachNote, style: theme.textTheme.bodySmall),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 18),
                            onPressed: () async {
                              await _repo.deleteLeetCodeEntry(e.id);
                              await _reload();
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
    );
  }
}
