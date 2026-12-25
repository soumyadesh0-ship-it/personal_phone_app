import 'package:material_ui/material_ui.dart';

import '../../core/database/entries_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';

/// Edit screen for updating an existing journal entry while keeping its UUID,
/// creation timestamp, and entry type intact.
class EditEntryScreen extends StatefulWidget {
  const EditEntryScreen({
    super.key,
    required this.entry,
    required this.repository,
  });

  final EntryItem entry;
  final EntriesRepository repository;

  @override
  State<EditEntryScreen> createState() => _EditEntryScreenState();
}

class _EditEntryScreenState extends State<EditEntryScreen> {
  late final TextEditingController _textController;
  late final TextEditingController _peopleController;
  late final Set<String> _selectedTags;
  late bool _aiAllowed;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.entry.transcript);
    _peopleController = TextEditingController(
      text: widget.entry.people.join(', '),
    );
    _selectedTags = widget.entry.tags.toSet();
    _aiAllowed = widget.entry.aiAllowed;
  }

  @override
  void dispose() {
    _textController.dispose();
    _peopleController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _isSaving) return;

    setState(() => _isSaving = true);
    try {
      final people = _peopleController.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(growable: false);

      final updated = await widget.repository.updateEntry(
        existing: widget.entry,
        transcript: text,
        tags: _selectedTags.toList(growable: false),
        people: people,
        aiAllowed: _aiAllowed,
      );

      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update entry: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final canSave = _textController.text.trim().isNotEmpty && !_isSaving;
    final accent = _selectedTags.isEmpty
        ? AppPalette.lavender
        : AppPalette.colorForTag(_selectedTags.first);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Entry'),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Cancel',
          icon: const Icon(Icons.close_rounded),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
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
                      kind: characterForTag(
                        _selectedTags.isEmpty ? null : _selectedTags.first,
                      ),
                      size: 44,
                      color: accent,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Your original date and UUID stay unchanged.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _textController,
                maxLines: 8,
                minLines: 5,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Update your entry...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 20),
              Text('Tags', style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in kAllowedEntryTags)
                    TagPill(
                      label: tag,
                      selected: _selectedTags.contains(tag),
                      showCharacter: true,
                      onTap: () {
                        setState(() {
                          if (_selectedTags.contains(tag)) {
                            _selectedTags.remove(tag);
                          } else {
                            _selectedTags.add(tag);
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('People mentioned (local only)',
                  style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              TextField(
                controller: _peopleController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'Comma-separated names',
                  prefixIcon: Icon(
                    Icons.people_outline_rounded,
                    color: palette.inkMuted,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              PlayfulCard(
                color: AppPalette.softTint(AppPalette.lavender, theme.brightness),
                borderColor: AppPalette.lavender.withValues(alpha: 0.45),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Allow AI analysis later',
                    style: theme.textTheme.titleSmall,
                  ),
                  subtitle: Text(
                    'Off by default.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.inkMuted,
                    ),
                  ),
                  value: _aiAllowed,
                  onChanged: (value) => setState(() => _aiAllowed = value),
                ),
              ),
              const SizedBox(height: 24),
              PillActionButton(
                label: 'Save Changes',
                icon: Icons.check_rounded,
                isLoading: _isSaving,
                onPressed: canSave ? _saveChanges : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
