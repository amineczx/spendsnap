import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/categories.dart';
import '../../../core/format/formatters.dart';
import '../../../core/widgets/image_viewer.dart';
import '../../../core/widgets/states.dart';
import '../data/expense.dart';
import '../data/expenses_repository.dart';

class ExpenseDetailPage extends StatefulWidget {
  const ExpenseDetailPage({super.key, required this.id});

  final int id;

  @override
  State<ExpenseDetailPage> createState() => _ExpenseDetailPageState();
}

class _ExpenseDetailPageState extends State<ExpenseDetailPage> {
  late final _repository = context.read<ExpensesRepository>();
  Expense? _expense;
  String? _error;
  Future<Uint8List>? _receipt;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final expense = await _repository.get(widget.id);
      if (mounted) _show(expense);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  void _show(Expense expense) => setState(() {
    _expense = expense;
    if (expense.hasReceipt) {
      _receipt ??= _repository.receipt(expense.id);
    }
  });

  Future<void> _edit() async {
    final updated = await context.push<Expense>(
      '/expenses/${widget.id}/edit',
      extra: _expense,
    );
    if (updated != null && mounted) _show(updated);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer la dépense ?'),
        content: const Text('Le reçu joint sera supprimé aussi.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _repository.delete(widget.id);
      if (!mounted) return;
      showMessage(context, 'Dépense supprimée');
      context.pop();
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expense = _expense;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dépense'),
        actions: [
          if (expense != null) ...[
            IconButton(
              tooltip: 'Modifier',
              onPressed: _edit,
              icon: const Icon(Icons.edit),
            ),
            IconButton(
              tooltip: 'Supprimer',
              onPressed: _delete,
              icon: const Icon(Icons.delete),
            ),
          ],
        ],
      ),
      body: _error != null
          ? MessageView.error(_error!, onAction: _load)
          : expense == null
          ? const Skeleton()
          : LayoutBuilder(
              builder: (context, constraints) => ListView(
                padding: pagePadding(constraints.maxWidth),
                children: _details(expense),
              ),
            ),
    );
  }

  List<Widget> _details(Expense expense) {
    final theme = Theme.of(context);
    return [
      Center(child: CategoryAvatar(expense.category)),
      const SizedBox(height: 12),
      Text(
        formatMoney(expense.amount, expense.currency),
        textAlign: TextAlign.center,
        style: theme.textTheme.headlineMedium,
      ),
      Text(
        expense.merchant,
        textAlign: TextAlign.center,
        style: theme.textTheme.titleMedium,
      ),
      const SizedBox(height: 16),
      Card(
        child: Column(
          children: [
            _Line(Icons.event, 'Date', formatDate(expense.date)),
            _Line(Icons.label, 'Catégorie', expense.category),
            if (expense.vat != null)
              _Line(
                Icons.percent,
                'TVA',
                formatMoney(expense.vat!, expense.currency),
              ),
            if (expense.note != null) _Line(Icons.notes, 'Note', expense.note!),
            _Line(
              Icons.input,
              'Saisie',
              expense.source == 'ocr' ? 'Reçu scanné' : 'Manuelle',
            ),
          ],
        ),
      ),
      if (_receipt != null) ...[
        const SizedBox(height: 12),
        FutureBuilder(
          future: _receipt,
          builder: (context, snapshot) => snapshot.hasData
              ? ReceiptThumbnail(snapshot.data!, height: 360)
              : snapshot.hasError
              ? const Center(child: Text('Image du reçu indisponible'))
              : const Center(child: CircularProgressIndicator()),
        ),
      ],
    ];
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) =>
      ListTile(leading: Icon(icon), title: Text(value), subtitle: Text(label));
}
