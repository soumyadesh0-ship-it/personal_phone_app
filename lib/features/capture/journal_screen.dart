import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/entries_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';
import 'entry_detail_screen.dart';
import '../calendar/activity_calendar_screen.dart';
import '../../core/database/app_database.dart';
import '../../core/database/workouts_repository.dart';
import 'voice_journal_service.dart';

import 'package:path/path.dart' as p;

/// Displays real entries loaded directly from the encrypted Drift database,
/// with local search and tag filtering.
class JournalScreen extends StatefulWidget {
  const JournalScreen({
    super.key,
    required this.repository,
    required this.database,
    required this.workoutsRepository,
  });

  final EntriesRepository repository;
  final AppDatabase database;
  final WorkoutsRepository workoutsRepository;

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedTag;

  static final DateFormat _dateFormat = DateFormat('d MMM yyyy · h:mm a');

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<EntryItem> _filter(List<EntryItem> all) {
    final query = _searchQuery.trim().toLowerCase();
    return all
        .where((entry) {
          if (_selectedTag != null && !entry.tags.contains(_selectedTag)) {
            return false;
          }
          if (query.isNotEmpty) {
            final inText = entry.transcript.toLowerCase().contains(query);
            final inTags = entry.tags.any(
              (t) => t.toLowerCase().contains(query),
            );
            final inPeople = entry.people.any(
              (p) => p.toLowerCase().contains(query),
            );
            return inText || inTags || inPeople;
          }
          return true;
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);

    return StreamBuilder<List<EntryItem>>(
      stream: widget.repository.watchAllEntries(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: PlayfulCard(
                color: AppPalette.softTint(AppPalette.coral, theme.brightness),
                borderColor: AppPalette.coral,
                child: Text(
                  'Could not load entries: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.ink,
                  ),
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const MoodCharacter(kind: CharacterKind.curiousArch, size: 56),
                const SizedBox(height: 14),
                CircularProgressIndicator(
                  strokeWidth: 2.8,
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          );
        }

        final allEntries = snapshot.data!;
        final recordings = allEntries
            .where((entry) => entry.type == 'audio')
            .toList();
        if (allEntries.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _CalendarLink(
                database: widget.database,
                entriesRepository: widget.repository,
                workoutsRepository: widget.workoutsRepository,
              ),
              const SizedBox(height: 14),
              _EmptyJournalState(),
            ],
          );
        }

        final filtered = _filter(allEntries);

        // Count real tags from all saved entries for the summary banner.
        final tagCounts = <String, int>{};
        for (final entry in allEntries) {
          for (final tag in entry.tags) {
            tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
          }
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            _CalendarLink(
              database: widget.database,
              entriesRepository: widget.repository,
              workoutsRepository: widget.workoutsRepository,
            ),
            const SizedBox(height: 12),
            _JournalSummaryBanner(
              totalCount: allEntries.length,
              tagCounts: tagCounts,
            ),
            if (recordings.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text('Voice recordings', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              for (final recording in recordings) ...[
                _VoiceRecordingCard(
                  entry: recording,
                  formattedDate: _dateFormat.format(
                    recording.createdAt.toLocal(),
                  ),
                  onOpen: () => Navigator.of(context).push(
                    PlayfulPageRoute<void>(
                      builder: (_) => EntryDetailScreen(
                        entry: recording,
                        repository: widget.repository,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 10),
              Text('Journal entries', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 14),
            // Search input
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Search entries, tags, or people...',
                prefixIcon: Icon(Icons.search_rounded, color: palette.inkMuted),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      ),
              ),
            ),
            const SizedBox(height: 10),
            // Tag filter pills
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _AllFilterPill(
                    selected: _selectedTag == null,
                    onTap: () => setState(() => _selectedTag = null),
                  ),
                  for (final tag in kAllowedEntryTags) ...[
                    const SizedBox(width: 8),
                    TagPill(
                      label: tag,
                      selected: _selectedTag == tag,
                      compact: true,
                      onTap: () {
                        setState(() {
                          _selectedTag = _selectedTag == tag ? null : tag;
                        });
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (filtered.isEmpty)
              PlayfulCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const MoodCharacter(
                      kind: CharacterKind.curiousArch,
                      size: 48,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No matching entries',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Try a different search word or clear the tag filter.',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else ...[
              if (_searchQuery.isNotEmpty || _selectedTag != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Showing ${filtered.length} of ${allEntries.length}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: palette.inkMuted,
                    ),
                  ),
                ),
              for (final entry in filtered.where(
                (entry) => entry.type != 'audio',
              )) ...[
                _EntryCard(
                  entry: entry,
                  formattedDate: _dateFormat.format(entry.createdAt.toLocal()),
                  onTap: () {
                    Navigator.of(context).push(
                      PlayfulPageRoute<void>(
                        builder: (_) => EntryDetailScreen(
                          entry: entry,
                          repository: widget.repository,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _VoiceRecordingCard extends StatefulWidget {
  const _VoiceRecordingCard({
    required this.entry,
    required this.formattedDate,
    required this.onOpen,
  });
  final EntryItem entry;
  final String formattedDate;
  final VoidCallback onOpen;

  @override
  State<_VoiceRecordingCard> createState() => _VoiceRecordingCardState();
}

class _VoiceRecordingCardState extends State<_VoiceRecordingCard> {
  final VoiceJournalService _voice = VoiceJournalService();
  bool _playing = false;
  bool _paused = false;
  Duration? _duration;

  @override
  void initState() {
    super.initState();
    final path = widget.entry.mediaPath;
    if (path != null) {
      _voice
          .duration(path)
          .then((value) {
            if (mounted) setState(() => _duration = value);
          })
          .catchError((Object _) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.entry.mediaPath;
    final savedName = path == null ? '' : p.basenameWithoutExtension(path);
    final title =
        savedName.isEmpty || savedName.contains('-') && savedName.length > 24
        ? 'Voice recording'
        : savedName;
    final hasTranscript =
        widget.entry.transcript.trim().isNotEmpty &&
        widget.entry.transcript.trim() != 'Voice note';
    return PlayfulCard(
      onTap: widget.onOpen,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconButton.filledTonal(
            tooltip: _playing && !_paused ? 'Pause playback' : 'Play recording',
            onPressed: path == null
                ? null
                : () async {
                    try {
                      if (!_playing) {
                        await _voice.play(path);
                        if (mounted) {
                          setState(() {
                            _playing = true;
                            _paused = false;
                          });
                        }
                      } else if (_paused) {
                        await _voice.resumePlayback();
                        if (mounted) setState(() => _paused = false);
                      } else {
                        await _voice.pausePlayback();
                        if (mounted) setState(() => _paused = true);
                      }
                    } catch (_) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Recording is missing or could not be decrypted.',
                          ),
                        ),
                      );
                    }
                  },
            icon: Icon(
              _playing && !_paused
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  '${widget.formattedDate}${_duration == null ? '' : ' · ${_duration!.inMinutes}:${(_duration!.inSeconds % 60).toString().padLeft(2, '0')}'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  hasTranscript
                      ? 'Transcript available'
                      : 'Transcript unavailable',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class _CalendarLink extends StatelessWidget {
  const _CalendarLink({
    required this.database,
    required this.entriesRepository,
    required this.workoutsRepository,
  });
  final AppDatabase database;
  final EntriesRepository entriesRepository;
  final WorkoutsRepository workoutsRepository;

  @override
  Widget build(BuildContext context) => PlayfulCard(
    onTap: () => Navigator.of(context).push(
      PlayfulPageRoute<void>(
        builder: (_) => ActivityCalendarScreen(
          database: database,
          entriesRepository: entriesRepository,
          workoutsRepository: workoutsRepository,
        ),
      ),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    child: const Row(
      children: [
        Icon(Icons.calendar_month_rounded),
        SizedBox(width: 10),
        Expanded(child: Text('Browse activity calendar')),
        Icon(Icons.chevron_right_rounded),
      ],
    ),
  );
}

class _AllFilterPill extends StatelessWidget {
  const _AllFilterPill({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: ShapeDecoration(
            color: selected ? AppPalette.charcoal : palette.card,
            shape: StadiumBorder(
              side: BorderSide(
                color: selected ? AppPalette.charcoal : palette.border,
                width: 1.2,
              ),
            ),
          ),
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

class _JournalSummaryBanner extends StatelessWidget {
  const _JournalSummaryBanner({
    required this.totalCount,
    required this.tagCounts,
  });

  final int totalCount;
  final Map<String, int> tagCounts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = totalCount == 1 ? 'entry' : 'entries';

    return Container(
      decoration: BoxDecoration(
        color: AppPalette.lime,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: AppPalette.charcoal.withValues(alpha: 0.14),
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned(
            right: -6,
            bottom: -10,
            child: PeekingFace(
              width: 108,
              height: 76,
              inkColor: AppPalette.charcoal,
            ),
          ),
          const Positioned(
            right: 98,
            top: 14,
            child: SparkleDoodle(size: 18, color: AppPalette.charcoal),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 102, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$totalCount $label saved locally',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: AppPalette.charcoal,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Stored privately in encrypted SQLite.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppPalette.charcoal.withValues(alpha: 0.78),
                  ),
                ),
                if (tagCounts.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final pair in tagCounts.entries)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: ShapeDecoration(
                            color: AppPalette.charcoal.withValues(alpha: 0.1),
                            shape: const StadiumBorder(),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: AppPalette.colorForTag(pair.key),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppPalette.charcoal,
                                    width: 0.8,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${pair.key} ${pair.value}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppPalette.charcoal,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyJournalState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CharacterCluster(scale: 0.88),
              const SizedBox(height: 20),
              Text(
                'No entries yet',
                style: theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Head over to the Capture tab to save your first private thought.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.inkMuted,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.entry,
    required this.formattedDate,
    required this.onTap,
  });

  final EntryItem entry;
  final String formattedDate;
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
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MoodCharacter(
            kind: characterForTag(primaryTag),
            size: 40,
            color: accent,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formattedDate,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.inkMuted,
                        ),
                      ),
                    ),
                    if (!entry.aiAllowed)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: palette.inkMuted,
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: ShapeDecoration(
                        color: AppPalette.softTint(accent, theme.brightness),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        entry.type.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: theme.brightness == Brightness.light
                              ? AppPalette.charcoal
                              : palette.ink,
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
                if (entry.tags.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final tag in entry.tags)
                        TagPill(label: tag, compact: true),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
