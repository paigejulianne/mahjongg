import 'dart:convert';
import 'dart:io';

/// Saved preferences and best times, kept in %APPDATA%\Mahjongg\settings.json.
class Settings {
  Settings._(this._file, this._values);

  final File? _file;
  final Map<String, Object?> _values;

  static Future<Settings> load() async {
    final base = Platform.environment['APPDATA'] ?? Platform.environment['HOME'];
    if (base == null) return Settings._(null, {});
    final file = File('$base${Platform.pathSeparator}Mahjongg${Platform.pathSeparator}settings.json');
    try {
      if (await file.exists()) {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, Object?>) return Settings._(file, decoded);
      }
    } catch (_) {
      // Unreadable or corrupt: start fresh.
    }
    return Settings._(file, {});
  }

  String? getString(String key) => _values[key] is String ? _values[key] as String : null;

  int? getInt(String key) => _values[key] is int ? _values[key] as int : null;

  bool? getBool(String key) => _values[key] is bool ? _values[key] as bool : null;

  Future<void> _lastWrite = Future.value();

  Future<void> set(String key, Object value) {
    _values[key] = value;
    final file = _file;
    if (file == null) return Future.value();
    final snapshot = const JsonEncoder.withIndent('  ').convert(_values);
    // Chain writes so two quick changes can't interleave on disk.
    return _lastWrite = _lastWrite.then((_) async {
      try {
        await file.parent.create(recursive: true);
        await file.writeAsString(snapshot);
      } catch (_) {
        // Settings are a convenience; never let a write failure break the game.
      }
    });
  }
}
