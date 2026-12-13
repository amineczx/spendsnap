import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/format/formatters.dart';
import '../../../core/widgets/states.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../expenses/data/expenses_repository.dart';
import '../bloc/settings_bloc.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _editBudget(BuildContext context, double? current) async {
    final bloc = context.read<SettingsBloc>();
    final result = await showDialog<({double? budget})>(
      context: context,
      builder: (_) => _BudgetDialog(current),
    );
    if (result != null) bloc.add(SettingsBudgetSubmitted(result.budget));
  }

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
    if (confirmed == true) auth.add(const AuthLogoutRequested());
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthBloc>().state.user;
    // The router leaves this page right after the logout.
    if (user == null) return const Scaffold();
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: BlocConsumer<SettingsBloc, SettingsState>(
        listener: (context, state) {
          final updated = state.updatedUser;
          if (updated != null) {
            context.read<AuthBloc>().add(AuthUserUpdated(updated));
            // The budget shows on the dashboard and in the statistics.
            context.read<ExpensesRepository>().notifyChanged();
          }
          if (state.message != null) showMessage(context, state.message!);
        },
        builder: (context, state) => LayoutBuilder(
          builder: (context, constraints) => ListView(
            padding: pagePadding(constraints.maxWidth),
            children: [
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(user.name.characters.first.toUpperCase()),
                  ),
                  title: Text(user.name),
                  subtitle: Text(user.email),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: const Icon(Icons.savings),
                  title: const Text('Budget mensuel'),
                  subtitle: Text(
                    user.monthlyBudget == null
                        ? 'Non défini'
                        : formatMoney(user.monthlyBudget!, user.currency),
                  ),
                  trailing: state.savingBudget
                      ? const _Spinner()
                      : const Icon(Icons.edit),
                  onTap: () => _editBudget(context, user.monthlyBudget),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Thème',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Clair'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Sombre'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('Système'),
                          ),
                        ],
                        selected: {state.themeMode},
                        onSelectionChanged: (modes) => context
                            .read<SettingsBloc>()
                            .add(SettingsThemeChanged(modes.first)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: const Icon(Icons.download),
                  title: const Text('Exporter mes dépenses (CSV)'),
                  trailing: state.exporting ? const _Spinner() : null,
                  onTap: () => context.read<SettingsBloc>().add(
                    const SettingsExportRequested(),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout),
                label: const Text('Se déconnecter'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 22,
    child: CircularProgressIndicator(strokeWidth: 2.5),
  );
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog(this.current);

  final double? current;

  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(
    text: formatAmountInput(widget.current),
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, (budget: parseAmount(_amount.text)));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Budget mensuel'),
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _amount,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          labelText: 'Montant en MAD',
          helperText: 'Laisser vide pour supprimer le budget',
        ),
        onFieldSubmitted: (_) => _submit(),
        validator: (value) {
          final text = (value ?? '').trim();
          if (text.isEmpty) return null;
          final amount = parseAmount(text);
          return amount == null || amount > 9999999999
              ? 'Montant invalide'
              : null;
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      TextButton(onPressed: _submit, child: const Text('Enregistrer')),
    ],
  );
}
