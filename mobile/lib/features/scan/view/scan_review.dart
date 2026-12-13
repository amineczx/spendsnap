import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/image_viewer.dart';
import '../../auth/view/auth_layout.dart';
import '../../expenses/view/expense_form.dart';
import '../bloc/scan_bloc.dart';

/// Lets the user correct what was read before saving.
class ScanReview extends StatelessWidget {
  const ScanReview(this.state, {super.key});

  final ScanState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = state.result;
    final saving = state.step == ScanStep.saving;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReceiptThumbnail(state.image!.bytes, height: 180),
        const SizedBox(height: 12),
        Text(
          result == null ? 'Saisie manuelle' : 'Vérifiez les informations',
          style: theme.textTheme.titleLarge,
        ),
        if (result != null) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              for (final level in ConfidenceLevel.values)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(level.icon, size: 16, color: level.color(context)),
                    const SizedBox(width: 4),
                    Text(level.label, style: theme.textTheme.bodySmall),
                  ],
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        if (state.error != null) ErrorBanner(state.error!),
        ExpenseForm(
          merchant: result?.merchant,
          amount: result?.amount,
          vat: result?.vat,
          currency: result?.currency ?? 'MAD',
          date: result?.date,
          category: result?.category ?? 'Autre',
          source: result == null ? 'manual' : 'ocr',
          ocrText: result?.ocrText,
          confidence: result?.confidence,
          submitting: saving,
          submitLabel: 'Enregistrer la dépense',
          onSubmit: (draft) =>
              context.read<ScanBloc>().add(ScanSaveRequested(draft)),
        ),
        if (result != null && result.ocrText.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              shape: const Border(),
              leading: const Icon(Icons.article_outlined),
              title: const Text('Texte lu sur le reçu'),
              childrenPadding: const EdgeInsets.all(16),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SelectableText(
                  result.ocrText,
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        TextButton(
          onPressed: saving
              ? null
              : () => context.read<ScanBloc>().add(const ScanReset()),
          child: const Text('Annuler'),
        ),
      ],
    );
  }
}
