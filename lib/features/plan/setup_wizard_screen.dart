import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/planner_repository.dart';
import '../../core/widgets/playful_widgets.dart';

/// Semester Setup Wizard: editable on first run and anytime via Plan / Settings.
class SetupWizardScreen extends StatefulWidget {
  const SetupWizardScreen({super.key, required this.database});

  final AppDatabase database;

  @override
  State<SetupWizardScreen> createState() => _SetupWizardScreenState();
}

class _SetupWizardScreenState extends State<SetupWizardScreen> {
  late final PlannerRepository _repo;
  final _cgpaMin = TextEditingController(text: '8.5');
  final _cgpaStretch = TextEditingController(text: '9.0');
  final _acadHours = TextEditingController(text: '7.5');
  final _apnaHours = TextEditingController(text: '3.75');
  final _lcHours = TextEditingController(text: '2.5');
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _repo = PlannerRepository(widget.database);
    _load();
  }

  Future<void> _load() async {
    _cgpaMin.text = await _repo.getSetting('cgpa_min') ?? '8.5';
    _cgpaStretch.text = await _repo.getSetting('cgpa_stretch') ?? '9.0';
    _acadHours.text = await _repo.getSetting('budget_academics') ?? '7.5';
    _apnaHours.text = await _repo.getSetting('budget_apna') ?? '3.75';
    _lcHours.text = await _repo.getSetting('budget_leetcode') ?? '2.5';
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _cgpaMin.dispose();
    _cgpaStretch.dispose();
    _acadHours.dispose();
    _apnaHours.dispose();
    _lcHours.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await _repo.setSetting('cgpa_min', _cgpaMin.text.trim());
    await _repo.setSetting('cgpa_stretch', _cgpaStretch.text.trim());
    await _repo.setSetting('budget_academics', _acadHours.text.trim());
    await _repo.setSetting('budget_apna', _apnaHours.text.trim());
    await _repo.setSetting('budget_leetcode', _lcHours.text.trim());
    await _repo.setSetting('setup_completed', 'true');
    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Semester setup saved.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Semester Setup')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const PlayfulCard(
            child: Text(
              'Configure your target CGPA and weekly study hours per track. Every field can be edited later in Settings or Plan.',
            ),
          ),
          const SizedBox(height: 16),
          TextField(controller: _cgpaMin, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Minimum target CGPA')),
          const SizedBox(height: 10),
          TextField(controller: _cgpaStretch, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stretch target CGPA')),
          const SizedBox(height: 10),
          TextField(controller: _acadHours, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Weekly academics hours (PCCOE + IITM)')),
          const SizedBox(height: 10),
          TextField(controller: _apnaHours, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Weekly Apna Sigma hours')),
          const SizedBox(height: 10),
          TextField(controller: _lcHours, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Weekly LeetCode hours')),
          const SizedBox(height: 22),
          PillActionButton(
            label: 'Save setup',
            icon: Icons.check_rounded,
            isLoading: _saving,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }
}
