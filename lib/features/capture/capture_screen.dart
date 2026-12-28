import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/database/entries_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/mood_character.dart';
import '../../core/widgets/playful_widgets.dart';
import 'voice_journal_service.dart';

/// Text capture screen matching `docs/spec.md` sections 8.1 and 12,
/// redesigned with rounded pastel cards and geometric buddy illustrations.
class CaptureScreen extends StatefulWidget {
  const CaptureScreen({super.key, required this.repository});

  final EntriesRepository repository;

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  final VoiceJournalService _voice = VoiceJournalService();
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _peopleController = TextEditingController();
  final Set<String> _selectedTags = {};

  bool _aiAllowed = false;
  bool _isSaving = false;
  bool _recording = false;
  bool _paused = false;
  bool _playingPreview = false;
  String? _audioPath;
  final Stopwatch _recordingClock = Stopwatch();
  Timer? _recordingTicker;
  Duration _recordingElapsed = Duration.zero;
  String _transcriptionStatus = 'not_started';

  @override
  void dispose() {
    _recordingTicker?.cancel();
    if (!_isSaving && _audioPath != null) {
      unawaited(
        _discardUnsavedRecording(_audioPath!, wasRecording: _recording),
      );
    }
    _voice.stopListeningForTranscript();
    _textController.dispose();
    _peopleController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _voice.listenForTranscript(
      (text) {
        if (!mounted) return;
        setState(() {
          final current = _textController.text.trim();
          if (current.isEmpty) {
            _textController.text = text;
          } else if (!current.endsWith(text)) {
            _textController.text = '$current $text';
          }
        });
      },
      onStatus: (status) {
        if (!mounted) return;
        setState(() => _transcriptionStatus = status);
      },
    );
  }

  Future<void> _startRecording() async {
    try {
      final granted = await _voice.requestMicrophone();
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Microphone permission is needed to record a voice entry.',
              ),
            ),
          );
        }
        return;
      }
      final path = await _voice.newRecordingPath();
      final started = await _voice.start(path);
      if (!started) {
        throw StateError('Android could not start the microphone recorder.');
      }
      if (!mounted) return;
      setState(() {
        _audioPath = path;
        _recording = true;
        _paused = false;
        _recordingElapsed = Duration.zero;
        _transcriptionStatus = 'transcribing';
      });
      _recordingClock
        ..reset()
        ..start();
      _recordingTicker?.cancel();
      _recordingTicker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() => _recordingElapsed = _recordingClock.elapsed);
        }
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start voice capture: $error')),
        );
      }
    }
  }

  Future<void> _pauseOrResumeRecording() async {
    if (_paused) {
      await _voice.resume();
      _recordingClock.start();
    } else {
      await _voice.pause();
      _recordingClock.stop();
      _recordingElapsed = _recordingClock.elapsed;
    }
    if (mounted) setState(() => _paused = !_paused);
  }

  Future<void> _stopRecording() async {
    final path = await _voice.stop();
    _recordingClock.stop();
    _recordingTicker?.cancel();
    final stoppedPath = path ?? _audioPath;
    String? protectedPath = stoppedPath;
    if (stoppedPath != null) {
      try {
        protectedPath = await _voice.encrypt(stoppedPath);
        if (protectedPath != null && protectedPath != stoppedPath) {
          await _voice.deleteFile(stoppedPath);
        }
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not secure recording: $error')),
          );
        }
      }
    }
    if (mounted) {
      setState(() {
        _recording = false;
        _paused = false;
        _audioPath = protectedPath ?? stoppedPath;
        _recordingElapsed = _recordingClock.elapsed;
      });
    }
  }

  Future<void> _discardUnsavedRecording(
    String path, {
    required bool wasRecording,
  }) async {
    if (wasRecording) await _voice.stop();
    try {
      final protectedPath = await _voice.encrypt(path);
      await _voice.deleteFile(path);
      // An unsaved capture remains private and encrypted if the view is left.
      // Its encrypted orphan can be removed by Android's app-data cleanup.
      if (protectedPath == null) return;
    } catch (_) {
      // Keep the original rather than risk losing a recording if encryption
      // fails during an interrupted capture.
    }
  }

  String get _elapsedLabel {
    final seconds = _recordingElapsed.inSeconds;
    return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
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
    if ((text.isEmpty && _audioPath == null) || _isSaving) return;

    setState(() => _isSaving = true);

    try {
      final audioPath = _audioPath;
      if (audioPath == null) {
        await widget.repository.addTextEntry(
          transcript: text,
          tags: _selectedTags.toList(growable: false),
          people: _parsePeople(_peopleController.text),
          aiAllowed: _aiAllowed,
        );
      } else {
        final encryptedPath = await _voice.encrypt(audioPath);
        if (encryptedPath == null) {
          throw StateError('Could not encrypt the voice recording.');
        }
        final saved = await widget.repository.addAudioEntry(
          transcript: text.isEmpty ? 'Voice note' : text,
          mediaPath: encryptedPath,
          tags: _selectedTags.toList(growable: false),
          people: _parsePeople(_peopleController.text),
        );
        final status = text.isNotEmpty
            ? 'available'
            : (_transcriptionStatus == 'transcribing' ||
                      _transcriptionStatus == 'not_started'
                  ? 'failed'
                  : _transcriptionStatus);
        await widget.repository.setAudioTranscriptionStatus(saved.id, status);
        if (encryptedPath != audioPath) {
          await _voice.deleteFile(audioPath);
        }
      }

      if (!mounted) return;
      _textController.clear();
      _peopleController.clear();
      _audioPath = null;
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
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save entry: $e')));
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
    final canSave =
        (_textController.text.trim().isNotEmpty || _audioPath != null) &&
        !_isSaving;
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
          PlayfulCard(
            color: AppPalette.softTint(AppPalette.coral, brightness),
            borderColor: AppPalette.coral.withValues(alpha: 0.5),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                if (_recording)
                  const Icon(
                    Icons.fiber_manual_record_rounded,
                    color: AppPalette.coral,
                    size: 18,
                  )
                else
                  const Icon(Icons.mic_none_rounded, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _recording
                            ? (_paused
                                  ? 'Recording paused'
                                  : 'Recording voice note')
                            : _audioPath == null
                            ? 'Voice journal'
                            : 'Voice recording ready',
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        _recording
                            ? _elapsedLabel
                            : _audioPath == null
                            ? 'Audio stays on this phone. On-device transcription appears here when available.'
                            : _transcriptionStatus == 'unavailable'
                            ? 'Recording saved locally. On-device speech recognition is unavailable on this device.'
                            : _transcriptionStatus == 'no_speech'
                            ? 'No speech was detected. You can still save the audio and add text below.'
                            : _transcriptionStatus == 'failed'
                            ? 'Transcription failed. You can save the audio and add text below.'
                            : _transcriptionStatus == 'available'
                            ? 'Transcript available. Review or edit it below before saving.'
                            : 'Transcription may take a moment. Review the text below before saving.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (_recording) ...[
                  IconButton(
                    onPressed: _pauseOrResumeRecording,
                    tooltip: _paused ? 'Resume recording' : 'Pause recording',
                    icon: Icon(
                      _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    ),
                  ),
                  IconButton(
                    onPressed: _stopRecording,
                    tooltip: 'Stop recording',
                    icon: const Icon(Icons.stop_circle_rounded),
                  ),
                ] else if (_audioPath == null)
                  IconButton.filled(
                    onPressed: _startRecording,
                    tooltip: 'Start voice recording',
                    icon: const Icon(Icons.mic_rounded),
                  )
                else
                  IconButton(
                    onPressed: () async {
                      if (_playingPreview) {
                        await _voice.stopPlayback();
                      } else {
                        await _voice.play(_audioPath!);
                      }
                      if (mounted) {
                        setState(() => _playingPreview = !_playingPreview);
                      }
                    },
                    tooltip: _playingPreview
                        ? 'Stop preview'
                        : 'Play recording',
                    icon: Icon(
                      _playingPreview
                          ? Icons.stop_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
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
