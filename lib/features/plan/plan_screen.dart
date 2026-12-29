import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/planner_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';
import '../workout/exercise_plan_service.dart';
import 'academics_screen.dart';
import 'calendar_screen.dart';
import 'capacity_engine.dart';
import 'career_creative_projects_screen.dart';
import 'cgpa_screen.dart';
import 'leetcode_screen.dart';
import 'setup_wizard_screen.dart';

/// Plan tab hub holding Academics, LeetCode, Projects, Career, Creative,
/// Calendar, CGPA, Setup Wizard, and the Capacity Engine summary.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key, required this.database});

  final AppDatabase database;

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  late final PlannerRepository _repo;
  late Future<CapacityReport?> _capacityFuture;
  CapacityMode? _confirmedMode;

  @override
  void initState() {
    super.initState();
    _repo = PlannerRepository(widget.database);
    _capacityFuture = _loadCapacity();
  }

  Future<CapacityReport?> _loadCapacity() async {
    final plan = await ExercisePlanService.load();
    final tasks = await _repo.getTasks();
    final now = DateTime.now();
    final next7 = now.add(const Duration(days: 7));
    final deadlines = tasks.where((t) {
      if (t.status == 'done' || t.dueDate == null) return false;
      final d = t.dueDate!.toLocal();
      return !d.isBefore(DateTime(now.year, now.month, now.day)) &&
          !d.isAfter(next7);
    }).length;

    final acad = double.tryParse(await _repo.getSetting('budget_academics') ?? '') ?? 7.5;
    final apna = double.tryParse(await _repo.getSetting('budget_apna') ?? '') ?? 3.75;
    final lc = double.tryParse(await _repo.getSetting('budget_leetcode') ?? '') ?? 2.5;
    final content = double.tryParse(await _repo.getSetting('budget_content') ?? '') ?? 2.0;
    final gh = double.tryParse(await _repo.getSetting('budget_github') ?? '') ?? 1.5;
    final intern = double.tryParse(await _repo.getSetting('budget_internships') ?? '') ?? 1.0;
    final proj = double.tryParse(await _repo.getSetting('budget_projects') ?? '') ?? 3.0;
    final draw = double.tryParse(await _repo.getSetting('budget_drawing') ?? '') ?? 1.75;
    final savedMode = await _repo.getSetting('confirmed_mode');
    if (savedMode != null) {
      _confirmedMode = CapacityMode.values
          .where((m) => m.name == savedMode)
          .firstOrNull;
    }

    return CapacityEngine.compute(
      exercisePlan: plan,
      academicHours: acad,
      leetCodeHours: lc,
      apnaHours: apna,
      contentHours: content,
      githubLinkedInHours: gh,
      internshipHours: intern,
      projectHours: proj,
      drawingHours: draw,
      availableHours: 26.5,
      upcomingDeadlinesNext7Days: deadlines,
    );
  }

  void _refresh() => setState(() => _capacityFuture = _loadCapacity());

  Future<void> _push(Widget screen) async {
    await Navigator.of(context).push(PlayfulPageRoute<void>(builder: (_) => screen));
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        FutureBuilder<CapacityReport?>(
          future: _capacityFuture,
          builder: (context, snap) {
            final report = snap.data;
            if (report == null) return const SizedBox.shrink();
            final statusColor = switch (report.status) {
              CapacityStatus.green => AppPalette.lime,
              CapacityStatus.amber => AppPalette.yellow,
              CapacityStatus.red => AppPalette.coral,
            };
            final statusLabel = report.status.name.toUpperCase();
            final activeMode = _confirmedMode ?? report.suggestedMode;

            return PlayfulCard(
              color: AppPalette.softTint(statusColor, theme.brightness),
              borderColor: statusColor,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('Capacity engine', style: theme.textTheme.titleSmall),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: ShapeDecoration(color: statusColor, shape: const StadiumBorder()),
                        child: Text(
                          statusLabel,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppPalette.charcoal),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${report.totalBudgetHours.toStringAsFixed(1)}h budget vs ${report.availableHours.toStringAsFixed(1)}h available · Workout: ${report.workoutBudgetHours.toStringAsFixed(1)}h (from plan JSON)',
                    style: theme.textTheme.bodySmall?.copyWith(color: palette.inkMuted),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final mode in CapacityMode.values)
                        ChoiceChip(
                          label: Text(
                            mode == report.suggestedMode
                                ? '${mode.name[0].toUpperCase()}${mode.name.substring(1)} (suggested)'
                                : '${mode.name[0].toUpperCase()}${mode.name.substring(1)}',
                          ),
                          selected: activeMode == mode,
                          onSelected: (_) async {
                            await _repo.setSetting('confirmed_mode', mode.name);
                            setState(() => _confirmedMode = mode);
                          },
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        _PlanTile(
          icon: Icons.school_outlined,
          title: 'Academics',
          subtitle: 'PCCOE, IITM BS, Apna Sigma (Web, DSA C++, DSA Java), deadlines & clash check',
          accent: AppPalette.skyBlue,
          onTap: () => _push(AcademicsScreen(database: widget.database)),
        ),
        const SizedBox(height: 10),
        _PlanTile(
          icon: Icons.code_rounded,
          title: 'LeetCode',
          subtitle: 'Log problems (C++ or Java), streak, weekly count, topics',
          accent: AppPalette.lime,
          onTap: () => _push(LeetCodeScreen(database: widget.database)),
        ),
        const SizedBox(height: 10),
        _PlanTile(
          icon: Icons.rocket_launch_outlined,
          title: 'Projects',
          subtitle: 'Open Terminal prototype, personal app, hardware',
          accent: AppPalette.lavender,
          onTap: () => _push(CareerCreativeProjectsScreen(database: widget.database, initialSection: 'projects')),
        ),
        const SizedBox(height: 10),
        _PlanTile(
          icon: Icons.work_outline_rounded,
          title: 'Career',
          subtitle: 'Internships, fellowships, 4-rule hackathon filter & ideas',
          accent: AppPalette.coral,
          onTap: () => _push(CareerCreativeProjectsScreen(database: widget.database, initialSection: 'career')),
        ),
        const SizedBox(height: 10),
        _PlanTile(
          icon: Icons.palette_outlined,
          title: 'Creative',
          subtitle: 'YouTube, Instagram, drawing & hardware logs',
          accent: AppPalette.pink,
          onTap: () => _push(CareerCreativeProjectsScreen(database: widget.database, initialSection: 'creative')),
        ),
        const SizedBox(height: 10),
        _PlanTile(
          icon: Icons.calendar_month_outlined,
          title: 'Calendar',
          subtitle: 'Android CalendarContract busy time & confirm "[Block]" writes',
          accent: AppPalette.yellow,
          onTap: () => _push(CalendarScreen(database: widget.database)),
        ),
        const SizedBox(height: 10),
        _PlanTile(
          icon: Icons.calculate_outlined,
          title: 'CGPA Planner',
          subtitle: 'Credit-weighted CGPA & needed SGPA for remaining semesters',
          accent: AppPalette.skyBlue,
          onTap: () => _push(CgpaScreen(database: widget.database)),
        ),
        const SizedBox(height: 10),
        _PlanTile(
          icon: Icons.auto_fix_high_outlined,
          title: 'Semester Setup Wizard',
          subtitle: 'Subjects, credits, exam dates, Apna tracks & weekly hours',
          accent: AppPalette.lime,
          onTap: () => _push(SetupWizardScreen(database: widget.database)),
        ),
      ],
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PlayfulCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: AppPalette.charcoal, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
