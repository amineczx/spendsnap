import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/guard.dart';
import '../../auth/data/user.dart';

class SettingsRepository {
  SettingsRepository({required ApiClient apiClient}) : _api = apiClient;

  static const _themeKey = 'theme_mode';
  final ApiClient _api;
  late final _preferences = SharedPreferencesAsync();

  Future<ThemeMode> themeMode() async =>
      ThemeMode.values.asNameMap()[await _preferences.getString(_themeKey)] ??
      ThemeMode.system;

  Future<void> saveThemeMode(ThemeMode mode) =>
      _preferences.setString(_themeKey, mode.name);

  Future<User> updateBudget(double? budget) async => User.fromJson(
    await guard(
      () => _api.dio.patch<Map<String, dynamic>>(
        '/auth/me',
        data: {'monthly_budget': budget},
      ),
    ),
  );

  /// Downloads the CSV, then lets the browser or Android save it.
  /// Returns false when the user cancels the save dialog.
  Future<bool> exportCsv() async {
    final bytes = await guard(
      () => _api.dio.get<List<int>>(
        '/expenses/export.csv',
        options: Options(responseType: ResponseType.bytes),
      ),
    );
    final uri = await FilePicker.saveFile(
      fileName: 'depenses.csv',
      bytes: Uint8List.fromList(bytes),
      mimeType: 'text/csv',
    );
    // A browser download gives no path back.
    return uri != null || kIsWeb;
  }
}
