import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/planner_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';

/// Unified screen for Career (internships/fellowships/hackathons/ideas),
/// Creative (YouTube, Instagram, drawing, hardware), and Projects.
class CareerCreativeProjectsScreen extends StatefulWidget {
  const CareerCreativeProjectsScreen({
    super.key,
    required this.database,
    this.initialSection = 'career',
  });

  final AppDatabase database;
  final String initialSection;

  @override
  State<CareerCreativeProjectsScreen> createState() =>
      _CareerCreativeProjectsScreenState();
}

class _CareerCreativeProjectsScreenState
    extends State<CareerCreativeProjectsScreen> {
  late final PlannerRepository _repo;
  late String _section;
  List<Map<String, Object?>> _career = const [];
  List<Map<String, Object?>> _ideas = const [];
  List<Map<String, Object?>> _projects = const [];
  List<Map<String, Object?>> _creative = const [];

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
    _repo = PlannerRepository(widget.database);
    _reload();
  }

  Future<void> _reload() async {
    final c = await _repo.getCareerItems();
    final i = await _repo.getIdeas();
    final p = await _repo.getProjects();
    final cr = await _repo.getCreativeLogs();
    if (mounted) {
      setState(() {
        _career = c;
        _ideas = i;
        _projects = p;
        _creative = cr;
      });
    }
  }

  Future<void> _addCareer() async {
    final titleCtrl = TextEditingController();
    final orgCtrl = TextEditingController();
    var kind = 'internship';
    var r1 = false, r2 = false, r3 = false, r4 = false;

    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Add opportunity'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: kind,
                  items: const [
                    DropdownMenuItem(value: 'internship', child: Text('Internship')),
                    DropdownMenuItem(value: 'fellowship', child: Text('Fellowship')),
                    DropdownMenuItem(value: 'hackathon', child: Text('Hackathon (4-rule filter)')),
                  ],
                  onChanged: (v) { if (v != null) setModal(() => kind = v); },
                ),
                const SizedBox(height: 8),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title')),
                const SizedBox(height: 8),
                TextField(controller: orgCtrl, decoration: const InputDecoration(labelText: 'Organiser')),
                if (kind == 'hackathon') ...[
                  CheckboxListTile(dense: true, title: const Text('IIT/NIT/Govt/recognised company'), value: r1, onChanged: (v) => setModal(() => r1 = v ?? false)),
                  CheckboxListTile(dense: true, title: const Text('Longer than one night + pitch'), value: r2, onChanged: (v) => setModal(() => r2 = v ?? false)),
                  CheckboxListTile(dense: true, title: const Text('Prior winners published'), value: r3, onChanged: (v) => setModal(() => r3 = v ?? false)),
                  CheckboxListTile(dense: true, title: const Text('Can continue after event'), value: r4, onChanged: (v) => setModal(() => r4 = v ?? false)),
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
    if (save == true && titleCtrl.text.trim().isNotEmpty) {
      await _repo.addCareerItem(
        kind: kind,
        organiser: orgCtrl.text,
        title: titleCtrl.text,
        hackathonOfficial: r1,
        hackathonMultiNight: r2,
        hackathonOutcomes: r3,
        hackathonContinuable: r4,
      );
      await _reload();
    }
    titleCtrl.dispose();
    orgCtrl.dispose();
  }

  Future<void> _addIdea() async {
    final problemCtrl = TextEditingController();
    final audienceCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Capture idea'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: problemCtrl, decoration: const InputDecoration(labelText: 'Problem')),
            const SizedBox(height: 8),
            TextField(controller: audienceCtrl, decoration: const InputDecoration(labelText: 'Who is it for?')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && problemCtrl.text.trim().isNotEmpty) {
      await _repo.addIdea(problem: problemCtrl.text, audience: audienceCtrl.text, track: 'Career', scoreReal: 3, scoreBuildable: 3, scoreReach: 3);
      await _reload();
    }
    problemCtrl.dispose();
    audienceCtrl.dispose();
  }

  Future<void> _addProject() async {
    final nameCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add project'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Project name')),
            const SizedBox(height: 8),
            TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Notes / parts')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await _repo.addProject(name: nameCtrl.text, track: 'Projects', notes: noteCtrl.text);
      await _reload();
    }
    nameCtrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _addCreative() async {
    final topicCtrl = TextEditingController();
    var platform = 'YouTube';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Log creative item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: platform,
                items: const [
                  DropdownMenuItem(value: 'YouTube', child: Text('YouTube')),
                  DropdownMenuItem(value: 'Instagram', child: Text('Instagram')),
                  DropdownMenuItem(value: 'Drawing', child: Text('Drawing')),
                  DropdownMenuItem(value: 'Hardware', child: Text('Hardware')),
                ],
                onChanged: (v) { if (v != null) setModal(() => platform = v); },
              ),
              const SizedBox(height: 8),
              TextField(controller: topicCtrl, decoration: const InputDecoration(labelText: 'Topic / piece')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok == true && topicCtrl.text.trim().isNotEmpty) {
      await _repo.addCreativeLog(platform: platform, topic: topicCtrl.text);
      await _reload();
    }
    topicCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (_section) {
      'projects' => 'Projects',
      'creative' => 'Creative',
      _ => 'Career & Ideas',
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(label: const Text('Career'), selected: _section == 'career', onSelected: (_) => setState(() => _section = 'career')),
              ChoiceChip(label: const Text('Creative'), selected: _section == 'creative', onSelected: (_) => setState(() => _section = 'creative')),
              ChoiceChip(label: const Text('Projects'), selected: _section == 'projects', onSelected: (_) => setState(() => _section = 'projects')),
            ],
          ),
          const SizedBox(height: 14),
          if (_section == 'career') ...[
            PillActionButton(label: 'Add opportunity', icon: Icons.add_rounded, onPressed: _addCareer),
            const SizedBox(height: 10),
            for (final c in _career) ...[
              PlayfulCard(
                color: c['status'] == 'ideas_only'
                    ? AppPalette.softTint(AppPalette.yellow, Theme.of(context).brightness)
                    : null,
                child: Text('${c['title']} · ${c['organiser']} (${c['kind']}, ${c['status']})'),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 12),
            TextButton.icon(onPressed: _addIdea, icon: const Icon(Icons.lightbulb_outline), label: const Text('Add idea')),
            for (final i in _ideas) ...[
              PlayfulCard(child: Text('${i['problem']} — ${i['audience']}')),
              const SizedBox(height: 8),
            ],
          ] else if (_section == 'creative') ...[
            PillActionButton(label: 'Log creative item', icon: Icons.add_rounded, onPressed: _addCreative),
            const SizedBox(height: 12),
            for (final cr in _creative) ...[
              PlayfulCard(child: Text('${cr['platform']}: ${cr['topic']}')),
              const SizedBox(height: 8),
            ],
          ] else ...[
            PillActionButton(label: 'Add project', icon: Icons.add_rounded, onPressed: _addProject),
            const SizedBox(height: 12),
            for (final p in _projects) ...[
              PlayfulCard(child: Text('${p['name']} (${p['status']}) — ${p['parts_or_notes']}')),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}
