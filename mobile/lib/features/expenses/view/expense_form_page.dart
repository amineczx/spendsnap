import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/widgets/states.dart';
import '../data/expense.dart';
import '../data/expenses_repository.dart';
import 'expense_form.dart';

/// Manual entry, or edition when an [id] is given.
class ExpenseFormPage extends StatefulWidget {
  const ExpenseFormPage({super.key, this.id, this.expense});

  final int? id;
  final Expense? expense;

  @override
  State<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends State<ExpenseFormPage> {
  late Expense? _expense = widget.expense;
  String? _loadError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.id != null && _expense == null) _load();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final expense = await context.read<ExpensesRepository>().get(widget.id!);
      if (mounted) setState(() => _expense = expense);
    } on ApiException catch (error) {
      if (mounted) setState(() => _loadError = error.message);
    }
  }

  Future<void> _save(ExpenseDraft draft) async {
    setState(() => _saving = true);
    final repository = context.read<ExpensesRepository>();
    try {
      final saved = widget.id == null
          ? await repository.create(draft)
          : await repository.update(widget.id!, draft);
      if (!mounted) return;
      showMessage(context, 'Dépense enregistrée');
      context.pop(saved);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expense = _expense;
    final Widget body;
    if (_loadError != null) {
      body = MessageView.error(_loadError!, onAction: _load);
    } else if (widget.id != null && expense == null) {
      body = const Skeleton();
    } else {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ContentWidth(
          maxWidth: 560,
          child: ExpenseForm(
            merchant: expense?.merchant,
            amount: expense?.amount,
            vat: expense?.vat,
            currency: expense?.currency ?? 'MAD',
            date: expense?.date,
            category: expense?.category ?? 'Autre',
            note: expense?.note,
            submitting: _saving,
            onSubmit: _save,
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.id == null ? 'Nouvelle dépense' : 'Modifier la dépense',
        ),
      ),
      body: body,
    );
  }
}
