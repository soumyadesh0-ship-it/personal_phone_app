import 'dart:io';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/database/app_database.dart';
import '../../core/database/entries_repository.dart';
import '../../core/database/planner_repository.dart';
import '../../core/database/workouts_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/voice/voice_command_parser.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';
import '../calendar/activity_calendar_screen.dart';
import 'entry_detail_screen.dart';
import 'photo_ocr_service.dart';

/// Merged day-by-day Journal screen with a 4-control bottom composer:
/// text field, hold-to-record mic, camera button, and gallery button.
class JournalScreen extends StatefulWidget {
  const JournalScreen({
    super.key,
    required this.repository,
    required this.database,
    required this.workoutsRepository,
    this.photoOcrService,
  });

  final EntriesRepository repository;
  final AppDatabase database;
  final WorkoutsRepository workoutsRepository;
  final PhotoOcrService? photoOcrService;

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final TextEditingController _composerController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final SpeechToText _speech = SpeechToText();

  late final PlannerRepository _plannerRepo;
  late final PhotoOcrService _photoService;

  String _searchQuery = '';
  String? _selectedTag;
  bool _isRecording = false;
  bool _speechReady = false;
  bool _isSending = false;
  String _liveTranscript = '';
  DateTime? _recordingStartedAt;

  Map<String, List<Map<String, Object?>>> _photosByEntry = const {};

  static final DateFormat _dayHeadingFormat = DateFormat('EEEE, d MMM yyyy');
  static final DateFormat _timeFormat = DateFormat('h:mm a');
  static const Duration _maxVoiceDuration = Duration(minutes: 10);

  @override
  void initState() {
    super.initState();
    _plannerRepo = PlannerRepository(widget.database);
    _photoService = widget.photoOcrService ?? PhotoOcrService();
    _loadPhotos();
  }

  @override
  void dispose() {
    _composerController.dispose();
    _searchController.dispose();
    if (_isRecording) {
      _speech.stop();
    }
    super.dispose();
  }

  Future<void> _loadPhotos() async {
    try {
      final rows = await _plannerRepo.getAllEntryPhotos();
      final grouped = <String, List<Map<String, Object?>>>{};
      for (final r in rows) {
        final eid = r['entry_id'] as String?;
        if (eid == null) continue;
        grouped.putIfAbsent(eid, () => []).add(r);
      }
      if (mounted) setState(() => _photosByEntry = grouped);
    } catch (_) {}
  }

  Future<void> _saveTextFromComposer() async {
    final text = _composerController.text.trim();
    if (text.isEmpty || _isSending) return;
    setState(() => _isSending = true);
    try {
      await widget.repository.addTextEntry(
        transcript: text,
        tags: _selectedTag == null ? const [] : [_selectedTag!],
        aiAllowed: false,
      );
      _composerController.clear();
      if (mounted) {
        FocusScope.of(context).unfocus();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved to Journal.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _startHoldToRecord() async {
    if (_isRecording) return;
    if (!_speechReady) {
      _speechReady = await _speech.initialize();
    }
    if (!_speechReady) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'On-device speech recognition is unavailable or microphone permission was denied.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _isRecording = true;
      _liveTranscript = '';
      _recordingStartedAt = DateTime.now();
    });

    await _speech.listen(
      listenOptions: SpeechListenOptions(
        listenFor: _maxVoiceDuration,
        onDevice: true,
        partialResults: true,
      ),
      onResult: (result) {
        if (!mounted) return;
        setState(() => _liveTranscript = result.recognizedWords);
      },
    );
  }

  Future<void> _stopHoldToRecord() async {
    if (!_isRecording) return;
    await _speech.stop();
    final elapsed = _recordingStartedAt == null
        ? Duration.zero
        : DateTime.now().difference(_recordingStartedAt!);
    final raw = _liveTranscript.trim();
    setState(() {
      _isRecording = false;
      _liveTranscript = '';
      _recordingStartedAt = null;
    });

    if (raw.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No speech detected. Try again.')),
        );
      }
      return;
    }

    if (!mounted) return;
    final parsed = VoiceCommandParser.parse(raw);
    if (parsed != null) {
      await _confirmVoiceCommand(parsed, raw);
    } else {
      await _confirmVoiceTranscript(raw, elapsed);
    }
  }

  Future<void> _confirmVoiceTranscript(String initial, Duration elapsed) async {
    final controller = TextEditingController(text: initial);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Review transcript'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Duration: ${elapsed.inMinutes}:${(elapsed.inSeconds % 60).toString().padLeft(2, '0')} · Edit before saving.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              maxLines: 5,
              minLines: 3,
              decoration: const InputDecoration(hintText: 'Transcript'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Discard'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (confirmed == true && controller.text.trim().isNotEmpty) {
      await widget.repository.addTextEntry(
        transcript: controller.text.trim(),
        tags: _selectedTag == null ? const ['Thoughts'] : [_selectedTag!],
        aiAllowed: false,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Voice transcript saved.')),
        );
      }
    }
    controller.dispose();
  }

  Future<void> _confirmVoiceCommand(
    ParsedVoiceCommand command,
    String original,
  ) async {
    String summary;
    switch (command) {
      case LogLeetCodeCommand c:
        summary =
            'Log LeetCode\n• Problem: ${c.problem}\n• Language: ${c.language}\n• Minutes: ${c.minutes}\n• Solved without help: ${c.solvedWithoutHelp ? 'Yes' : 'No'}';
      case AddTaskCommand c:
        summary =
            'Add Task\n• Title: ${c.title}\n• Due: ${c.dueLabel}';
      case MarkTaskDoneCommand c:
        summary = 'Mark Task Done\n• Match: ${c.taskTitle}';
      case NoteCommand c:
        summary = 'Save Note\n• Text: ${c.text}';
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm voice command'),
        content: Text('$summary\n\nHeard: "$original"'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm & Save'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    switch (command) {
      case LogLeetCodeCommand c:
        await _plannerRepo.addLeetCodeEntry(
          problemName: c.problem,
          topic: 'Other',
          language: c.language,
          minutesTaken: c.minutes,
          solvedWithoutHelp: c.solvedWithoutHelp,
        );
        _showToast('LeetCode entry saved.');
      case AddTaskCommand c:
        await _plannerRepo.addTask(
          title: c.title,
          track: 'PCCOE B.E.',
          dueDate: c.resolvedDueDate,
        );
        _showToast('Task added.');
      case MarkTaskDoneCommand c:
        final found = await _plannerRepo.markTaskDoneByTitle(c.taskTitle);
        _showToast(
          found
              ? 'Marked "${c.taskTitle}" done.'
              : 'No matching open task found for "${c.taskTitle}".',
        );
      case NoteCommand c:
        await widget.repository.addTextEntry(
          transcript: c.text,
          tags: const ['Thoughts'],
        );
        _showToast('Note saved to Journal.');
    }
  }

  Future<void> _handlePhotoCapture({required bool fromCamera}) async {
    try {
      final processed = fromCamera
          ? await _photoService.captureFromCamera()
          : await _photoService.pickFromGallery();
      if (processed.isEmpty || !mounted) return;

      final combinedText = processed
          .map((p) => p.extractedText)
          .where((t) => t.isNotEmpty)
          .join('\n\n');
      final controller = TextEditingController(text: combinedText);

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            'Review extracted text (${processed.length} ${processed.length == 1 ? 'photo' : 'photos'})',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 84,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: processed.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(processed[i].storedPath),
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  maxLines: 6,
                  minLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Correct OCR text (or add a caption)...',
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Location EXIF metadata has been stripped before storing privately.',
                  style: Theme.of(ctx).textTheme.labelSmall,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Save'),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        final caption = controller.text.trim().isEmpty
            ? 'Photo entry'
            : controller.text.trim();
        final entry = await widget.repository.addTextEntry(
          transcript: caption,
          tags: _selectedTag == null ? const ['Thoughts'] : [_selectedTag!],
          aiAllowed: false,
        );
        for (final photo in processed) {
          await _plannerRepo.addEntryPhoto(
            entryId: entry.id,
            photoPath: photo.storedPath,
            extractedText: controller.text.trim(),
          );
        }
        await _loadPhotos();
        _showToast('Photo entry saved.');
      }
      controller.dispose();
    } catch (e) {
      _showToast('Photo capture failed: $e');
    }
  }

  void _showToast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  List<EntryItem> _filter(List<EntryItem> all) {
    final query = _searchQuery.trim().toLowerCase();
    return all.where((entry) {
      if (_selectedTag != null && !entry.tags.contains(_selectedTag)) {
        return false;
      }
      if (query.isNotEmpty) {
        final inText = entry.transcript.toLowerCase().contains(query);
        final inTags = entry.tags.any((t) => t.toLowerCase().contains(query));
        final inPeople =
            entry.people.any((p) => p.toLowerCase().contains(query));
        final photos = _photosByEntry[entry.id] ?? const [];
        final inOcr = photos.any(
          (ph) => (ph['extracted_text'] as String? ?? '')
              .toLowerCase()
              .contains(query),
        );
        return inText || inTags || inPeople || inOcr;
      }
      return true;
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);

    return Column(
      children: [
        Expanded(
          child: StreamBuilder<List<EntryItem>>(
            stream: widget.repository.watchAllEntries(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Could not load journal: ${snapshot.error}'),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final allEntries = snapshot.data!;
              final filtered = _filter(allEntries);

              // Group entries by local calendar day (newest day first).
              final dayGroups = <DateTime, List<EntryItem>>{};
              for (final entry in filtered) {
                final local = entry.createdAt.toLocal();
                final day = DateTime(local.year, local.month, local.day);
                dayGroups.putIfAbsent(day, () => []).add(entry);
              }
              final days = dayGroups.keys.toList()
                ..sort((a, b) => b.compareTo(a));

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  PlayfulCard(
                    onTap: () => Navigator.of(context).push(
                      PlayfulPageRoute<void>(
                        builder: (_) => ActivityCalendarScreen(
                          database: widget.database,
                          entriesRepository: widget.repository,
                          workoutsRepository: widget.workoutsRepository,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.calendar_month_rounded),
                        SizedBox(width: 10),
                        Expanded(child: Text('Browse activity calendar')),
                        Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: InputDecoration(
                      hintText: 'Search notes, tags, people, or photo text...',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: palette.inkMuted,
                      ),
                      suffixIcon: _searchQuery.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _AllChip(
                          selected: _selectedTag == null,
                          onTap: () => setState(() => _selectedTag = null),
                        ),
                        for (final tag in kAllowedEntryTags) ...[
                          const SizedBox(width: 8),
                          TagPill(
                            label: tag,
                            selected: _selectedTag == tag,
                            compact: true,
                            onTap: () => setState(
                              () => _selectedTag =
                                  _selectedTag == tag ? null : tag,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (allEntries.isEmpty)
                    Column(
                      children: [
                        const SizedBox(height: 24),
                        const CharacterCluster(scale: 0.8),
                        const SizedBox(height: 16),
                        Text(
                          'Start your day-by-day journal',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Type, hold the mic, take a photo, or pick one from the gallery below.',
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    )
                  else if (days.isEmpty)
                    PlayfulCard(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'No entries match your search or tag filter.',
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    )
                  else
                    for (final day in days) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 8),
                        child: Text(
                          _dayHeadingFormat.format(day),
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: palette.inkMuted,
                          ),
                        ),
                      ),
                      for (final entry in dayGroups[day]!) ...[
                        _DayEntryCard(
                          entry: entry,
                          photos: _photosByEntry[entry.id] ?? const [],
                          timeLabel: _timeFormat.format(
                            entry.createdAt.toLocal(),
                          ),
                          onTap: () async {
                            await Navigator.of(context).push(
                              PlayfulPageRoute<void>(
                                builder: (_) => EntryDetailScreen(
                                  entry: entry,
                                  repository: widget.repository,
                                  database: widget.database,
                                ),
                              ),
                            );
                            await _loadPhotos();
                          },
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                ],
              );
            },
          ),
        ),
        // Bottom 4-control composer: text field, hold-to-record mic, camera, gallery
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: palette.card,
            border: Border(
              top: BorderSide(color: palette.border, width: 1.2),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isRecording)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _liveTranscript.isEmpty
                        ? 'Listening on-device... release mic to review'
                        : _liveTranscript,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppPalette.coral,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _composerController,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _saveTextFromComposer(),
                      decoration: InputDecoration(
                        hintText: 'Write a note...',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        suffixIcon: IconButton(
                          tooltip: 'Save text entry',
                          icon: const Icon(Icons.send_rounded, size: 20),
                          onPressed: _isSending ? null : _saveTextFromComposer,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onLongPressStart: (_) => _startHoldToRecord(),
                    onLongPressEnd: (_) => _stopHoldToRecord(),
                    child: Tooltip(
                      message: 'Hold to record voice note',
                      child: Material(
                        color: _isRecording
                            ? AppPalette.coral
                            : AppPalette.lime,
                        shape: const CircleBorder(),
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            Icons.mic_rounded,
                            color: AppPalette.charcoal,
                            size: 21,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _ComposerIcon(
                    tooltip: 'Take photo',
                    icon: Icons.camera_alt_outlined,
                    onPressed: () => _handlePhotoCapture(fromCamera: true),
                  ),
                  const SizedBox(width: 6),
                  _ComposerIcon(
                    tooltip: 'Pick photo from gallery',
                    icon: Icons.photo_library_outlined,
                    onPressed: () => _handlePhotoCapture(fromCamera: false),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ComposerIcon extends StatelessWidget {
  const _ComposerIcon({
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
        color: palette.cardSoft,
        shape: CircleBorder(side: BorderSide(color: palette.border)),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 20, color: palette.ink),
          ),
        ),
      ),
    );
  }
}

class _AllChip extends StatelessWidget {
  const _AllChip({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Material(
      color: selected ? AppPalette.charcoal : palette.card,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppPalette.charcoal : palette.border,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            'All',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: selected ? AppPalette.cream : palette.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _DayEntryCard extends StatelessWidget {
  const _DayEntryCard({
    required this.entry,
    required this.photos,
    required this.timeLabel,
    required this.onTap,
  });

  final EntryItem entry;
  final List<Map<String, Object?>> photos;
  final String timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);
    final primaryTag = entry.tags.isNotEmpty ? entry.tags.first : null;
    final accent = primaryTag != null
        ? AppPalette.colorForTag(primaryTag)
        : AppPalette.lavender;

    return PlayfulCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MoodCharacter(
                kind: characterForTag(primaryTag),
                size: 30,
                color: accent,
              ),
              const SizedBox(width: 10),
              Text(
                timeLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.inkMuted,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: ShapeDecoration(
                  color: AppPalette.softTint(accent, theme.brightness),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  photos.isNotEmpty ? 'PHOTO' : entry.type.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            entry.transcript,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium,
          ),
          if (photos.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 62,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final path = photos[i]['photo_path'] as String? ?? '';
                  final file = File(path);
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: file.existsSync()
                        ? Image.file(
                            file,
                            width: 62,
                            height: 62,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            width: 62,
                            height: 62,
                            color: palette.cardSoft,
                            child: const Icon(Icons.broken_image_outlined),
                          ),
                  );
                },
              ),
            ),
          ],
          if (entry.tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in entry.tags) TagPill(label: tag, compact: true),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
