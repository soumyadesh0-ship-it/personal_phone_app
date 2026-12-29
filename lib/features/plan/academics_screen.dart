import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/planner_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';

/// Academics hub: PCCOE B.E., IITM BS, and Apna Sigma as 3 separate tracks
/// (Web Dev, DSA C++, DSA Java), plus clash check and weekday 6–7:30 pm suggestion.
class AcademicsScreen extends StatefulWidget {
  const AcademicsScreen({super.key, required this.database});

  final AppDatabase database;

  @override
  State<AcademicsScreen> createState() => _AcademicsScreenState();
}

class _AcademicsScreenState extends State<AcademicsScreen> {
  late final PlannerRepository _repo;
  List<PlannerTask> _tasks = const [];
  List<ApnaModule> _modules = const [];
  List<ClashConflict> _conflicts = const [];
  String? _suggestedTrack;
  bool _loading = true;

  static const _apnaTracks = ['Apna Web Dev', 'Apna DSA (C++)', 'Apna DSA (Java)'];
  static final _dateFmt = DateFormat('d MMM yyyy');

  @override
  void initState() {
    super.initState();
    _repo = PlannerRepository(widget.database);
    _reload();
  }

  Future<void> _reload() async {
    final tasks = await _repo.getTasks();
    final modules = await _repo.getApnaModules();
    final conflicts = ClashChecker.checkTaskDeadlines(tasks);
    final suggested = await _repo.suggestEveningAcademicTrack();
    if (mounted) {
      setState(() {
        _tasks = tasks;
        _modules = modules;
        _conflicts = conflicts;
        _suggestedTrack = suggested;
        _loading = false;
      });
    }
  }

  Future<void> _addTaskDialog() async {
    final titleCtrl = TextEditingController();
    var track = kAcademicTracks.first;
    var isExam = false;
    DateTime? dueDate = DateTime.now().add(const Duration(days: 3));

    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Add academic deadline'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: track,
                  decoration: const InputDecoration(labelText: 'Track'),
                  items: [
                    for (final t in kAcademicTracks)
                      DropdownMenuItem(value: t, child: Text(t)),
                  ],
                  onChanged: (v) {
                    if (v != null) setModal(() => track = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Exam (surfaces 3 days prior)'),
                  value: isExam,
                  onChanged: (v) => setModal(() => isExam = v),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: dueDate ?? DateTime.now(),
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2032),
                    );
                    if (picked != null) setModal(() => dueDate = picked);
                  },
                  icon: const Icon(Icons.event_rounded),
                  label: Text(
                    dueDate == null ? 'Pick due date' : _dateFmt.format(dueDate!),
                  ),
                ),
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
    if (save == true && titleCtrl.text.trim().isNotEmpty) {
      await _repo.addTask(
        title: titleCtrl.text.trim(),
        track: track,
        dueDate: dueDate,
        isExam: isExam,
      );
      await _reload();
    }
    titleCtrl.dispose();
  }

  Future<void> _addModuleDialog(String track) async {
    final titleCtrl = TextEditingController();
    final linkCtrl = TextEditingController();
    var mini = false;
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: Text('Add module · $track'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Module title')),
              const SizedBox(height: 8),
              TextField(controller: linkCtrl, decoration: const InputDecoration(labelText: 'Project link (optional)')),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Mini-project'),
                value: mini,
                onChanged: (v) => setModal(() => mini = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
          ],
        ),
      ),
    );
    if (save == true && titleCtrl.text.trim().isNotEmpty) {
      await _repo.addApnaModule(
        track: track,
        title: titleCtrl.text.trim(),
        isMiniProject: mini,
        projectLink: linkCtrl.text.trim(),
      );
      await _reload();
    }
    titleCtrl.dispose();
    linkCtrl.dispose();
  }

  String _projectedFinish(List<ApnaModule> items) {
    final done = items.where((m) => m.status == 'done').length;
    final left = items.length - done;
    if (items.isEmpty) return 'Add modules to estimate';
    if (left == 0) return 'Complete!';
    final ratePerWeek = done > 0 ? done.clamp(1, 5) : 1;
    final weeksLeft = (left / ratePerWeek).ceil();
    final finish = DateTime.now().add(Duration(days: weeksLeft * 7));
    return 'Est. finish ${_dateFmt.format(finish)} ($weeksLeft wk at $ratePerWeek/wk)';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalDone = _modules.where((m) => m.status == 'done').length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Academics'),
        actions: [
          IconButton(
            tooltip: 'Add deadline',
            onPressed: _addTaskDialog,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                PlayfulCard(
                  color: AppPalette.softTint(AppPalette.skyBlue, theme.brightness),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Weekday schedule note', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 4),
                      const Text('PCCOE classes: 9:00 am – 5:00 pm (fixed).'),
                      Text(
                        _suggestedTrack == null
                            ? '6:00 – 7:30 pm Academics block: add deadlines for a suggestion.'
                            : '6:00 – 7:30 pm suggested track: $_suggestedTrack (nearest deadline)',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (_conflicts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  PlayfulCard(
                    color: AppPalette.softTint(AppPalette.coral, theme.brightness),
                    borderColor: AppPalette.coral,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Clash check (${_conflicts.length})', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 4),
                        for (final c in _conflicts)
                          Text('• ${c.label}: ${c.reason}', style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: Text('Deadlines & Tasks', style: theme.textTheme.titleMedium)),
                    TextButton.icon(onPressed: _addTaskDialog, icon: const Icon(Icons.add, size: 18), label: const Text('Add')),
                  ],
                ),
                if (_tasks.isEmpty)
                  const PlayfulCard(child: Text('No deadlines yet.'))
                else
                  for (final t in _tasks) ...[
                    PlayfulCard(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          Checkbox(
                            value: t.status == 'done',
                            onChanged: (v) async {
                              await _repo.updateTaskStatus(t.id, v == true ? 'done' : 'planned');
                              await _reload();
                            },
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.title, style: theme.textTheme.titleSmall),
                                Text(
                                  '${t.track}${t.dueDate == null ? '' : ' · due ${_dateFmt.format(t.dueDate!.toLocal())}'}${t.isExam ? ' · Exam' : ''}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, size: 18),
                            onPressed: () async {
                              await _repo.deleteTask(t.id);
                              await _reload();
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                const SizedBox(height: 16),
                Text(
                  'Apna Sigma ($totalDone/${_modules.length} done overall)',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                for (final track in _apnaTracks) ...[
                  Builder(builder: (_) {
                    final items = _modules.where((m) => m.track == track).toList();
                    final done = items.where((m) => m.status == 'done').length;
                    return PlayfulCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text('$track ($done/${items.length})', style: theme.textTheme.titleSmall)),
                              TextButton(onPressed: () => _addModuleDialog(track), child: const Text('+ Module')),
                            ],
                          ),
                          Text(_projectedFinish(items), style: theme.textTheme.bodySmall),
                          for (final m in items)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(m.title),
                              subtitle: Text(
                                '${m.status.replaceAll('_', ' ')}${m.isMiniProject ? ' · Mini-project' : ''}${m.projectLink.isNotEmpty ? ' · ${m.projectLink}' : ''}',
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (s) async {
                                  await _repo.updateApnaModuleStatus(m.id, s);
                                  await _reload();
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'not_started', child: Text('Not started')),
                                  PopupMenuItem(value: 'in_progress', child: Text('In progress')),
                                  PopupMenuItem(value: 'done', child: Text('Done')),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }
}
