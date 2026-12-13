part of 'scan_bloc.dart';

sealed class ScanEvent extends Equatable {
  const ScanEvent();

  @override
  List<Object?> get props => [];
}

final class ScanImageRequested extends ScanEvent {
  const ScanImageRequested(this.source);

  final ReceiptSource source;

  @override
  List<Object?> get props => [source];
}

/// Send the previewed picture to the OCR.
final class ScanSubmitted extends ScanEvent {
  const ScanSubmitted();
}

/// Fill the form by hand, keeping the picture.
final class ScanManualRequested extends ScanEvent {
  const ScanManualRequested();
}

final class ScanSaveRequested extends ScanEvent {
  const ScanSaveRequested(this.draft);

  final ExpenseDraft draft;

  @override
  List<Object?> get props => [draft];
}

final class ScanReset extends ScanEvent {
  const ScanReset();
}
