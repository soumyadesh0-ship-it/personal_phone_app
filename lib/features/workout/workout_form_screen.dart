import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/workouts_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';

/// Form screen for creating or editing a workout session.
class WorkoutFormScreen extends StatefulWidget {
  const WorkoutFormScreen({
    super.key,
    required this.repository,
    this.existing,
  });

  final WorkoutsRepository repository;
  final WorkoutItem? existing;

  @override
  State<WorkoutFormScreen> createState() => _WorkoutFormScreenState();
}

class _WorkoutFormScreenState extends State<WorkoutFormScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _durationController;
  late final TextEditingController _notesController;
  late String _activityType;
  late DateTime _workoutDate;
  bool _isSaving = false;

  static final DateFormat _dateFormat = DateFormat('EEE, d MMM yyyy');
  static const List<int> _quickDurations = [15, 25, 30, 45, 60];

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _durationController = TextEditingController(
      text: e != null ? '${e.durationMinutes}' : '30',
    );
    _notesController = TextEditingController(text: e?.notes ?? '');
    _activityType = e?.activityType ?? kWorkoutActivityTypes.first;
    _workoutDate = e?.workoutDate ?? DateTime.now();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _durationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _workoutDate,
      firstDate: DateTime(2020),
      lastDate: now.add(const Duration(days: 1)),
    );
    if (picked != null && mounted) {
      setState(() => _workoutDate = picked);
    }
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final duration = int.tryParse(_durationController.text.trim()) ?? 0;

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a workout name.')),
      );
      return;
    }
    if (duration <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Duration must be at least 1 minute.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final result = _isEditing
          ? await widget.repository.updateWorkout(
              existing: widget.existing!,
              name: name,
              activityType: _activityType,
              workoutDate: _workoutDate,
              durationMinutes: duration,
              notes: _notesController.text,
            )
          : await widget.repository.addWorkout(
              name: name,
              activityType: _activityType,
              workoutDate: _workoutDate,
              durationMinutes: duration,
              notes: _notesController.text,
            );

      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save workout: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final accent = AppPalette.colorForWorkoutType(_activityType);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Workout' : 'Log Workout'),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Cancel',
          icon: const Icon(Icons.close_rounded),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PlayfulCard(
                color: AppPalette.softTint(accent, theme.brightness),
                borderColor: accent.withValues(alpha: 0.55),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    MoodCharacter(
                      kind: CharacterKind.focusedTriangle,
                      size: 46,
                      color: accent,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _isEditing
                            ? 'Update your session details.'
                            : 'Log any movement—it counts toward your week.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text('Workout name', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'e.g. Push-up ladder, Morning walk, Stretching',
                ),
              ),
              const SizedBox(height: 18),
              Text('Activity type', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final type in kWorkoutActivityTypes)
                    Material(
                      color: _activityType == type
                          ? AppPalette.colorForWorkoutType(type)
                          : palette.card,
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: _activityType == type
                              ? AppPalette.charcoal
                              : palette.border,
                          width: _activityType == type ? 1.8 : 1.2,
                        ),
                      ),
                      child: InkWell(
                        onTap: () => setState(() => _activityType = type),
                        customBorder: const StadiumBorder(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          child: Text(
                            type,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _activityType == type
                                  ? AppPalette.charcoal
                                  : palette.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Date', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              PlayfulCard(
                onTap: _pickDate,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                radius: 20,
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                      color: palette.inkMuted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _dateFormat.format(_workoutDate),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      'Change',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text('Duration (minutes)', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              TextField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Minutes',
                  suffixText: 'min',
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in _quickDurations)
                    ActionChip(
                      label: Text('${preset}m'),
                      onPressed: () {
                        setState(() => _durationController.text = '$preset');
                      },
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Notes (optional)', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              TextField(
                controller: _notesController,
                maxLines: 4,
                minLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'How did it feel? Sets, reps, or reminders...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              PillActionButton(
                label: _isEditing ? 'Save Changes' : 'Save Workout',
                icon: Icons.check_rounded,
                isLoading: _isSaving,
                onPressed: _isSaving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
