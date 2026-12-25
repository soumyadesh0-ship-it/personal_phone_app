import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/workouts_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';
import 'workout_form_screen.dart';

/// Detail view for a single workout session with Edit and Delete actions.
class WorkoutDetailScreen extends StatefulWidget {
  const WorkoutDetailScreen({
    super.key,
    required this.workout,
    required this.repository,
  });

  final WorkoutItem workout;
  final WorkoutsRepository repository;

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
  static final DateFormat _dateFormat = DateFormat('EEEE, d MMM yyyy');
  late WorkoutItem _workout;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _workout = widget.workout;
  }

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<WorkoutItem>(
      PlayfulPageRoute<WorkoutItem>(
        builder: (_) => WorkoutFormScreen(
          repository: widget.repository,
          existing: _workout,
        ),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _workout = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Workout updated.')),
      );
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const MoodCharacter(
              kind: CharacterKind.focusedTriangle,
              size: 30,
              color: AppPalette.coral,
            ),
            const SizedBox(width: 10),
            const Expanded(child: Text('Delete workout?')),
          ],
        ),
        content: const Text(
          'This removes the workout session permanently from your encrypted database.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(96, 44),
              backgroundColor: AppPalette.coral,
              foregroundColor: AppPalette.charcoal,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isDeleting = true);
    try {
      await widget.repository.deleteWorkout(_workout.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Workout deleted.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete workout: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final w = _workout;
    final accent = AppPalette.colorForWorkoutType(w.activityType);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout'),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        actions: [
          Tooltip(
            message: 'Edit workout',
            child: Material(
              color: palette.card,
              shape: CircleBorder(
                side: BorderSide(color: palette.border, width: 1.2),
              ),
              child: InkWell(
                onTap: _isDeleting ? null : _edit,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: palette.ink,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Tooltip(
              message: 'Delete workout',
              child: Material(
                color: AppPalette.softTint(AppPalette.coral, theme.brightness),
                shape: CircleBorder(
                  side: BorderSide(
                    color: AppPalette.coral.withValues(alpha: 0.5),
                    width: 1.2,
                  ),
                ),
                child: InkWell(
                  onTap: _isDeleting ? null : _confirmDelete,
                  customBorder: const CircleBorder(),
                  child: SizedBox(
                    width: 42,
                    height: 42,
                    child: Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: palette.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            PlayfulCard(
              color: accent,
              borderColor: AppPalette.charcoal.withValues(alpha: 0.16),
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  MoodCharacter(
                    kind: CharacterKind.focusedTriangle,
                    size: 52,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          w.activityType.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: AppPalette.charcoal,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          w.name,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: AppPalette.charcoal,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_dateFormat.format(w.workoutDate.toLocal())} · ${w.durationMinutes} min',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppPalette.charcoal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PlayfulCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Notes', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Text(
                    w.notes.isEmpty ? 'No notes added for this session.' : w.notes,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: w.notes.isEmpty ? palette.inkMuted : palette.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PlayfulCard(
              color: palette.cardSoft,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Session ID',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    w.id,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
