import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../../expenses/data/expense.dart';
import '../../expenses/data/expenses_repository.dart';
import '../data/receipt_image.dart';
import '../data/scan_repository.dart';
import '../data/scan_result.dart';

part 'scan_event.dart';
part 'scan_state.dart';

class ScanBloc extends Bloc<ScanEvent, ScanState> {
  ScanBloc({required this._repository, required this._expenses})
    : super(const ScanState()) {
    on<ScanImageRequested>(_onImageRequested);
    on<ScanSubmitted>(_onSubmitted);
    on<ScanManualRequested>((event, emit) {
      if (state.image == null || state.step != ScanStep.preview) return;
      emit(
        ScanState(
          step: ScanStep.review,
          image: state.image,
          result: state.result,
        ),
      );
    });
    on<ScanSaveRequested>(_onSave);
    on<ScanReset>((event, emit) => emit(const ScanState()));
  }

  static const tooBig = 'Image trop lourde (5 Mo maximum)';
  static const badFormat = 'Formats acceptés : JPG, PNG ou WebP';
  static const unreadable =
      "Le reçu n'a pas pu être lu. Reprenez une photo plus nette ou "
      'saisissez la dépense à la main.';

  final ScanRepository _repository;
  final ExpensesRepository _expenses;

  bool get hasCamera => _repository.hasCamera;

  Future<void> _onImageRequested(
    ScanImageRequested event,
    Emitter<ScanState> emit,
  ) async {
    final ReceiptImage? image;
    try {
      image = await _repository.pick(event.source);
    } on ApiException catch (error) {
      emit(ScanState(error: error.message));
      return;
    }
    if (image == null) return;
    if (image.bytes.length > ReceiptImage.maxBytes) {
      emit(const ScanState(error: tooBig));
    } else if (!image.isSupported) {
      emit(const ScanState(error: badFormat));
    } else {
      emit(ScanState(step: ScanStep.preview, image: image));
    }
  }

  Future<void> _onSubmitted(
    ScanSubmitted event,
    Emitter<ScanState> emit,
  ) async {
    final image = state.image;
    if (image == null || state.step != ScanStep.preview) return;
    emit(ScanState(step: ScanStep.scanning, image: image));
    // The user may have cancelled or picked another picture meanwhile.
    bool stale() =>
        state.step != ScanStep.scanning || !identical(state.image, image);
    try {
      final result = await _repository.scan(image);
      if (stale()) return;
      emit(
        result.isUnreadable
            ? ScanState(
                step: ScanStep.preview,
                image: image,
                result: result,
                error: unreadable,
                manualOffered: true,
              )
            : ScanState(step: ScanStep.review, image: image, result: result),
      );
    } on ApiException catch (error) {
      if (stale()) return;
      // A refused file cannot be attached later either.
      final refused = error.statusCode == 413 || error.statusCode == 415;
      emit(
        refused
            ? ScanState(error: error.message)
            : ScanState(
                step: ScanStep.preview,
                image: image,
                error: error.statusCode == 422 ? unreadable : error.message,
                manualOffered: true,
              ),
      );
    }
  }

  Future<void> _onSave(ScanSaveRequested event, Emitter<ScanState> emit) async {
    final image = state.image;
    if (image == null || state.step != ScanStep.review) return;
    final result = state.result;
    emit(ScanState(step: ScanStep.saving, image: image, result: result));
    final Expense expense;
    try {
      expense = await _expenses.create(event.draft);
    } on ApiException catch (error) {
      emit(
        ScanState(
          step: ScanStep.review,
          image: image,
          result: result,
          error: error.message,
        ),
      );
      return;
    }
    String? warning;
    try {
      await _expenses.attachReceipt(expense.id, image.bytes, image.name);
    } on ApiException catch (error) {
      // The expense exists: saving again would create a duplicate.
      warning = "L'image n'a pas pu être jointe : ${error.message}";
    }
    emit(ScanState(step: ScanStep.saved, expense: expense, error: warning));
  }
}
