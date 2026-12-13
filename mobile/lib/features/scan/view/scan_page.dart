import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/image_viewer.dart';
import '../../../core/widgets/states.dart';
import '../../auth/view/auth_layout.dart';
import '../bloc/scan_bloc.dart';
import '../data/scan_repository.dart';
import 'scan_review.dart';

class ScanPage extends StatelessWidget {
  const ScanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scanner un reçu')),
      body: BlocConsumer<ScanBloc, ScanState>(
        listenWhen: (previous, state) =>
            previous.step != state.step && state.step == ScanStep.saved,
        listener: (context, state) =>
            showMessage(context, state.error ?? 'Dépense enregistrée'),
        builder: (context, state) => SingleChildScrollView(
          // A new scroll position for each step, so each one starts at the top.
          key: ValueKey(
            state.step == ScanStep.saving ? ScanStep.review : state.step,
          ),
          padding: const EdgeInsets.all(16),
          child: ContentWidth(
            maxWidth: 560,
            child: switch (state.step) {
              ScanStep.pick => _Pick(state),
              ScanStep.preview || ScanStep.scanning => _Preview(state),
              ScanStep.review ||
              ScanStep.saving => ScanReview(state, key: ObjectKey(state.image)),
              ScanStep.saved => _Saved(state),
            },
          ),
        ),
      ),
    );
  }
}

class _Pick extends StatelessWidget {
  const _Pick(this.state);

  final ScanState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bloc = context.read<ScanBloc>();
    void pick(ReceiptSource source) => bloc.add(ScanImageRequested(source));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 32),
        Icon(
          Icons.document_scanner,
          size: 96,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(
          'Photographiez ou importez un ticket de caisse : le marchand, le '
          'montant et la date sont lus pour vous.\nJPG, PNG ou WebP, 5 Mo '
          'maximum.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        if (state.error != null) ErrorBanner(state.error!),
        if (bloc.hasCamera) ...[
          FilledButton.icon(
            onPressed: () => pick(ReceiptSource.camera),
            icon: const Icon(Icons.photo_camera),
            label: const Text('Prendre une photo'),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton.tonalIcon(
          onPressed: () => pick(ReceiptSource.gallery),
          icon: const Icon(Icons.upload_file),
          label: const Text('Importer une image'),
        ),
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview(this.state);

  final ScanState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<ScanBloc>();
    final scanning = state.step == ScanStep.scanning;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReceiptThumbnail(state.image!.bytes, height: 380),
        const SizedBox(height: 16),
        if (state.error != null) ErrorBanner(state.error!),
        if (scanning) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
          const Text('Lecture du reçu…', textAlign: TextAlign.center),
        ] else ...[
          FilledButton.icon(
            onPressed: () => bloc.add(const ScanSubmitted()),
            icon: const Icon(Icons.auto_awesome),
            label: Text(state.error == null ? 'Analyser le reçu' : 'Réessayer'),
          ),
          if (state.manualOffered) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => bloc.add(const ScanManualRequested()),
              icon: const Icon(Icons.edit),
              label: const Text('Saisir manuellement'),
            ),
          ],
        ],
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => bloc.add(const ScanReset()),
          child: Text(scanning ? 'Annuler' : "Changer d'image"),
        ),
      ],
    );
  }
}

class _Saved extends StatelessWidget {
  const _Saved(this.state);

  final ScanState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final expense = state.expense!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 48),
        Icon(Icons.check_circle, size: 88, color: theme.colorScheme.primary),
        const SizedBox(height: 16),
        Text(
          'Dépense enregistrée : ${expense.merchant}',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 24),
        if (state.error != null) ErrorBanner(state.error!),
        FilledButton(
          onPressed: () {
            context.read<ScanBloc>().add(const ScanReset());
            context.push('/expenses/${expense.id}');
          },
          child: const Text('Voir la dépense'),
        ),
        TextButton(
          onPressed: () => context.read<ScanBloc>().add(const ScanReset()),
          child: const Text('Scanner un autre reçu'),
        ),
      ],
    );
  }
}
