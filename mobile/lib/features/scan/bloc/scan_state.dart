part of 'scan_bloc.dart';

enum ScanStep { pick, preview, scanning, review, saving, saved }

final class ScanState extends Equatable {
  const ScanState({
    this.step = ScanStep.pick,
    this.image,
    this.result,
    this.expense,
    this.error,
    this.manualOffered = false,
  });

  final ScanStep step;
  final ReceiptImage? image;

  /// What the OCR read; null for a manual entry.
  final ScanResult? result;

  /// The saved expense.
  final Expense? expense;
  final String? error;
  final bool manualOffered;

  @override
  List<Object?> get props => [
    step, image, result, expense, error, manualOffered, //
  ];
}
