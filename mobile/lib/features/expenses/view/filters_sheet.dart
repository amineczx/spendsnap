import 'package:flutter/material.dart';

import '../../../core/categories.dart';
import '../../../core/format/formatters.dart';
import '../data/expense_filters.dart';

/// Returns the chosen filters, or null when the sheet is dismissed.
Future<ExpenseFilters?> showFiltersSheet(
  BuildContext context,
  ExpenseFilters filters,
) => showModalBottomSheet<ExpenseFilters>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  constraints: const BoxConstraints(maxWidth: 640),
  builder: (_) => _FiltersSheet(filters),
);

class _FiltersSheet extends StatefulWidget {
  const _FiltersSheet(this.initial);

  final ExpenseFilters initial;

  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  final _form = GlobalKey<FormState>();
  late DateTime? _from = widget.initial.dateFrom;
  late DateTime? _to = widget.initial.dateTo;
  late String? _category = widget.initial.category;
  late final _min = TextEditingController(
    text: formatAmountInput(widget.initial.minAmount),
  );
  late final _max = TextEditingController(
    text: formatAmountInput(widget.initial.maxAmount),
  );

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _period(DateTime? from, DateTime? to) => setState(() {
    _from = from;
    _to = to;
  });

  Future<void> _customPeriod() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      initialDateRange: _from != null && _to != null
          ? DateTimeRange(start: _from!, end: _to!)
          : null,
    );
    if (range != null && mounted) _period(range.start, range.end);
  }

  String? _check(String? text) =>
      (text ?? '').trim().isEmpty || parseAmount(text!) != null
      ? null
      : 'Montant invalide';

  void _apply() {
    if (!_form.currentState!.validate()) return;
    var min = parseAmount(_min.text);
    var max = parseAmount(_max.text);
    if (min != null && max != null && min > max) (min, max) = (max, min);
    Navigator.pop(
      context,
      ExpenseFilters(
        query: widget.initial.query,
        dateFrom: _from,
        dateTo: _to,
        category: _category,
        minAmount: min,
        maxAmount: max,
      ),
    );
  }

  Widget _amountField(String label, TextEditingController controller) =>
      Expanded(
        child: TextFormField(
          controller: controller,
          validator: _check,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final presets = [
      ('Ce mois', DateTime(now.year, now.month), dateOnly(now)),
      (
        'Mois dernier',
        DateTime(now.year, now.month - 1),
        DateTime(now.year, now.month, 0),
      ),
      ('3 mois', DateTime(now.year, now.month - 2), dateOnly(now)),
    ];
    final custom =
        _from != null && !presets.any((p) => p.$2 == _from && p.$3 == _to);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Période', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (label, from, to) in presets)
                  ChoiceChip(
                    label: Text(label),
                    selected: _from == from && _to == to,
                    onSelected: (selected) =>
                        _period(selected ? from : null, selected ? to : null),
                  ),
                ChoiceChip(
                  label: Text(
                    custom
                        ? '${formatDate(_from!)} – ${formatDate(_to!)}'
                        : 'Personnalisée…',
                  ),
                  selected: custom,
                  onSelected: (_) => _customPeriod(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Catégorie', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in Category.all)
                  ChoiceChip(
                    avatar: Icon(category.icon, color: category.color(context)),
                    showCheckmark: false,
                    label: Text(category.name),
                    selected: _category == category.name,
                    onSelected: (selected) => setState(
                      () => _category = selected ? category.name : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _amountField('Montant min', _min),
                const SizedBox(width: 12),
                _amountField('Montant max', _max),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _apply, child: const Text('Appliquer')),
            TextButton(
              onPressed: () => Navigator.pop(
                context,
                ExpenseFilters(query: widget.initial.query),
              ),
              child: const Text('Réinitialiser'),
            ),
          ],
        ),
      ),
    );
  }
}
