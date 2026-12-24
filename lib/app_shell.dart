import 'package:material_ui/material_ui.dart';

import 'core/database/entries_repository.dart';
import 'features/capture/capture_screen.dart';
import 'features/capture/journal_screen.dart';

/// Five-tab bottom navigation shell matching `docs/spec.md` section 10:
/// Today, Capture, Journal, Analysis, and Workout.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.repository,
    required this.onLockNow,
  });

  final EntriesRepository repository;
  final VoidCallback onLockNow;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  // Default to Capture during M1 so saving a thought takes one step.
  int _selectedIndex = 1;

  static const List<String> _titles = [
    'Today',
    'Capture',
    'Journal',
    'Analysis',
    'Workout',
  ];

  @override
  Widget build(BuildContext context) {
    final body = switch (_selectedIndex) {
      0 => const _MilestonePlaceholder(
          icon: Icons.today_outlined,
          title: 'Today Dashboard',
          milestone: 'Planned for M2 (Tasks and Calendar)',
        ),
      1 => CaptureScreen(repository: widget.repository),
      2 => JournalScreen(repository: widget.repository),
      3 => const _MilestonePlaceholder(
          icon: Icons.bar_chart_rounded,
          title: 'Analysis',
          milestone: 'Planned for M5 (Analysis Tab)',
        ),
      4 => const _MilestonePlaceholder(
          icon: Icons.fitness_center_rounded,
          title: 'Workout',
          milestone: 'Planned for M6 (Workout System)',
        ),
      _ => const SizedBox.shrink(),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        actions: [
          IconButton(
            onPressed: widget.onLockNow,
            tooltip: 'Lock app',
            icon: const Icon(Icons.lock_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today_rounded),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.edit_note_outlined),
            selectedIcon: Icon(Icons.edit_note_rounded),
            label: 'Capture',
          ),
          NavigationDestination(
            icon: Icon(Icons.book_outlined),
            selectedIcon: Icon(Icons.book_rounded),
            label: 'Journal',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart_rounded),
            label: 'Analysis',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center_rounded),
            label: 'Workout',
          ),
        ],
      ),
    );
  }
}

class _MilestonePlaceholder extends StatelessWidget {
  const _MilestonePlaceholder({
    required this.icon,
    required this.title,
    required this.milestone,
  });

  final IconData icon;
  final String title;
  final String milestone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 42, color: scheme.primary),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  milestone,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
