import 'package:shared_preferences/shared_preferences.dart';

/// Saved preferences and best times, kept in the browser's local storage.
class Settings {
  Settings._(this._prefs);

  /// Null when storage is unavailable, such as when the browser blocks it.
  /// The game then plays normally but forgets its settings.
  final SharedPreferences? _prefs;

  static Future<Settings> load() async {
    try {
      return Settings._(await SharedPreferences.getInstance());
    } catch (_) {
      return Settings._(null);
    }
  }

  String? getString(String key) => _get<String>(key);

  int? getInt(String key) => _get<int>(key);

  bool? getBool(String key) => _get<bool>(key);

  T? _get<T>(String key) {
    final value = _prefs?.get(key);
    return value is T ? value : null;
  }

  Future<void> set(String key, Object value) async {
    try {
      await switch (value) {
        String() => _prefs?.setString(key, value),
        int() => _prefs?.setInt(key, value),
        bool() => _prefs?.setBool(key, value),
        _ => throw ArgumentError.value(value, key, 'must be a String, int or bool'),
      };
    } on ArgumentError {
      rethrow;
    } catch (_) {
      // Settings are a convenience; never let a write failure break the game.
    }
  }
}
