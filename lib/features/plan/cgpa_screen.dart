import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/planner_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';

/// Credit-weighted CGPA planner with editable minimum (8.5) and stretch (9.0) targets.
class CgpaScreen extends StatefulWidget {
  const CgpaScreen({super.key, required this.database});

  final AppDatabase database;

  @override
  State<CgpaScreen> createState() => _CgpaScreenState();
}

class _CgpaScreenState extends State<CgpaScreen> {
  late final PlannerRepository _repo;
  List<CgpaSemester> _semesters = const [];
  double _targetMin = 8.5;
  double _targetStretch = 9.0;
  double _remainingCredits = 40;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _repo = PlannerRepository(widget.database);
    _reload();
  }

  Future<void> _reload() async {
    final sems = await _repo.getSemesters();
    final min = double.tryParse(await _repo.getSetting('cgpa_min') ?? '') ?? 8.5;
    final str = double.tryParse(await _repo.getSetting('cgpa_stretch') ?? '') ?? 9.0;
    final rem = double.tryParse(await _repo.getSetting('cgpa_remaining_credits') ?? '') ?? 40;
    if (mounted) {
      setState(() {
        _semesters = sems;
        _targetMin = min;
        _targetStretch = str;
        _remainingCredits = rem;
        _loading = false;
      });
    }
  }

  Future<void> _addSemester() async {
    final labelCtrl = TextEditingController(text: 'Sem ${_semesters.length + 1}');
    final credCtrl = TextEditingController(text: '20');
    final sgpaCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add semester'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: labelCtrl, decoration: const InputDecoration(labelText: 'Label')),
            const SizedBox(height: 8),
            TextField(controller: credCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Credits')),
            const SizedBox(height: 8),
            TextField(controller: sgpaCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'SGPA')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      final creds = double.tryParse(credCtrl.text.trim()) ?? 0;
      final sgpa = double.tryParse(sgpaCtrl.text.trim()) ?? 0;
      if (creds > 0 && sgpa > 0) {
        await _repo.addSemester(label: labelCtrl.text, credits: creds, sgpa: sgpa);
        await _reload();
      }
    }
    labelCtrl.dispose();
    credCtrl.dispose();
    sgpaCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final minRes = CgpaCalculator.compute(completed: _semesters, remainingCredits: _remainingCredits, targetCgpa: _targetMin);
    final strRes = CgpaCalculator.compute(completed: _semesters, remainingCredits: _remainingCredits, targetCgpa: _targetStretch);

    return Scaffold(
      appBar: AppBar(
        title: const Text('CGPA Planner'),
        actions: [IconButton(onPressed: _addSemester, icon: const Icon(Icons.add_rounded))],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                PlayfulCard(
                  color: AppPalette.softTint(AppPalette.skyBlue, theme.brightness),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Current credit-weighted CGPA', style: theme.textTheme.labelMedium),
                      Text(minRes.currentCgpa.toStringAsFixed(2), style: theme.textTheme.displaySmall),
                      const SizedBox(height: 8),
                      Text(
                        'For $_targetMin target: need ${minRes.neededAvgSgpa?.toStringAsFixed(2) ?? '-'} avg SGPA',
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        'For $_targetStretch stretch: need ${strRes.neededAvgSgpa?.toStringAsFixed(2) ?? '-'} avg SGPA',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                PillActionButton(label: 'Add semester', icon: Icons.add_rounded, onPressed: _addSemester),
                const SizedBox(height: 16),
                for (final s in _semesters) ...[
                  PlayfulCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(child: Text('${s.label} · ${s.credits} credits', style: theme.textTheme.titleSmall)),
                        Text('SGPA ${s.sgpa.toStringAsFixed(2)}'),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded, size: 18),
                          onPressed: () async {
                            await _repo.deleteSemester(s.id);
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
