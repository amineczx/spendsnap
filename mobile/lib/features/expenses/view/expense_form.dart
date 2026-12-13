import 'package:flutter/material.dart';

import '../../../core/categories.dart';
import '../../../core/format/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../data/expense.dart';

/// How much the OCR can be trusted on one field.
enum ConfidenceLevel {
  high('Lecture fiable', Icons.check_circle),
  medium('À vérifier', Icons.error),
  low('Non lu, à compléter', Icons.cancel);

  const ConfidenceLevel(this.label, this.icon);

  final String label;
  final IconData icon;

  static ConfidenceLevel of(double score) => score >= 0.8
      ? high
      : score >= 0.5
      ? medium
      : low;

  Color color(BuildContext context) => switch (this) {
    high => AppColors.good(context),
    medium => AppColors.warning(context),
    low => AppColors.critical(context),
  };
}

/// Fields of an expense, used to add, edit and check a scanned receipt.
class ExpenseForm extends StatefulWidget {
  const ExpenseForm({
    super.key,
    required this.onSubmit,
    this.merchant,
    this.amount,
    this.vat,
    this.currency = 'MAD',
    this.date,
    this.category = 'Autre',
    this.note,
    this.source = 'manual',
    this.ocrText,
    this.confidence,
    this.submitting = false,
    this.submitLabel = 'Enregistrer',
  });

  final ValueChanged<ExpenseDraft> onSubmit;
  final String? merchant;
  final double? amount;
  final double? vat;
  final String currency;
  final DateTime? date;
  final String category;
  final String? note;
  final String source;
  final String? ocrText;

  /// Scores by field name of the API; null hides the indicators.
  final Map<String, double>? confidence;
  final bool submitting;
  final String submitLabel;

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  static const _maxAmount = 99999999.99;

  final _form = GlobalKey<FormState>();
  late final _merchant = TextEditingController(text: widget.merchant);
  late final _amount = TextEditingController(
    text: formatAmountInput(widget.amount),
  );
  late final _vat = TextEditingController(text: formatAmountInput(widget.vat));
  late final _currency = TextEditingController(text: widget.currency);
  late final _note = TextEditingController(text: widget.note);
  late DateTime _date = dateOnly(widget.date ?? DateTime.now());
  late final _dateText = TextEditingController(text: formatDate(_date));
  late String _category = Category.of(widget.category).name;

  @override
  void dispose() {
    for (final controller in [
      _merchant, _amount, _vat, _currency, _note, _dateText, //
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = picked);
    _dateText.text = formatDate(picked);
  }

  String? _checkAmount(String? text, {required bool required}) {
    final value = (text ?? '').trim();
    if (value.isEmpty) return required ? 'Entrez le montant' : null;
    final amount = parseAmount(value);
    if (amount == null) return 'Montant invalide';
    if (required && amount < 0.01) return 'Le montant doit être positif';
    if (amount > _maxAmount) return 'Montant trop grand';
    return null;
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final note = _note.text.trim();
    widget.onSubmit(
      ExpenseDraft(
        merchant: _merchant.text.trim(),
        amount: parseAmount(_amount.text)!,
        date: _date,
        category: _category,
        currency: _currency.text.trim().toUpperCase(),
        vat: parseAmount(_vat.text),
        note: note.isEmpty ? null : note,
        source: widget.source,
        ocrText: widget.ocrText,
        confidence: widget.confidence,
      ),
    );
  }

  InputDecoration _decoration(String label, IconData icon, [String? field]) {
    final scores = widget.confidence;
    final level = scores == null || field == null
        ? null
        : ConfidenceLevel.of(scores[field] ?? 0);
    final color = level?.color(context);
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixIcon: level == null
          ? null
          : Icon(level.icon, color: color, semanticLabel: level.label),
      helperText: level?.label,
      helperStyle: TextStyle(color: color),
      enabledBorder: level == null
          ? null
          : OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: color!, width: 1.5),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('merchant'),
            controller: _merchant,
            textCapitalization: TextCapitalization.words,
            maxLength: 120,
            decoration: _decoration(
              'Marchand',
              Icons.store,
              'merchant',
            ).copyWith(counterText: ''),
            validator: (value) =>
                (value ?? '').trim().isEmpty ? 'Entrez le marchand' : null,
          ),
          gap,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  key: const Key('amount'),
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _decoration('Montant', Icons.payments, 'total'),
                  validator: (value) => _checkAmount(value, required: true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextFormField(
                  key: const Key('currency'),
                  controller: _currency,
                  textCapitalization: TextCapitalization.characters,
                  decoration: _decoration(
                    'Devise',
                    Icons.currency_exchange,
                    'currency',
                  ),
                  validator: (value) =>
                      RegExp(r'^[A-Za-z]{3}$').hasMatch((value ?? '').trim())
                      ? null
                      : '3 lettres',
                ),
              ),
            ],
          ),
          gap,
          TextFormField(
            key: const Key('date'),
            controller: _dateText,
            readOnly: true,
            onTap: _pickDate,
            decoration: _decoration('Date', Icons.event, 'date'),
          ),
          gap,
          DropdownButtonFormField<String>(
            key: const Key('category'),
            initialValue: _category,
            isExpanded: true,
            decoration: _decoration('Catégorie', Icons.label, 'category'),
            items: [
              for (final category in Category.all)
                DropdownMenuItem(
                  value: category.name,
                  child: Text(category.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) => _category = value!,
          ),
          gap,
          TextFormField(
            key: const Key('vat'),
            controller: _vat,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: _decoration('TVA (facultatif)', Icons.percent, 'vat'),
            validator: (value) => _checkAmount(value, required: false),
          ),
          gap,
          TextFormField(
            key: const Key('note'),
            controller: _note,
            maxLength: 500,
            minLines: 1,
            maxLines: 3,
            decoration: _decoration('Note (facultatif)', Icons.notes),
          ),
          gap,
          FilledButton.icon(
            onPressed: widget.submitting ? null : _submit,
            icon: widget.submitting
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Icon(Icons.check),
            label: Text(widget.submitLabel),
          ),
        ],
      ),
    );
  }
}
