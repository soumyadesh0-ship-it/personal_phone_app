import 'package:drift/drift.dart' show Variable;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/app_palette.dart';
import '../../core/widgets/playful_widgets.dart';

const expenseNeeds = [
  'Food and groceries',
  'Transport',
  'Education and study',
  'Bills and essentials',
  'Health and personal care',
];
const expenseWants = [
  'Entertainment',
  'Leisure and outings',
  'Shopping',
  'Subscriptions',
  'Hobbies',
];

class ExpenseSummaryCard extends StatefulWidget {
  const ExpenseSummaryCard({super.key, required this.database});
  final AppDatabase database;
  @override
  State<ExpenseSummaryCard> createState() => _ExpenseSummaryCardState();
}

class _ExpenseSummaryCardState extends State<ExpenseSummaryCard> {
  int _today = 0;
  int _month = 0;
  List<(String, int)> _categories = const [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final month = DateTime(now.year, now.month, 1).millisecondsSinceEpoch;
    final tomorrow = DateTime(
      now.year,
      now.month,
      now.day + 1,
    ).millisecondsSinceEpoch;
    final nextMonth = DateTime(
      now.year,
      now.month + 1,
      1,
    ).millisecondsSinceEpoch;
    final totals = await widget.database
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN expense_date >= ? AND expense_date < ? THEN amount_minor ELSE 0 END),0) AS today, COALESCE(SUM(CASE WHEN expense_date >= ? AND expense_date < ? THEN amount_minor ELSE 0 END),0) AS month FROM expenses',
          variables: [
            Variable<int>(today),
            Variable<int>(tomorrow),
            Variable<int>(month),
            Variable<int>(nextMonth),
          ],
        )
        .getSingle();
    final categories = await widget.database
        .customSelect(
          'SELECT category,SUM(amount_minor) AS total FROM expenses WHERE expense_date >= ? AND expense_date < ? GROUP BY category ORDER BY total DESC LIMIT 3',
          variables: [Variable<int>(today), Variable<int>(tomorrow)],
        )
        .get();
    if (mounted) {
      setState(() {
        _today = totals.read<int>('today');
        _month = totals.read<int>('month');
        _categories = categories
            .map(
              (row) => (row.read<String>('category'), row.read<int>('total')),
            )
            .toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PlayfulCard(
      onTap: () async {
        await Navigator.of(context).push(
          PlayfulPageRoute<void>(
            builder: (_) => ExpensesScreen(database: widget.database),
          ),
        );
        await _load();
      },
      color: AppPalette.softTint(AppPalette.lime, theme.brightness),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Expense Tracker',
                  style: theme.textTheme.titleSmall,
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  await Navigator.of(context).push(
                    PlayfulPageRoute<void>(
                      builder: (_) => ExpensesScreen(
                        database: widget.database,
                        addImmediately: true,
                      ),
                    ),
                  );
                  await _load();
                },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add'),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _SummaryAmount(label: 'Today', amount: _today),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _SummaryAmount(label: 'This month', amount: _month),
              ),
            ],
          ),
          if (_categories.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final item in _categories)
              Text(
                '${item.$1} · ${_money(item.$2)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall,
              ),
          ],
          if (_categories.isEmpty)
            Text(
              'No expenses recorded today.',
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}

class _SummaryAmount extends StatelessWidget {
  const _SummaryAmount({required this.label, required this.amount});
  final String label;
  final int amount;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelSmall),
      Text(_money(amount), style: Theme.of(context).textTheme.titleMedium),
    ],
  );
}

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({
    super.key,
    required this.database,
    this.addImmediately = false,
  });
  final AppDatabase database;
  final bool addImmediately;
  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String _filter = 'Month';
  List<Map<String, Object?>> _items = const [];
  int _needs = 0;
  int _wants = 0;
  bool _loading = true;
  static final _dateLabel = DateFormat('d MMM yyyy');
  @override
  void initState() {
    super.initState();
    _load();
    if (widget.addImmediately) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _edit());
    }
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final rangeStart = switch (_filter) {
      'Day' => DateTime(now.year, now.month, now.day),
      'Week' => DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: now.weekday - 1)),
      _ => DateTime(now.year, now.month, 1),
    };
    final rows = await widget.database
        .customSelect(
          'SELECT * FROM expenses WHERE expense_date >= ? ORDER BY expense_date DESC,created_at DESC',
          variables: [Variable<int>(rangeStart.millisecondsSinceEpoch)],
        )
        .get();
    if (!mounted) return;
    final items = rows.map((r) => Map<String, Object?>.from(r.data)).toList();
    setState(() {
      _items = items;
      _needs = items
          .where((i) => i['kind'] == 'Needs')
          .fold(0, (sum, i) => sum + (i['amount_minor']! as int));
      _wants = items
          .where((i) => i['kind'] == 'Wants')
          .fold(0, (sum, i) => sum + (i['amount_minor']! as int));
      _loading = false;
    });
  }

  Future<void> _edit({Map<String, Object?>? existing}) async {
    final amount = TextEditingController(
      text: existing == null
          ? ''
          : ((existing['amount_minor']! as int) / 100).toStringAsFixed(2),
    );
    final description = TextEditingController(
      text: existing?['description'] as String? ?? '',
    );
    final category = TextEditingController(
      text: existing?['category'] as String? ?? '',
    );
    final note = TextEditingController(
      text: existing?['notes'] as String? ?? '',
    );
    var date = existing == null
        ? DateTime.now()
        : DateTime.fromMillisecondsSinceEpoch(existing['expense_date']! as int);
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          title: Text(existing == null ? 'Add expense' : 'Edit expense'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: amount,
                    autofocus: true,
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      prefixText: '₹ ',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 18,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: description,
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    decoration: const InputDecoration(
                      labelText: 'What was it for?',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Category',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final item in [...expenseNeeds, ...expenseWants])
                        ChoiceChip(
                          label: Text(item),
                          selected: category.text == item,
                          onSelected: (_) => update(() => category.text = item),
                        ),
                    ],
                  ),
                  TextField(
                    controller: category,
                    decoration: const InputDecoration(
                      labelText: 'Or enter a custom category',
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final selected = await showDatePicker(
                        context: context,
                        initialDate: date,
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now(),
                      );
                      if (selected != null) update(() => date = selected);
                    },
                    icon: const Icon(Icons.calendar_today_rounded),
                    label: Text(_dateLabel.format(date)),
                  ),
                  TextField(
                    controller: note,
                    maxLines: 2,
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
              onPressed: () {
                if ((double.tryParse(amount.text) ?? 0) > 0 &&
                    description.text.trim().isNotEmpty &&
                    category.text.trim().isNotEmpty) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (result != true) return;
    final minor = (double.parse(amount.text) * 100).round();
    final cleanCategory = category.text.trim();
    final kind = expenseNeeds.contains(cleanCategory) ? 'Needs' : 'Wants';
    final dateValue = DateTime(
      date.year,
      date.month,
      date.day,
    ).millisecondsSinceEpoch;
    if (existing == null) {
      await widget.database.customStatement(
        'INSERT INTO expenses(id,expense_date,amount_minor,description,category,kind,notes,created_at) VALUES(?,?,?,?,?,?,?,?)',
        [
          const Uuid().v4(),
          dateValue,
          minor,
          description.text.trim(),
          cleanCategory,
          kind,
          note.text.trim(),
          DateTime.now().millisecondsSinceEpoch,
        ],
      );
    } else {
      await widget.database.customStatement(
        'UPDATE expenses SET expense_date=?,amount_minor=?,description=?,category=?,kind=?,notes=? WHERE id=?',
        [
          dateValue,
          minor,
          description.text.trim(),
          cleanCategory,
          kind,
          note.text.trim(),
          existing['id'],
        ],
      );
    }
    await _load();
  }

  Future<void> _delete(Map<String, Object?> item) async {
    await widget.database.customStatement('DELETE FROM expenses WHERE id=?', [
      item['id'],
    ]);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoryTotals = <String, int>{};
    for (final item in _items) {
      final name = item['category']! as String;
      categoryTotals[name] =
          (categoryTotals[name] ?? 0) + (item['amount_minor']! as int);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Tracker'),
        actions: [
          IconButton(
            onPressed: _edit,
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add expense',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                PlayfulCard(
                  color: AppPalette.softTint(AppPalette.lime, theme.brightness),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SummaryAmount(label: 'Needs', amount: _needs),
                      ),
                      Expanded(
                        child: _SummaryAmount(label: 'Wants', amount: _wants),
                      ),
                      Expanded(
                        child: _SummaryAmount(
                          label: 'Total',
                          amount: _needs + _wants,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Day', label: Text('Day')),
                    ButtonSegment(value: 'Week', label: Text('Week')),
                    ButtonSegment(value: 'Month', label: Text('Month')),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (values) {
                    setState(() {
                      _filter = values.first;
                      _loading = true;
                    });
                    _load();
                  },
                ),
                const SizedBox(height: 16),
                Text('Category breakdown', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                if (categoryTotals.isEmpty)
                  const PlayfulCard(
                    child: Text('No expenses in this period yet.'),
                  )
                else
                  PlayfulCard(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      children: [
                        for (final entry in categoryTotals.entries) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Row(
                              children: [
                                Expanded(child: Text(entry.key)),
                                Text(_money(entry.value)),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: LinearProgressIndicator(
                                value:
                                    entry.value /
                                    categoryTotals.values.reduce(
                                      (a, b) => a > b ? a : b,
                                    ),
                                minHeight: 7,
                                backgroundColor:
                                    theme.colorScheme.surfaceContainerHighest,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Text('Recent expenses', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                if (_items.isEmpty)
                  PlayfulCard(
                    child: Text(
                      'No expenses recorded for this ${_filter.toLowerCase()}.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                else
                  for (final item in _items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: PlayfulCard(
                        padding: const EdgeInsets.all(13),
                        child: Row(
                          children: [
                            CircleAvatar(
                              child: Icon(
                                item['kind'] == 'Needs'
                                    ? Icons.shopping_basket_outlined
                                    : Icons.local_activity_outlined,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['description']! as String,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  Text(
                                    '${item['category']} · ${_dateLabel.format(DateTime.fromMillisecondsSinceEpoch(item['expense_date']! as int))}',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              _money(item['amount_minor']! as int),
                              style: theme.textTheme.titleSmall,
                            ),
                            PopupMenuButton<String>(
                              onSelected: (value) => value == 'edit'
                                  ? _edit(existing: item)
                                  : _delete(item),
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
    );
  }
}

String _money(int minor) => NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 2,
).format(minor / 100);
