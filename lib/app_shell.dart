import 'package:material_ui/material_ui.dart';

import 'core/database/app_database.dart';
import 'core/database/entries_repository.dart';
import 'core/database/workouts_repository.dart';
import 'core/theme/app_palette.dart';
import 'core/theme/theme_controller.dart';
import 'core/widgets/mood_character.dart';
import 'core/widgets/playful_widgets.dart';
import 'features/analysis/analysis_screen.dart';
import 'features/capture/journal_screen.dart';
import 'features/plan/plan_screen.dart';
import 'features/search/global_search_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/tasks/today_screen.dart';
import 'features/workout/workout_screen.dart';

/// Five-tab bottom navigation shell: Today, Journal, Plan, Analysis, Workout.
/// (Replaces the separate Capture tab by merging Capture into Journal.)
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.database,
    required this.repository,
    required this.workoutsRepository,
    required this.themeController,
    required this.onLockNow,
  });

  final AppDatabase database;
  final EntriesRepository repository;
  final WorkoutsRepository workoutsRepository;
  final ThemeController themeController;
  final VoidCallback onLockNow;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const List<String> _titles = [
    'Today',
    'Journal',
    'Plan',
    'Analysis',
    'Workout',
  ];

  void _selectTab(int index) {
    if (_selectedIndex == index) return;
    setState(() => _selectedIndex = index);
  }

  void _openSettings() {
    Navigator.of(context).push(
      PlayfulPageRoute<void>(
        builder: (_) => SettingsScreen(
          themeController: widget.themeController,
          database: widget.database,
        ),
      ),
    );
  }

  void _openSearch() {
    Navigator.of(context).push(
      PlayfulPageRoute<void>(
        builder: (_) => GlobalSearchScreen(
          database: widget.database,
          entriesRepository: widget.repository,
          workoutsRepository: widget.workoutsRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final body = switch (_selectedIndex) {
      0 => TodayScreen(
          key: const ValueKey('tab-today'),
          database: widget.database,
          entriesRepository: widget.repository,
          workoutsRepository: widget.workoutsRepository,
          onNavigateTab: _selectTab,
        ),
      1 => JournalScreen(
          key: const ValueKey('tab-journal'),
          repository: widget.repository,
          database: widget.database,
          workoutsRepository: widget.workoutsRepository,
        ),
      2 => PlanScreen(
          key: const ValueKey('tab-plan'),
          database: widget.database,
        ),
      3 => AnalysisScreen(
          key: const ValueKey('tab-analysis'),
          entriesRepository: widget.repository,
          workoutsRepository: widget.workoutsRepository,
        ),
      4 => WorkoutScreen(
          key: const ValueKey('tab-workout'),
          database: widget.database,
          repository: widget.workoutsRepository,
        ),
      _ => const SizedBox.shrink(),
    };

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Text(_titles[_selectedIndex]),
            const SizedBox(width: 8),
            SparkleDoodle(
              size: 16,
              color: palette.inkMuted.withValues(alpha: 0.7),
            ),
          ],
        ),
        actions: [
          _HeaderIconButton(
            tooltip: 'Search records',
            icon: Icons.search_rounded,
            onPressed: _openSearch,
          ),
          const SizedBox(width: 6),
          _HeaderIconButton(
            tooltip: 'Settings & appearance',
            icon: Icons.tune_rounded,
            onPressed: _openSettings,
          ),
          const SizedBox(width: 6),
          _HeaderIconButton(
            tooltip: 'Lock app',
            icon: Icons.lock_outline_rounded,
            onPressed: widget.onLockNow,
          ),
          const SizedBox(width: 14),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.02),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: body,
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: _FloatingPillNavBar(
          selectedIndex: _selectedIndex,
          onSelected: _selectTab,
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: palette.card,
        shape: CircleBorder(
          side: BorderSide(color: palette.border, width: 1.2),
        ),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, size: 20, color: palette.ink),
          ),
        ),
      ),
    );
  }
}

class _FloatingPillNavBar extends StatelessWidget {
  const _FloatingPillNavBar({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _items = [
    (icon: Icons.today_outlined, active: Icons.today_rounded, label: 'Today'),
    (icon: Icons.book_outlined, active: Icons.book_rounded, label: 'Journal'),
    (
      icon: Icons.event_note_outlined,
      active: Icons.event_note_rounded,
      label: 'Plan',
    ),
    (
      icon: Icons.bar_chart_outlined,
      active: Icons.bar_chart_rounded,
      label: 'Analysis',
    ),
    (
      icon: Icons.fitness_center_outlined,
      active: Icons.fitness_center_rounded,
      label: 'Workout',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: ShapeDecoration(
        color: palette.navBar,
        shape: const StadiumBorder(),
        shadows: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          for (var i = 0; i < _items.length; i++)
            Expanded(
              child: _NavBarItem(
                icon: i == selectedIndex ? _items[i].active : _items[i].icon,
                label: _items[i].label,
                selected: i == selectedIndex,
                inactiveColor: palette.navBarInactive,
                onTap: () => onSelected(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.inactiveColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          decoration: ShapeDecoration(
            color: selected ? AppPalette.lime : Colors.transparent,
            shape: const StadiumBorder(),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 21,
                color: selected ? AppPalette.charcoal : inactiveColor,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? AppPalette.charcoal : inactiveColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
