import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/planner_repository.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';
import 'calendar_service.dart';

/// Android CalendarContract integration screen (no OAuth).
/// Reads busy events and writes `[Block] <task>` ONLY after user confirmation.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.database});

  final AppDatabase database;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final CalendarService _calendar = CalendarService();
  late final PlannerRepository _repo;
  bool _hasPermission = false;
  List<SyncedCalendarInfo> _calendars = const [];
  List<CalendarEventItem> _events = const [];
  String? _selectedCalendarId;
  bool _loading = true;

  static final _timeFmt = DateFormat('EEE d MMM · h:mm a');

  @override
  void initState() {
    super.initState();
    _repo = PlannerRepository(widget.database);
    _load();
  }

  Future<void> _load() async {
    final perm = await _calendar.hasPermissions();
    final savedCal = await _repo.getSetting('selected_calendar_id');
    if (!perm) {
      if (mounted) setState(() { _hasPermission = false; _loading = false; });
      return;
    }
    final cals = await _calendar.listCalendars();
    final now = DateTime.now();
    final events = await _calendar.readEvents(
      start: DateTime(now.year, now.month, now.day),
      end: now.add(const Duration(days: 7)),
    );
    if (mounted) {
      setState(() {
        _hasPermission = true;
        _calendars = cals;
        _events = events;
        _selectedCalendarId = savedCal ?? cals.where((c) => c.writable).firstOrNull?.id;
        _loading = false;
      });
    }
  }

  Future<void> _requestPerm() async {
    final granted = await _calendar.requestPermissions();
    if (granted) await _load();
  }

  Future<void> _confirmAndWriteBlock() async {
    final calId = _selectedCalendarId;
    if (calId == null) return;
    final titleCtrl = TextEditingController();
    var start = DateTime.now().add(const Duration(hours: 1));
    var end = start.add(const Duration(minutes: 45));

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm calendar block'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Task title'),
            ),
            const SizedBox(height: 8),
            Text(
              'Will write "[Block] <task>" from ${_timeFmt.format(start)} for 45 min.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Write block')),
        ],
      ),
    );
    if (confirm == true && titleCtrl.text.trim().isNotEmpty) {
      final eventId = await _calendar.writeConfirmedBlock(
        calendarId: calId,
        taskTitle: titleCtrl.text.trim(),
        start: start,
        end: end,
      );
      if (eventId != null) {
        await _repo.addBlock(
          title: titleCtrl.text.trim(),
          track: 'Study',
          startAt: start,
          endAt: end,
          calendarEventId: eventId,
        );
      }
      await _load();
    }
    titleCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar'),
        actions: [
          if (_hasPermission)
            IconButton(onPressed: _load, tooltip: 'Refresh', icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : !_hasPermission
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: PlayfulCard(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Calendar permission needed', style: theme.textTheme.titleMedium),
                          const SizedBox(height: 8),
                          const Text(
                            'Uses Android CalendarContract (no OAuth) to read busy time and write confirmed [Block] events.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          PillActionButton(
                            label: 'Grant calendar access',
                            icon: Icons.calendar_today_rounded,
                            onPressed: _requestPerm,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCalendarId,
                      decoration: const InputDecoration(labelText: 'Target calendar for blocks'),
                      items: [
                        for (final c in _calendars.where((c) => c.writable))
                          DropdownMenuItem(value: c.id, child: Text('${c.name} (${c.account})')),
                      ],
                      onChanged: (v) async {
                        if (v != null) {
                          await _repo.setSetting('selected_calendar_id', v);
                          setState(() => _selectedCalendarId = v);
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    PillActionButton(
                      label: 'Add confirmed [Block]',
                      icon: Icons.add_rounded,
                      onPressed: _confirmAndWriteBlock,
                    ),
                    const SizedBox(height: 18),
                    Text('Busy events (next 7 days)', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    if (_events.isEmpty)
                      const PlayfulCard(child: Text('No events found in the next 7 days.'))
                    else
                      for (final ev in _events) ...[
                        PlayfulCard(
                          color: AppPalette.softTint(AppPalette.yellow, theme.brightness),
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(ev.title, style: theme.textTheme.titleSmall),
                              Text('${_timeFmt.format(ev.start)} – ${DateFormat('h:mm a').format(ev.end)}', style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
    );
  }
}
