import 'package:drift/drift.dart' show Variable;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';

class MoodTracker extends StatefulWidget {
  const MoodTracker({super.key, required this.database});
  final AppDatabase database;
  @override
  State<MoodTracker> createState() => _MoodTrackerState();
}

class _MoodTrackerState extends State<MoodTracker> {
  static const _moods = [
    'Sad',
    'Anxious',
    'Frustrated',
    'Stressed',
    'Tired',
    'Neutral',
    'Calm',
    'Motivated',
    'Happy',
    'Excited',
  ];
  static const _labels = [
    'Not good',
    'Not good',
    'Not good',
    'Not good',
    'Not good',
    'Okay',
    'Great',
    'Great',
    'Awesome',
    'Awesome',
  ];
  static const _colors = [
    AppPalette.skyBlue,
    AppPalette.lavender,
    AppPalette.coral,
    AppPalette.lavender,
    AppPalette.skyBlue,
    AppPalette.yellow,
    AppPalette.lime,
    AppPalette.lime,
    AppPalette.yellow,
    AppPalette.coral,
  ];
  int _index = 5;
  bool _hasMood = false;
  String _notes = '';
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  int get _day => DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  ).millisecondsSinceEpoch;
  Future<void> _load() async {
    final rows = await widget.database
        .customSelect(
          'SELECT mood, notes FROM daily_moods WHERE mood_date = ? LIMIT 1',
          variables: [Variable<int>(_day)],
        )
        .get();
    if (!mounted) return;
    setState(() {
      if (rows.isNotEmpty) {
        final found = _moods.indexOf(rows.first.read<String>('mood'));
        if (found >= 0) _index = found;
        _notes = rows.first.read<String>('notes');
        _hasMood = true;
      }
      _loading = false;
    });
  }

  Future<void> _save() async {
    final mood = _moods[_index];
    final existing = await widget.database
        .customSelect(
          'SELECT id FROM daily_moods WHERE mood_date = ? LIMIT 1',
          variables: [Variable<int>(_day)],
        )
        .getSingleOrNull();
    final now = DateTime.now().millisecondsSinceEpoch;
    if (existing == null) {
      await widget.database.customStatement(
        'INSERT INTO daily_moods(id,mood_date,mood,notes,updated_at) VALUES(?,?,?,?,?)',
        [const Uuid().v4(), _day, mood, _notes, now],
      );
    } else {
      await widget.database.customStatement(
        'UPDATE daily_moods SET mood=?, notes=?, updated_at=? WHERE id=?',
        [mood, _notes, now, existing.read<String>('id')],
      );
    }
    if (mounted) setState(() => _hasMood = true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_loading) return const LinearProgressIndicator();
    return PlayfulCard(
      color: AppPalette.softTint(_colors[_index], theme.brightness),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'How was your day?',
                  style: theme.textTheme.titleSmall,
                ),
              ),
              IconButton(
                tooltip: 'Mood history',
                onPressed: () => Navigator.of(context).push(
                  PlayfulPageRoute<void>(
                    builder: (_) =>
                        MoodHistoryScreen(database: widget.database),
                  ),
                ),
                icon: const Icon(Icons.calendar_month_rounded, size: 19),
              ),
              TextButton.icon(
                onPressed: () async {
                  final controller = TextEditingController(text: _notes);
                  final value = await showDialog<String>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Mood notes'),
                      content: TextField(
                        controller: controller,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Anything you want to remember?',
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () =>
                              Navigator.pop(context, controller.text),
                          child: const Text('Save'),
                        ),
                      ],
                    ),
                  );
                  if (value != null) {
                    _notes = value.trim();
                    await _save();
                  }
                },
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                label: Text(_notes.isEmpty ? 'Note' : 'Edit note'),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CustomPaint(
                size: const Size(50, 46),
                painter: _MoodBlobPainter(_index, _colors[_index]),
              ),
              const SizedBox(width: 10),
              Text(
                _labels[_index],
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            value: _index.toDouble(),
            min: 0,
            max: 9,
            divisions: 9,
            activeColor: theme.colorScheme.primary,
            onChanged: (value) => setState(() => _index = value.round()),
            onChangeEnd: (_) => _save(),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Not good', style: theme.textTheme.labelSmall),
              Text('Okay', style: theme.textTheme.labelSmall),
              Text('Awesome', style: theme.textTheme.labelSmall),
            ],
          ),
          if (_hasMood) const SizedBox(height: 2),
        ],
      ),
    );
  }
}

class _MoodBlobPainter extends CustomPainter {
  const _MoodBlobPainter(this.index, this.color);
  final int index;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shape = switch (index) {
      0 =>
        Path()
          ..moveTo(w * .5, h * .04)
          ..cubicTo(w * .12, h * .02, w * .02, h * .3, w * .08, h * .62)
          ..cubicTo(w * .12, h * .96, w * .39, h * .98, w * .57, h * .91)
          ..cubicTo(w * .9, h * .8, w * .96, h * .54, w * .83, h * .25)
          ..cubicTo(w * .75, h * .08, w * .68, h * .06, w * .5, h * .04)
          ..close(),
      1 =>
        Path()
          ..moveTo(w * .48, h * .03)
          ..cubicTo(w * .65, h * .13, w * .92, h * .02, w * .93, h * .35)
          ..cubicTo(w * .98, h * .65, w * .79, h * .95, w * .49, h * .94)
          ..cubicTo(w * .16, h * .98, w * .03, h * .78, w * .08, h * .48)
          ..cubicTo(w * .12, h * .19, w * .31, h * .08, w * .48, h * .03)
          ..close(),
      2 =>
        Path()
          ..moveTo(w * .48, h * .04)
          ..cubicTo(w * .7, h * .08, w * .78, h * .16, w * .88, h * .35)
          ..cubicTo(w * 1.02, h * .63, w * .79, h * .91, w * .52, h * .96)
          ..cubicTo(w * .26, h * .99, w * .03, h * .79, w * .08, h * .49)
          ..cubicTo(w * .1, h * .25, w * .28, h * .05, w * .48, h * .04)
          ..close(),
      3 =>
        Path()
          ..moveTo(w * .53, h * .02)
          ..cubicTo(w * .76, h * .02, w * .98, h * .2, w * .88, h * .4)
          ..cubicTo(w * 1.02, h * .61, w * .79, h * .94, w * .51, h * .9)
          ..cubicTo(w * .25, h * 1.03, w * .03, h * .77, w * .12, h * .53)
          ..cubicTo(w * .01, h * .29, w * .28, h * .06, w * .53, h * .02)
          ..close(),
      4 =>
        Path()
          ..moveTo(w * .5, h * .08)
          ..cubicTo(w * .82, h * .05, w * .94, h * .26, w * .9, h * .52)
          ..cubicTo(w * .89, h * .79, w * .72, h * .95, w * .48, h * .91)
          ..cubicTo(w * .23, h * .94, w * .08, h * .78, w * .1, h * .52)
          ..cubicTo(w * .07, h * .25, w * .23, h * .1, w * .5, h * .08)
          ..close(),
      5 =>
        Path()
          ..moveTo(w * .5, h * .02)
          ..cubicTo(w * .74, h * .04, w * .94, h * .18, w * .9, h * .43)
          ..cubicTo(w * .97, h * .69, w * .78, h * .94, w * .5, h * .95)
          ..cubicTo(w * .23, h * .96, w * .04, h * .77, w * .1, h * .51)
          ..cubicTo(w * .03, h * .25, w * .25, h * .02, w * .5, h * .02)
          ..close(),
      6 =>
        Path()
          ..moveTo(w * .48, h * .05)
          ..cubicTo(w * .68, h * .01, w * .88, h * .12, w * .9, h * .36)
          ..cubicTo(w * .98, h * .6, w * .83, h * .9, w * .55, h * .94)
          ..cubicTo(w * .29, h * .99, w * .06, h * .78, w * .1, h * .51)
          ..cubicTo(w * .1, h * .25, w * .25, h * .08, w * .48, h * .05)
          ..close(),
      7 =>
        Path()
          ..moveTo(w * .5, h * .03)
          ..cubicTo(w * .7, h * .13, w * .92, h * .05, w * .91, h * .35)
          ..cubicTo(w * .99, h * .57, w * .8, h * .84, w * .59, h * .92)
          ..cubicTo(w * .3, h * 1.02, w * .08, h * .78, w * .1, h * .52)
          ..cubicTo(w * .05, h * .26, w * .3, h * .1, w * .5, h * .03)
          ..close(),
      8 =>
        Path()
          ..moveTo(w * .48, h * .02)
          ..cubicTo(w * .69, h * .03, w * .9, h * .16, w * .9, h * .39)
          ..cubicTo(w * 1.01, h * .62, w * .77, h * .94, w * .5, h * .93)
          ..cubicTo(w * .27, h * .96, w * .06, h * .79, w * .08, h * .55)
          ..cubicTo(w * .03, h * .28, w * .24, h * .04, w * .48, h * .02)
          ..close(),
      _ =>
        Path()
          ..moveTo(w * .49, h * .03)
          ..cubicTo(w * .74, h * .04, w * .91, h * .15, w * .86, h * .39)
          ..cubicTo(w * .99, h * .58, w * .81, h * .9, w * .55, h * .96)
          ..cubicTo(w * .31, h * .98, w * .05, h * .81, w * .11, h * .54)
          ..cubicTo(w * .02, h * .29, w * .27, h * .05, w * .49, h * .03)
          ..close(),
    };
    canvas.drawPath(shape, Paint()..color = color);
    final eye = Paint()..color = AppPalette.charcoal;
    final eyeY = index == 4 ? h * .46 : h * .41;
    final eyeSize = index == 9 ? 2.8 : 2.2;
    canvas.drawCircle(Offset(w * .34, eyeY), eyeSize, eye);
    canvas.drawCircle(Offset(w * .66, eyeY), eyeSize, eye);
    final mouth = Paint()
      ..color = AppPalette.charcoal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    final path = Path()..moveTo(w * .36, h * .69);
    if (index < 5) {
      path.cubicTo(
        w * .42,
        h * (index == 4 ? .67 : .58),
        w * .58,
        h * (index == 4 ? .67 : .58),
        w * .64,
        h * .69,
      );
    } else if (index == 5) {
      path.lineTo(w * .64, h * .69);
    } else {
      path.cubicTo(
        w * .42,
        h * (index == 9 ? .9 : .81),
        w * .58,
        h * (index == 9 ? .9 : .81),
        w * .64,
        h * .69,
      );
    }
    canvas.drawPath(path, mouth);
  }

  @override
  bool shouldRepaint(covariant _MoodBlobPainter old) =>
      old.index != index || old.color != color;
}

class MoodHistoryScreen extends StatefulWidget {
  const MoodHistoryScreen({super.key, required this.database});
  final AppDatabase database;
  @override
  State<MoodHistoryScreen> createState() => _MoodHistoryScreenState();
}

class _MoodHistoryScreenState extends State<MoodHistoryScreen> {
  List<Map<String, Object?>> _rows = const [];
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await widget.database
        .customSelect(
          'SELECT id,mood_date,mood,notes FROM daily_moods ORDER BY mood_date DESC',
        )
        .get();
    if (mounted) {
      setState(() {
        _rows = rows.map((row) => Map<String, Object?>.from(row.data)).toList();
        _loading = false;
      });
    }
  }

  Future<void> _edit(Map<String, Object?> item) async {
    var mood = item['mood']! as String;
    final note = TextEditingController(text: item['notes']! as String);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(
            DateFormat('EEE, d MMM yyyy').format(
              DateTime.fromMillisecondsSinceEpoch(item['mood_date']! as int),
            ),
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      for (final option in _MoodTrackerState._moods)
                        ChoiceChip(
                          label: Text(option),
                          selected: mood == option,
                          onSelected: (_) => update(() => mood = option),
                        ),
                    ],
                  ),
                  TextField(
                    controller: note,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      await widget.database.customStatement(
        'UPDATE daily_moods SET mood=?,notes=?,updated_at=? WHERE id=?',
        [
          mood,
          note.text.trim(),
          DateTime.now().millisecondsSinceEpoch,
          item['id'],
        ],
      );
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Mood history')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _rows.isEmpty
        ? const Center(child: Text('Your saved moods will appear here.'))
        : ListView(
            padding: const EdgeInsets.all(18),
            children: [
              for (final item in _rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PlayfulCard(
                    onTap: () => _edit(item),
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Icon(Icons.mood_rounded),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat('EEEE, d MMM yyyy').format(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    item['mood_date']! as int,
                                  ),
                                ),
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(item['mood']! as String),
                              if ((item['notes']! as String).isNotEmpty)
                                Text(
                                  item['notes']! as String,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                        const Icon(Icons.edit_outlined, size: 18),
                      ],
                    ),
                  ),
                ),
            ],
          ),
  );
}
