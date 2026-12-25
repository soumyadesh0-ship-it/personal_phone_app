import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/entries_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';
import 'entry_detail_screen.dart';

/// Displays real entries loaded directly from the encrypted Drift database.
class JournalScreen extends StatelessWidget {
  const JournalScreen({
    super.key,
    required this.repository,
  });

  final EntriesRepository repository;

  static final DateFormat _dateFormat = DateFormat('d MMM yyyy · h:mm a');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = AppColors.of(context);

    return StreamBuilder<List<EntryItem>>(
      stream: repository.watchAllEntries(),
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
                  style: theme.textTheme.bodyMedium?.copyWith(color: palette.ink),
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

        final entries = snapshot.data!;
        if (entries.isEmpty) {
          return _EmptyJournalState();
        }

        // Count real tags from saved entries for the playful summary dots.
        final tagCounts = <String, int>{};
        for (final entry in entries) {
          for (final tag in entry.tags) {
            tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
          }
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          itemCount: entries.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == 0) {
              return _JournalSummaryBanner(
                totalCount: entries.length,
                tagCounts: tagCounts,
              );
            }

            final entry = entries[index - 1];
            return _EntryCard(
              entry: entry,
              formattedDate: _dateFormat.format(entry.createdAt.toLocal()),
              onTap: () {
                Navigator.of(context).push(
                  PlayfulPageRoute<void>(
                    builder: (_) => EntryDetailScreen(
                      entry: entry,
                      repository: repository,
                    ),
                  ),
                );
              },
            );
          },
        );
      },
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
      margin: const EdgeInsets.only(bottom: 4),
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
                        TagPill(
                          label: tag,
                          compact: true,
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
