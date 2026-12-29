import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:material_ui/material_ui.dart';

import '../../core/ai_client.dart';
import '../../core/database/app_database.dart';
import '../../core/database/entries_repository.dart';
import '../../core/database/planner_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';
import 'edit_entry_screen.dart';
import 'voice_journal_service.dart';

/// Full reading view for a single entry, with editing and delete confirmation.
class EntryDetailScreen extends StatefulWidget {
  const EntryDetailScreen({
    super.key,
    required this.entry,
    required this.repository,
    this.database,
  });

  final EntryItem entry;
  final EntriesRepository repository;
  final AppDatabase? database;

  @override
  State<EntryDetailScreen> createState() => _EntryDetailScreenState();
}

class _EntryDetailScreenState extends State<EntryDetailScreen> {
  static final DateFormat _dateFormat = DateFormat('EEEE, d MMM yyyy · h:mm a');
  late EntryItem _entry;
  bool _isDeleting = false;
  bool _playingAudio = false;
  bool _isAnalysing = false;
  String? _transcriptionStatus;
  List<Map<String, Object?>> _photos = const [];
  AiObservationResult? _aiResult;
  final VoiceJournalService _voice = VoiceJournalService();
  final AiClient _aiClient = AiClient();

  @override
  void initState() {
    super.initState();
    _entry = widget.entry;
    if (_entry.type == 'audio') _loadTranscriptionStatus();
    if (widget.database != null) _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    final rows =
        await PlannerRepository(widget.database!).getPhotosForEntry(_entry.id);
    if (mounted) setState(() => _photos = rows);
  }

  Future<void> _analyseWithAi() async {
    if (_isAnalysing) return;
    setState(() {
      _isAnalysing = true;
      _aiResult = null;
    });
    final result = await _aiClient.analyseEntry(
      tags: _entry.tags,
      transcript: _entry.transcript,
    );
    if (mounted) {
      setState(() {
        _isAnalysing = false;
        _aiResult = result;
      });
    }
  }

  Future<void> _loadTranscriptionStatus() async {
    final status = await widget.repository.getAudioTranscriptionStatus(
      _entry.id,
    );
    if (mounted) setState(() => _transcriptionStatus = status);
  }

  @override
  void dispose() {
    if (_playingAudio) _voice.stopPlayback();
    super.dispose();
  }

  Future<void> _editEntry() async {
    final updated = await Navigator.of(context).push<EntryItem>(
      PlayfulPageRoute<EntryItem>(
        builder: (_) =>
            EditEntryScreen(entry: _entry, repository: widget.repository),
      ),
    );
    if (updated != null && mounted) {
      if (updated.type == 'audio' &&
          updated.transcript.trim() != 'Voice note') {
        await widget.repository.setAudioTranscriptionStatus(
          updated.id,
          'available',
        );
        _transcriptionStatus = 'available';
      }
      if (!mounted) return;
      setState(() => _entry = updated);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Entry updated.')));
    }
  }

  Future<void> _renameRecording() async {
    if (_entry.type != 'audio' || _entry.mediaPath == null) return;
    final name = TextEditingController();
    final requestedName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename recording'),
        content: TextField(
          controller: name,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Recording name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, name.text.trim()),
            child: const Text('Rename'),
          ),
        ],
      ),
    );
    name.dispose();
    if (requestedName == null || requestedName.trim().isEmpty) return;

    final oldPath = _entry.mediaPath!;
    try {
      final newPath = await _voice.rename(oldPath, requestedName.trim());
      if (newPath == null) throw StateError('Recording could not be renamed.');
      final updated = await widget.repository.updateAudioPath(
        existing: _entry,
        mediaPath: newPath,
      );
      await _voice.deleteFile(oldPath);
      if (mounted) {
        setState(() => _entry = updated);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Recording renamed.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not rename recording: $error')),
        );
      }
    }
  }

  Future<void> _confirmAndDelete() async {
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
            const Expanded(child: Text('Delete entry?')),
          ],
        ),
        content: const Text(
          'This removes the entry permanently from your encrypted local database.',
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
      await widget.repository.deleteEntry(_entry.id);
      if (_entry.type == 'audio' && _entry.mediaPath != null) {
        await _voice.deleteFile(_entry.mediaPath!);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Entry deleted.')));
    } catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not delete entry: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final entry = _entry;
    final primaryTag = entry.tags.isNotEmpty ? entry.tags.first : null;
    final accent = primaryTag != null
        ? AppPalette.colorForTag(primaryTag)
        : AppPalette.lavender;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Entry'),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        actions: [
          Tooltip(
            message: 'Edit entry',
            child: Material(
              color: palette.card,
              shape: CircleBorder(
                side: BorderSide(color: palette.border, width: 1.2),
              ),
              child: InkWell(
                onTap: _isDeleting ? null : _editEntry,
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
              message: 'Delete entry',
              child: Material(
                color: AppPalette.softTint(AppPalette.coral, theme.brightness),
                shape: CircleBorder(
                  side: BorderSide(
                    color: AppPalette.coral.withValues(alpha: 0.5),
                    width: 1.2,
                  ),
                ),
                child: InkWell(
                  onTap: _isDeleting ? null : _confirmAndDelete,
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PlayfulCard(
                color: accent,
                borderColor: AppPalette.charcoal.withValues(alpha: 0.16),
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    MoodCharacter(
                      kind: characterForTag(primaryTag),
                      size: 48,
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.type.toUpperCase(),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: AppPalette.charcoal,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _dateFormat.format(entry.createdAt.toLocal()),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppPalette.charcoal,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SparkleDoodle(size: 18, color: AppPalette.charcoal),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              PlayfulCard(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (entry.type == 'audio' && entry.mediaPath != null) ...[
                        TextButton.icon(
                          onPressed: _renameRecording,
                          icon: const Icon(Icons.drive_file_rename_outline),
                          label: const Text('Rename recording'),
                        ),
                        Text(
                          p.basenameWithoutExtension(entry.mediaPath!),
                          style: theme.textTheme.labelSmall,
                        ),
                        const SizedBox(height: 8),
                        FilledButton.tonalIcon(
                          onPressed: () async {
                            try {
                              if (_playingAudio) {
                                await _voice.stopPlayback();
                              } else {
                                await _voice.play(entry.mediaPath!);
                              }
                              if (mounted) {
                                setState(() => _playingAudio = !_playingAudio);
                              }
                            } catch (_) {
                              if (!context.mounted) return;
                              setState(() => _playingAudio = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'This recording is missing or could not be decrypted.',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: Icon(
                            _playingAudio
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(
                            _playingAudio ? 'Stop recording' : 'Play recording',
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (entry.type == 'audio' &&
                          entry.transcript == 'Voice note')
                        Text(
                          '${_statusDescription(_transcriptionStatus)} You can add or edit its transcript below.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.5,
                          ),
                        )
                      else
                        SelectableText(
                          entry.transcript,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            height: 1.55,
                          ),
                        ),
                      if (entry.type == 'audio')
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _editEntry,
                            icon: const Icon(Icons.edit_note_rounded),
                            label: const Text('Edit transcript'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (entry.tags.isNotEmpty) ...[
                Text('Tags', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tag in entry.tags)
                      TagPill(label: tag, showCharacter: true),
                  ],
                ),
                const SizedBox(height: 18),
              ],
              if (entry.people.isNotEmpty) ...[
                Text('People (local only)', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final person in entry.people)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: ShapeDecoration(
                          color: AppPalette.softTint(
                            AppPalette.skyBlue,
                            theme.brightness,
                          ),
                          shape: StadiumBorder(
                            side: BorderSide(
                              color: AppPalette.skyBlue.withValues(alpha: 0.45),
                              width: 1.2,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.person_outline_rounded,
                              size: 16,
                              color: palette.ink,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              person,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: palette.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
              ],
              if (_photos.isNotEmpty) ...[
                Text('Attached photos', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                SizedBox(
                  height: 112,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _photos.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final file = File(_photos[i]['photo_path'] as String? ?? '');
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: file.existsSync()
                            ? Image.file(file, width: 112, height: 112, fit: BoxFit.cover)
                            : Container(
                                width: 112,
                                height: 112,
                                color: palette.cardSoft,
                                child: const Icon(Icons.broken_image_outlined),
                              ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),
              ],
              if (entry.aiAllowed) ...[
                PillActionButton(
                  label: _isAnalysing ? 'Analysing...' : 'Analyse entry',
                  icon: Icons.auto_awesome_outlined,
                  isLoading: _isAnalysing,
                  onPressed: _isAnalysing ? null : _analyseWithAi,
                ),
                const SizedBox(height: 12),
              ],
              if (_aiResult case AiCrisisBlocked blocked) ...[
                PlayfulCard(
                  color: AppPalette.softTint(AppPalette.coral, theme.brightness),
                  borderColor: AppPalette.coral,
                  padding: const EdgeInsets.all(16),
                  child: Text(blocked.message, style: theme.textTheme.bodyMedium),
                ),
                const SizedBox(height: 16),
              ] else if (_aiResult case AiError err) ...[
                PlayfulCard(
                  color: AppPalette.softTint(AppPalette.yellow, theme.brightness),
                  borderColor: AppPalette.yellow,
                  padding: const EdgeInsets.all(14),
                  child: Text(err.message, style: theme.textTheme.bodySmall),
                ),
                const SizedBox(height: 16),
              ] else if (_aiResult case AiObservationSuccess ok) ...[
                PlayfulCard(
                  color: AppPalette.softTint(AppPalette.lavender, theme.brightness),
                  borderColor: AppPalette.lavender,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Observations', style: theme.textTheme.titleSmall),
                      const SizedBox(height: 8),
                      for (final obs in ok.observations) ...[
                        Text(obs['text'] ?? '', style: theme.textTheme.bodyMedium),
                        if ((obs['quote'] ?? '').isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2, bottom: 8),
                            child: Text(
                              '"${obs['quote']}"',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              PlayfulCard(
                color: palette.cardSoft,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MetaRow(label: 'Type', value: entry.type),
                    const SizedBox(height: 8),
                    _MetaRow(
                      label: 'AI permission',
                      value: entry.aiAllowed
                          ? 'Allowed on request'
                          : 'Local only',
                    ),
                    const SizedBox(height: 8),
                    _MetaRow(label: 'ID', value: entry.id),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _statusDescription(String? status) => switch (status) {
    'transcribing' =>
      'Transcription did not finish before the recording was saved.',
    'unavailable' =>
      'On-device speech recognition was unavailable on this device.',
    'no_speech' => 'No speech was detected in this recording.',
    'failed' => 'Transcription failed.',
    _ => 'No transcript was saved for this recording.',
  };
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 108,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(color: palette.inkMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
