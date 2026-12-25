import 'package:material_ui/material_ui.dart';

import '../../core/database/entries_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';

/// Text capture screen matching `docs/spec.md` sections 8.1 and 12,
/// redesigned with rounded pastel cards and geometric buddy illustrations.
class CaptureScreen extends StatefulWidget {
  const CaptureScreen({
    super.key,
    required this.repository,
  });

  final EntriesRepository repository;

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _peopleController = TextEditingController();
  final Set<String> _selectedTags = {};

  bool _aiAllowed = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _textController.dispose();
    _peopleController.dispose();
    super.dispose();
  }

  List<String> _parsePeople(String raw) {
    return raw
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
  }

  CharacterKind _activeCharacter() {
    if (_selectedTags.isEmpty) return CharacterKind.happyCircle;
    return characterForTag(_selectedTags.first);
  }

  Color _activeAccent() {
    if (_selectedTags.isEmpty) return AppPalette.lime;
    return AppPalette.colorForTag(_selectedTags.first);
  }

  Future<void> _saveEntry() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _isSaving) return;

    setState(() => _isSaving = true);

    try {
      await widget.repository.addTextEntry(
        transcript: text,
        tags: _selectedTags.toList(growable: false),
        people: _parsePeople(_peopleController.text),
        aiAllowed: _aiAllowed,
      );

      if (!mounted) return;
      _textController.clear();
      _peopleController.clear();
      setState(() {
        _selectedTags.clear();
        _aiAllowed = false;
      });
      FocusScope.of(context).unfocus();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Entry saved to encrypted local storage.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save entry: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final brightness = theme.brightness;
    final canSave = _textController.text.trim().isNotEmpty && !_isSaving;
    final accent = _activeAccent();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Playful prompt banner reacting softly to selected tag
          PlayfulCard(
            color: AppPalette.softTint(accent, brightness),
            borderColor: accent.withValues(alpha: 0.55),
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Write a thought',
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Any entry counts. Encrypted on this phone.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, animation) => ScaleTransition(
                    scale: CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutBack,
                    ),
                    child: child,
                  ),
                  child: MoodCharacter(
                    key: ValueKey(_activeCharacter()),
                    kind: _activeCharacter(),
                    size: 56,
                    color: accent,
                    tilt: 0.08,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Rounded writing field
          TextField(
            controller: _textController,
            maxLines: 8,
            minLines: 5,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Capture what is on your mind...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Text('Tags', style: theme.textTheme.titleSmall),
              const SizedBox(width: 6),
              Text(
                'optional',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.inkMuted,
                ),
              ),
            ],
          ),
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
          const SizedBox(height: 22),
          Row(
            children: [
              Text('People mentioned', style: theme.textTheme.titleSmall),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: ShapeDecoration(
                  color: AppPalette.softTint(AppPalette.skyBlue, brightness),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'local only',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _peopleController,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'Comma-separated names (stays on phone)',
              prefixIcon: Icon(
                Icons.people_outline_rounded,
                color: palette.inkMuted,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // AI permission toggle card
          PlayfulCard(
            color: AppPalette.softTint(AppPalette.lavender, brightness),
            borderColor: _aiAllowed
                ? AppPalette.lime
                : AppPalette.lavender.withValues(alpha: 0.45),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Allow AI analysis later',
                style: theme.textTheme.titleSmall,
              ),
              subtitle: Text(
                'Off by default. Nothing leaves your phone without consent.',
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
            label: 'Save Entry',
            icon: Icons.check_rounded,
            isLoading: _isSaving,
            onPressed: canSave ? _saveEntry : null,
          ),
        ],
      ),
    );
  }
}
