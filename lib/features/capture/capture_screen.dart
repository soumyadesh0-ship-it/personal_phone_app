import 'package:material_ui/material_ui.dart';

import '../../core/database/entries_repository.dart';

/// Text capture screen matching `docs/spec.md` sections 8.1 and 12.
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
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save entry: $e'),
          behavior: SnackBarBehavior.floating,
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
    final scheme = theme.colorScheme;
    final canSave = _textController.text.trim().isNotEmpty && !_isSaving;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Write a thought',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Any entry counts. Stored privately on this phone.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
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
              hintText: 'Capture what is on your mind...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Tags (optional)',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in kAllowedEntryTags)
                FilterChip(
                  label: Text(tag),
                  selected: _selectedTags.contains(tag),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedTags.add(tag);
                      } else {
                        _selectedTags.remove(tag);
                      }
                    });
                  },
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'People mentioned (optional)',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _peopleController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'Comma-separated names (stays local on phone)',
              prefixIcon: Icon(Icons.people_outline_rounded),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: SwitchListTile(
              title: const Text('Allow AI analysis later'),
              subtitle: const Text(
                'Off by default. Nothing leaves your phone without consent.',
              ),
              value: _aiAllowed,
              onChanged: (value) => setState(() => _aiAllowed = value),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: canSave ? _saveEntry : null,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_isSaving ? 'Saving...' : 'Save Entry'),
          ),
        ],
      ),
    );
  }
}
