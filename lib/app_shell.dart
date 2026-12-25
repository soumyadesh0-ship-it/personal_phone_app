import 'package:material_ui/material_ui.dart';

import 'core/database/entries_repository.dart';
import 'core/theme/app_palette.dart';
import 'core/theme/theme_controller.dart';
import 'core/widgets/mood_character.dart';
import 'core/widgets/playful_widgets.dart';
import 'features/capture/capture_screen.dart';
import 'features/capture/journal_screen.dart';
import 'features/settings/settings_screen.dart';

/// Five-tab bottom navigation shell matching `docs/spec.md` section 10:
/// Today, Capture, Journal, Analysis, and Workout.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.repository,
    required this.themeController,
    required this.onLockNow,
  });

  final EntriesRepository repository;
  final ThemeController themeController;
  final VoidCallback onLockNow;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  // Default to Capture during M1 so saving a thought takes one tap.
  int _selectedIndex = 1;

  static const List<String> _titles = [
    'Today',
    'Capture',
    'Journal',
    'Analysis',
    'Workout',
  ];

  void _openSettings() {
    Navigator.of(context).push(
      PlayfulPageRoute<void>(
        builder: (_) => SettingsScreen(themeController: widget.themeController),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    final body = switch (_selectedIndex) {
      0 => const _MilestonePlaceholder(
          key: ValueKey('tab-today'),
          character: CharacterKind.energizedCrown,
          accent: AppPalette.yellow,
          title: 'Today Dashboard',
          milestone: 'Planned for M2',
          description:
              'Your priorities, time blocks, and Google Calendar sync will live right here.',
        ),
      1 => CaptureScreen(
          key: const ValueKey('tab-capture'),
          repository: widget.repository,
        ),
      2 => JournalScreen(
          key: const ValueKey('tab-journal'),
          repository: widget.repository,
        ),
      3 => const _MilestonePlaceholder(
          key: ValueKey('tab-analysis'),
          character: CharacterKind.curiousArch,
          accent: AppPalette.skyBlue,
          title: 'Analysis',
          milestone: 'Planned for M5',
          description:
              'On-device charts for time by category, plan vs done, and tag themes arrive in M5.',
        ),
      4 => const _MilestonePlaceholder(
          key: ValueKey('tab-workout'),
          character: CharacterKind.focusedTriangle,
          accent: AppPalette.coral,
          title: 'Workout',
          milestone: 'Planned for M6',
          description:
              'Your 2027 progression ladders, daily sessions, and monthly tests arrive in M6.',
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
          onSelected: (index) => setState(() => _selectedIndex = index),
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
    (
      icon: Icons.edit_note_outlined,
      active: Icons.edit_note_rounded,
      label: 'Capture',
    ),
    (icon: Icons.book_outlined, active: Icons.book_rounded, label: 'Journal'),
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

class _MilestonePlaceholder extends StatelessWidget {
  const _MilestonePlaceholder({
    super.key,
    required this.character,
    required this.accent,
    required this.title,
    required this.milestone,
    required this.description,
  });

  final CharacterKind character;
  final Color accent;
  final String title;
  final String milestone;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: PlayfulCard(
            color: AppPalette.softTint(accent, brightness),
            borderColor: accent.withValues(alpha: 0.6),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
            radius: 28,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    MoodCharacter(kind: character, size: 84, color: accent),
                    const Positioned(
                      right: -18,
                      top: -6,
                      child: SunburstDoodle(
                        size: 24,
                        color: AppPalette.charcoal,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: const ShapeDecoration(
                    color: AppPalette.charcoal,
                    shape: StadiumBorder(),
                  ),
                  child: Text(
                    milestone,
                    style: const TextStyle(
                      color: AppPalette.cream,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: theme.textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.of(context).inkMuted,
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
