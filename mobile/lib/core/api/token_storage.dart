import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the JWT between two launches.
class TokenStorage {
  static const _key = 'access_token';
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<String?> read() => _preferences.getString(_key);

  Future<void> write(String token) => _preferences.setString(_key, token);

  Future<void> clear() => _preferences.remove(_key);
}
