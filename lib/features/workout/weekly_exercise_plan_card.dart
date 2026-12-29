import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/planner_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';
import 'exercise_plan_service.dart';

/// Displays today's session from `assets/exercise_week.json` with:
/// - one-time generic-plan disclaimer & §20.7 safety rules
/// - pain toggle switching handstand/splits to mobility-only
/// - block logging (done / partial / skipped)
/// - monthly fitness test logger (§20.2)
class WeeklyExercisePlanCard extends StatefulWidget {
  const WeeklyExercisePlanCard({super.key, required this.database});

  final AppDatabase database;

  @override
  State<WeeklyExercisePlanCard> createState() => _WeeklyExercisePlanCardState();
}

class _WeeklyExercisePlanCardState extends State<WeeklyExercisePlanCard> {
  late final PlannerRepository _repo;
  ExerciseWeekPlan? _plan;
  Map<String, String> _statuses = const {};
  bool _painMode = false;
  bool _disclaimerAccepted = false;
  List<Map<String, Object?>> _monthlyTests = const [];
  late final String _todayKey;

  @override
  void initState() {
    super.initState();
    _repo = PlannerRepository(widget.database);
    _todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    _load();
  }

  Future<void> _load() async {
    final plan = await ExercisePlanService.load();
    final statuses = await _repo.getExerciseBlockStatuses(_todayKey);
    final accepted = (await _repo.getSetting('exercise_disclaimer_ack')) == 'true';
    final tests = await _repo.getMonthlyTests();
    if (mounted) {
      setState(() {
        _plan = plan;
        _statuses = statuses;
        _disclaimerAccepted = accepted;
        _monthlyTests = tests;
      });
    }
  }

  Future<void> _setStatus(String blockKind, String status) async {
    await _repo.setExerciseBlockStatus(
      sessionDateKey: _todayKey,
      blockKind: blockKind,
      status: status,
      painMode: _painMode,
    );
    setState(() {
      _statuses = {..._statuses, blockKind: status};
    });
  }

  Future<void> _openMonthlyTestDialog() async {
    final pushCtrl = TextEditingController();
    final leftCtrl = TextEditingController();
    final rightCtrl = TextEditingController();
    final wallCtrl = TextEditingController();
    final freeCtrl = TextEditingController();
    final pikeCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Monthly fitness test (§20.2)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Run only on the first Sunday when not sore. Rest 3 min between tests.'),
              const SizedBox(height: 8),
              TextField(controller: pushCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Push-ups (max good form)')),
              const SizedBox(height: 6),
              TextField(controller: leftCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Front split left gap (cm)')),
              const SizedBox(height: 6),
              TextField(controller: rightCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Front split right gap (cm)')),
              const SizedBox(height: 6),
              TextField(controller: wallCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Wall handstand hold (sec)')),
              const SizedBox(height: 6),
              TextField(controller: freeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Freestanding hold (sec)')),
              const SizedBox(height: 6),
              TextField(controller: pikeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Pike push-ups (max reps)')),
              const SizedBox(height: 6),
              TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Notes')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      await _repo.addMonthlyTest(
        pushups: int.tryParse(pushCtrl.text.trim()) ?? 0,
        splitLeftCm: double.tryParse(leftCtrl.text.trim()) ?? 0,
        splitRightCm: double.tryParse(rightCtrl.text.trim()) ?? 0,
        handstandWallSec: int.tryParse(wallCtrl.text.trim()) ?? 0,
        handstandFreeSec: int.tryParse(freeCtrl.text.trim()) ?? 0,
        pikePushups: int.tryParse(pikeCtrl.text.trim()) ?? 0,
        notes: noteCtrl.text.trim(),
      );
      await _load();
    }
    for (final c in [pushCtrl, leftCtrl, rightCtrl, wallCtrl, freeCtrl, pikeCtrl, noteCtrl]) {
      c.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    if (plan == null) return const LinearProgressIndicator();

    final theme = Theme.of(context);
    final todayPlan = plan.forDate(DateTime.now());
    final doneCount = todayPlan.blocks
        .where((b) => _statuses[b.kind] == 'done')
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!_disclaimerAccepted) ...[
          PlayfulCard(
            color: AppPalette.softTint(AppPalette.yellow, theme.brightness),
            borderColor: AppPalette.yellow,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Safety note (shown once)', style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(plan.disclaimer, style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () async {
                      await _repo.setSetting('exercise_disclaimer_ack', 'true');
                      setState(() => _disclaimerAccepted = true);
                    },
                    child: const Text('I understand'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        PlayfulCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${todayPlan.day} · ${todayPlan.title}',
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          todayPlan.isRestDay
                              ? 'Rest day · Weekly plan: ${plan.weeklyTotalMinutes} min'
                              : '${todayPlan.totalMinutes} min · $doneCount/${todayPlan.blocks.length} blocks done · Weekly: ${plan.weeklyTotalMinutes} min',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (!todayPlan.isRestDay)
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Pain reported today'),
                  subtitle: const Text(
                    'Switches handstand & split blocks to gentle mobility only.',
                  ),
                  value: _painMode,
                  onChanged: (v) => setState(() => _painMode = v),
                ),
              const SizedBox(height: 6),
              for (final block in todayPlan.blocks) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.of(context).cardSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${block.effectiveTitle(painMode: _painMode)}${block.minutes > 0 ? ' · ${block.minutes} min' : ''}',
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (s) => _setStatus(block.kind, s),
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'done', child: Text('Done')),
                              PopupMenuItem(value: 'partial', child: Text('Partial')),
                              PopupMenuItem(value: 'skipped', child: Text('Skipped')),
                            ],
                            child: Chip(
                              label: Text(
                                (_statuses[block.kind] ?? 'log').toUpperCase(),
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (block.assumptionNote != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            'Note: ${block.assumptionNote}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppPalette.coral,
                            ),
                          ),
                        ),
                      for (final item in block.effectiveItems(painMode: _painMode))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(item.name, style: theme.textTheme.bodySmall),
                              ),
                              Text(
                                item.prescription,
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _openMonthlyTestDialog,
                      icon: const Icon(Icons.assignment_outlined, size: 18),
                      label: Text('Monthly tests (${_monthlyTests.length})'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
