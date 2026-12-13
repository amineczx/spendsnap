import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/api/api_exception.dart';
import '../../auth/data/user.dart';
import '../data/settings_repository.dart';

sealed class SettingsEvent {
  const SettingsEvent();
}

final class SettingsStarted extends SettingsEvent {
  const SettingsStarted();
}

final class SettingsThemeChanged extends SettingsEvent {
  const SettingsThemeChanged(this.mode);

  final ThemeMode mode;
}

final class SettingsBudgetSubmitted extends SettingsEvent {
  const SettingsBudgetSubmitted(this.budget);

  /// Null removes the budget.
  final double? budget;
}

final class SettingsExportRequested extends SettingsEvent {
  const SettingsExportRequested();
}

final class SettingsState extends Equatable {
  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.savingBudget = false,
    this.exporting = false,
    this.message,
    this.updatedUser,
  });

  final ThemeMode themeMode;
  final bool savingBudget;
  final bool exporting;

  /// Result to announce, set only by the emission that produces it.
  final String? message;
  final User? updatedUser;

  SettingsState copyWith({
    ThemeMode? themeMode,
    bool? savingBudget,
    bool? exporting,
    String? message,
    User? updatedUser,
  }) => SettingsState(
    themeMode: themeMode ?? this.themeMode,
    savingBudget: savingBudget ?? this.savingBudget,
    exporting: exporting ?? this.exporting,
    message: message,
    updatedUser: updatedUser,
  );

  @override
  List<Object?> get props => [
    themeMode, savingBudget, exporting, message, updatedUser, //
  ];
}

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc({required this._repository}) : super(const SettingsState()) {
    on<SettingsStarted>(
      (event, emit) async =>
          emit(state.copyWith(themeMode: await _repository.themeMode())),
    );
    on<SettingsThemeChanged>((event, emit) async {
      emit(state.copyWith(themeMode: event.mode));
      await _repository.saveThemeMode(event.mode);
    });
    on<SettingsBudgetSubmitted>(_onBudget);
    on<SettingsExportRequested>(_onExport);
  }

  final SettingsRepository _repository;

  Future<void> _onBudget(
    SettingsBudgetSubmitted event,
    Emitter<SettingsState> emit,
  ) async {
    if (state.savingBudget) return;
    emit(state.copyWith(savingBudget: true));
    try {
      final user = await _repository.updateBudget(event.budget);
      emit(
        state.copyWith(
          savingBudget: false,
          updatedUser: user,
          message: 'Budget enregistré',
        ),
      );
    } on ApiException catch (error) {
      emit(state.copyWith(savingBudget: false, message: error.message));
    }
  }

  Future<void> _onExport(
    SettingsExportRequested event,
    Emitter<SettingsState> emit,
  ) async {
    if (state.exporting) return;
    emit(state.copyWith(exporting: true));
    String? message;
    try {
      if (await _repository.exportCsv()) message = 'Export CSV enregistré';
    } on ApiException catch (error) {
      message = error.message;
    } catch (_) {
      message = "Impossible d'enregistrer le fichier.";
    }
    emit(state.copyWith(exporting: false, message: message));
  }
}
